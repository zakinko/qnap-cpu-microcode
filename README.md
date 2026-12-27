# CPU microcode for a NAS

[日本語](README.ja.md)

The BIOS of a NAS often carries old CPU microcode and gets no more updates.
Linux can load a newer one at every boot, without touching the BIOS, when an
uncompressed cpio with the file comes first in the initrd. These scripts make
that cpio for the one CPU that is in the machine, from the files that Intel and
AMD publish. No microcode is in this repository. It is not a QNAP product.

	sh ucode.sh ucode.img
	cat ucode.img initrd.boot > initrd.new

`ucode.sh` reads the CPU from `/proc/cpuinfo`, looks it up in `list`, downloads
its file, checks the SHA-256 and writes the cpio. It needs a shell, awk, curl
and sha256sum; what QTS and QuTS hero have is enough. With `-c` it makes the
file for another CPU:

	sh ucode.sh -c 06-7a-08 j4125.img

With `-n` it only tells whether there is something newer than what is running,
and with an address after `-l` it takes the newest list from the web:

	$ L=https://raw.githubusercontent.com/zakinko/qnap-cpu-microcode/main/list
	$ sh ucode.sh -l $L -n
	06-5c-09: running 0x2e, newest 0x48

The exit status is 4 when there is a newer one.

How the initrd gets into the firmware is up to the firmware. On QTS it also has
a checksum and a signature, which have to be made again.

## CPUs

`list` has every CPU that Intel publishes a file for, and those of AMD from
family 15h to 1Ah. The name is family-model-stepping from `/proc/cpuinfo`, in
hex. AMD has one file for each family.

| CPU | Name | Revision | Size |
|---|---|---|---|
| Celeron J1900 | 06-37-08 | 0x838 | 103 KB |
| Celeron N3160 | 06-4c-04 | 0x411 | 68 KB |
| Celeron J3455 | 06-5c-09 | 0x48 | 18 KB |
| Celeron J4125 | 06-7a-08 | 0x26 | 76 KB |
| Celeron N5105 | 06-9c-00 | 0x24000026 | 21 KB |
| Celeron J6412 | 06-96-01 | 0x1a | 21 KB |
| EPYC, family 17h model 31h | 17-31-00 | 0x830107c | 23 KB |

AMD does not publish the microcode of every CPU. The Ryzen Embedded V1500B, for
example, is not in its file; Linux then just keeps what the BIOS loaded.

## Updates

Once a week a job runs `update.sh`, which looks up the newest release of Intel
and of linux-firmware and writes the list again. When something has changed it
goes into this repository by itself.

## What was tested

- `ucode.sh` on two TS-453Be and a TS-253Be, with QTS 5.2, QTS 6.1 and QuTS hero h6.
- A TS-453Be (Celeron J3455) boots with the same file in the same place and goes
  from 0x2e to 0x48. That cpio was made by an earlier script.
- The cpio of this script in QEMU: Linux picks 0x48 for the J3455 and 0x830107c
  for an EPYC of family 17h. There was no AMD machine to try it on.

## Licence

2-clause BSD for the scripts. The microcode is under the licences of Intel and
AMD.
