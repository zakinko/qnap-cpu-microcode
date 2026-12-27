#!/bin/sh
# ucode.sh [-l LIST] [-c CPU] OUT.img
# ucode.sh [-l LIST] -n
# Fetch the microcode of the CPU of this machine and make the cpio that Linux
# looks for at the very start of the initrd:
#	cat OUT.img initrd > initrd.new
# LIST has the names, checksums and addresses: a file, or an https address to
# get the newest one.  The default is the one next to this script.  CPU is a
# name from it, to make the file for another machine.
# -n only tells whether LIST has something newer than what is running.
# Exit status 3: there is no microcode for this CPU in LIST.
# Exit status 4, with -n: there is a newer one.
# Needs a POSIX shell, awk, curl and sha256sum; the busybox of a NAS will do.
set -e
umask 022
list=$(cd "$(dirname "$0")" && pwd)/list
cpu=
check=
while getopts l:c:n o; do
	case $o in
	l) list=$OPTARG ;;
	c) cpu=$OPTARG ;;
	n) check=1 ;;
	*) exit 2 ;;
	esac
done
shift $((OPTIND - 1))
if [ -n "$check" ]; then
	[ $# = 0 ] && [ -z "$cpu" ]
else
	[ $# = 1 ]
fi || { echo "usage: ucode.sh [-l LIST] [-c CPU] OUT.img | [-l LIST] -n" >&2; exit 2; }
out=$1

die() { echo "ucode.sh: $*" >&2; exit 1; }

# family-model-stepping in hex, the way Intel names its files
cpu_name()
{
	awk -F '[ \t]*:[ \t]*' '
	$1 == "cpu family" { f = $2 }
	$1 == "model" { m = $2 }
	$1 == "stepping" { s = $2; exit }
	END { if (f) printf "%02x-%02x-%02x\n", f, m, s }' /proc/cpuinfo
}

# entry NAME MODE [FILE]: one member of a newc archive
ino=0
entry()
{
	size=0
	[ -z "$3" ] || size=$(($(wc -c < "$3")))
	ino=$((ino + 1))
	printf '070701%08X%08X%08X%08X%08X%08X%08X%08X%08X%08X%08X%08X%08X%s\0' \
	    $ino $(($2)) 0 0 1 0 $size 0 0 0 0 $((${#1} + 1)) 0 "$1"
	pad $((110 + ${#1} + 1))
	[ -z "$3" ] || { cat "$3"; pad $size; }
}

# pad N: fill up to a multiple of four
pad()
{
	case $(($1 % 4)) in
	1) printf '\0\0\0' ;;
	2) printf '\0\0' ;;
	3) printf '\0' ;;
	esac
}

fetch() { curl -sSfL --proto =https -m 60 --max-filesize 4194304 "$1" || die "cannot fetch $1"; }

[ -n "$cpu" ] || cpu=$(cpu_name)
[ -n "$cpu" ] || die "unknown CPU"
case $list in
https://*) lines=$(fetch "$list") ;;
*) lines=$(cat "$list") ;;
esac
set -- $(echo "$lines" | awk -v c="$cpu" '$1 == c { print $2, $3, $4; exit }')
[ $# = 3 ] || { echo "ucode.sh: nothing for $cpu in $list" >&2; exit 3; }
rev=$1 sum=$2 url=$3
if [ -n "$check" ]; then
	now=$(awk -F '[ \t]*:[ \t]*0x' '$1 == "microcode" { print $2; exit }' /proc/cpuinfo)
	[ -n "$now" ] || die "the kernel does not tell the running revision"
	echo "$cpu: running 0x$now, newest 0x$rev"
	[ $((0x$rev)) -le $((0x$now)) ] || exit 4
	exit 0
fi
case $url in
*/amd-ucode/*) name=AuthenticAMD.bin ;;
*) name=GenuineIntel.bin ;;
esac

tmp=$out.$$
trap 'rm -f "$tmp" "$tmp.bin"' EXIT
fetch "$url" > "$tmp.bin"
[ "$(sha256sum < "$tmp.bin" | cut -d' ' -f1)" = "$sum" ] || die "the checksum of $url does not match"
{
	entry kernel 040755
	entry kernel/x86 040755
	entry kernel/x86/microcode 040755
	entry kernel/x86/microcode/$name 0100644 "$tmp.bin"
	entry TRAILER!!! 0
} > "$tmp"
mv "$tmp" "$out"
echo "$out: $cpu, revision $rev"
