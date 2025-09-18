import xarray as xr
import pandas as pd

def validate_netcdf(netcdf_path: str) -> bool:
    """Check if NetCDF file is valid and contains required variables."""
    try:
        ds = xr.open_dataset(netcdf_path)
        required_vars = ["temperature", "salinity", "pressure", "latitude", "longitude", "time"]
        return all(var in ds for var in required_vars)
    except Exception as e:
        print(f"Error validating NetCDF: {e}")
        return False

def netcdf_to_dataframe(netcdf_path: str) -> pd.DataFrame:
    """Convert NetCDF to Pandas DataFrame."""
    ds = xr.open_dataset(netcdf_path)
    return ds.to_dataframe().reset_index()
