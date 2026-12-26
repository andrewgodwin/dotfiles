#!/usr/bin/env python3
"""
Git clean filter for zed-settings.json.

Replaces the value of every "projects" key that holds an array with [],
so Zed's recent remote projects lists (under ssh_connections) don't show
up as changes. Reads stdin, writes stdout.

Zed's settings are JSON with comments and trailing commas, which the json
module can't parse, so this does a small scan that understands strings and
comments instead, and leaves everything else byte-for-byte intact.
"""

import sys


def skip_string(text: str, i: int) -> int:
    """Given text[i] == '"', return the index just past the closing quote."""
    i += 1
    while i < len(text):
        if text[i] == "\\":
            i += 2
        elif text[i] == '"':
            return i + 1
        else:
            i += 1
    return i


def skip_comment(text: str, i: int) -> int:
    """If a comment starts at i, return the index just past it; else i."""
    if text.startswith("//", i):
        end = text.find("\n", i)
        return len(text) if end == -1 else end
    if text.startswith("/*", i):
        end = text.find("*/", i + 2)
        return len(text) if end == -1 else end + 2
    return i


def skip_whitespace_and_comments(text: str, i: int) -> int:
    while i < len(text):
        if text[i].isspace():
            i += 1
            continue
        j = skip_comment(text, i)
        if j == i:
            return i
        i = j
    return i


def skip_array(text: str, i: int) -> int:
    """Given text[i] == '[', return the index just past the matching ']'."""
    depth = 0
    while i < len(text):
        c = text[i]
        if c == '"':
            i = skip_string(text, i)
            continue
        j = skip_comment(text, i)
        if j != i:
            i = j
            continue
        if c == "[":
            depth += 1
        elif c == "]":
            depth -= 1
            if depth == 0:
                return i + 1
        i += 1
    return i


def clean(text: str) -> str:
    out = []
    i = 0
    while i < len(text):
        c = text[i]
        if c == '"':
            end = skip_string(text, i)
            key = text[i:end]
            out.append(key)
            i = end
            if key == '"projects"':
                # Look for `: [` after the key, allowing whitespace/comments.
                colon = skip_whitespace_and_comments(text, i)
                if colon < len(text) and text[colon] == ":":
                    value = skip_whitespace_and_comments(text, colon + 1)
                    if value < len(text) and text[value] == "[":
                        out.append(text[i:value] + "[]")
                        i = skip_array(text, value)
            continue
        j = skip_comment(text, i)
        if j != i:
            out.append(text[i:j])
            i = j
            continue
        out.append(c)
        i += 1
    return "".join(out)


if __name__ == "__main__":
    sys.stdout.write(clean(sys.stdin.read()))
