import xarray as xr
from sentence_transformers import SentenceTransformer
import chromadb
import numpy as np
import argparse

def netcdf_to_chroma(netcdf_path: str, chroma_path: str = "./chroma_db"):
    """
    Extract metadata from NetCDF and store in ChromaDB.

    Args:
        netcdf_path: Path to NetCDF file
        chroma_path: Path to ChromaDB directory
    """
    # Load NetCDF
    ds = xr.open_dataset(netcdf_path)

    # Generate metadata descriptions
    metadata = [
        f"ARGO float {ds.attrs.get('float_id', 'unknown')} at ({ds.latitude.mean().values:.2f}, {ds.longitude.mean().values:.2f})",
        f"Temperature range: {ds.temperature.min().values:.2f} to {ds.temperature.max().values:.2f}°C",
        f"Salinity range: {ds.salinity.min().values:.2f} to {ds.salinity.max().values:.2f} PSU",
        f"Time range: {ds.time.min().values} to {ds.time.max().values}",
    ]

    # Initialize ChromaDB
    client = chromadb.PersistentClient(path=chroma_path)
    collection = client.get_or_create_collection(name="argo_metadata")

    # Generate embeddings
    model = SentenceTransformer('all-MiniLM-L6-v2')
    embeddings = model.encode(metadata)

    # Store in ChromaDB
    for i, (text, embedding) in enumerate(zip(metadata, embeddings)):
        collection.add(
            ids=[f"float_{ds.attrs.get('float_id', 'unknown')}_{i}"],
            embeddings=[embedding.tolist()],
            documents=[text],
            metadatas=[{
                "float_id": ds.attrs.get("float_id", "unknown"),
                "latitude": float(ds.latitude.mean().values),
                "longitude": float(ds.longitude.mean().values),
                "start_time": str(ds.time.min().values),
                "end_time": str(ds.time.max().values),
            }]
        )

    print(f"Successfully stored metadata in ChromaDB at {chroma_path}")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Ingest NetCDF metadata to ChromaDB")
    parser.add_argument("--netcdf", type=str, required=True, help="Path to NetCDF file")
    parser.add_argument("--chroma_path", type=str, default="./chroma_db", help="ChromaDB path")
    args = parser.parse_args()

    netcdf_to_chroma(args.netcdf, args.chroma_path)
