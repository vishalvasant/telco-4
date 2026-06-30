#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

export NEO4J_URI="${NEO4J_URI:-bolt://localhost:7687}"
export NEO4J_USERNAME="${NEO4J_USERNAME:-neo4j}"
export NEO4J_PASSWORD="${NEO4J_PASSWORD:-password}"
export NEO4J_DATABASE="${NEO4J_DATABASE:-telecom}"

echo "=== Build Level-4 knowledge graph JSON ==="
python3 build_knowledge_graph.py

echo "=== Ingest to Neo4j database: $NEO4J_DATABASE ==="
python3 ingest_to_neo4j.py

echo "=== Done ==="
echo "  Neo4j Browser: http://localhost:7474"
echo "  Database: $NEO4J_DATABASE"
echo "  Project filter: Level-4-TELCO-TIER4"
