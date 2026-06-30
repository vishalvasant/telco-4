# Telco Service

This is a minimal Spring Boot microservice that exposes CAST analysis metadata via REST and is dockerized.

Build and run with Docker Compose:

```bash
cd telco-service
docker-compose build
docker-compose up
```

The service exposes:
- `GET /api/analyses` — list discovered `metadata.json` files under the mounted `cast-results` folder.
- `GET /api/analysis/{name}` — returns the `metadata.json` whose parent folder matches `{name}`.

Notes:
- The compose mounts `./cast-results` (relative to this `telco-service` directory) into the container at `/data/cast-results`.
- If your workspace `cast-results` folder is at the repo root, run `docker-compose` from the `cast-delivery` root so the bind mount path exists.
