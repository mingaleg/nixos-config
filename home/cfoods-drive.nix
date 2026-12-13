# consensusfoods Google Drives, mounted under ~/cfoods/mnt via rclone.
{ ... }:

{
  imports = [ ./rclone.nix ];

  rcloneMounts = {
    # oleg@consensusfoods.com's own Drive
    cfoods-oleg = {
      mountPoint = "cfoods/mnt/oleg";
      description = "cfoods oleg Google Drive";
    };
    cfoods-shared = {
      mountPoint = "cfoods/mnt/shared";
      description = "cfoods shared Google Drive";
    };
  };
}
