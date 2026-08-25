#!/usr/bin/env python3
"""Достаёт GEMINI_API_KEY из password.md и печатает только значение.

Строк GEMINI_API_KEY может быть несколько (например, оставшийся плейсхолдер),
поэтому берём последнее правдоподобное значение: ASCII и длиной от 20 символов.
Форматы ключей у Google отличаются, точки и другие символы допустимы.
"""
import re
import sys

PATH = "password.md"


def main() -> int:
    best = ""
    try:
        lines = open(PATH, encoding="utf-8").read().splitlines()
    except FileNotFoundError:
        return 1

    for line in lines:
        if not line.upper().lstrip().startswith("GEMINI_API_KEY"):
            continue
        m = re.match(r"GEMINI_API_KEY[ \t]*[:=][ \t]*(\S+)", line.strip())
        if not m:
            continue
        val = m.group(1).strip("\"'")
        if val.isascii() and len(val) >= 20:
            best = val

    if not best:
        return 1
    sys.stdout.write(best)
    return 0


if __name__ == "__main__":
    sys.exit(main())
