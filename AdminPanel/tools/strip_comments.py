"""
Remove Lua comments (line + block) and the leading doc banner from a Luau
source string, without touching comment-like sequences inside strings.

Preserves a shebang-style top pragma line (--!strict / --!nocheck / --!native /
--!optimize) because those are compiler directives, not comments — unless
`keep_pragma` is False.
"""

import re


def strip_lua_comments(src: str, keep_pragma: bool = False) -> str:
    out = []
    i = 0
    n = len(src)
    while i < n:
        c = src[i]

        # short string
        if c == '"' or c == "'":
            quote = c
            out.append(c)
            i += 1
            while i < n:
                out.append(src[i])
                if src[i] == "\\" and i + 1 < n:
                    out.append(src[i + 1])
                    i += 2
                    continue
                if src[i] == quote:
                    i += 1
                    break
                i += 1
            continue

        # long string [[ ]] or [=[ ]=]
        if c == "[":
            m = re.match(r"\[(=*)\[", src[i:])
            if m:
                eqs = m.group(1)
                close = "]" + eqs + "]"
                end = src.find(close, i + len(m.group(0)))
                if end == -1:
                    out.append(src[i:])
                    break
                out.append(src[i : end + len(close)])
                i = end + len(close)
                continue

        # comment
        if c == "-" and i + 1 < n and src[i + 1] == "-":
            # pragma?
            if keep_pragma and re.match(r"--!\w", src[i:]):
                j = src.find("\n", i)
                if j == -1:
                    out.append(src[i:])
                    break
                out.append(src[i:j])
                i = j
                continue
            # long comment --[[ ]]
            m = re.match(r"--\[(=*)\[", src[i:])
            if m:
                eqs = m.group(1)
                close = "]" + eqs + "]"
                end = src.find(close, i + len(m.group(0)))
                if end == -1:
                    break
                i = end + len(close)
                continue
            # line comment
            j = src.find("\n", i)
            if j == -1:
                break
            i = j
            continue

        out.append(c)
        i += 1

    text = "".join(out)
    # collapse trailing spaces left by removed inline comments
    text = re.sub(r"[ \t]+\n", "\n", text)
    # collapse 3+ blank lines to a single blank line
    text = re.sub(r"\n{3,}", "\n\n", text)
    # drop leading blank lines
    text = text.lstrip("\n")
    if not text.endswith("\n"):
        text += "\n"
    return text


if __name__ == "__main__":
    import sys

    keep = "--keep-pragma" in sys.argv
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    with open(args[0]) as f:
        print(strip_lua_comments(f.read(), keep_pragma=keep), end="")
