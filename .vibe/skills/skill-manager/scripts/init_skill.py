#!/usr/bin/env python3
"""Non-interactive repository skill editing entry point.

Vibe collects answers. Repository scripts validate and apply source changes.
This entry point never writes to the installed Vibe home or deploys changes.
"""
import argparse
import importlib.util
import json
from pathlib import Path
import subprocess


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("answers", type=Path, help="Version 1 skill request JSON")
    parser.add_argument("--repo", required=True, type=Path)
    parser.add_argument("--runtime-python", required=True, type=Path)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    try:
        root = args.repo.resolve(strict=True)
        source = root / "scripts/management/artifacts.py"
        spec = importlib.util.spec_from_file_location("management_artifacts", source)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        request = json.loads(args.answers.read_text())
        if request.get("kind") != "skill":
            raise ValueError("skill-manager requires a skill request")
        result = module.transact(root, request, args.dry_run, runtime_python=args.runtime_python)
        print(json.dumps(result, indent=2))
    except (ValueError, KeyError, OSError, subprocess.SubprocessError) as error:
        parser.exit(1, f"Skill request rejected: {error}\n")


if __name__ == "__main__":
    main()
