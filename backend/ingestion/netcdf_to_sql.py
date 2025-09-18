import xarray as xr
import pandas as pd
from sqlalchemy import create_engine
import argparse
import os
from dotenv import load_dotenv
import chromadb
from sentence_transformers import SentenceTransformer

# Load environment variables from .env file located in the parent 'backend' directory
load_dotenv(dotenv_path=os.path.join(os.path.dirname(__file__), '..', '.env'))

def ingest_netcdf_data(data_path: str, db_uri: str, table_name: str = "argo_data"):
    """
    Finds all NetCDF (.nc) files in a directory and ingests them into a SQL database.

    Args:
        data_path: Path to a directory containing NetCDF files, or a single NetCDF file.
        db_uri: SQL database connection URI.
        table_name: Target table name
    """
    engine = create_engine(db_uri)

    # --- Vector DB Setup ---
    chroma_path = os.path.join(os.path.dirname(__file__), '..', 'chroma_db')
    embedding_model_name = 'all-MiniLM-L6-v2'
    chroma_client = chromadb.PersistentClient(path=chroma_path)
    metadata_collection = chroma_client.get_or_create_collection(name="argo_metadata")

    is_first_file = True
    
    files_to_process = []
    if os.path.isdir(data_path):
        for root, _, files in os.walk(data_path):
            for file in files:
                if file.endswith(".nc"):
                    files_to_process.append(os.path.join(root, file))
    elif os.path.isfile(data_path) and data_path.endswith(".nc"):
        files_to_process.append(data_path)
    else:
        print(f"Error: Provided path '{data_path}' is not a valid directory or .nc file.")
        return
        
    print(f"Found {len(files_to_process)} NetCDF file(s) to process.")
    
    for netcdf_path in files_to_process:
        print(f"Processing {netcdf_path}...")
        try:
            # Check if the file is empty before trying to process it
            if os.path.getsize(netcdf_path) == 0:
                print(f"  -> Skipping empty file: {netcdf_path}")
                continue

            # Try opening with netcdf4 engine first, as it's more feature-complete.
            # If it fails, fall back to scipy, which can handle some other formats.
            try:
                with xr.open_dataset(netcdf_path, engine="netcdf4") as ds:
                    df = ds.to_dataframe().reset_index()
            except Exception:
                print(f"  -> netcdf4 engine failed, trying scipy engine...")
                with xr.open_dataset(netcdf_path, engine="scipy") as ds:
                    df = ds.to_dataframe().reset_index()
            
            # Add platform_number if it exists in attributes
            platform_number_bytes = ds.attrs.get('platform_number', ds.attrs.get('wmo_platform_code'))
            if platform_number_bytes is not None:
                # The platform number is often stored as a byte string, so we decode it.
                if isinstance(platform_number_bytes, bytes):
                    platform_number = platform_number_bytes.decode('utf-8').strip()
                else:
                    platform_number = str(platform_number_bytes).strip()
                df['platform_number'] = platform_number
            
            # --- Create and store vector embedding for RAG ---
            if 'platform_number' in df.columns and not df.empty:
                doc_id = df['platform_number'].iloc[0]
                summary_parts = [f"ARGO float with platform number {doc_id}."]
                
                if 'time' in df.columns and not df['time'].dropna().empty:
                    min_time = df['time'].min()
                    max_time = df['time'].max()
                    summary_parts.append(f"It contains data from {min_time.date()} to {max_time.date()}.")

                if 'latitude' in df.columns and 'longitude' in df.columns:
                    min_lat, max_lat = df['latitude'].min(), df['latitude'].max()
                    min_lon, max_lon = df['longitude'].min(), df['longitude'].max()
                    summary_parts.append(f"Geographic coverage is from latitude {min_lat:.2f} to {max_lat:.2f} and longitude {min_lon:.2f} to {max_lon:.2f}.")

                available_vars = [col for col in ['temperature', 'salinity', 'pressure'] if col in df.columns]
                if available_vars:
                    summary_parts.append(f"Measures include: {', '.join(available_vars)}.")
                
                document_summary = " ".join(summary_parts)
                
                metadata_collection.add(documents=[document_summary], ids=[doc_id])
                print(f"  -> Added metadata embedding for float {doc_id}.")

            # --- Data Cleaning and Type Conversion ---

            # 1. Ensure 'time' column is a standard datetime format.
            #    The 'coerce' option will turn any unparseable dates into NaT (Not a Time),
            #    which can be written as NULL to the database.
            if 'time' in df.columns:
                df['time'] = pd.to_datetime(df['time'], errors='coerce')

            # 2. Dynamically create the dtype mapping for sqlalchemy
            #    to handle files that might be missing certain columns.
            sql_dtype_mapping = {
                "platform_number": "TEXT", "time": "TIMESTAMP", "latitude": "FLOAT", "longitude": "FLOAT",
                "temperature": "FLOAT", "salinity": "FLOAT", "pressure": "FLOAT",
            }
            
            # Filter the mapping to only include columns present in the DataFrame
            final_dtype = {col: sql_dtype_mapping[col] for col in sql_dtype_mapping if col in df.columns}

            # 3. Select only the columns we want to write to the database.
            #    This prevents unexpected columns (like timedelta types) from being written.
            columns_to_keep = [col for col in sql_dtype_mapping if col in df.columns]
            df_to_write = df[columns_to_keep]

            # Determine how to write to the database
            write_mode = "replace" if is_first_file else "append"
            
            # Write to the SQL table
            df_to_write.to_sql(
                name=table_name,
                con=engine,
                if_exists=write_mode,
                index=False,
                dtype=final_dtype
            )
            
            print(f"  -> Successfully wrote {len(df_to_write)} rows to '{table_name}'. Mode: {write_mode}")
            is_first_file = False
        except Exception as e:
            print(f"  -> Failed to process {netcdf_path}: {e}")

if __name__ == "__main__":
    # Define the default data path relative to the backend directory
    backend_root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
    default_data_path = os.path.join(backend_root, 'data', 'raw')

    parser = argparse.ArgumentParser(description="Ingest a directory of NetCDF data into a SQL database (PostgreSQL/Supabase).")
    parser.add_argument("--path", type=str, default=default_data_path,
                        help=f"Path to the directory with NetCDF files, or a single .nc file. Defaults to '{default_data_path}'.")
    parser.add_argument("--table", type=str, default="argo_data", help="Table name")
    args = parser.parse_args()

    db_uri = os.environ.get("DATABASE_URL")
    if not db_uri:
        raise ValueError("DATABASE_URL not found. Please check your backend/.env file.")
    if not os.path.exists(args.path):
        print(f"Default data path '{args.path}' does not exist. Please create it or specify a path using --path.")
        exit()

    ingest_netcdf_data(args.path, db_uri, args.table)
