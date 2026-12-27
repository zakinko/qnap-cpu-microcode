#!/bin/sh
# update.sh: print a new LIST.  Runs on Alpine.
# Lists the files of the newest release of Intel and of linux-firmware.
# Each line: CPU, revision, sha256, address.  A file of AMD holds all CPUs of a
# family, so several lines have the same address.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
apk add -q git iucode-tool python3
IR=intel/Intel-Linux-Processor-Microcode-Data-Files
AF=https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git
AR=$AF/plain/amd-ucode

# newest URL PATTERN: the last tag that matches; the tags are dates
newest()
{
	git ls-remote --tags --refs "$1" | sed -n "s#.*refs/tags/\($2\)\$#\1#p" | sort | tail -1
}
I=$(newest "https://github.com/$IR" 'microcode-20[0-9]\{6\}[a-z]\{0,1\}')
A=$(newest "$AF" '20[0-9]\{6\}')
[ -n "$I" ] && [ -n "$A" ] || { echo "update.sh: no release found" >&2; exit 1; }
echo "update.sh: $I, linux-firmware $A" >&2
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
cd "$W"

wget -q -O intel.tgz "https://github.com/$IR/archive/refs/tags/$I.tar.gz"
tar xzf intel.tgz --strip-components=1
for f in intel-ucode/*; do
	r=$(iucode_tool -q -tb -L "$f" | sed -n 's/.*rev 0x0*\([0-9a-f]*\),.*/\1/p' | sort | tail -1)
	[ -n "$r" ] || { echo "update.sh: no revision in $f" >&2; exit 1; }
	echo "${f#*/} $r $(sha256sum < "$f" | cut -d' ' -f1) https://raw.githubusercontent.com/$IR/$I/$f"
done
for f in 15 16 17 19 1a; do
	wget -q -O amd.bin "$AR/microcode_amd_fam${f}h.bin?h=$A"
	[ "$(head -c 3 amd.bin)" = DMA ] || { echo "update.sh: fam${f}h is not microcode" >&2; exit 1; }
	sum=$(sha256sum < amd.bin | cut -d' ' -f1)
	python3 -I "$HERE/amdlist.py" amd.bin > amd.lst
	while read -r c r; do
		echo "$c $r $sum $AR/microcode_amd_fam${f}h.bin?h=$A"
	done < amd.lst
done
