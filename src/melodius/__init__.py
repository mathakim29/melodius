import os
import uvicorn

from melodius.api import app


def main() -> None:
    """Start the Melodius API and web UI server."""
    host = os.environ.get("HOST", "127.0.0.1")
    port = int(os.environ.get("PORT", "8115"))
    uvicorn.run(app, host=host, port=port)


if __name__ == "__main__":
    main()
