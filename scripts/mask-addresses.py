#!/usr/bin/env python3
"""Tell GitHub Actions to hide every calendar address in a local sources file from its logs.

  python3 -I scripts/mask-addresses.py <sync.local.toml>

Prints one `::add-mask::<value>` line per address (and its other spellings: decoded, encoded, https for webcal),
which Actions takes as a command and never shows. Outside Actions (no GITHUB_ACTIONS=true) it prints nothing at all.
"""
import os
import re
import sys
import urllib.parse

if os.environ.get("GITHUB_ACTIONS") != "true" or len(sys.argv) < 2:
    sys.exit(0)
text = open(sys.argv[1], encoding="utf-8").read()
seen = set()
for m in re.finditer(r"(?:https?|webcal)://[^\"'\s]+", text):
    a = m.group(0)
    forms = {a, urllib.parse.unquote(a), urllib.parse.quote(urllib.parse.unquote(a), safe=":/"), "https://" + a.split("://", 1)[1]}
    for f in forms:
        for part in {f, f.split("://", 1)[1]}:
            if part and part not in seen:
                seen.add(part)
                print("::add-mask::" + part)
