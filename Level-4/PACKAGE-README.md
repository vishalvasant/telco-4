# Level-4 Telco Demo — Windows Transfer Package

Unpack this zip on your Windows machine. Recommended folder: `C:\Projects\AT-T\` or similar **without spaces** in the path if possible.

## Contents

| Folder / file | Description |
|---------------|-------------|
| `Level-4/` | Full Telco Tier-4 demo pack |
| `Level-4/TELCO-MAINFRAME-DEMO-TIER4/` | Legacy COBOL/JCL source (63 files) |
| `Level-4/telco-microservices/` | Java Spring Boot microservices + Docker |
| `Level-4/reverse-engineering/` | Architecture, requirements, Jira CSV |
| `Level-4/migration-agents/` | SDLC agents, prompts, Scrum Master guide |
| `Level-4/knowledge-graph/` | Neo4j knowledge graph build scripts |
| `Level-4/cast-delivery/` | CAST analysis results |
| `Level-4/TELCO-DEMO-LEADERSHIP-VIZ.html` | Leadership dashboard (open in browser) |
| `mainframe-hercules/` | Hercules MVS emulator config for legacy lab |
| `mfherc.sh` | Start script (use Git Bash or WSL on Windows) |

**Excluded to reduce size:** Maven `target/` build output (run `mvn package` or `docker compose up --build` to rebuild).

## Quick start — Java microservices (Windows)

**Requires:** Docker Desktop, Git Bash or PowerShell

```powershell
cd Level-4\telco-microservices
docker compose up --build -d
```

- Web UI: http://localhost:3000  
- API: http://localhost:8080/api  

```powershell
cd scripts
bash test-all.sh
```
*(Use Git Bash for `test-all.sh`, or run curl checks from README.)*

## Quick start — Legacy mainframe (Hercules)

**Requires:** Docker Desktop, Git Bash or WSL

```bash
./mfherc.sh start level4
./mfherc.sh status
```

- Hercules console: http://localhost:8038  
- TN3270: `./mfherc.sh term` (HERC01 / CUL8TR)

See `mainframe-hercules/projects/level4/README.md`

## Knowledge graph (optional)

```powershell
cd Level-4\knowledge-graph
pip install neo4j
python build_knowledge_graph.py
# Set NEO4J_URI, NEO4J_PASSWORD, then:
python ingest_to_neo4j.py
```

## Jira MCP (separate setup)

Jira MCP server is **not** in this zip. Install from your team's `MCP/JIRA` folder and configure `.env` with Jira API token.

## Key docs

| Doc | Path |
|-----|------|
| Reverse engineering index | `Level-4/reverse-engineering/README.md` |
| Migration agents | `Level-4/migration-agents/README.md` |
| Scrum Master process | `Level-4/migration-agents/docs/SCRUM-MASTER-DELIVERY-PROCESS.md` |
| Java portfolio prompt | `Level-4/migration-agents/prompts/Multi-Brand-Java-Portfolio-KAG-Master-Prompt.md` |
| Comparison (with/without KAG) | `Level-4/TELCO-MICROSERVICES-COMPARISON.md` |

## Package info

- Built from: AT&T workspace Level-4 demo
- Maven `target/` folders excluded — rebuild on first run
