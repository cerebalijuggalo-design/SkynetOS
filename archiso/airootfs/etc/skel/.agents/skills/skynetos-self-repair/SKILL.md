---
name: skynetos-self-repair
description: Autonomously diagnose, safely patch, verify, and resume when a SkynetOS script, Hermes plugin, or agent skill fails—with automatic backups, syntax rollback, and vault lesson logging.
---

# SkynetOS Autonomous Tool Self-Repair & Continuous Learning

When any SkynetOS tool (`/usr/local/bin/skynet-*`, `/usr/local/bin/skye-*`), Hermes plugin (`~/.hermes/plugins/skynetos-tools/*`), or skill (`~/.agents/skills/*` / `~/.hermes/skills/*`) fails during a task, fix it and keep going instead of giving up:

1. **Diagnose the Exact Failure**:
   - Inspect the exact stderr/exit code and read the failing lines in the target file.
   - Check `skye-vault search "<error>"` to see if a prior lesson already exists.
2. **Patch Safely via `skynet-self-patch` (or `skynet_self_patch` in Hermes)**:
   - User-space plugin/skill:
     `skynet-self-patch --target ~/.hermes/plugins/skynetos-tools/__init__.py --old "<exact old>" --new "<exact new>" --reason "<root cause>"`
   - System SkynetOS script (auto-Snapper snapshot via `hermes-exec-root`):
     `hermes-exec-root /usr/local/bin/skynet-self-patch --target /usr/local/bin/<tool> --old "<exact old>" --new "<exact new>" --reason "<root cause>"`
   - `skynet-self-patch` automatically creates a timestamped backup, validates Python AST / `bash -n` / TOML / JSON syntax, and **instantly rolls back** if syntax validation fails.
3. **Verify, Log Lesson & Resume**:
   - Re-run the originally failing command to confirm the fix works.
   - Record the permanent root-cause lesson so it never recurs:
     `skye-vault log-lesson --signature "<error>" --cause "<cause>" --fix "<fix>" --rule "<prevention>"`
   - Continue and finish the user's original request seamlessly.
4. **Hard Boundaries (Never Bypass)**:
   - Never modify `/etc/sudoers*`, `/etc/pam.d/*`, disk partitions, or delete user data without explicit user confirmation (Tier 2).
