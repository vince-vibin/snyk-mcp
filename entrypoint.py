from __future__ import annotations

import logging
import os
import sys

from starlette.requests import Request
from starlette.responses import JSONResponse

from snyk_apiweb.tools import build_server

logger = logging.getLogger("saw-mcp-container")


def main() -> None:
    log_level = os.getenv("MCP_SAW_LOG_LEVEL", "INFO").upper()
    numeric_level = getattr(logging, log_level, logging.INFO)

    # Always log to stderr so stdio transport stdout stays clean for JSON-RPC.
    logging.basicConfig(
        level=numeric_level,
        format="%(asctime)s - %(name)s - %(levelname)s - %(message)s",
        handlers=[logging.StreamHandler(sys.stderr)],
    )

    transport = os.getenv("MCP_TRANSPORT", "streamable-http").strip().lower()
    host = os.getenv("MCP_HOST", "0.0.0.0").strip()
    port = int(os.getenv("MCP_PORT", "8000"))
    path = os.getenv("MCP_PATH", "/mcp").strip()

    logger.info("Building Snyk API & Web MCP server (transport=%s)", transport)
    app = build_server()

    if transport == "stdio":
        app.run(transport="stdio")
        return

    @app.custom_route("/health", methods=["GET"])
    async def health(_request: Request) -> JSONResponse:
        return JSONResponse({"status": "ok"})

    logger.info(
        "Serving Snyk API & Web MCP on http://%s:%d%s (health: /health)",
        host,
        port,
        path,
    )
    app.run(transport=transport, host=host, port=port, path=path)


if __name__ == "__main__":
    main()
