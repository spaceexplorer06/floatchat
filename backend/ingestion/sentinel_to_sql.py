import os
import argparse
import rasterio
import pandas as pd
from sqlalchemy import create_engine
from dotenv import load_dotenv

load_dotenv(dotenv_path=os.path.join(os.path.dirname(__file__), '..', '.env'))

def ingest_sentinel_data(data_path: str, db_uri: str, table_name: str = "sentinel_data"):
    """
    (Placeholder) Ingests Sentinel GeoTIFF data into a SQL database.
    This is a simplified example. Real Sentinel data processing is more complex.
    This example will extract sample points from the raster.

    Args:
        data_path: Path to a directory containing Sentinel GeoTIFF files (.tif).
        db_uri: SQL database connection URI.
        table_name: Target table name.
    """
    engine = create_engine(db_uri)
    is_first_file = True

    files_to_process = []
    if os.path.isdir(data_path):
        for root, _, files in os.walk(data_path):
            for file in files:
                if file.endswith(".tif") or file.endswith(".tiff"):
                    files_to_process.append(os.path.join(root, file))
    else:
        print(f"Error: Provided path '{data_path}' is not a valid directory.")
        return

    print(f"Found {len(files_to_process)} Sentinel file(s) to process.")

    for tif_path in files_to_process:
        print(f"Processing {tif_path}...")
        try:
            with rasterio.open(tif_path) as src:
                # This is a simplified approach. We'll sample some points.
                # A real implementation would handle georeferencing and data extraction more robustly.
                # For example, extracting data at specific lat/lon points.
                width, height = src.width, src.height
                
                # Sample 100 points from the raster
                points_to_sample = 100
                data = []
                for i in range(points_to_sample):
                    row, col = int(i / 10) * int(height / 10), (i % 10) * int(width / 10)
                    lon, lat = src.xy(row, col)
                    value = src.read(1)[row, col]

                    # Sentinel data often has a scale and offset
                    scale_factor = src.scales[0] if src.scales else 1.0
                    add_offset = src.offsets[0] if src.offsets else 0.0
                    scaled_value = (value * scale_factor) + add_offset

                    # This is a placeholder for real time extraction from metadata
                    time_from_filename = pd.to_datetime("2024-01-01")

                    data.append({"time": time_from_filename, "latitude": lat, "longitude": lon, "sst": scaled_value})

            df = pd.DataFrame(data)
            write_mode = "replace" if is_first_file else "append"
            
            df.to_sql(name=table_name, con=engine, if_exists=write_mode, index=False,
                      dtype={"time": "TIMESTAMP", "latitude": "FLOAT", "longitude": "FLOAT", "sst": "FLOAT"})
            
            print(f"  -> Successfully wrote {len(df)} rows to '{table_name}'. Mode: {write_mode}")
            is_first_file = False
        except Exception as e:
            print(f"  -> Failed to process {tif_path}: {e}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Ingest Sentinel GeoTIFF data into a SQL database.")
    parser.add_argument("--path", type=str, required=True, help="Path to the directory containing .tif files.")
    parser.add_argument("--table", type=str, default="sentinel_data", help="Table name")
    args = parser.parse_args()

    db_uri = os.environ.get("DATABASE_URL")
    if not db_uri:
        raise ValueError("DATABASE_URL not found. Please check your backend/.env file.")

    ingest_sentinel_data(args.path, db_uri, args.table)