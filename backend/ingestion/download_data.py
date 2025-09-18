import os
import argparse
import requests
from urllib.parse import urlparse
import ftputil


def download_file(url: str, output_dir: str):
    """
    Downloads a file from a URL to a specified directory.
    Uses ftputil for FTP and requests for HTTP/S.

    Args:
        url: The URL of the file to download.
        output_dir: The directory to save the file in.
    """
    filename = os.path.basename(url)
    output_path = os.path.join(output_dir, filename)
    
    if not os.path.exists(output_dir):
        print(f"Creating directory: {output_dir}")
        os.makedirs(output_dir)

    try:
        print(f"Downloading {url}...")
        if url.lower().startswith('ftp://'):
            parsed_url = urlparse(url)
            hostname = parsed_url.hostname
            ftp_path = parsed_url.path
            
            if not hostname:
                raise ValueError("Invalid FTP URL: missing hostname")

            # Use ftputil for a more robust FTP client
            with ftputil.FTPHost(hostname, 'anonymous', '') as ftp_host:
                if ftp_host.path.exists(ftp_path):
                    ftp_host.download(ftp_path, output_path)
                else:
                    raise FileNotFoundError(f"File not found on FTP server: {ftp_path}")
        else:
            # Fallback to requests for HTTP/S
            with requests.get(url, stream=True, timeout=30) as r:
                r.raise_for_status()
                with open(output_path, 'wb') as f:
                    for chunk in r.iter_content(chunk_size=8192):
                        f.write(chunk)

        print(f"Successfully downloaded to {output_path}")
    except Exception as e:
        print(f"Error: Failed to download file. {e}")
        print("Please check the URL and your network connection.")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Download a data file from a URL.")
    parser.add_argument("--url", type=str, 
                        default="ftp://ftp.ifremer.fr/ifremer/argo/geo/indian_ocean/2024/01/1900121_Rtraj.nc",
                        help="The URL of the file to download.")
    # Define the default output directory relative to the backend directory
    backend_root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
    default_output_dir = os.path.join(backend_root, 'data', 'raw')
    parser.add_argument("--outdir", type=str, default=default_output_dir, help="The output directory for the downloaded file.")
    
    args = parser.parse_args()
    download_file(args.url, args.outdir)