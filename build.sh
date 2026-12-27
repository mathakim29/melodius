# Build the image
docker build -t melodius-cuda .

# Run with GPU access
docker run --rm -p 8115:8115 melodius-cuda