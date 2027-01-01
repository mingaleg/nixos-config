let
  domain = "home.mingalev.net";
  networkPrefix = "172.26.249";
  vpnNetworkPrefix = "10.100.0";

  ip = suffix: "${networkPrefix}.${toString suffix}";
  vpnIp = suffix: "${vpnNetworkPrefix}.${toString suffix}";

  network = {
    prefixLength = 24;
    cidr = "${networkPrefix}.0/24";
    netmask = "255.255.255.0";
    defaultGateway = ip 254;
    dhcp = {
      start = ip 180;
      end = ip 249;
      leaseTime = "7h";
    };
  };

  # WireGuard through vps. Clients are the machines below with a `vpn` block;
  # they connect to `server` on `port`. ronove links the home network to them
  # over `tunnel`, a second interface on the same server.
  vpn = {
    prefixLength = 24;
    cidr = "${vpnNetworkPrefix}.0/24";
    gateway = vpnIp 1; # vps
    server = {
      host = "home-gw.mingalev.net";
      publicKey = "TnZpPk/diUblm/aQG/dm9yqFPCnfjQrZ/g5xwoAcChU=";
    };
    port = 51820;
    mtu = 1380;
    tunnel = {
      cidr = "10.200.0.0/24";
      prefixLength = 24;
      vps = "10.200.0.1";
      ronove = "10.200.0.2";
      port = 51821;
    };
  };

  # `primary = true` marks which interface a multi-homed machine's bare name
  # points at; every interface is additionally addressable as <host>-<iface>.
  # Machines with a single interface don't need it. See modules/hosts-file.nix.
  machines = {
    mingapred = {
      interfaces = {
        wlan = {
          ip = ip 1;
          mac = "28:d0:ea:c9:d0:a1";
        };
        eth = { # usb dongle
          ip = ip 2;
          mac = "6c:1f:f7:19:86:5d";
        };
        kvm = { # via the KVM switch's USB ethernet
          ip = ip 3;
          mac = "00:e0:4c:06:44:b8";
          primary = true;
        };
      };
    };

    mingamac = {
      interfaces.wlan = {
        ip = ip 10;
        mac = "f4:5c:89:8a:82:8f";
      };
    };
    mingamini = {
      interfaces.wlan = {
        ip = ip 11;
        mac = "f4:7b:09:f7:f0:1c";
        primary = true;
      };
      interfaces.eth = {
        ip = ip 12;
        mac = "06:e0:4c:6a:00:04";
      };
      vpn = {
        ip = vpnIp 80;
        publicKey = "TpXIsf+dtUrSj9zI9+yYs35C/k4lTmzJwbYaIIw9WBY=";
      };
    };

    x1c-oleg = {
      interfaces.eth = {
        ip = ip 20;
        mac = "a8:72:4d:32:4d:6c";
      };
      interfaces.kvm = { # via the KVM switch's USB ethernet
        ip = ip 21;
        mac = "00:e0:4c:03:35:b8";
        primary = true;
      };
      vpn = {
        ip = vpnIp 13;
        publicKey = "WC5bXBbQNX1XQTdQMSxto7t7w5kzI06J/TQ+QdNqsCA=";
      };
    };

    pixel10 = {
      interfaces.wlan = {
        ip = ip 50;
        mac = "b0:d5:fb:b7:b9:22";
      };
      vpn = {
        ip = vpnIp 10;
        publicKey = "WzQNq6q9JlWsTz7L1ejHHII1SFoHYhQAy/XNahwKClU=";
      };
    };

    chromecast-ultra = {
      interfaces.wlan = {
        ip = ip 159;
        mac = "00:f6:20:79:3d:4f";
      };
    };

    # HP LaserJet MFP M232: mingadocs' scanner and label printer. mingadocs
    # reaches it by name (escl:https://officeprinter.home.mingalev.net:443).
    officeprinter = {
      interfaces.wlan = {
        ip = ip 30;
        mac = "3c:0a:f3:39:9b:0e";
      };
    };

    # Google dLight desk lamp (ESP32, 2.4 GHz only), controlled locally from
    # ronove with `dlight` - see hosts/ronove/dlight.
    dlight = {
      interfaces.wlan = {
        ip = ip 40;
        mac = "50:d2:13:03:1f:2a";
      };
    };

    keenetic = {
      interfaces.eth = {
        ip = ip 252;
        mac = "e4:18:6b:28:a0:70";
      };
    };
    ronove = {
      interfaces.eth = {
        ip = ip 253;
        mac = "64:00:6a:38:f1:37";
      };
    };
    linksys = {
      interfaces.eth = {
        ip = ip 254;
        mac = "80:69:1a:d7:62:fc";
      };
    };

    # This one is special -- it lives in its own network shared with ronove
    # Does not need DHCP, but we still define the host for DNS.
    modem = {
      interfaces.usb = {
        ip = "192.168.8.1";
      };
    };

    # Roamers
    igor = {
      vpn = {
        ip = vpnIp 11;
        publicKey = "oOkMYPF/12FDQOPcCLWYrW+vCXkivl5LNzqax1U2YE8=";
      };
    };
    tanya = {
      vpn = {
        ip = vpnIp 12;
        publicKey = "QV2Bdze5tUj5Q0JFU4FZeG6RE1G5EaGbx3jFaJCvElg=";
      };
    };

    # Ex-pi, living at Igor and Tanya's house. It dials out to vps, so it only
    # has a VPN address here - whatever LAN it sits on isn't ours to reserve.
    foreign-agent = {
      vpn = {
        ip = vpnIp 33;
        publicKey = "W13QNPEjrS0qzNSUHQO2mZ9csIkBVyFzT8dl/UT0FDg=";
      };
    };
  };

in {
  inherit domain network vpn machines;
}
