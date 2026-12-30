{ hilink-inbox, ... }:

# hilink-inbox (github:mingaleg/hilink-inbox): keeps the SMS from the HiLink
# modem, which only holds 500, and shows and sends them on a page and in
# Telegram. Served as http://modem.ronove by web-proxy.nix. The password and
# Telegram are set up on the page and live in /var/lib/hilink-inbox.
#
# Only one instance may talk to the modem or use that Telegram bot.

let
  layout = import ../../home-network/layout.nix;
in
{
  imports = [ hilink-inbox.nixosModules.default ];

  services.hilink-inbox = {
    enable = true;
    modemUrl = "http://${layout.machines.modem.interfaces.usb.ip}/";
  };
}
