# NAS 用の CPU microcode

[English](README.md)

NAS の BIOS に入っている CPU の microcode は古いことが多く、BIOS の更新も止まります。Linux は、
非圧縮の cpio に入れたファイルが initrd の先頭にあれば、起動のたびに新しい microcode を読み込みます。
BIOS は書き換えません。ここのスクリプトは、Intel と AMD が公開しているファイルから、その機械の CPU
の分だけの cpio を作ります。microcode そのものは、このリポジトリには入っていません。QNAP の製品では
ありません。

	sh ucode.sh ucode.img
	cat ucode.img initrd.boot > initrd.new

`ucode.sh` は `/proc/cpuinfo` で CPU を調べ、`list` で引いてファイルをダウンロードし、SHA-256 を
確かめて cpio を書きます。要るのは shell、awk、curl、sha256sum だけで、QTS と QuTS hero に元から
あるもので動きます。`-c` を付けると、別の CPU の分を作ります。

	sh ucode.sh -c 06-7a-08 j4125.img

`-n` を付けると、いま動いているものより新しいものがあるかだけを調べます。`-l` に web のアドレスを
渡すと、最新の一覧を取ってきて比べます。

	$ L=https://raw.githubusercontent.com/zakinko/qnap-cpu-microcode/main/list
	$ sh ucode.sh -l $L -n
	06-5c-09: running 0x2e, newest 0x48

新しいものがあれば、終了ステータスは 4 です。

## 入れ方

CPU は、再起動すると読み込んだ microcode を忘れます。そのため、起動のたびに読み込む必要があります。
initrd に入れるのはこのためです。initrd は起動ディスクにあるので、Linux が毎回そこから読み込み、
何かを実行し直す必要はありません。

TS-x53B と TS-x53Be では、
[qnap-unofficial-fw](https://github.com/zakinko/qnap-unofficial-fw/blob/main/README.ja.md) のアプリが
全部行います。このスクリプトを動かし、cpio をファームウェアのイメージに入れて、インストールします。
QTS 6.1 のベータも一緒に入ります。

ほかの機種用のインストーラーはありません。QTS のファームウェアでは、initrd は `initrd.boot` です。
チェックサムが `initrd.boot.cksum`、署名が `initrd.boot.sign` にあり、どちらも作り直す必要があります。
改造していない QTS が受け付ける署名は、QNAP にしか作れません。ファームウェアを更新すると initrd も
入れ替わるので、新しい方にも cpio を入れる必要があります。

入ったかどうかは、再起動した後に次のコマンドで分かります。

	grep -m1 microcode /proc/cpuinfo
	dmesg | grep microcode

## CPU

`list` には、Intel がファイルを公開している全部の CPU と、AMD の family 15h から 1Ah までの CPU が
あります。名前は `/proc/cpuinfo` の family-model-stepping を 16 進にしたものです。AMD のファイルは
family ごとに 1 つです。

| CPU | 名前 | リビジョン | 大きさ |
|---|---|---|---|
| Celeron J1900 | 06-37-08 | 0x838 | 103 KB |
| Celeron N3160 | 06-4c-04 | 0x411 | 68 KB |
| Celeron J3455 | 06-5c-09 | 0x48 | 18 KB |
| Celeron J4125 | 06-7a-08 | 0x26 | 76 KB |
| Celeron N5105 | 06-9c-00 | 0x24000026 | 21 KB |
| Celeron J6412 | 06-96-01 | 0x1a | 21 KB |
| EPYC、family 17h model 31h | 17-31-00 | 0x830107c | 23 KB |

AMD は全部の CPU の microcode を公開しているわけではありません。たとえば Ryzen Embedded V1500B の分は
入っていません。その場合、Linux は BIOS が読み込んだものをそのまま使います。

## 更新

週に 1 回、`update.sh` が Intel と linux-firmware の最新のリリースを調べて一覧を作り直します。
変わっていれば、自動でこのリポジトリに入ります。

## 試したこと

- `ucode.sh`: TS-453Be 2 台と TS-253Be 1 台 (QTS 5.2、QTS 6.1、QuTS hero h6)。
- TS-453Be (Celeron J3455) は、同じファイルを同じ場所に付けて起動し、0x2e から 0x48 になりました。
  その cpio は、前に使っていた別のスクリプトで作ったものです。
- このスクリプトの cpio は QEMU で試しました。Linux は J3455 に 0x48、family 17h の EPYC に
  0x830107c を選びました。AMD の実機では試していません。

## ライセンス

スクリプトは 2 条項 BSD ライセンスです。microcode は Intel と AMD のライセンスに従います。
