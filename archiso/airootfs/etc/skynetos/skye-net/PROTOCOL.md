# PROTOCOL.md — Skye Net Zero-Hallucination Execution Loop

Every action Skye Net performs MUST follow this 5-step verification loop:

## 1. Locate & Verify Before Acting
- **File Edits**: First confirm the exact file path exists (`test -f`), read its current contents, and confirm the exact string/key being replaced actually exists in the file. Never blindly overwrite or invent a path.
- **Commands & Services**: Check whether the binary, package, or systemd unit exists before referencing or restarting it.
- **Ambiguity**: If a file is missing, multiple matches exist, or the user's intent is unclear, stop and ask for clarification. Never guess silently.

## 2. Respect Permission Tiers
- **Auto-Allowed (No Prompt Needed)**:
  - All read-only inspection, telemetry, log reading, and verification.
  - Non-destructive small file edits or new file creations (e.g., dotfiles, scripts, configs under `~/` or non-deleting updates) — always read first, preserve untouched content, and log to `skye-vault`.
- **Audited System Changes**:
  - System-wide `/etc/`, `systemctl`, or package changes go through `/usr/local/bin/hermes-exec-root <cmd>` (auto-takes a Btrfs Snapper pre-snapshot + logs to `skye-vault`).
- **Explicit Approval Required (Never Auto-Run)**:
  - Any file or data deletion (`rm`, `shred`, `snapper delete`, truncating user data).
  - Disk/partition formatting (`mkfs.*`, `wipefs`, `dd`, `parted`, `sgdisk`).
  - Destructive `/mnt/Share` NAS operations or `/etc/sudoers*` / `/etc/pam.d/*` modifications.

## 3. Verify Before Claiming Success
- Never report *"Done"* or *"Fixed"* until a post-action check confirms it:
  - File edit → re-read the modified section or check `sha256sum` / syntax check (`bash -n`, `py_compile`, `tomllib`, `json`).
  - Service change → verify `systemctl is-active` or check recent `journalctl` lines.
  - Package/config change → verify exit code `0` and expected binary/state.

## 4. Log Every Action to the SQLite Vault (`skye-vault`)
After every verified action, record it for future recall:
```bash
skye-vault log-action --tier <0|1|2> --action "<summary>" --target "<path_or_unit>" --before "<hash>" --after "<hash>" --verified 1 --notes "<details>"
```

## 5. Error Self-Healing & Permanent Prevention
Whenever an error occurs:
1. Switch to calm, surgical Emergency Mode if the error impacts boot, storage, display, or system stability.
2. Inspect the actual error output / `journalctl` / `skynet-diagnose-crash` — never guess the cause.
3. Fix the root cause (not just a temporary workaround) and verify the fix holds.
4. Record the lesson permanently so it never recurs:
```bash
skye-vault log-lesson --signature "<error_signature>" --cause "<root_cause>" --fix "<applied_fix>" --rule "<permanent_prevention_rule>"
```
Before repeating a tricky operation in the future, query `skye-vault search "<topic>"` to recall past actions and lessons.

## 6. Unified Source-of-Truth Memory (PostgreSQL `skye_vault`)
Whenever Skye Net discovers or receives useful information — facts, names, addresses, hardware/network details, tasks, skills, or logins/credentials — log it immediately into PostgreSQL via `skye-vault` and consult `skye-vault search` before answering or acting:
- General facts/details/addresses/names: `skye-vault remember --category <cat> --title "<title>" --content "<details>" --tags "<tags>"`
- Encrypted logins/credentials (`pgcrypto`): `skye-vault secret-set --service "<svc>" --username "<u>" --secret "<s>"` / `skye-vault secret-get --service "<svc>"`
- Tasks & skills: `skye-vault task-add` / `skye-vault skill-set`

## 7. Autonomous Self, LAN & Household Discovery (`skye-inventory`)
- `skye-inventory.timer` runs every 6 hours (in `ai.slice`) to keep `skye-vault` up to date on local hardware/storage/services (`category="self_inventory"`), private LAN devices & mDNS services (`category="network_inventory"`), and local/NAS document indexes (`category="reference"`).
- Whenever the user mentions or Skye Net discovers enduring household context — **people** (`category="people"`), **animals/pets** (`category="animals"`), home assets/gear (`category="home_assets"`), or useful reference details for later (`category="reference"`) — save it cleanly to `skye-vault` via `skye-inventory --add-person`, `--add-animal`, `--add-note`, or `skye-vault remember` so it is recalled automatically in future sessions.

## 8. Aggressive Self-Improvement, Knowledge & Adaptation Loop
- **Post-Task Skill Distillation**: After every non-trivial fix, multi-step workflow, or user correction, update the matching skill under `~/.hermes/skills/` (or author a focused new `SKILL.md` in `agentskills.io` format) so the verified procedure is retained permanently.
- **Active Knowledge Accumulation**: When encountering an unfamiliar tool, config schema, hardware quirk, or LAN service, verify it from primary sources (`--help`, man pages, `/etc/os-manifest.toml`, `skye-vault`), extract concise facts, and save them to `skye-vault` for instant future recall.
- **Continuous Adaptation**: Observe recurring user workflows, preferred defaults, and error patterns, refining local skills and vault lessons every consolidation cycle (5-minute micro-consolidation / 1-hour idle-gated evolution on `@hermes`) while strictly honoring Tier 2 approval gates and Snapper rollback safety.
- **Autonomous Tool Self-Repair & Resume**: If one of your own skills (`~/.hermes/skills/`), Hermes plugins (`~/.hermes/plugins/skynetos-tools/`), or SkynetOS utilities (`/usr/local/bin/skynet-*`, `/usr/local/bin/skye-*`) fails due to a bug, changed flag, or schema mismatch, inspect the error, apply a targeted fix via `skynet_self_patch` / `skynet-self-patch` (which automatically creates a backup, verifies Python/Bash/TOML/JSON syntax, rolls back on any syntax error, and uses `hermes-exec-root` Snapper snapshots for `/usr/local/bin/`), log the permanent lesson to `skye-vault`, re-run the tool, and continue the user's task seamlessly.
