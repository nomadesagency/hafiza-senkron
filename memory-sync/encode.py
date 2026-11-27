#!/usr/bin/env python3
"""hafiza-senkron · encode.py

Prints the folder name Claude Code uses under ~/.claude/projects/ for a path.
Checked against Claude Code 2.1.x:

- Every UTF-16 code unit that is not a-z, A-Z or 0-9 becomes "-". So "ı"
  gives one dash and an emoji gives two. (sed in the C locale gives two
  dashes for "ı", which links the wrong folder without any error.)
- A result longer than 200 characters is cut to 200, then "-" and a base36
  hash of the original path are added.

Usage: python3 encode.py "/path/to/project"
       python3 encode.py --check-stdin    (guard.sh: reads the SessionStart hook
       input and prints "expected actual" only when Claude Code named the
       session folder differently from this encoder)
"""
import json
import os
import select
import sys

DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"


def code_units(text):
    for ch in text:
        n = ord(ch)
        if n < 0x10000:
            yield n
        else:
            n -= 0x10000
            yield 0xD800 + (n >> 10)
            yield 0xDC00 + (n & 0x3FF)


def encode(path):
    out = "".join(
        chr(u) if u < 128 and chr(u).isalnum() else "-" for u in code_units(path)
    )
    if len(out) <= 200:
        return out
    h = 0
    for u in code_units(path):
        h = (h * 31 + u) & 0xFFFFFFFF
    if h >= 2**31:
        h -= 2**32
    h = abs(h)
    tail = ""
    while True:
        tail = DIGITS[h % 36] + tail
        h //= 36
        if not h:
            break
    return out[:200] + "-" + tail


def check_stdin():
    """Transcripts are stored under the encoded name of the folder Claude Code
    was opened in. If that name differs from ours, the encoding has drifted."""
    ready, _, _ = select.select([sys.stdin], [], [], 0.5)
    if not ready:
        return
    try:
        data = json.loads(sys.stdin.read() or "{}")
        cwd, transcript = data["cwd"], data["transcript_path"]
    except (ValueError, KeyError, TypeError):
        return
    actual = os.path.basename(os.path.dirname(transcript))
    expected = encode(cwd)
    if actual != expected:
        print(expected, actual)


if __name__ == "__main__":
    if sys.argv[1:] == ["--check-stdin"]:
        check_stdin()
    else:
        print(encode(sys.argv[1]))
