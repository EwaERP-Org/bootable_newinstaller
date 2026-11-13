#!/bin/bash
# BusyBox for the EWA OS initrd, built from the official source (busybox.net), statically linked with musl (MIT), x86_64.
# Replaces the prebuilt Debian binaries in bootable/newinstaller/initrd (busybox, busybox.docker, glibc, ntfs-3g).
# Usage: bash build-busybox.sh   (first, as root: apt-get install -y musl-tools)
# Work directory: $BUSYBOX_WORK (default ~/busybox-build). Result: $BUSYBOX_WORK/busybox and busybox.config.
set -e
VER=1.37.0
B="${BUSYBOX_WORK:-$HOME/busybox-build}"
mkdir -p "$B/download" "$B/build"
cd "$B/download"
T=busybox-$VER.tar.bz2
[ -f "$T" ] || curl -fsSLO "https://busybox.net/downloads/$T"
[ -f "$T.sha256" ] || curl -fsSLO "https://busybox.net/downloads/$T.sha256"
sha256sum -c "$T.sha256"
rm -rf "$B/build/busybox-$VER"
tar -xjf "$T" -C "$B/build"
cd "$B/build/busybox-$VER"
# musl-gcc does not see the Linux kernel headers; give it only those (not the glibc headers)
KH="$B/build/kernel-headers"
mkdir -p "$KH"
for d in linux asm-generic mtd; do ln -sfn "/usr/include/$d" "$KH/$d"; done
ln -sfn /usr/include/x86_64-linux-gnu/asm "$KH/asm"
make -s defconfig > "$B/defconfig.log" 2>&1
# static; without applets that do not build with musl or are not needed in the initrd
sed -i 's/^# CONFIG_STATIC is not set$/CONFIG_STATIC=y/' .config
for o in TC FEATURE_TC_INGRESS SELINUX FEATURE_HAVE_RPC FEATURE_MOUNT_NFS FEATURE_INETD_RPC; do
  sed -i "s/^CONFIG_$o=y$/# CONFIG_$o is not set/" .config
done
yes "" | make -s oldconfig >/dev/null 2>&1
make -j4 CC=musl-gcc EXTRA_CFLAGS="-isystem $KH" > "$B/make.log" 2>&1 || {
  echo "MAKE FAILED:"; grep -nE 'error|Error' "$B/make.log" | head -n 15; exit 1; }
file busybox
./busybox | head -n 1
cp busybox "$B/busybox"
cp .config "$B/busybox.config"
echo "=== applets used by the init scripts (must exist)"
for a in sh ash mount umount losetup findfs blkid mdev setsid cttyhack switch_root mknod modprobe insmod sed grep cat ln mkdir sleep seq test chmod cpio gzip zcat openvt readlink basename dirname cut tr awk head tail wc sort uniq find xargs dd stat mountpoint chroot; do
  ./busybox --list | grep -qx "$a" || echo "MISSING: $a"
done
echo "BUSYBOX DONE: $B/busybox ($(sha256sum "$B/busybox" | cut -c1-16)...)"
