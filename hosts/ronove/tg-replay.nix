{ config, tg-replay, ... }:

# tg-replay (github:mingaleg/tg-replay): ranks an old Telegram channel's posts
# and reposts the best ones on a schedule. Served as http://tg-replay.ronove by
# ./web, LAN and VPN only. Everything it knows - credentials, the
# Telegram session, channels, the schedule - lives in /var/lib/tg-replay and is
# set up on its own settings page.
#
# Only one instance may ever use that data: two would share one Telegram
# session (which Telegram may revoke) and both would post.
{
  imports = [ tg-replay.nixosModules.default ];

  services.tg-replay.enable = true;

  # Has its own login, but holds a full Telegram login: no further than the LAN
  # and VPN.
  webSites.tg-replay = {
    title = "Telegram replay";
    about = "Reposts from an old Telegram channel";
    position = 60;
    proxyTo = config.services.tg-replay.listen;
    # Pulls and their progress can run long.
    proxyConfig = ''
      proxy_read_timeout 300s;
    '';
  };
}
