import xarray as xr
import os

# Loop through all files in your download folder
for filename in os.listdir('your_download_folder'):
    if filename.endswith('.nc'):
        try:
            # Open the file
            ds = xr.open_dataset(os.path.join('your_download_folder', filename))

            # Get the latitude, longitude, and Julian day
            lat = ds['latitude'].values
            lon = ds['longitude'].values
            julian_day = ds['JULD'].values

            print(f"File: {filename}, Latitude: {lat}, Longitude: {lon}, Date: {julian_day}")

            # You can add logic here to check if the location falls within your regions
            # For example, to check if it's in the Bay of Bengal:
            # if 5 <= lat <= 22 and 80 <= lon <= 100:
            #     print("This file is in the Bay of Bengal!")
            
            # Close the dataset
            ds.close()

        except Exception as e:
            print(f"Could not read {filename}: {e}")