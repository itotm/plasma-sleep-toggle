#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Compile simple .po files to .mo without gettext tools (no plural forms)."""
import ast
import struct
import sys


def parse_po(path):
    entries, msgid, msgstr, field = {}, None, None, None
    def flush():
        if msgid is not None and msgstr:
            entries[msgid] = msgstr
    for raw in open(path, encoding="utf-8"):
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("msgid "):
            flush()
            msgid, msgstr, field = ast.literal_eval(line[6:]), "", "id"
        elif line.startswith("msgstr "):
            msgstr, field = ast.literal_eval(line[7:]), "str"
        elif line.startswith('"'):
            if field == "id":
                msgid += ast.literal_eval(line)
            else:
                msgstr += ast.literal_eval(line)
    flush()
    return entries


def write_mo(entries, path):
    keys = sorted(entries)
    ids = [k.encode() for k in keys]
    strs = [entries[k].encode() for k in keys]
    n = len(keys)
    header = 7 * 4
    o_table = header
    t_table = o_table + n * 8
    data = t_table + n * 8
    offsets, blob = [], b""
    for s in ids + strs:
        offsets.append((len(s), data + len(blob)))
        blob += s + b"\0"
    out = struct.pack("<7I", 0x950412DE, 0, n, o_table, t_table, 0, 0)
    for length, off in offsets:
        out += struct.pack("<2I", length, off)
    open(path, "wb").write(out + blob)


if __name__ == "__main__":
    write_mo(parse_po(sys.argv[1]), sys.argv[2])
