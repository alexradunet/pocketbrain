# Nothing gets in but answers, ping and what a feature opens: SSH on the server (ssh.nix), mDNS on a PC.
{
  nixos.base.networking.nftables.enable = true;
  nixos.pc.networking.firewall.allowedUDPPorts = [ 5353 ]; # mDNS: printers and devices nearby
}
