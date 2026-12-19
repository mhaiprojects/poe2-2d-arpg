#!/usr/bin/env python3
"""DevWS2 controls runner — dispatches commands from controls.config.json."""

from __future__ import annotations

import argparse
import json
import os
import re
import shlex
import stat
import subprocess
import sys
from pathlib import Path
from typing import Any

# Exit-code table is pending decision (see KB v2 open items).
EXIT_OK = 0
EXIT_RUNNER_ERROR = 1
EXIT_USAGE_OR_VALIDATION = 2

NAME_RE = re.compile(r"^[a-z][a-z0-9-]*$")
ALLOWED_ENTRY_KEYS = frozenset({"script", "run", "description", "confirm"})
MAX_LINE_LEN = 200


def controls_dir() -> Path:
    return Path(__file__).resolve().parent


def project_root() -> Path:
    return controls_dir().parent


def config_path() -> Path:
    return controls_dir() / "controls.config.json"


def scripts_dir() -> Path:
    return controls_dir() / "scripts"


def read_raw_config() -> str:
    return config_path().read_text(encoding="utf-8")


def validate_config() -> tuple[dict[str, Any] | None, list[str]]:
    """Return (parsed_config, errors). config is None if JSON did not parse."""
    errors: list[str] = []
    path = config_path()
    try:
        raw = read_raw_config()
    except OSError as exc:
        return None, [f"cannot read {path}: {exc}"]

    lines = raw.splitlines()
    for lineno, line in enumerate(lines, start=1):
        if len(line) > MAX_LINE_LEN:
            errors.append(
                f"line {lineno}: exceeds {MAX_LINE_LEN} characters ({len(line)} chars)"
            )

    try:
        data = json.loads(raw)
    except json.JSONDecodeError as exc:
        errors.append(f"JSON parse error at line {exc.lineno}: {exc.msg}")
        return None, errors

    if not isinstance(data, dict):
        errors.append("top level must be a JSON object")
        return None, errors

    for name, entry in data.items():
        if not isinstance(name, str) or not NAME_RE.match(name):
            errors.append(f'invalid command name "{name}" (expected ^[a-z][a-z0-9-]*$)')
        if not _entry_on_single_line(raw, name):
            errors.append(f'entry "{name}" must be on a single line in the config file')

        if not isinstance(entry, dict):
            errors.append(f'entry "{name}" must be a JSON object')
            continue

        unknown = set(entry.keys()) - ALLOWED_ENTRY_KEYS
        if unknown:
            errors.append(
                f'entry "{name}" has unknown key(s): {", ".join(sorted(unknown))}'
            )

        has_script = "script" in entry
        has_run = "run" in entry
        if has_script == has_run:
            errors.append(f'entry "{name}" must have exactly one of "script" or "run"')
        else:
            if has_script:
                val = entry["script"]
                if not isinstance(val, str) or not val.strip():
                    errors.append(f'entry "{name}": "script" must be a non-empty string')
                else:
                    errors.extend(_validate_script(name, val))
            if has_run:
                val = entry["run"]
                if not isinstance(val, str) or not val.strip():
                    errors.append(f'entry "{name}": "run" must be a non-empty string')

        desc = entry.get("description")
        if not isinstance(desc, str) or not desc.strip():
            errors.append(f'entry "{name}": "description" must be a non-empty string')

        if "confirm" in entry and not isinstance(entry["confirm"], bool):
            errors.append(f'entry "{name}": "confirm" must be a boolean')

    return data, errors


def _entry_on_single_line(raw: str, name: str) -> bool:
    """True if the object's opening brace and closing brace for name are on one line."""
    pattern = re.compile(rf'^\s*"{re.escape(name)}"\s*:\s*\{{', re.MULTILINE)
    match = pattern.search(raw)
    if not match:
        return False
    line_start = raw.rfind("\n", 0, match.start()) + 1
    line_end = raw.find("\n", match.start())
    if line_end == -1:
        line_end = len(raw)
    line = raw[line_start:line_end]
    brace = line.find("{", match.start() - line_start)
    if brace < 0:
        return False
    depth = 0
    for ch in line[brace:]:
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
            if depth == 0:
                return True
    return False


def _validate_script(name: str, filename: str) -> list[str]:
    errors: list[str] = []
    if "/" in filename or "\\" in filename or ".." in filename:
        errors.append(f'entry "{name}": script must be a plain filename without path segments')
        return errors

    script_path = (scripts_dir() / filename).resolve()
    scripts_resolved = scripts_dir().resolve()
    try:
        script_path.relative_to(scripts_resolved)
    except ValueError:
        errors.append(f'entry "{name}": script resolves outside controls/scripts/')
        return errors

    if not script_path.is_file():
        errors.append(f'entry "{name}": script file not found: {filename}')
        return errors

    mode = script_path.stat().st_mode
    if not (mode & stat.S_IXUSR):
        errors.append(f'entry "{name}": script is not executable: {filename}')
    if mode & (stat.S_IWGRP | stat.S_IWOTH):
        errors.append(f'entry "{name}": script must not be group- or world-writable: {filename}')

    return errors


def build_argv(entry: dict[str, Any]) -> list[str]:
    if "script" in entry:
        filename = entry["script"]
        return [str((scripts_dir() / filename).resolve())]
    return shlex.split(entry["run"])


def cmd_list(data: dict[str, Any]) -> int:
    for name in sorted(data.keys()):
        entry = data[name]
        kind = "script" if "script" in entry else "run"
        print(f"{name}\t{kind}\t{entry['description']}")
    return EXIT_OK


def cmd_run(name: str, assume_yes: bool) -> int:
    data, errors = validate_config()
    if errors:
        for msg in errors:
            print(msg, file=sys.stderr)
        return EXIT_USAGE_OR_VALIDATION
    assert data is not None

    if name not in data:
        print(f'unknown command "{name}"', file=sys.stderr)
        return EXIT_USAGE_OR_VALIDATION

    entry = data[name]
    if entry.get("confirm") is True and not assume_yes:
        if sys.stdin.isatty():
            try:
                answer = input(f"Run {name}? [y/N] ").strip().lower()
            except (EOFError, KeyboardInterrupt):
                print(file=sys.stderr)
                return EXIT_RUNNER_ERROR
            if answer not in ("y", "yes"):
                print("aborted", file=sys.stderr)
                return EXIT_RUNNER_ERROR
        else:
            print(
                f'command "{name}" requires confirmation; re-run with --yes or use a TTY',
                file=sys.stderr,
            )
            return EXIT_RUNNER_ERROR

    argv = build_argv(entry)
    result = subprocess.run(argv, cwd=project_root(), shell=False)
    return result.returncode


def cmd_validate() -> int:
    _, errors = validate_config()
    if errors:
        for msg in errors:
            print(msg, file=sys.stderr)
        return EXIT_USAGE_OR_VALIDATION
    print("controls.config.json: OK")
    return EXIT_OK


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Run project controls defined in controls.config.json",
    )
    parser.add_argument(
        "verb",
        nargs="?",
        help="list, validate, or a command name from the config",
    )
    parser.add_argument(
        "--yes",
        action="store_true",
        help="skip confirmation prompts for commands with confirm: true",
    )
    args = parser.parse_args(argv)

    if not args.verb:
        parser.print_help()
        return EXIT_USAGE_OR_VALIDATION

    if args.verb == "list":
        data, errors = validate_config()
        if errors:
            for msg in errors:
                print(msg, file=sys.stderr)
            return EXIT_USAGE_OR_VALIDATION
        assert data is not None
        return cmd_list(data)

    if args.verb == "validate":
        return cmd_validate()

    return cmd_run(args.verb, args.yes)


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except OSError as exc:
        print(f"controls runner error: {exc}", file=sys.stderr)
        raise SystemExit(EXIT_RUNNER_ERROR) from exc