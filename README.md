# Automated Zero-Downtime Deployment System (Blue-Green) for Node.js

A minimal, production-grade DevOps implementation demonstrating **automated testing, containerization, zero-downtime blue-green deployments, health checking, and automatic rollback**.

---

## Architecture Overview

```text
               Developer (git push)
                        │
                        ▼
               GitHub Repository
                        │
                        ▼
              GitHub Actions (CI/CD)
           ┌────────────┴────────────┐
           ▼                         ▼
      Run Tests               Security Scan
           │                         │
           └────────────┬────────────┘
                        ▼
               Build Docker Image
                        │
                        ▼
             Nginx Reverse Proxy (:8080)
                        │
            ┌───────────┴───────────┐
            ▼                       ▼
    [BLUE: Slot A]          [GREEN: Slot B]
   Port 3001 (Active)       Port 3002 (Idle/New)
            │                       │
     Serves Live Traffic            │
                                    ▼
                             Health Check (:3002/health)
                                    │
                         ┌──────────┴──────────┐
                         ▼                     ▼
                     [HEALTHY]             [FAILED]
                         │                     │
                Switch Nginx Traffic        Rollback
                (nginx -s reload)     (Stop Candidate Slot)
                         │                     │
                 Stop BLUE Slot        BLUE stays LIVE
```

---

## Project Structure

```text
├── app/
│   ├── src/
│   │   └── server.js         # Minimal Express API with /health and /version endpoints
│   ├── test/
│   │   └── server.test.js    # Automated unit tests for CI pipeline
│   ├── .dockerignore         # Excludes unnecessary files from Docker context
│   ├── Dockerfile            # Multi-stage lightweight Alpine image with non-root user
│   └── package.json          # Node.js project manifest & scripts
├── nginx/
│   └── nginx.conf            # Reverse proxy configuration routing traffic to active slot
├── scripts/
│   ├── deploy.sh             # Zero-downtime Blue/Green deployment script (Linux/Bash)
│   └── deploy.ps1            # Zero-downtime Blue/Green deployment script (PowerShell)
├── .github/
│   └── workflows/
│       └── ci-cd.yml         # GitHub Actions pipeline (Lint -> Test -> Scan -> Build -> Deploy)
├── docker-compose.yml        # Orchestration for Nginx and Blue/Green containers
└── README.md                 # Documentation and interview explanation guide
```

---

## Quick Start (Run Locally)

### 1. Install & Test App Locally
```bash
cd app
npm install
npm test
npm start
```

### 2. Start the Deployment System
```bash
# Start Nginx and initial Blue container
docker compose up -d nginx app-blue
```

Open your browser at `http://localhost:8080`. You will see:
```json
{
  "message": "Zero-Downtime Deployment Demo API",
  "version": "v1.0.0",
  "color": "BLUE",
  "status": "running"
}
```

### 3. Trigger a Zero-Downtime Deployment
- **Linux/macOS:**
  ```bash
  ./scripts/deploy.sh
  ```
- **Windows (PowerShell):**
  ```powershell
  ./scripts/deploy.ps1
  ```

Refresh `http://localhost:8080` — the response switches to `GREEN (v2.0.0)` with zero dropped connections.
