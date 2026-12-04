#!/usr/bin/env python3
"""Encode/decode openAuth "DLC" strings (the obfuscation used by gm_openaura_core.dll).

    openauth_codec.py decode <file-with-encoded-string>       -> Lua on stdout
    openauth_codec.py encode <lua-file> [key 0-9]             -> encoded string on stdout
    openauth_codec.py extract <lua-file> <outdir>             -> decode every openAuth.LoadDLC("...") in a Lua file

Format: first char = key digit. The rest, after the digit substitution below,
is a '|'-separated list of decimal numbers; each number minus the key is one
byte of Lua source.
"""
import re
import sys

DECODE = str.maketrans('0123456789-', '|8516794320')
ENCODE = str.maketrans('|8516794320', '0123456789-')


def decode(encoded: str) -> str:
    encoded = encoded.strip()
    key = int(encoded[0])
    body = encoded[1:].translate(DECODE)
    return bytes(int(t) - key for t in body.split('|') if t).decode('latin-1')


def encode(source: str, key: int = 4) -> str:
    plain = '|'.join(str(b + key) for b in source.encode('latin-1'))
    return str(key) + plain.translate(ENCODE)


def main():
    cmd = sys.argv[1]
    if cmd == 'decode':
        sys.stdout.write(decode(open(sys.argv[2]).read()))
    elif cmd == 'encode':
        key = int(sys.argv[3]) if len(sys.argv) > 3 else 4
        sys.stdout.write(encode(open(sys.argv[2], encoding='latin-1').read(), key))
    elif cmd == 'extract':
        import os
        src, outdir = sys.argv[2], sys.argv[3]
        os.makedirs(outdir, exist_ok=True)
        base = os.path.splitext(os.path.basename(src))[0]
        for n, line in enumerate(open(src, encoding='latin-1'), 1):
            for m in re.finditer(r'openAuth\.LoadDLC\("([0-9-]+)"\)', line):
                path = os.path.join(outdir, f'{base}_line{n}.lua')
                open(path, 'w', encoding='latin-1').write(decode(m.group(1)))
                print(path)
    else:
        sys.exit(__doc__)


if __name__ == '__main__':
    main()
