#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.10"
# ///
"""Check docs for drift from the repo: broken links and anchors, missing code
paths, docs over the size budget, and index Code cells that list too much.

Usage, from the project root:
  docs_check.py [--budget BYTES] [--max-code-items N] [PATH ...]

PATH defaults to docs/, openspec/specs/, CLAUDE.md and AGENTS.md.
Code paths are backticked text with a '/' that names a file (with an extension)
or a directory (ending in '/'). '...' and '*' match any part of a path. A path
is checked only when it matches a tracked file by suffix or starts at a
top-level directory of the repo and git does not ignore it, so runtime paths
(tmp/out.log), build output and paths in other repos are skipped.
Placeholders with '<' and brace lists ('{a,b}') are skipped.
Prints a summary; exits 1 when a link, anchor or code path is broken.
"""
import argparse
import fnmatch
import os
import re
import subprocess
import sys

LINK_RE = re.compile(r"\]\(([^)\s]+)\)")
CODE_RE = re.compile(r"`([^`\s]+)`")
HEADING_RE = re.compile(r"^#{1,6}\s+(.*?)\s*#*\s*$")


def tracked():
    out = subprocess.run(["git", "ls-files"], capture_output=True, text=True, check=True).stdout
    files = [f for f in out.splitlines() if f]
    dirs = set()
    for f in files:
        parts = f.split("/")[:-1]
        for i in range(1, len(parts) + 1):
            dirs.add("/".join(parts[:i]) + "/")
    return files, dirs


def slug(text):
    text = re.sub(r"[`*_]|\[([^\]]*)\]\([^)]*\)", lambda m: m.group(1) or "", text)
    text = re.sub(r"[^\w\- ]", "", text.strip().lower())
    return text.replace(" ", "-")


def anchors(path, cache={}):
    if path not in cache:
        seen, found, fence = {}, set(), False
        for line in open(path, encoding="utf-8"):
            if line.lstrip().startswith("```"):
                fence = not fence
                continue
            m = None if fence else HEADING_RE.match(line)
            if m:
                s = slug(m.group(1))
                n = seen.get(s, 0)
                seen[s] = n + 1
                found.add(s if n == 0 else f"{s}-{n}")
        cache[path] = found
    return cache[path]


def is_code_path(text):
    if "<" in text or "{" in text or "://" in text or text.startswith(("/", "~", "-", "$")) or "/" not in text:
        return False
    last = text.rstrip("/").split("/")[-1]
    return text.endswith("/") or re.search(r"\.\w{1,10}$", last) is not None


def path_exists(p, files, dirs, top):
    pat = p.replace("...", "*")
    cands = dirs if p.endswith("/") else files
    if "*" not in pat:
        if p in cands or os.path.exists(p):
            return True
        if any(c.endswith("/" + p) for c in cands):
            return True
    elif any(fnmatch.fnmatch(c, pat) or fnmatch.fnmatch(c, "*/" + pat) for c in cands):
        return True
    # Not found: report only paths rooted at a top-level directory of the repo
    # that git does not ignore (build output is documented but never tracked).
    if p.split("/")[0] + "/" not in top:
        return True
    probe = p.replace("...", "x").replace("*", "x") + ("x" if p.endswith("/") else "")
    return subprocess.run(["git", "check-ignore", "-q", probe]).returncode == 0


def code_cells(lines):
    """Yield (line_no, cell) for the Code column of every Markdown table."""
    col = None
    for i, line in enumerate(lines, 1):
        if not line.startswith("|"):
            col = None
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if col is None:
            col = cells.index("Code") if "Code" in cells else -1
            continue
        if col >= 0 and col < len(cells) and not set(cells[col]) <= set("-: "):
            yield i, cells[col]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--budget", type=int, default=8192, help="doc size budget in bytes")
    ap.add_argument("--max-code-items", type=int, default=3, help="code items per index Code cell")
    ap.add_argument("paths", nargs="*", default=["docs", "openspec/specs", "CLAUDE.md", "AGENTS.md"])
    a = ap.parse_args()

    files, dirs = tracked()
    top = {d for d in dirs if d.count("/") == 1}
    docs = []
    for p in a.paths:
        if os.path.isfile(p) and p.endswith(".md"):
            docs.append(p)
        for root, _, names in os.walk(p) if os.path.isdir(p) else []:
            docs += [os.path.join(root, n) for n in names if n.endswith(".md")]
    docs = sorted(set(os.path.normpath(d) for d in docs if not os.path.islink(d) or os.path.exists(d)))

    broken, missing, big, wide = [], [], [], []
    for d in docs:
        lines = open(d, encoding="utf-8").read().splitlines()
        fence = False
        for no, line in enumerate(lines, 1):
            if line.lstrip().startswith("```"):
                fence = not fence
            if fence:
                continue
            for m in LINK_RE.finditer(line):
                target = m.group(1)
                if "<" in target or re.match(r"^[a-z]+:", target):
                    continue
                file, _, frag = target.partition("#")
                dest = os.path.normpath(os.path.join(os.path.dirname(d), file)) if file else d
                if not os.path.exists(dest):
                    broken.append(f"{d}:{no} {target}")
                elif frag and dest.endswith(".md") and frag not in anchors(dest):
                    broken.append(f"{d}:{no} {target} (no such heading)")
            for m in CODE_RE.finditer(line):
                p = m.group(1)
                if is_code_path(p) and not path_exists(p, files, dirs, top):
                    missing.append(f"{d}:{no} {p}")
        size = os.path.getsize(d)
        if size > a.budget and not os.path.basename(d).startswith("_"):
            big.append((size, d))
        for no, cell in code_cells(lines):
            n = len(CODE_RE.findall(cell))
            if n > a.max_code_items:
                wide.append(f"{d}:{no} {n} items")

    def section(title, items, total=None):
        print(f"{title}: {len(items) if total is None else total}")
        for x in items:
            print(f"  {x}")

    print(f"checked {len(docs)} docs")
    section("broken links or anchors", broken)
    section("missing code paths", missing)
    big = [f"{s:>7} {d}" for s, d in sorted(big, reverse=True)]
    section(f"over {a.budget} bytes (split only docs read whole; see doc_reads.py)", big[:10] + ([f"... {len(big) - 10} more"] if len(big) > 10 else []), len(big))
    section(f"Code cells with more than {a.max_code_items} items (directories, plus a symbol only to tell rows apart)", wide)
    sys.exit(1 if broken or missing else 0)


if __name__ == "__main__":
    main()
