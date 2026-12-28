@echo off
cd /d "%~dp0"

where uv >nul 2>nul || (echo Install uv first: winget install astral-sh.uv & pause & exit /b 1)

uv venv --python 3.11 --allow-existing || (pause & exit /b 1)
uv pip install -e . --torch-backend=auto || (pause & exit /b 1)

.venv\Scripts\python -c "import torch; print('CUDA:', torch.cuda.is_available())"
echo Done. Run with: .venv\Scripts\melodius
pause
