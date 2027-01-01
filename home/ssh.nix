{ config, lib, layout, ... }:

{
  options.githubKey = lib.mkOption {
    type = lib.types.str;
    example = "mingaleg-masterkey";
    description = "The key in ~/.ssh to use with GitHub.";
  };

  config.programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    # Blocks are ordered by attribute name; `header` keeps those names stable
    # while the Host patterns themselves stay free-form.
    settings = {
      "home-canonicalize" = {
        header = "Host * !*.* !localhost";
        CanonicalDomains = layout.domain;
        CanonicalizeHostname = true;
        CanonicalizeFallbackLocal = false;
      };
      "home-identity" = {
        header = "Host *.${layout.domain}";
        IdentityFile = "~/.ssh/mingaleg-masterkey";
        IdentitiesOnly = true;
        AddressFamily = "inet";
      };
      "github" = {
        header = "Host github.com";
        IdentityFile = "~/.ssh/${config.githubKey}";
      };
      "home-gw" = {
        HostName = layout.vpn.server.host;
        IdentityFile = "~/.ssh/mingaleg-masterkey";
        IdentitiesOnly = true;
      };
    };
  };
}
