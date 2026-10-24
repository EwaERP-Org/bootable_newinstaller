#!/bin/bash
# Faza 3: BusyBox za initrd iz zvaničnog izvora (busybox.net), statički sa musl (MIT), x86_64.
# Zamenjuje gotove Debian programe u bootable/newinstaller/initrd (busybox, busybox.docker, glibc, ntfs-3g).
# Upotreba: bash faza3-busybox.sh   (pre toga, kao root: apt-get install -y musl-tools)
set -e
VER=1.37.0
B=~/ewa/busybox
mkdir -p "$B/preuzeto" "$B/izgradnja"
cd "$B/preuzeto"
T=busybox-$VER.tar.bz2
[ -f "$T" ] || curl -fsSLO "https://busybox.net/downloads/$T"
[ -f "$T.sha256" ] || curl -fsSLO "https://busybox.net/downloads/$T.sha256"
sha256sum -c "$T.sha256"
rm -rf "$B/izgradnja/busybox-$VER"
tar -xjf "$T" -C "$B/izgradnja"
cd "$B/izgradnja/busybox-$VER"
# musl-gcc ne vidi zaglavlja Linux kernela; dajemo mu samo njih (ne i glibc zaglavlja)
KH="$B/izgradnja/kernel-zaglavlja"
mkdir -p "$KH"
for d in linux asm-generic mtd; do ln -sfn "/usr/include/$d" "$KH/$d"; done
ln -sfn /usr/include/x86_64-linux-gnu/asm "$KH/asm"
make -s defconfig > "$B/defconfig.log" 2>&1
# statički; bez applet-a koji se ne grade sa musl ili ne trebaju u initrd-u
sed -i 's/^# CONFIG_STATIC is not set$/CONFIG_STATIC=y/' .config
for o in TC FEATURE_TC_INGRESS SELINUX FEATURE_HAVE_RPC FEATURE_MOUNT_NFS FEATURE_INETD_RPC; do
  sed -i "s/^CONFIG_$o=y$/# CONFIG_$o is not set/" .config
done
yes "" | make -s oldconfig >/dev/null 2>&1
make -j4 CC=musl-gcc EXTRA_CFLAGS="-isystem $KH" > "$B/make.log" 2>&1 || {
  echo "MAKE NIJE USPEO:"; grep -nE 'error|Error' "$B/make.log" | head -n 15; exit 1; }
file busybox
./busybox | head -n 1
cp busybox "$B/busybox"
cp .config "$B/busybox.config"
echo "=== applet-i koje koriste init skripte (moraju postojati)"
for a in sh ash mount umount losetup findfs blkid mdev setsid cttyhack switch_root mknod modprobe insmod sed grep cat ln mkdir sleep seq test chmod cpio gzip zcat openvt readlink basename dirname cut tr awk head tail wc sort uniq find xargs dd stat mountpoint chroot; do
  ./busybox --list | grep -qx "$a" || echo "NEMA: $a"
done
echo "BUSYBOX GOTOVO: $B/busybox ($(sha256sum "$B/busybox" | cut -c1-16)...)"
