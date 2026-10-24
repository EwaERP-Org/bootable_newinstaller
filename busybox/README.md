# BusyBox in the EWA OS initrd

`initrd/bin/busybox` is BusyBox **1.37.0** built from the official source
(https://busybox.net/downloads/busybox-1.37.0.tar.bz2, SHA-256 `3311dff32e746499f4df0d5df04d7eb396382d7e108bb9250e7b519b837043a4`),
statically linked with musl (Ubuntu 22.04 `musl-tools`), x86_64, with the configuration
in `busybox.config` (defconfig + static, without tc, SELinux and NFS mount RPC).
`build-busybox.sh` is the exact build script. Resulting binary SHA-256: `ce3a73342a5223d50957df5f04eb24099a105f25332471bd1e5cdbe1aa128a50`.

`initrd/bin/busybox.docker` is a symlink to it (the init script calls it for `--install`).

It replaces the prebuilt Debian binaries that were here before (32-bit BusyBox 1.36.1 x2,
glibc 2.37 libraries and ld-linux.so.2, ntfs-3g 2022.10.3). NTFS support (mount.ntfs-3g)
is not needed in EWA OS, which runs in a virtual machine.

BusyBox is licensed under the GNU GPL version 2.
