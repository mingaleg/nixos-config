vps
===

A small Google Cloud VM: the WireGuard relay into the home network, the Mumble server, and a web
terminal. Everything about it is in `hosts/vps`, except what Google keeps (below). Everyday deploys
go through ronove's fleet-deployer (see fleet-deployer.md).

Rebuilding it from scratch
---

Not tried end to end yet: correct these steps when you use them.

What Google keeps, in project `mingaleg`:

| | |
|---|---|
| VM | `vps`, type `e2-micro`, zone `europe-west2-a`, 10 GB disk |
| Address | `vps-static-ip`, reserved; `home-gw.mingalev.net` points at it |
| Network tags | `wireguard-vps`, `vps-murmur`, `http-server`, `https-server` |

The tags are what open the ports in Google's firewall: 22, 80, 443, 64738 (TCP and UDP), and
51820-51821 (UDP). Keep the address and the tags, and no client needs to change: the WireGuard keys
come from `secrets/`.

1. Build the disk image. It already has the user `mingaleg`, the SSH key and passwordless sudo.
   ```
   nix build .#nixosConfigurations.vps.config.system.build.googleComputeImage
   ls result/
   ```
2. Upload the `.raw.tar.gz` and make a Google image from it. An image name can be used only once.
   ```
   gcloud storage cp result/*.raw.tar.gz gs://nixos-images-mingaleg/vps.raw.tar.gz
   gcloud compute images create nixos-vps-YYYYMMDD --project mingaleg \
     --source-uri gs://nixos-images-mingaleg/vps.raw.tar.gz
   ```
3. Create the VM. If the old one still exists, it holds the address and the name: take the address
   off it first, and give the new one another name.
   ```
   gcloud compute instances create vps --project mingaleg --zone europe-west2-a \
     --machine-type e2-micro --image nixos-vps-YYYYMMDD --boot-disk-size 10GB \
     --address vps-static-ip \
     --tags wireguard-vps,vps-murmur,http-server,https-server
   ```
4. Forget the old VM's host key, and log in.
   ```
   ssh-keygen -R home-gw.mingalev.net
   ssh home-gw
   ```
5. Copy over the key that decrypts `secrets/`, from a host that has it, and reboot. Until then
   WireGuard, Mumble and the web terminal don't work.
   ```
   sudo cat /root/.ssh/agenix-hosts |
     ssh home-gw 'sudo install -D -m 600 /dev/stdin /root/.ssh/agenix-hosts'
   ssh home-gw sudo reboot
   ```
6. Let ronove deploy to it again: put the new host key in `programs.ssh.knownHosts.vps` in
   `hosts/ronove/fleet-deployer.nix`, push, and deploy ronove, then vps.
   ```
   ssh home-gw cat /etc/ssh/ssh_host_ed25519_key.pub
   ```
7. Check it: from outside the home network, connect the VPN and open something at home; then
   connect to Mumble and open https://home-gw.mingalev.net.

Not carried over: Mumble's registered users and channels (`/var/lib/murmur`), which aren't backed
up. The HTTPS certificate is requested again by itself.
