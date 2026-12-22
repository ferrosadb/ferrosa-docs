# Ferrosa Suite Documentation

Public developer-preview documentation for Ferrosa Database and Ferrosa Memory. These pages describe install and getting-started flows; engineering plans and verification notes are tracked separately from the public site.

Latest stable release numbers are shown on each product page, and served as plain text at
[`/LATEST`](LATEST), [`/LATEST-MEMORY`](LATEST-MEMORY) and [`/LATEST-FORGE`](LATEST-FORGE).
They are regenerated from the public GitHub releases on every deploy, so they are never
restated here.

## Products

- [Ferrosa Database](database/) — developer-preview database docs, examples, SQL, CQL, Graph, Search and SPARQL references, and migration guidance for the latest stable release.
- [Ferrosa Memory](ferrosa-memory/) — developer-preview long-context linked memory for agents, including document/chunk retrieval, task-aware query decomposition, feedback-aware reranking, query-intent fusion, and Codex/Claude/Hermes hook onboarding for the latest stable release.
- [Ferrosa Memory Getting Started](ferrosa-memory/getting-started.html) — run the local stack, connect MCP clients, and try memory examples.
- [Forge](forge/) — developer tooling CLI (`frg`) and MCP server for code analysis, task boards, and knowledge ingestion.

## Database Docs

- [Getting Started](database/getting-started.html) — installation and first cluster
- [Migration](database/migration.html) — migrating from Apache Cassandra
- [CQL Compatibility](database/cql-compatibility.html) — supported CQL features and driver compatibility
- [Vector Indexes](database/vector-indexes.html) — HNSW and quantized HVQ vector search. In the in-tree evaluation, HVQ reads **3.2× fewer bytes per query** and answers **~3.5× faster** at equal recall@10 vs the full HNSW sidecar.
- [Examples](database/examples/) — generated database examples
