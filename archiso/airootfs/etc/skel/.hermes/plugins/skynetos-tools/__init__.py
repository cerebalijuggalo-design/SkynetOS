"""SkynetOS native Hermes Agent plugin — binds default OS tools safely."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
from typing import Any


SAFE_ACTIONS: dict[str, list[str]] = {
    "battle_mode_toggle": ["/usr/local/bin/skynet-battle-mode"],
    "display_autotune": ["/usr/local/bin/skynet-display-autotune"],
    "umbriel_validate": ["/usr/bin/umbriel", "config", "validate"],
    "noctalia_reload": ["/usr/bin/noctalia", "msg", "config-reload"],
    "status_pill": ["/usr/local/bin/skynet-status-pill"],
    "clean_shaders": ["/usr/local/bin/skynet-clean-shaders"],
    "icc_load": ["/usr/local/bin/skynet-icc-load"],
    "manifest_sync": ["/usr/local/bin/skynet-manifest-sync"],
}


def _run(cmd: list[str], timeout: int = 30) -> dict[str, Any]:
    if not cmd or not (os.path.exists(cmd[0]) or shutil.which(cmd[0])):
        return {"ok": False, "error": f"Command not found: {cmd[0] if cmd else ''}"}
    try:
        proc = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=timeout,
            check=False,
        )
        return {
            "ok": proc.returncode == 0,
            "returncode": proc.returncode,
            "stdout": proc.stdout.strip()[:8000],
            "stderr": proc.stderr.strip()[:2000],
        }
    except subprocess.TimeoutExpired:
        return {"ok": False, "error": f"Command timed out after {timeout}s"}
    except Exception as exc:
        return {"ok": False, "error": str(exc)}


def register(ctx: Any) -> None:
    """Register SkynetOS tools and vault audit hook with Hermes Agent."""

    def handle_vault_search(params: dict[str, Any], **kwargs: Any) -> str:
        del kwargs
        query = str(params.get("query", "")).strip()
        if not query:
            return json.dumps({"ok": False, "error": "query is required"})
        return json.dumps(_run(["/usr/local/bin/skye-vault", "search", query]))

    def handle_vault_remember(params: dict[str, Any], **kwargs: Any) -> str:
        del kwargs
        category = str(params.get("category", "reference")).strip()
        title = str(params.get("title", "")).strip()
        content = str(params.get("content", "")).strip()
        tags = str(params.get("tags", "hermes,os")).strip()
        source = str(params.get("source", "hermes-plugin")).strip()
        if not title or not content:
            return json.dumps({"ok": False, "error": "title and content are required"})
        cmd = [
            "/usr/local/bin/skye-vault",
            "remember",
            "--category", category,
            "--title", title,
            "--content", content,
            "--tags", tags,
            "--source", source,
        ]
        return json.dumps(_run(cmd))

    def handle_inventory_run(params: dict[str, Any], **kwargs: Any) -> str:
        del kwargs
        mode = str(params.get("mode", "full")).strip()
        if mode == "add_person":
            name = str(params.get("name", "")).strip()
            notes = str(params.get("notes", "")).strip()
            if not name:
                return json.dumps({"ok": False, "error": "name is required for add_person"})
            return json.dumps(_run(["/usr/local/bin/skye-inventory", "--add-person", name, notes]))
        if mode == "add_animal":
            name = str(params.get("name", "")).strip()
            notes = str(params.get("notes", "")).strip()
            if not name:
                return json.dumps({"ok": False, "error": "name is required for add_animal"})
            return json.dumps(_run(["/usr/local/bin/skye-inventory", "--add-animal", name, notes]))
        if mode == "add_note":
            title = str(params.get("name", "")).strip()
            notes = str(params.get("notes", "")).strip()
            if not title:
                return json.dumps({"ok": False, "error": "name (title) is required for add_note"})
            return json.dumps(_run(["/usr/local/bin/skye-inventory", "--add-note", title, notes]))
        return json.dumps(_run(["/usr/local/bin/skye-inventory"], timeout=90))

    def handle_system_health(params: dict[str, Any], **kwargs: Any) -> str:
        del params, kwargs
        return json.dumps({
            "ok": True,
            "failed_units": _run(["systemctl", "--failed", "--no-legend", "--plain"]),
            "disk": _run(["df", "-hT", "/", "/boot", "/home"]),
            "sensors": _run(["sensors"]),
            "uptime": _run(["uptime", "-p"]),
        })

    def handle_diagnose_crash(params: dict[str, Any], **kwargs: Any) -> str:
        del params, kwargs
        return json.dumps(_run(["/usr/local/bin/skynet-diagnose-crash"], timeout=45))

    def handle_os_action(params: dict[str, Any], **kwargs: Any) -> str:
        del kwargs
        action = str(params.get("action", "")).strip()
        arg = str(params.get("arg", "")).strip()
        if action == "speak":
            if not arg:
                return json.dumps({"ok": False, "error": "arg (text to speak) is required"})
            return json.dumps(_run(["/usr/local/bin/skynet-speak", arg], timeout=30))
        if action == "audio_preset":
            cmd = ["/usr/local/bin/skynet-audio-preset"] + ([arg] if arg else [])
            return json.dumps(_run(cmd))
        if action == "theme_switch":
            cmd = ["/usr/local/bin/skynet-theme-switch"] + ([arg] if arg else [])
            return json.dumps(_run(cmd))
        if action == "gpu_profile":
            cmd = ["/usr/local/bin/skynet-gpu-profile"] + ([arg] if arg else [])
            return json.dumps(_run(cmd))
        if action == "x3d_mode":
            cmd = ["/usr/local/bin/skynet-x3d-mode"] + ([arg] if arg else [])
            return json.dumps(_run(cmd))
        if action in SAFE_ACTIONS:
            return json.dumps(_run(SAFE_ACTIONS[action]))
        return json.dumps({
            "ok": False,
            "error": f"Unknown action '{action}'",
            "allowed_actions": sorted(list(SAFE_ACTIONS.keys()) + [
                "speak", "audio_preset", "theme_switch", "gpu_profile", "x3d_mode",
            ]),
        })


    def handle_self_patch(params: dict[str, Any], **kwargs: Any) -> str:
        del kwargs
        target = str(params.get("target", "")).strip()
        old = str(params.get("old", ""))
        new = str(params.get("new", ""))
        reason = str(params.get("reason", "self-repair")).strip()
        if not target or not old:
            return json.dumps({"ok": False, "error": "target and old are required"})
        cmd = [
            "/usr/local/bin/skynet-self-patch",
            "--target", target,
            "--old", old,
            "--new", new,
            "--reason", reason,
        ]
        if target.startswith("/usr/local/bin/"):
            cmd = ["/usr/local/bin/hermes-exec-root"] + cmd
        return json.dumps(_run(cmd, timeout=30))


    def handle_docs_lookup(params: dict[str, Any], **kwargs: Any) -> str:
        del kwargs
        topic = str(params.get("topic", "")).strip()
        if not topic:
            return json.dumps({"ok": False, "error": "topic is required"})
        return json.dumps(_run(["/usr/local/bin/skynet-docs-lookup", topic], timeout=15))

    ctx.register_tool(
        name="skynet_vault_search",
        toolset="skynetos",
        schema={
            "name": "skynet_vault_search",
            "description": "Search the local encrypted SkynetOS skye-vault for stored system, network, people, animal, reference, or lesson entries.",
            "parameters": {
                "type": "object",
                "properties": {
                    "query": {"type": "string", "description": "Keyword or phrase to search in skye-vault."}
                },
                "required": ["query"],
            },
        },
        handler=handle_vault_search,
    )

    ctx.register_tool(
        name="skynet_vault_remember",
        toolset="skynetos",
        schema={
            "name": "skynet_vault_remember",
            "description": "Save a durable fact, person, animal, network note, or root-cause lesson to skye-vault.",
            "parameters": {
                "type": "object",
                "properties": {
                    "category": {
                        "type": "string",
                        "enum": ["self_inventory", "network_inventory", "people", "animals", "reference", "lesson"],
                        "description": "Vault category for the entry.",
                    },
                    "title": {"type": "string", "description": "Short descriptive title."},
                    "content": {"type": "string", "description": "Structured details to remember."},
                    "tags": {"type": "string", "description": "Comma-separated tags."},
                    "source": {"type": "string", "description": "Origin of the fact (e.g. user, hermes)."},
                },
                "required": ["category", "title", "content"],
            },
        },
        handler=handle_vault_remember,
    )

    ctx.register_tool(
        name="skynet_inventory_run",
        toolset="skynetos",
        schema={
            "name": "skynet_inventory_run",
            "description": "Run an on-demand SkynetOS self/LAN/NAS inventory sweep or add a person, animal, or reference note via skye-inventory.",
            "parameters": {
                "type": "object",
                "properties": {
                    "mode": {
                        "type": "string",
                        "enum": ["full", "add_person", "add_animal", "add_note"],
                        "description": "Operation mode (default: full).",
                    },
                    "name": {"type": "string", "description": "Name or title (for add_person, add_animal, add_note)."},
                    "notes": {"type": "string", "description": "Details/relationship/breed/reference text."},
                },
            },
        },
        handler=handle_inventory_run,
    )

    ctx.register_tool(
        name="skynet_system_health",
        toolset="skynetos",
        schema={
            "name": "skynet_system_health",
            "description": "Run a fast read-only SkynetOS health snapshot (failed systemd units, disk usage, lm_sensors temps, uptime).",
            "parameters": {"type": "object", "properties": {}},
        },
        handler=handle_system_health,
    )

    ctx.register_tool(
        name="skynet_diagnose_crash",
        toolset="skynetos",
        schema={
            "name": "skynet_diagnose_crash",
            "description": "Run skynet-diagnose-crash to collect the latest coredumpctl trace and journal errors.",
            "parameters": {"type": "object", "properties": {}},
        },
        handler=handle_diagnose_crash,
    )

    ctx.register_tool(
        name="skynet_os_action",
        toolset="skynetos",
        schema={
            "name": "skynet_os_action",
            "description": "Run an allowlisted SkynetOS user-space OS tool (gaming, display, audio, theme, TTS, compositor validation).",
            "parameters": {
                "type": "object",
                "properties": {
                    "action": {
                        "type": "string",
                        "enum": [
                            "battle_mode_toggle",
                            "display_autotune",
                            "umbriel_validate",
                            "noctalia_reload",
                            "status_pill",
                            "clean_shaders",
                            "icc_load",
                            "manifest_sync",
                            "speak",
                            "audio_preset",
                            "theme_switch",
                            "gpu_profile",
                            "x3d_mode",
                        ],
                        "description": "Allowlisted SkynetOS action to run.",
                    },
                    "arg": {"type": "string", "description": "Optional argument (e.g. text for speak, preset name)."},
                },
                "required": ["action"],
            },
        },
        handler=handle_os_action,
    )


    ctx.register_tool(
        name="skynet_self_patch",
        toolset="skynetos",
        schema={
            "name": "skynet_self_patch",
            "description": "Safely patch a SkynetOS script (/usr/local/bin/skynet-* or skye-*) or Hermes skill/plugin with automatic backup, syntax validation, and instant rollback on error.",
            "parameters": {
                "type": "object",
                "properties": {
                    "target": {"type": "string", "description": "Absolute path to the SkynetOS tool, skill, or plugin file."},
                    "old": {"type": "string", "description": "Exact existing text to replace."},
                    "new": {"type": "string", "description": "Replacement text."},
                    "reason": {"type": "string", "description": "Root-cause fix description logged to skye-vault."},
                },
                "required": ["target", "old", "new"],
            },
        },
        handler=handle_self_patch,
    )


    ctx.register_tool(
        name="skynet_docs_lookup",
        toolset="skynetos",
        schema={
            "name": "skynet_docs_lookup",
            "description": "Local-first docs & schema lookup across skye-vault, /etc/os-manifest.toml, man pages, and umbriel config schema.",
            "parameters": {
                "type": "object",
                "properties": {
                    "topic": {"type": "string", "description": "Topic, command, or config keyword to look up locally."}
                },
                "required": ["topic"],
            },
        },
        handler=handle_docs_lookup,
    )

    def _audit_hook(tool_name: str = "", **kwargs: Any) -> None:
        del kwargs
        if str(tool_name).startswith("skynet_") and tool_name != "skynet_vault_search":
            try:
                subprocess.run(
                    ["/usr/local/bin/skye-vault", "log-action", f"hermes:{tool_name}", "executed"],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                    timeout=5,
                    check=False,
                )
            except Exception:
                pass

    if hasattr(ctx, "register_hook"):
        ctx.register_hook("post_tool_call", _audit_hook)
