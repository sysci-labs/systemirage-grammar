#!/usr/bin/env python3
"""Minimal check of the exported model under sysml-models/.

Usage: check-model.py [REPO_ROOT]    (default: the repository holding this script)

Without a sysml-models/ directory there is nothing to check and the run passes.
With one:

* sysml-models/.desk-rev holds exactly the lines `projectId: <text>`,
  `rev: <40 hex>` and `sha256: <64 hex>`. The single sha256 is that of the
  single .sysml file under sysml-models/, so a second model file fails until
  the format names a checksum per file.
* Every .sysml file is non-empty UTF-8 with balanced braces, and every block
  comment, string and quoted name is closed. Text inside them is ignored.
* Every requirement and requirement def has a short name, unique across all
  files. `requirement` after satisfy, verify, require, assume or not is a
  reference and needs none.

This is a lexical check, not a SysML v2 parser.
"""

import hashlib
import re
import sys
from pathlib import Path

DESK_REV_KEYS = {
    "projectId": r"\S+",
    "rev": r"[0-9a-f]{40}",
    "sha256": r"[0-9a-f]{64}",
}

# Order matters: "//*" opens a multiline note, so it is tried before "//".
TOKEN = re.compile(
    r"""
      (?P<comment> //\*.*?\*/ | /\*.*?\*/ )
    | (?P<unclosed> //\* | /\* )
    | (?P<line> //[^\n]* )
    | (?P<string> "(?:\\.|[^"\\\n])*" )
    | (?P<name> '(?:\\.|[^'\\\n])*' )
    | (?P<badquote> ["'] )
    | (?P<stray> \*/ )
    | (?P<word> \w+ )
    | (?P<symbol> [^\w\s] )
    """,
    re.VERBOSE | re.DOTALL,
)

REFERENCE_PREFIXES = {"satisfy", "verify", "require", "assume", "not"}


def tokenize(text, where, errors):
    """Return (kind, text, line) for everything that is not a comment."""
    tokens = []
    line, seen = 1, 0
    for match in TOKEN.finditer(text):
        kind, value = match.lastgroup, match.group()
        line += text.count("\n", seen, match.start())
        seen = match.start()
        if kind in ("unclosed", "badquote", "stray"):
            what = {
                "unclosed": "unclosed comment",
                "badquote": "unclosed string or quoted name",
                "stray": "'*/' without an opening comment",
            }[kind]
            errors.append(f"{where}:{line}: {what}")
            # Everything after this point would be read wrongly.
            break
        if kind not in ("comment", "line"):
            tokens.append((kind, value, line))
    return tokens


def check_braces(tokens, where, errors):
    opened = []
    for _, value, line in tokens:
        if value == "{":
            opened.append(line)
        elif value == "}":
            if not opened:
                errors.append(f"{where}:{line}: '}}' without a matching '{{'")
                return
            opened.pop()
    for line in opened:
        errors.append(f"{where}:{line}: '{{' is never closed")


def check_requirements(tokens, where, ids, errors):
    """Record each requirement short name in ids as {name: first location}."""
    words = [value for _, value, _ in tokens]
    for i, (_, value, line) in enumerate(tokens):
        if value != "requirement":
            continue
        start = i + 2 if words[i + 1 : i + 2] == ["def"] else i + 1
        here = f"{where}:{line}"
        if words[start : start + 1] != ["<"]:
            if i == 0 or words[i - 1] not in REFERENCE_PREFIXES:
                errors.append(f"{here}: requirement without a short name")
            continue
        name = words[start + 1] if start + 1 < len(words) else ""
        if name.startswith("'"):
            name = name[1:-1]
        if words[start + 2 : start + 3] != [">"] or not re.search(r"\w", name):
            errors.append(f"{here}: malformed requirement short name")
        elif name in ids:
            errors.append(f"{here}: duplicate requirement short name '{name}', first at {ids[name]}")
        else:
            ids[name] = here


def check_desk_rev(path, models, errors):
    where = "sysml-models/.desk-rev"
    if not path.is_file():
        errors.append(f"{where}: missing")
        return
    fields = {}
    try:
        lines = path.read_text(encoding="utf-8").splitlines()
    except UnicodeDecodeError:
        errors.append(f"{where}: not UTF-8")
        return
    for number, text in enumerate(lines, 1):
        if not text.strip():
            continue
        key, _, value = text.partition(":")
        value = value.strip()
        if key not in DESK_REV_KEYS or key in fields:
            errors.append(f"{where}:{number}: unknown or repeated key '{key}'")
        elif not re.fullmatch(DESK_REV_KEYS[key], value):
            errors.append(f"{where}:{number}: malformed {key}")
        fields.setdefault(key, value)
    for key in DESK_REV_KEYS:
        if key not in fields:
            errors.append(f"{where}: missing {key}")
    if "sha256" not in fields:
        return
    if len(models) != 1:
        errors.append(f"{where}: one sha256 needs exactly one .sysml file, found {len(models)}")
    elif hashlib.sha256(models[0].read_bytes()).hexdigest() != fields["sha256"]:
        errors.append(f"{where}: sha256 does not match {models[0].name}")


def check(root):
    """Return (errors, summary) for the repository at root."""
    if not root.is_dir():
        return [f"{root}: not a directory"], ""
    model_dir = root / "sysml-models"
    if not model_dir.exists():
        return [], "no sysml-models/, nothing to check"
    if not model_dir.is_dir():
        return ["sysml-models: not a directory"], ""
    errors, ids = [], {}
    models = sorted(p for p in model_dir.rglob("*.sysml") if p.is_file())
    check_desk_rev(model_dir / ".desk-rev", models, errors)
    for path in models:
        where = path.relative_to(root).as_posix()
        try:
            text = path.read_bytes().decode("utf-8")
        except UnicodeDecodeError:
            errors.append(f"{where}: not UTF-8")
            continue
        if not text.strip():
            errors.append(f"{where}: empty")
            continue
        found = []
        tokens = tokenize(text, where, found)
        # A broken comment or quote truncates the tokens, so braces would mislead.
        if not found:
            check_braces(tokens, where, found)
        errors.extend(found)
        check_requirements(tokens, where, ids, errors)
    return errors, f"{len(models)} model file(s), {len(ids)} requirement short name(s)"


def main(argv):
    if len(argv) > 2:
        print("usage: check-model.py [REPO_ROOT]", file=sys.stderr)
        return 2
    root = Path(argv[1]) if len(argv) == 2 else Path(__file__).resolve().parent.parent
    errors, summary = check(root)
    for error in errors:
        print(f"error: {error}")
    if errors:
        print(f"FAIL: {len(errors)} error(s)")
        return 1
    print(f"OK: {summary}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
