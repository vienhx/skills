#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.10"
# ///
"""Tally how often agents read each doc and spec, from Claude Code session transcripts.

Usage, from the project root:
  doc_reads.py [TRANSCRIPT_DIR ...]

TRANSCRIPT_DIR defaults to the current directory's folder under ~/.claude/projects/.
Pass several to include worktrees, e.g. ~/.claude/projects/*<repo-name>*.
Counts Read calls and cat/sed/head/tail/less in Bash on docs/, openspec/,
CLAUDE.md and AGENTS.md, in sessions and their subagents. Tokens are chars/4.
"""
import collections
import glob
import json
import os
import re
import sys

DOC_RE = re.compile(r"(?:^|/)((?:docs|openspec)/[\w./-]+\.(?:md|ya?ml|json)|CLAUDE\.md|AGENTS\.md)\b")
SHELL_READ_RE = re.compile(r"\b(cat|sed -n|head|tail|less)\b")


def default_dir():
    return os.path.expanduser("~/.claude/projects/" + re.sub(r"[^A-Za-z0-9]", "-", os.getcwd()))


def doc_paths(text):
    return sorted({m.group(1) for m in DOC_RE.finditer(text)})


def result_text(content):
    if isinstance(content, str):
        return content
    return "".join(x.get("text", "") for x in (content or []) if isinstance(x, dict))


def scan(path, per_file, label):
    pending = {}  # tool_use_id -> doc paths it reads
    turns = peak = doc_chars = tool_chars = 0
    first_prompt = ""
    with open(path) as f:
        for line in f:
            try:
                r = json.loads(line)
            except ValueError:
                continue
            msg = r.get("message") or {}
            content = msg.get("content")
            if r.get("type") == "user" and not first_prompt and isinstance(content, str):
                first_prompt = content[:60].replace("\n", " ")
            u = msg.get("usage")
            if r.get("type") == "assistant" and u:
                turns += 1
                peak = max(peak, u.get("input_tokens", 0) + u.get("cache_creation_input_tokens", 0) + u.get("cache_read_input_tokens", 0))
            if not isinstance(content, list):
                continue
            for c in content:
                if not isinstance(c, dict):
                    continue
                if c.get("type") == "tool_use":
                    inp = c.get("input") or {}
                    files = []
                    if c.get("name") == "Read" and "file_path" in inp:
                        m = DOC_RE.search(inp["file_path"])
                        files = [m.group(1)] if m and m.end() == len(inp["file_path"]) else []
                    elif c.get("name") == "Bash" and SHELL_READ_RE.search(inp.get("command", "")):
                        files = doc_paths(inp.get("command", ""))
                    if files:
                        pending[c.get("id")] = files
                elif c.get("type") == "tool_result":
                    text = result_text(c.get("content"))
                    tool_chars += len(text)
                    files = pending.pop(c.get("tool_use_id"), None)
                    if files:
                        doc_chars += len(text)
                        for fp in files:
                            d = per_file[fp]
                            d["reads"] += 1
                            d["chars"] += len(text) // len(files)
                            d["sessions"].add(label)
    return turns, peak, doc_chars, tool_chars, first_prompt


def main():
    dirs = sys.argv[1:] or [default_dir()]
    per_file = collections.defaultdict(lambda: {"reads": 0, "chars": 0, "sessions": set()})
    sessions = []
    for d in dirs:
        if not os.path.isdir(d):
            print(f"skipped {d}: not a directory", file=sys.stderr)
            continue
        for path in sorted(glob.glob(os.path.join(d, "**", "*.jsonl"), recursive=True)):
            rel = os.path.relpath(path, d)
            label = os.path.join(os.path.basename(d), rel.split(os.sep)[0])  # subagents count with their session
            stats = scan(path, per_file, label)
            if stats[0]:
                sessions.append((rel, *stats))

    print(f"== {len(sessions)} transcripts (tokens ~ chars/4) ==")
    print(f"{'transcript':44} {'turns':>5} {'peak':>7} {'docTok':>7} {'toolTok':>8}  first prompt")
    for rel, turns, peak, dc, tc, fp in sessions:
        print(f"{rel[-44:]:44} {turns:5} {peak:7} {dc // 4:7} {tc // 4:8}  {fp}")

    rows = sorted(per_file.items(), key=lambda kv: -kv[1]["chars"])
    print(f"\n== docs by tokens read: {sum(d['chars'] for _, d in rows) // 4} total across {len(rows)} files ==")
    print(f"{'read tok':>8} {'reads':>5} {'sess':>4} {'size tok':>8}  file")
    for fp, d in rows:
        size = os.path.getsize(fp) // 4 if os.path.exists(fp) else 0
        print(f"{d['chars'] // 4:8} {d['reads']:5} {len(d['sessions']):4} {size:8}  {fp}")


if __name__ == "__main__":
    main()
