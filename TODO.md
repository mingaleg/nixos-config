TODO
===

Protect mount points while nothing is mounted
---

When a disk or share is missing, its mount point is a plain directory on the system disk. On ronove,
`/mnt/pegasus` is then `root:root 755`: Samba (as `mingaleg`) can't write there, but root can. The
laptops' `/mnt/pegasus` is safe already: the automounter refuses writes.

- [ ] A module in `core-common` that sets `chattr +i` on the mount point of every mount a host can
      run without (`nofail`, `noauto`, `_netdev`), so new mounts are covered without repetition.
  - Not `chmod`: root ignores it.
  - The flag must go on the directory *underneath*. Set on the path while mounted, it would lock the
    disk's own top directory. So not systemd-tmpfiles; use a service that reaches the directory
    through a private, non-recursive bind mount of `/`.
  - Leave out the rclone mounts in `home/rclone`: they are mounted as the user, which needs a
    writable directory.
  - Cover it with a VM test: mounted, unmounted, and mounting over an immutable directory.
- [ ] Make Samba on ronove require the Pegasus mount, as mingadocs does. A share that goes offline is
      better than one that looks empty, which sync tools could take for deleted files.

Don't scan every disk on ronove's deploys
---

- [ ] Remove `boot.loader.grub.useOSProber` (`hosts/ronove/default.nix`), if ronove only runs NixOS.
      It reads all attached disks, Pegasus included, whenever the boot menu is built.
