{ config, hilink-inbox, layout, ... }:

# hilink-inbox (github:mingaleg/hilink-inbox): keeps the SMS from the HiLink
# modem, which only holds 500, and shows and sends them on a page and in
# Telegram. Served as http://modem.ronove by ../web. The password and
# Telegram are set up on the page and live in /var/lib/hilink-inbox.
#
# Only one instance may talk to the modem or use that Telegram bot.

{
  imports = [ hilink-inbox.nixosModules.default ];

  services.hilink-inbox = {
    enable = true;
    modemUrl = "http://${layout.machines.modem.interfaces.usb.ip}/";
  };

  # Has its own login, but shows login codes sent by SMS and can send from that
  # number: no further than the LAN and VPN.
  webSites.modem = {
    title = "SMS";
    about = "Text messages on the modem's number";
    position = 50;
    proxyTo = config.services.hilink-inbox.listen;
  };
}
