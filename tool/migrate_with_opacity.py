#!/usr/bin/env python3
"""Rewrites `.withOpacity(x)` to `.withValues(alpha: x)`.

Flutter deprecated Color.withOpacity in 3.27 and removed it later. A regex
cannot do this safely because the argument may itself contain parentheses
(e.g. `.withOpacity((a ? 0.2 : 0.1) * i)`), so this walks the string and
matches balanced parens, skipping string literals.
"""
import pathlib
import sys

NEEDLE = ".withOpacity("


def convert(src: str) -> tuple[str, int]:
    out = []
    i = 0
    count = 0
    while True:
        j = src.find(NEEDLE, i)
        if j == -1:
            out.append(src[i:])
            break
        out.append(src[i:j])

        # Walk from the opening paren, tracking depth and string literals.
        k = j + len(NEEDLE)
        depth = 1
        quote = None
        while k < len(src) and depth:
            c = src[k]
            if quote:
                if c == "\\":
                    k += 2
                    continue
                if c == quote:
                    quote = None
            elif c in "'\"":
                quote = c
            elif c == "(":
                depth += 1
            elif c == ")":
                depth -= 1
                if depth == 0:
                    break
            k += 1

        arg = src[j + len(NEEDLE):k]
        out.append(f".withValues(alpha: {arg})")
        count += 1
        i = k + 1
    return "".join(out), count


def main() -> int:
    root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "lib")
    total = 0
    for path in sorted(root.rglob("*.dart")):
        text = path.read_text()
        if NEEDLE not in text:
            continue
        new, n = convert(text)
        path.write_text(new)
        total += n
        print(f"  {n:3d}  {path}")
    print(f"converted {total} call sites")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
