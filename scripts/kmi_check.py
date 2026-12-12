#!/usr/bin/env python3
"""
Robinhood Kernel - check that a built kernel can load the stock duchamp modules.

Every stock module (vendor_dlkm, vendor_ramdisk, system_dlkm) records, in its
__versions section, the CRC of each kernel symbol it uses. If our vmlinux
exports that symbol with a different CRC, or does not export it at all (and no
other module does), the module will not load and the phone will not boot.

Usage: kmi_check.py <vmlinux.symvers> <modules_dir> [<modules_dir> ...]
Exit code: 0 = all modules compatible, 1 = problems found, 2 = bad input.
No third-party packages needed.
"""
import os
import struct
import sys


def elf_sections(data):
    if data[:4] != b"\x7fELF" or data[4] != 2 or data[5] != 1:
        return {}
    e_shoff = struct.unpack_from("<Q", data, 0x28)[0]
    e_shentsize, e_shnum, e_shstrndx = struct.unpack_from("<HHH", data, 0x3A)
    shdrs = []
    for i in range(e_shnum):
        off = e_shoff + i * e_shentsize
        name, _type, _flags, _addr, offset, size = struct.unpack_from("<IIQQQQ", data, off)
        shdrs.append((name, offset, size))
    str_off, str_size = shdrs[e_shstrndx][1], shdrs[e_shstrndx][2]
    strtab = data[str_off:str_off + str_size]
    out = {}
    for name, offset, size in shdrs:
        end = strtab.find(b"\0", name)
        out[strtab[name:end].decode(errors="replace")] = data[offset:offset + size]
    return out


def module_info(path):
    with open(path, "rb") as f:
        data = f.read()
    secs = elf_sections(data)
    needs = {}
    raw = secs.get("__versions", b"")
    for i in range(0, len(raw) - 63, 64):  # struct modversion_info: u64 crc + char[56]
        crc = struct.unpack_from("<Q", raw, i)[0] & 0xFFFFFFFF
        name = raw[i + 8:i + 64].split(b"\0", 1)[0].decode(errors="replace")
        if name:
            needs[name] = crc
    exports = set()
    for s in secs.get("__ksymtab_strings", b"").split(b"\0"):
        if s:
            exports.add(s.decode(errors="replace"))
    return needs, exports


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    symvers = {}
    with open(sys.argv[1]) as f:
        for line in f:
            parts = line.split("\t")
            if len(parts) >= 2 and parts[0].startswith("0x"):
                symvers[parts[1]] = int(parts[0], 16) & 0xFFFFFFFF
    if not symvers:
        print("ERROR: no symbols in", sys.argv[1])
        return 2

    modules = {}
    for d in sys.argv[2:]:
        for root, _dirs, files in os.walk(d):
            for fn in files:
                if fn.endswith(".ko"):
                    p = os.path.join(root, fn)
                    modules[p] = module_info(p)

    # Symbols known to come from vendor modules that are not in the stock set
    ignore = set()
    ign_path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "kmi_ignore.txt")
    if os.path.exists(ign_path):
        with open(ign_path) as f:
            for line in f:
                line = line.split("#", 1)[0].strip()
                if line:
                    ignore.add(line)

    module_exports = set()
    for _needs, exports in modules.values():
        module_exports |= exports

    bad_crc, missing = {}, {}
    for path, (needs, _exports) in sorted(modules.items()):
        short = os.path.relpath(path)
        for sym, crc in needs.items():
            if sym == "module_layout" or sym in ignore:
                continue
            if sym in symvers:
                if symvers[sym] != crc:
                    bad_crc.setdefault(sym, []).append(short)
            elif sym not in module_exports:
                missing.setdefault(sym, []).append(short)

    print(f"Kernel exports: {len(symvers)} symbols")
    print(f"Stock modules checked: {len(modules)}")
    print(f"Ignored (vendor-provided): {', '.join(sorted(ignore)) or 'none'}")
    print(f"CRC mismatches: {len(bad_crc)} symbols")
    for sym, mods in sorted(bad_crc.items())[:50]:
        print(f"  CRC  {sym}  <- {', '.join(os.path.basename(m) for m in mods[:4])}")
    print(f"Missing symbols: {len(missing)}")
    for sym, mods in sorted(missing.items())[:50]:
        print(f"  MISS {sym}  <- {', '.join(os.path.basename(m) for m in mods[:4])}")

    if bad_crc or missing:
        print("RESULT: NOT COMPATIBLE - some stock modules will fail to load")
        return 1
    print("RESULT: OK - every stock module can load on this kernel")
    return 0


if __name__ == "__main__":
    sys.exit(main())
