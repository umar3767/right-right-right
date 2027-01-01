#!/usr/bin/env python3
"""Install only missing project-local Codex profiles. No network or model calls."""
from pathlib import Path
import sys
import tomllib

ROLES = {
    "game-developer": ("gpt-6.1-sol", "medium", "workspace-write"),
    "performance-engineer": ("gpt-6.1-sol", "medium", "read-only"),
    "reviewer": ("gpt-6.1-sol", "medium", "read-only"),
    "license-engineer": ("gpt-6.1-sol", "medium", "read-only"),
    "ui-ux-tester": ("gpt-6-luna", "high", "read-only"),
    "product-manager": ("gpt-6-luna", "high", "read-only"),
}

def parse_profile(path, role):
    with path.open("rb") as stream:
        data = tomllib.load(stream)
    if data.get("name") != role:
        raise ValueError(f"{path}: wrong name")
    for key in ("description", "developer_instructions"):
        if not isinstance(data.get(key), str) or not data[key].strip():
            raise ValueError(f"{path}: missing {key}")
    return data

def setup(root, check=False):
    source = root / ".agents" / "third-party" / "voltagent" / "agents"
    target = root / ".codex" / "agents"
    # Validate all sources and all existing local profiles before writing anything.
    templates = {}
    try:
        for role, expected in ROLES.items():
            path = source / f"{role}.toml"
            data = parse_profile(path, role)
            actual = tuple(data.get(key) for key in
                           ("model", "model_reasoning_effort", "sandbox_mode"))
            if actual != expected:
                raise ValueError(f"{path}: unexpected model, reasoning or sandbox")
            templates[role] = path.read_bytes()
        for role in ROLES:
            path = target / f"{role}.toml"
            if path.exists() or path.is_symlink():
                if not path.is_file():
                    raise ValueError(f"{path}: not a regular readable file")
                data = parse_profile(path, role)
                actual = tuple(data.get(key) for key in
                               ("model", "model_reasoning_effort", "sandbox_mode"))
                if actual != ROLES[role]:
                    print(f"WARNING: retained owner profile {role} with custom model/reasoning/sandbox: {actual}")
    except (OSError, ValueError, tomllib.TOMLDecodeError) as exc:
        print(f"BLOCKED: {exc}. Existing files were not changed.", file=sys.stderr)
        return 1
    if check:
        for role in ROLES:
            path = target / f"{role}.toml"
            print(f"{role}: {'present' if path.is_file() else 'missing (install without --check)'}")
        return 0 if all((target / f"{r}.toml").is_file() for r in ROLES) else 1
    try:
        target.mkdir(parents=True, exist_ok=True)
        for role, payload in templates.items():
            path = target / f"{role}.toml"
            try:
                with path.open("xb") as stream:
                    stream.write(payload)
                print(f"INSTALLED {role}")
            except FileExistsError:
                print(f"KEPT {role} (existing local file unchanged)")
            # Catch unexpected concurrent changes without overwriting them.
            parse_profile(path, role)
    except (OSError, ValueError, tomllib.TOMLDecodeError) as exc:
        print(f"BLOCKED: {exc}. No existing profile was overwritten.", file=sys.stderr)
        return 1
    print("READY: six profiles present. Open a new Codex session in the trusted repository.")
    return 0

if __name__ == "__main__":
    if sys.argv[1:] not in ([], ["--check"]):
        sys.exit("Usage: python scripts/setup_codex_agents.py [--check]")
    sys.exit(setup(Path(__file__).resolve().parents[1], "--check" in sys.argv))
