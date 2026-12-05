FROM ghcr.io/astral-sh/uv:python3.11-bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    ffmpeg \
    curl \
    ca-certificates \
    && curl -fsSL https://deb.nodesource.com/setup_22.x | bash - \
    && apt-get install -y --no-install-recommends nodejs \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copy Python script and pre-warm PEP 723 environment via uv
COPY . .
RUN uv sync --script api.py

# Copy Node manifest and install dependencies via npm
COPY package.json package-lock.json* ./
RUN npm install

EXPOSE 8000 5173
CMD ["sh", "-c", "uv run --script api.py & npm run dev -- --host 0.0.0.0"]