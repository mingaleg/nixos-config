# Personal (mingalev) Google Drive, mounted at ~/gdrive via rclone.
{ ... }:

{
  imports = [ ./. ];

  rcloneMounts.gdrive-oleg = {
    mountPoint = "gdrive";
    description = "mingalev oleg Google Drive";
  };
}
