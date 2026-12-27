TODO
===

Pegasus: replace both drives
---

On 2026-12-27 one of the two mirrored drives (3 TB) in the Promise Pegasus2 R2+ failed: reads break at
one spot, then everything fails until a power cycle. It failed in both slots, so the enclosure is
probably fine. The mirror now runs on the other drive, equally old, in the bottom slot. The enclosure
showed only solid blue lights during the failure; orange means degraded.

**Status, 2026-12-27:** Pegasus is in service on the one good drive, checked and error-free, with no
redundancy. The first replacement is ordered and due on 2026-12-31.

- [x] Buy one 3.5" SATA drive: 7,200 RPM (the manual asks for it), CMR, at least 3 TB. Ordered: Seagate
      IronWolf Pro 4 TB (ST4000NTZ01). Promise's list for the R2+ has only the Toshiba DT01ACA300, so
      it may be rejected: then return it, and mirror two SSDs on ronove over USB instead.
- [ ] When it arrives: check the seal, the model on the label, and the serial number in Seagate's
      warranty checker.
- [ ] Refresh the backup before fitting it, and check that it covers everything worth keeping.
- [ ] Fit the new drive in the empty top slot. Never put the faulty drive in next to the good one: a
      rebuild could go the wrong way. If the rebuild doesn't start by itself, the new drive may have to
      be set up in Promise's utility (macOS or Windows).
- [ ] Read-test the whole disk. The mirror takes reads from the two drives in alternating 32 MiB
      blocks, so errors in only odd or only even blocks point at one drive.
- [ ] Only then buy a second drive, and replace the other old one the same way.
- [ ] Wipe or destroy the old drives, and delete the temporary backup.

Swapping one by one keeps the size at 3 TB, whatever the new drives hold. More needs a new array, which
erases both drives.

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
