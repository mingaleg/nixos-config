# Permanent rclone mounts, one systemd user service (rclone-<remote>) each.
# The remotes themselves are not managed here: set them up with `rclone config`.
{ config, pkgs, lib, ... }:

let
  cfg = config.rcloneMounts;
in
{
  options.rcloneMounts = lib.mkOption {
    default = { };
    description = "rclone remotes to keep mounted, keyed by remote name.";
    type = lib.types.attrsOf (lib.types.submodule ({ name, ... }: {
      options = {
        mountPoint = lib.mkOption {
          type = lib.types.str;
          description = "Directory to mount on, relative to the home directory.";
        };
        description = lib.mkOption {
          type = lib.types.str;
          default = name;
          description = "What the remote is, for the service description.";
        };
        extraArgs = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ "--vfs-cache-mode" "writes" "--vfs-cache-max-size" "1G" ];
          description = "Arguments passed to `rclone mount` after the mount point.";
        };
      };
    }));
  };

  config = lib.mkIf (cfg != { }) {
    home.packages = [ pkgs.rclone ];

    # Create rclone mount directories
    home.activation.createRcloneMountDirs = lib.hm.dag.entryAfter [ "writeBoundary" ]
      (lib.concatMapStrings (m: ''
        mkdir -p $HOME/${m.mountPoint}
      '') (lib.attrValues cfg));

    systemd.user.services = lib.mapAttrs' (remote: m: lib.nameValuePair "rclone-${remote}" {
      Unit = {
        Description = "rclone mount: ${m.description}";
        After = [ "network-online.target" ];
        Wants = [ "network-online.target" ];
      };
      Service = {
        Type = "notify";
        ExecStart = "${pkgs.rclone}/bin/rclone mount ${remote}: %h/${m.mountPoint} ${lib.concatStringsSep " " m.extraArgs}";
        ExecStop = "${pkgs.fuse3}/bin/fusermount3 -u %h/${m.mountPoint}";
        Restart = "on-failure";
        RestartSec = "10s";
        Environment = "PATH=/run/wrappers/bin:${pkgs.fuse3}/bin:$PATH";
      };
      Install = {
        WantedBy = [ "default.target" ];
      };
    }) cfg;
  };
}
