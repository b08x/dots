#!/usr/bin/env python3
"""
validate_skill.py
Runs Chain of Verification checks on a skill folder.
"""

import os
import re
import yaml
import json
from pathlib import Path
from typing import List

# Constants
SKILLS_DIR = Path("~/.vibe/skills").expanduser()
SCHEMA_PATH = SKILLS_DIR / "schemas" / "skill_schema.json"

def load_schema() -> dict:
    """Load Mistral Vibe skill schema."""
    if not SCHEMA_PATH.exists():
        raise FileNotFoundError(f"FATAL: Schema file not found: {SCHEMA_PATH}")
    with open(SCHEMA_PATH, 'r') as f:
        return json.load(f)

def validate_frontmatter(skill_md_path: Path) -> List[str]:
    """Validate YAML frontmatter in SKILL.md."""
    errors = []
    required_fields = ["name", "description", "user-invocable"]

    with open(skill_md_path, 'r') as f:
        content = f.read()
        # Extract frontmatter
        if not content.startswith("---"):
            errors.append("FATAL: Missing YAML frontmatter delimiter '---'.")
            return errors
        try:
            # Find first and second --- delimiters
            first_delim = content.find("---")
            second_delim = content.find("---", first_delim + 3)
            if first_delim == -1 or second_delim == -1:
                errors.append("FATAL: Missing YAML frontmatter delimiters '---'.")
                return errors
            frontmatter = yaml.safe_load(content[first_delim+3:second_delim])
        except yaml.YAMLError as e:
            errors.append(f"FATAL: Invalid YAML frontmatter: {e}")
            return errors

        if not isinstance(frontmatter, dict):
            errors.append("FATAL: Frontmatter must be a nonempty mapping.")
            return errors

        for field in required_fields:
            if field not in frontmatter:
                errors.append(f"FATAL: Missing required frontmatter field: {field}")

    return errors

def validate_paths(skill_dir: Path) -> List[str]:
    """Recursively validate file references in Markdown files within the skill folder."""
    errors = []

    # Patterns to match relative file links in Markdown
    md_link_pattern = re.compile(r'\[([^\]]+)\]\(([^)]+)\)')

    def check_file(file_path: Path) -> None:
        # Only inspect markdown files for relative links, avoiding source code false positives
        if file_path.suffix.lower() not in ('.md', '.markdown'):
            return

        try:
            content = file_path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            return
        except Exception as e:
            errors.append(f"FATAL: Error reading {file_path}: {e}")
            return

        # Check outside fenced code blocks
        in_code_block = False
        for line_num, line in enumerate(content.splitlines(), 1):
            stripped = line.strip()
            if stripped.startswith("```"):
                in_code_block = not in_code_block
                continue
            if in_code_block:
                continue

            for match in md_link_pattern.finditer(line):
                path_ref = match.group(2).strip()
                # Skip anchors, urls, mailto, custom schemes, etc.
                if path_ref.startswith(('#', 'http://', 'https://', 'mailto:', 'vibe:', 'file:', 'conversation:')) or "://" in path_ref:
                    continue
                clean_ref = path_ref.split("#", 1)[0]
                # Skip code symbols, graph node IDs, and references with colons, arrows, or spaces
                if ":" in clean_ref or "->" in clean_ref or " " in clean_ref or "(" in clean_ref:
                    continue
                if not clean_ref.startswith(('~', '/')) and not os.path.isabs(clean_ref):
                    # Skip codebase-memory graph node identifiers (e.g. home-b08x-..., dotted symbol paths)
                    if clean_ref.startswith(('home-', 'usr-', 'var-', 'opt-')) or (clean_ref.count('.') > 1 and '/' not in clean_ref):
                        continue
                    # If it has no path separator and no standard file extension, it is not a relative file reference
                    if "/" not in clean_ref and not any(clean_ref.endswith(ext) for ext in ('.md', '.py', '.rb', '.sh', '.json', '.yml', '.yaml', '.txt', '.toml', '.html')):
                        continue
                    resource = (file_path.parent / clean_ref).resolve()
                    if not resource.is_relative_to(skill_dir.resolve()):
                        errors.append(f"{file_path.relative_to(skill_dir)}:{line_num}: Resource escapes skill: {path_ref}")
                    elif not resource.exists():
                        errors.append(f"{file_path.relative_to(skill_dir)}:{line_num}: Missing resource: {path_ref}")

    # Walk through all files in the skill directory, skipping caches
    for root, dirs, files in os.walk(skill_dir):
        dirs[:] = [d for d in dirs if d not in ('__pycache__', '.git', '.venv', 'venv')]
        for file in files:
            if file.endswith(('.pyc', '.pyo')):
                continue
            file_path = Path(root) / file
            check_file(file_path)

    return errors

def lint_markdown(skill_md_path: Path) -> List[str]:
    """Lint SKILL.md for common Markdown issues."""
    errors = []
    with open(skill_md_path, 'r') as f:
        content = f.read()

    # Check for unclosed code blocks
    code_block_count = content.count("```")
    if code_block_count % 2 != 0:
        errors.append("FATAL: Unclosed code block in SKILL.md.")

    # Check for unclosed YAML frontmatter
    if content.count("---") < 2:
        errors.append("FATAL: Unclosed YAML frontmatter in SKILL.md.")

    return errors

def validate_skill_folder(skill_dir: Path) -> None:
    """Run all Chain of Verification checks on a skill folder."""
    errors = []

    # Check SKILL.md exists
    skill_md_path = skill_dir / "SKILL.md"
    if not skill_md_path.exists():
        errors.append(f"FATAL: Missing SKILL.md in {skill_dir}")
        print("\n".join(errors))
        raise FileNotFoundError(f"FATAL: Missing SKILL.md in {skill_dir}")

    # Validate frontmatter
    errors.extend(validate_frontmatter(skill_md_path))

    # Validate paths
    errors.extend(validate_paths(skill_dir))

    # Lint Markdown
    errors.extend(lint_markdown(skill_md_path))

    if errors:
        print("\nValidation Errors:")
        print("\n".join(errors))
        raise ValueError(f"FATAL: Validation failed for {skill_dir}")

    print(f"\n✅ Skill at {skill_dir} passed all Chain of Verification checks.")

if __name__ == "__main__":
    import sys
    if len(sys.argv) != 2:
        print("Usage: python validate_skill.py <skill_directory>")
        sys.exit(1)
    skill_dir = Path(sys.argv[1]).expanduser().resolve()
    validate_skill_folder(skill_dir)