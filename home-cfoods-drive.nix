# consensusfoods Google Drives, mounted under ~/cfoods/mnt via rclone.
{ config, pkgs, lib, ... }:

{
  home.packages = [ pkgs.rclone ];

  # Create rclone mount directories
  home.activation.createCfoodsMnt = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p $HOME/cfoods/mnt/oleg
    mkdir -p $HOME/cfoods/mnt/shared
  '';

  # Permanently mount oleg@consensusfoods.com Google Drive via rclone
  # Requires rclone remote named "cfoods-oleg" configured via `rclone config`
  systemd.user.services.rclone-cfoods-oleg = {
    Unit = {
      Description = "rclone mount: cfoods oleg Google Drive";
      After = [ "network-online.target" ];
      Wants = [ "network-online.target" ];
    };
    Service = {
      Type = "notify";
      ExecStart = "${pkgs.rclone}/bin/rclone mount cfoods-oleg: %h/cfoods/mnt/oleg --vfs-cache-mode writes --vfs-cache-max-size 1G";
      ExecStop = "${pkgs.fuse3}/bin/fusermount3 -u %h/cfoods/mnt/oleg";
      Restart = "on-failure";
      RestartSec = "10s";
      Environment = "PATH=/run/wrappers/bin:${pkgs.fuse3}/bin:$PATH";
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };

  systemd.user.services.rclone-cfoods-shared = {
    Unit = {
      Description = "rclone mount: cfoods shared Google Drive";
      After = [ "network-online.target" ];
      Wants = [ "network-online.target" ];
    };
    Service = {
      Type = "notify";
      ExecStart = "${pkgs.rclone}/bin/rclone mount cfoods-shared: %h/cfoods/mnt/shared --vfs-cache-mode writes --vfs-cache-max-size 1G";
      ExecStop = "${pkgs.fuse3}/bin/fusermount3 -u %h/cfoods/mnt/shared";
      Restart = "on-failure";
      RestartSec = "10s";
      Environment = "PATH=/run/wrappers/bin:${pkgs.fuse3}/bin:$PATH";
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };
}
