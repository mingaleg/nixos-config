TODO
===

Pegasus: replace the second old drive
---

On 2026-12-27 one of the two mirrored drives (3 TB) in the Promise Pegasus2 R2+ failed: reads broke at
one spot, then everything failed until a power cycle. The enclosure showed only solid blue lights.

**Status, 2026-12-29:** the mirror is whole again and Pegasus is in service. The new drive (Seagate
IronWolf Pro 4 TB) is in the top slot; the enclosure accepted it, though Promise doesn't list it. The
files match the backup taken before the swap, and the filesystem is clean. A read of the whole disk is
running. The bottom drive is still an old Toshiba DT01ACA300, probably as old as the one that failed.

- [x] Replace the failed drive.
- [ ] Check the result of the full read: `journalctl -u pegasus-fullread` on ronove. The mirror takes
      reads from the two drives in alternating 32 MiB blocks, so errors in only odd or only even blocks
      point at one drive.
- [ ] If it passed, buy a second drive of the same model, and check its warranty by serial number.
- [ ] Replace the bottom drive the way that worked for the top one:
  1. Refresh the backup and verify it.
  2. Stop Samba and mingadocs, and unmount Pegasus.
  3. With the enclosure on, swap the drive. The rebuild starts by itself: main light orange, new drive
     blinking orange, old drive blinking blue. It took under 9 hours.
  4. When all lights are solid blue, compare the files with the backup, mount, and read the whole disk.
- [ ] Never put an old drive back in next to a new one: a rebuild could go the wrong way.
- [ ] Wipe or destroy the old drives, and delete the temporary backups.
- [ ] Deploy ronove, which was left out while Pegasus ran on one drive.

The size stays 3 TB, whatever the new drives hold. More needs a new array, made in Promise's utility
(macOS or Windows), which erases both drives.

Pegasus: notice a failing drive early
---

- [ ] A timer on ronove that reads samples across the whole Pegasus disk (even and odd 32 MiB blocks,
      directly from the device, not the cache) and alerts on any error. Also alert on kernel I/O
      errors for the disk between runs.
- [ ] Decide where alerts go.

Protect mount points while nothing is mounted
---

When a disk or share is missing, its mount point is a plain directory on the system disk. On ronove,
`/mnt/pegasus` is then `root:root 755`: Samba (as `mingaleg`) can't write there, but root can. On the
laptops the automounter refuses writes, but only until it gives up (below); then it's the same.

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

Keep the laptops' Pegasus automount from giving up
---

- [ ] When ronove refuses the connection a few times in a row, `mnt-pegasus.automount` fails with
      `mount-start-limit-hit` and stays down after the share is back. Until then:
      `systemctl reset-failed mnt-pegasus.{mount,automount}; systemctl start mnt-pegasus.automount`.
- [ ] `modules/pegasus-mount.nix` mounts with `uid=1001`, which is `mingaleg` on mingamini but not on
      mingapred (1000). It still works there through the group.

Don't scan every disk on ronove's deploys
---

- [ ] Remove `boot.loader.grub.useOSProber` (`hosts/ronove/default.nix`), if ronove only runs NixOS.
      It reads all attached disks, Pegasus included, whenever the boot menu is built.
