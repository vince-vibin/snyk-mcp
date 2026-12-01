# syntax=docker/dockerfile:1

FROM python:3.12-alpine AS builder

ARG SAW_MCP_VERSION=1.3.0

WORKDIR /build

RUN python -m venv /opt/venv \
    && /opt/venv/bin/pip install --no-cache-dir "snyk-apiweb-mcp==${SAW_MCP_VERSION}"

# Assemble minimal rootfs for FROM scratch
RUN mkdir -p \
        /rootfs/app/config \
        /rootfs/etc/ssl/certs \
        /rootfs/opt \
        /rootfs/tmp \
        /rootfs/home/mcp \
    && chmod 1777 /rootfs/tmp \
    && echo "mcp:x:1000:1000:mcp:/home/mcp:/sbin/nologin" > /rootfs/etc/passwd \
    && echo "mcp:x:1000:" > /rootfs/etc/group \
    && cp /etc/ssl/certs/ca-certificates.crt /rootfs/etc/ssl/certs/ca-certificates.crt \
    && cp -a /opt/venv /rootfs/opt/venv \
    && mkdir -p /rootfs/usr/local/bin /rootfs/usr/local/lib \
    && cp -a /usr/local/bin/python /usr/local/bin/python3 /usr/local/bin/python3.12 /rootfs/usr/local/bin/ \
    && cp -a /usr/local/lib/python3.12 /rootfs/usr/local/lib/python3.12 \
    && cp -a /usr/local/lib/libpython3.12.so* /rootfs/usr/local/lib/ \
    && mkdir -p /rootfs/lib && cp -a /lib/ld-musl-*.so.1 /rootfs/lib/ \
    && rm -rf \
        /rootfs/usr/local/lib/python3.12/test \
        /rootfs/usr/local/lib/python3.12/ensurepip \
        /rootfs/usr/local/lib/python3.12/idlelib \
        /rootfs/usr/local/lib/python3.12/tkinter \
        /rootfs/usr/local/lib/python3.12/turtledemo \
        /rootfs/opt/venv/lib/python3.12/site-packages/pip* \
    && find /rootfs -type d -name "__pycache__" -exec rm -rf {} + \
    # Copy musl dynamic linker and all shared libraries required by python & extensions
    && find /rootfs/usr/local/bin /rootfs/usr/local/lib /rootfs/opt/venv \
        -type f \( -name "*.so*" -o -name "python3.12" \) \
        | while read -r f; do ldd "$f" 2>/dev/null || true; done \
        | awk '/=> \// {print $3} /^\t\// {print $1}' \
        | sort -u \
        | while read -r lib; do \
            if [ -e "$lib" ]; then \
                mkdir -p "/rootfs$(dirname "$lib")"; \
                cp -aL "$lib" "/rootfs$lib"; \
            fi; \
        done \
    && chown -R 1000:1000 /rootfs/app /rootfs/home/mcp

COPY --chown=1000:1000 entrypoint.py /rootfs/app/entrypoint.py

FROM scratch

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:/usr/local/bin" \
    SSL_CERT_FILE="/etc/ssl/certs/ca-certificates.crt" \
    HOME="/home/mcp" \
    MCP_TRANSPORT=streamable-http \
    MCP_HOST=0.0.0.0 \
    MCP_PORT=8000 \
    MCP_PATH=/mcp

COPY --from=builder /rootfs /

WORKDIR /app
USER 1000:1000

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD ["/opt/venv/bin/python", "-c", "import os, urllib.request; urllib.request.urlopen(f'http://127.0.0.1:{os.getenv(\"MCP_PORT\", \"8000\")}/health', timeout=3)"]

ENTRYPOINT ["/opt/venv/bin/python", "/app/entrypoint.py"]
