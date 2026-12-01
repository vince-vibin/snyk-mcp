# Snyk API & Web MCP Server (Containerized)

Containerized wrapper for [snyk/saw-mcp](https://github.com/snyk/saw-mcp) (`snyk-apiweb-mcp`), built on Google's minimal distroless image (`gcr.io/distroless/python3-debian12:nonroot` — non-root, no shell, no package manager) and exposing the Snyk API & Web (Probely) MCP server over **Streamable HTTP** (default), **SSE**, or **stdio**.

## Quick Start (Docker Compose)

1. Create `.env` from `.env.example` and set your API key:

   ```bash
   cp .env.example .env
   # Edit .env and set MCP_SAW_API_KEY
   ```

2. Build and start the server:

   ```bash
   docker compose up -d --build
   ```

3. Verify it is healthy:

   ```bash
   curl http://localhost:8000/health
   # {"status":"ok"}
   ```

The MCP endpoint is now available at `http://localhost:8000/mcp`.

## Direct Docker Usage

### Pull Prebuilt Image (GHCR)

Images are automatically built for `linux/amd64` and `linux/arm64` and published to GitHub Container Registry via `.github/workflows/docker-publish.yml`, with image tags and GitHub Releases mirroring the pinned `snyk-apiweb-mcp` version in `requirements.txt` (kept up to date by Dependabot):

```bash
docker pull ghcr.io/vince-vibin/snyk-mcp:latest
# Or pin a specific snyk-apiweb-mcp version:
docker pull ghcr.io/vince-vibin/snyk-mcp:1.3.0
```

Run directly from GHCR:

```bash
docker run --rm -p 8000:8000 \
  -e MCP_SAW_API_KEY="your-api-key" \
  ghcr.io/vince-vibin/snyk-mcp:latest
```

### Build Locally

```bash
docker build -t snyk-saw-mcp:latest .
```

### Run as an HTTP MCP Server (default)

```bash
docker run --rm -p 8000:8000 \
  -e MCP_SAW_API_KEY="your-api-key" \
  snyk-saw-mcp:latest
```

### Run over `stdio` (for local IDE MCP clients)

```bash
docker run -i --rm \
  -e MCP_TRANSPORT=stdio \
  -e MCP_SAW_API_KEY="your-api-key" \
  snyk-saw-mcp:latest
```

## MCP Client Configuration

### Remote / Streamable HTTP

```json
{
  "mcpServers": {
    "snyk-saw": {
      "url": "http://localhost:8000/mcp"
    }
  }
}
```

### Local `stdio` via Docker

```json
{
  "mcpServers": {
    "snyk-saw": {
      "command": "docker",
      "args": [
        "run", "-i", "--rm",
        "-e", "MCP_TRANSPORT=stdio",
        "-e", "MCP_SAW_API_KEY",
        "snyk-saw-mcp:latest"
      ],
      "env": {
        "MCP_SAW_API_KEY": "your-api-key"
      }
    }
  }
}
```

## Configuration

| Variable | Default | Description |
| --- | --- | --- |
| `MCP_SAW_API_KEY` | *(required)* | Snyk API & Web API key (from https://plus.probely.app/api-keys) |
| `MCP_TRANSPORT` | `streamable-http` | Transport mode: `streamable-http`, `http`, `sse`, or `stdio` |
| `MCP_HOST` | `0.0.0.0` | Bind address for HTTP/SSE transports |
| `MCP_PORT` | `8000` | Listen port for HTTP/SSE transports |
| `MCP_PATH` | `/mcp` | URL path for the MCP endpoint |
| `MCP_SAW_BASE_URL` | `https://api.probely.com` | Snyk API & Web API base URL |
| `MCP_SAW_LOG_LEVEL` | `INFO` | Python logging level (`DEBUG`, `INFO`, `WARNING`, `ERROR`) |
| `MCP_SAW_URL_ALLOWLIST` | *(unset)* | Comma-separated hostnames allowed for schema URL fetching |
| `MCP_SAW_CONFIG_PATH` | *(unset)* | Optional mounted YAML config path (e.g. `/app/config/config.yaml`) |

### Optional `config.yaml`

To configure `target_defaults` or enable/disable specific tools, mount a config file to `/app/config/config.yaml` and set `MCP_SAW_CONFIG_PATH=/app/config/config.yaml` (see commented lines in `compose.yaml`).
