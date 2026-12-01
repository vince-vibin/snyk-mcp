# syntax=docker/dockerfile:1

FROM python:3.11-slim-bookworm AS builder

ARG SAW_MCP_VERSION=1.3.0

RUN pip install --no-cache-dir --target /app/site-packages "snyk-apiweb-mcp==${SAW_MCP_VERSION}" \
    && chmod -R a+rX /app/site-packages

FROM gcr.io/distroless/python3-debian12:nonroot

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PYTHONPATH="/app/site-packages" \
    MCP_TRANSPORT=streamable-http \
    MCP_HOST=0.0.0.0 \
    MCP_PORT=8000 \
    MCP_PATH=/mcp

WORKDIR /app

COPY --from=builder /app/site-packages /app/site-packages
COPY --chmod=0644 entrypoint.py /app/entrypoint.py

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD ["/usr/bin/python3", "-c", "import os, urllib.request; urllib.request.urlopen(f'http://127.0.0.1:{os.getenv(\"MCP_PORT\", \"8000\")}/health', timeout=3)"]

ENTRYPOINT ["/usr/bin/python3", "/app/entrypoint.py"]
