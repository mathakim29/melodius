#!/usr/bin/env bash
#
# FOR LINUX USERS
set -e
cd "$(dirname "$0")"

uv venv --python 3.11 --allow-existing
uv pip install -e . --torch-backend=auto

.venv/bin/python -c "import torch; print('CUDA:', torch.cuda.is_available())"
echo "Done. Run with: .venv/bin/melodius"
