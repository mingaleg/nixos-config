{ ... }:

# The fleet-wide key that decrypts secrets/. It is copied over by hand when a
# host is installed; until then its secrets, and what needs them, fail.

{
  age.identityPaths = [ "/root/.ssh/agenix-hosts" ];
}
