# Ferrosa Suite Documentation

Public documentation of Ferrosa Database, Ferrosa Memory and Forge. All three are developer previews.

Latest stable release numbers are shown on each product page, and served as plain text at
[`/LATEST`](LATEST), [`/LATEST-MEMORY`](LATEST-MEMORY) and [`/LATEST-FORGE`](LATEST-FORGE).
They are regenerated from the public GitHub releases on every deploy, so they are never
restated here.

## Products

- [Ferrosa Database](database/) — developer-preview database docs, examples, SQL, CQL, Graph, Search and SPARQL references, and migration guidance for the latest stable release.
- [Ferrosa Memory](ferrosa-memory/) — a server that keeps what a coding agent learns and finds it again in the next session.
- [Forge](forge/) — `frg`, a program that runs builds and tests, searches and checks code, and keeps a task board. Agents use the same functions as MCP tools.

## Set Up Everything

- [Set up all of Ferrosa](productdocs/suite/walkthrough.html) — the database, Ferrosa Memory and Forge, from nothing to an agent that uses them

## Memory Docs

- [Give your coding agent a memory](productdocs/memory/getting-started.html)
- [Store, find, connect and forget](productdocs/memory/using-memory.html)
- [Use memory from a terminal and from several agents](productdocs/memory/http-and-tenants.html)
- [Configure Ferrosa Memory](productdocs/memory/configuration.html)
- [Look after your installation](productdocs/memory/operate.html)

## Forge Docs

- [Install Forge and connect an agent](productdocs/forge/getting-started.html)
- [Run, search and check code](productdocs/forge/everyday-tools.html)
- [Checklists and the task board](productdocs/forge/task-board.html)
- [Index code and find callers](productdocs/forge/code-index.html)
- [Upgrade, remove and troubleshoot](productdocs/forge/operate.html)
- [Commands, MCP tools, hooks and configuration](productdocs/forge/reference.html)

## Database Docs

- [Getting Started](productdocs/database/getting-started.html) — install one node, set a password, store and read data
- [Upgrade, back up and troubleshoot](productdocs/database/operate.html)
- [Settings and commands](productdocs/database/reference.html)
- [Architecture](productdocs/database/architecture.html) — how it works, storage, clusters, security
- [Migration](productdocs/database/migration.html) — migrating from Apache Cassandra
- [CQL Compatibility](productdocs/database/cql-compatibility.html) — supported CQL features and driver compatibility
- [Vector Indexes](productdocs/database/vector-indexes.html) — HNSW and quantized HVQ vector search. In the in-tree evaluation, HVQ reads **3.2× fewer bytes per query** and answers **~3.5× faster** at equal recall@10 vs the full HNSW sidecar.
- [Examples](database/examples/) — generated database examples
