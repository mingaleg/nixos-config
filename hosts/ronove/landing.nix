{ config, lib, pkgs, ... }:

# http://ronove: links to everything ronove serves. Names nobody claims (a typo
# in <service>.ronove) are redirected here.

let
  layout = import ../../home-network/layout.nix;
  ip = layout.machines.ronove.interfaces.eth.ip;
  port = lib.last (lib.splitString ":" config.pihole.webBackend);

  # <name>.ronove, in the order shown.
  services = [
    { name = "pi"; title = "Pi-hole"; about = "DNS, DHCP and ad blocking"; }
    { name = "fleet-deployer"; title = "Fleet deployer"; about = "What each host runs, and deploys"; }
    { name = "nix-strays"; title = "Nix strays"; about = "Packages used but not configured"; }
    { name = "docs"; title = "Documents"; about = "Scanned papers and their labels"; }
    { name = "modem"; title = "SMS"; about = "Text messages on the modem's number"; }
    { name = "tg-replay"; title = "Telegram replay"; about = "Reposts from an old Telegram channel"; }
    { name = "dlight"; title = "dLight"; about = "The office lamp"; }
    { name = "pegasus"; title = "Pegasus files"; about = "Public files on the big disk"; }
  ];

  item = s: ''
    <li><a href="http://${s.name}.ronove/">
      <strong>${lib.escapeXML s.title}</strong>
      <span>${lib.escapeXML s.about}</span>
      <small>${s.name}.ronove</small>
    </a></li>'';

  page = pkgs.writeTextDir "index.html" ''
    <!doctype html>
    <html lang="en">
    <head>
      <meta charset="utf-8">
      <meta name="viewport" content="width=device-width, initial-scale=1">
      <title>ronove</title>
      <style>
        :root { --bg: #f4f6f5; --card: #fff; --text: #17201d; --muted: #5d6a65; --line: #dde3e0; --accent: #1f6f5c; color-scheme: light dark; }
        @media (prefers-color-scheme: dark) {
          :root { --bg: #101513; --card: #171e1b; --text: #e3ebe7; --muted: #93a29c; --line: #2a3430; --accent: #4fb596; }
        }
        body { margin: 0; background: var(--bg); color: var(--text); font: 16px/1.45 system-ui, "Segoe UI", Roboto, sans-serif; }
        main { max-width: 920px; margin: 0 auto; padding: 40px 16px; }
        h1 { margin: 0 0 20px; font-size: 26px; }
        ul { list-style: none; margin: 0; padding: 0; display: grid; gap: 12px; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); }
        li a { display: grid; gap: 4px; align-content: start; height: 100%; box-sizing: border-box; padding: 16px; color: inherit; text-decoration: none; background: var(--card); border: 1px solid var(--line); border-radius: 8px; }
        li a:hover { border-color: var(--accent); }
        a:focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
        span { color: var(--muted); font-size: 14px; }
        p { margin: 24px 0 0; color: var(--muted); font-size: 14px; }
        p a { color: var(--accent); }
        small { color: var(--accent); font-size: 13px; }
      </style>
    </head>
    <body>
      <main>
        <h1>ronove</h1>
        <ul>
    ${lib.concatMapStringsSep "\n" item services}
        </ul>
        <p>If DNS is down, Pi-hole is also at <a href="http://${ip}:${port}/">${ip}:${port}</a>.</p>
      </main>
    </body>
    </html>
  '';

  listed = map (s: "${s.name}.ronove") services;
  served = lib.filter (lib.hasSuffix ".ronove") (lib.attrNames config.services.nginx.virtualHosts);
in
{
  services.nginx.virtualHosts."landing" = {
    serverName = "ronove";
    # The bare IP too, without a redirect: it should work when DNS doesn't.
    serverAliases = [ "ronove.${layout.domain}" ip ];
    locations."= /" = {
      root = page;
      tryFiles = "/index.html =404";
      # Files from the Nix store are dated 1970, so browsers would cache them
      # for years.
      extraConfig = ''
        add_header Cache-Control no-cache;
      '';
    };
    locations."/".return = "302 http://ronove/";
    # Pi-hole lived here until 2026-12.
    locations."/admin".return = "302 http://pi.ronove/";
    locations."= /login".return = "302 http://pi.ronove/login";
  };

  # 302, not 301: browsers remember a 301, and the name may be taken later.
  services.nginx.virtualHosts."unclaimed-names" = {
    default = true;
    serverName = "_";
    locations."/".return = "302 http://ronove/";
  };

  assertions = [
    {
      assertion = lib.sort lib.lessThan listed == lib.sort lib.lessThan served;
      message =
        "hosts/ronove/landing.nix must list exactly the *.ronove sites nginx serves."
        + " Not listed: ${toString (lib.subtractLists listed served)}."
        + " Listed but not served: ${toString (lib.subtractLists served listed)}.";
    }
  ];
}
