---
name: skynetos-vault-inventory
description: Query, update, and run autonomous system/LAN/household discovery with skye-vault, skye-inventory, and skynet-manifest-sync.
---

# Skye Vault & Autonomous Inventory

SkynetOS maintains an encrypted local knowledge base (`skye-vault`, PostgreSQL `pgcrypto`+`pgvector` with automatic SQLite fallback at `~/.local/share/skye-net/vault.db`) and a 6-hour background discovery timer (`skye-inventory.timer`).

- **Query & Store Facts (`skye-vault`)**:
  - Search before asking the user: `skye-vault search "<query>"`
  - Store durable facts: `skye-vault remember --category <cat> --title "<title>" --content "<details>" --tags "<t1,t2>" --source "<source>"`
  - Standard categories: `self_inventory`, `network_inventory`, `people`, `animals`, `reference`, `lesson`.
  - Audit actions: `skye-vault log-action "<action>" "<result>"`
- **Autonomous & On-Demand Inventory (`skye-inventory`)**:
  - Full refresh (hash-deduplicated; only writes when changes are detected): `skye-inventory`
  - Record household/network context for later:
    - `skye-inventory --add-person "<name>" "<role/relationship & notes>"`
    - `skye-inventory --add-animal "<name>" "<species/breed & notes>"`
    - `skye-inventory --add-note "<title>" "<reference info>"`
  - **Scope Rule**: LAN discovery is strictly limited to local private RFC1918 subnets (capped at `/24`) via `ip neigh`, `nmap -sn`, and `avahi-browse`. Never scan public/external IPs.
- **OS Manifest (`skynet-manifest-sync`)**: Regenerates `/etc/os-manifest.toml` with live hardware, kernel, and package metadata.
