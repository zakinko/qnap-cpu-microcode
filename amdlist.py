# amdlist.py FILE: the CPUs in a microcode file of AMD, and the newest revision
# for each.  The layout is the one in arch/x86/kernel/cpu/microcode/amd.c of
# Linux: a table of CPUs, then the patches, and that any number of times.
import struct
import sys

MAGIC = 0x00414d44
data = open(sys.argv[1], "rb").read()
found = {}
pos = 0
while pos < len(data):
    magic, kind, size = struct.unpack_from("<III", data, pos)
    if magic != MAGIC or kind != 0:
        sys.exit("amdlist.py: no table at %#x" % pos)
    pos += 12
    cpus = {}
    for p in range(pos, pos + size, 16):
        eax, _, _, equiv, _ = struct.unpack_from("<IIIHH", data, p)
        if eax:
            cpus.setdefault(equiv, set()).add(eax)
    pos += size
    while pos < len(data) and struct.unpack_from("<I", data, pos)[0] == 1:
        size = struct.unpack_from("<I", data, pos + 4)[0]
        revision = struct.unpack_from("<I", data, pos + 12)[0]
        equiv = struct.unpack_from("<H", data, pos + 8 + 24)[0]
        for eax in cpus.get(equiv, ()):
            found[eax] = max(found.get(eax, 0), revision)
        pos += 8 + size
if not found:
    sys.exit("amdlist.py: nothing in there")
for eax, revision in sorted(found.items()):
    family = (eax >> 8 & 15) + (eax >> 20 & 255)
    model = (eax >> 4 & 15) + (eax >> 12 & 240)
    print("%02x-%02x-%02x %x" % (family, model, eax & 15, revision))
