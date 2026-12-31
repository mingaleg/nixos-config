{ config, lib, pkgs, mingadocs, layout, ... }:

# mingadocs (github:mingaleg/mingadocs): scans paper documents on the office
# printer's scanner, files them as PDFs, and prints their ARN labels. Served as
# http://docs.ronove by ./web; the app itself has no login, so nginx
# only lets the LAN and VPN in.

let
  printer = layout.machines.officeprinter.interfaces.wlan.ip;
  scannerUrl = "https://officeprinter.${layout.domain}:443";

  # SANE's config with the scanner declared in escl.conf, so `scanimage -L`
  # (mingadocs' device list) shows it without mDNS discovery - there's no
  # Avahi on ronove. No model name after the URL: with a host name instead of
  # an IP, sane-backends 1.4.0 then fails to list the device at all.
  saneConfig = pkgs.runCommand "mingadocs-sane-config" { } ''
    cp -r ${pkgs.sane-backends}/etc/sane.d $out
    chmod -R u+w $out
    echo "device ${scannerUrl}" >> $out/escl.conf
  '';
in
{
  imports = [ mingadocs.nixosModules.default ];

  age.secrets.mingadocs-secret-key.file = ../../secrets/mingadocs-secret-key.age;

  services.mingadocs = {
    enable = true;
    # Scans and PDFs on the big disk; the SQLite DB stays on the system SSD.
    mediaDir = "/mnt/pegasus/mingadocs";
    allowedHosts = [ "docs.ronove" "docs.ronove.${layout.domain}" ];
    secretKeyFile = config.age.secrets.mingadocs-secret-key.path;
  };

  # nginx serves the documents straight from disk; mingaleg reads them over
  # the pegasus Samba share. Both only through the group's read bits.
  users.users.nginx.extraGroups = [ "mingadocs" ];
  users.users.mingaleg.extraGroups = [ "mingadocs" ];

  # Label printing. Local-only CUPS with one queue; the name is what mingadocs'
  # print settings refer to. HPLIP's hpcups drives it (no proprietary plugin
  # needed for this model). cups-filters' generic driverless PWG raster PPD
  # didn't work: the printer accepted those jobs over IPP and then dropped
  # them unprinted. Not model "everywhere" either: that builds the PPD by
  # querying the printer, so every deploy while it's off or asleep would fail
  # ensure-printers.
  services.printing.enable = true;
  services.printing.drivers = [ pkgs.hplip ];
  # cups-filters' texttopdf asks fontconfig for "monospace"; with no fonts on
  # the system, plain-text jobs come out as blank pages.
  fonts.packages = [ pkgs.dejavu_fonts ];
  # mingadocs probes (and caches for an hour) the printer list when it starts;
  # make sure the queue exists by then.
  systemd.services.mingadocs.after = [ "ensure-printers.service" ];
  hardware.printers.ensurePrinters = [
    {
      name = "OfficePrinter";
      description = "HP LaserJet MFP M232";
      deviceUri = "ipp://${printer}/ipp/print";
      model = "HP/hp-laserjet_mfp_m232-m237.ppd.gz";
      ppdOptions.PageSize = "A4";
    }
  ];

  # Scanning goes through SANE's built-in eSCL backend; the device mingadocs
  # has stored is escl:${scannerUrl}.
  hardware.sane.enable = true;
  systemd.services.mingadocs.environment.SANE_CONFIG_DIR = "${saneConfig}";

  # No login of its own, and it serves personal documents.
  webSites.docs = {
    title = "Documents";
    about = "Scanned papers and their labels";
    position = 40;
    proxyTo = config.services.mingadocs.listen;
    # A scan request can wait on the scanner for a while.
    proxyConfig = ''
      proxy_read_timeout 300s;
    '';
    # With DEBUG off the app serves neither of these itself.
    locations."/static/".alias = "${config.services.mingadocs.staticDir}/";
    locations."/media/".alias = "${config.services.mingadocs.mediaDir}/";
  };
}
