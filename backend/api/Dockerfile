FROM python:3.9-slim

WORKDIR /app

# Install dependencies
RUN pip install xarray netCDF4 pandas sqlalchemy psycopg2-binary sentence-transformers chromadb

# Copy ingestion scripts
COPY ingestion/ .

# Run the pipeline
CMD ["bash", "run_pipeline.sh"]
