# Both machines, started together in VMs, doing what matters: logins, the vault, Sway, the tools.
#   nix build -L .#machines-test
{ config, ... }:
let
  inherit (config) hosts nixos;
  inherit (config.fleet) user;
in
{
  perSystem =
    { pkgs, ... }:
    let
      # Keys that nixpkgs publishes for tests, in place of the real ones.
      inherit (import "${pkgs.path}/nixos/tests/ssh-keys.nix" pkgs)
        snakeOilEd25519PrivateKey
        snakeOilEd25519PublicKey
        ;
      shell = pkgs.writeScriptBin "vault-git-shell" (builtins.readFile ./vault/vault-git-shell);
    in
    {
      packages.machines-test = pkgs.testers.runNixOSTest {
        name = "machines";
        node.pkgsReadOnly = false;

        nodes.server = {
          imports = [
            nixos.base
            hosts.server
          ];
          nixpkgs.hostPlatform = "x86_64-linux";
          users.users.${user}.openssh.authorizedKeys.keys = [ snakeOilEd25519PublicKey ];
          # eth1 is the network between the two, with an address from the test.
          systemd.network.networks."10-ethernet".matchConfig.Name = "eth0";
          # The laptop makes its vault key in the test, so the server cannot know it beforehand.
          environment.systemPackages = [ shell ];
          services.openssh.authorizedKeysFiles = [ "/etc/ssh/test-keys" ];
        };
        nodes.laptop = {
          imports = [
            nixos.base
            hosts.laptop
          ];
          nixpkgs.hostPlatform = "x86_64-linux";
          users.users.${user}.password = "test";
          virtualisation = {
            memorySize = 2048;
            qemu.options = [ "-vga none -device virtio-gpu-pci" ];
          };
        };

        testScript = ''
          def user(machine, command):
              return machine.succeed(f"su - ${user} -c '{command}'")

          start_all()
          server.wait_for_unit("sshd.service")
          laptop.wait_for_unit("multi-user.target")

          with subtest("only a key gets in, and never root"):
              laptop.succeed("install -d -m 700 -o ${user} -g users /home/${user}/.ssh")
              laptop.succeed("install -m 600 -o ${user} ${snakeOilEd25519PrivateKey} /home/${user}/.ssh/id_ed25519")
              ssh = "ssh -o StrictHostKeyChecking=accept-new -o BatchMode=yes"
              assert "wheel" in user(laptop, f"{ssh} ${user}@server id")
              user(laptop, f"{ssh} ${user}@server sudo -n true")
              laptop.fail(f"su - ${user} -c '{ssh} root@server true'")
              refused = laptop.fail(f"su - ${user} -c '{ssh} -o PubkeyAuthentication=no ${user}@server true 2>&1'")
              assert "(publickey)" in refused, refused

          with subtest("the firewall"):
              server.succeed("nc -l 8080 >/dev/null 2>&1 &")
              laptop.fail("nc -z -w 3 server 8080")
              server.fail("nc -z -w 3 laptop 22")

          with subtest("the vault, through a key that can do nothing else"):
              user(server, "cd Vault && git init -q -b main && echo hello > note.md")
              user(server, "vault-sync serve")
              key = user(laptop, "vault-sync key 2>/dev/null").strip()
              server.succeed(
                  f"echo 'restrict,command=\"${shell}/bin/vault-git-shell\" {key}' > /etc/ssh/test-keys"
              )
              laptop.fail("su - ${user} -c 'ssh -i .ssh/vault -o IdentitiesOnly=yes -o BatchMode=yes ${user}@server id'")
              user(laptop, "vault-sync join ${user}@server")
              assert "hello" in user(laptop, "cat Vault/note.md")
              user(laptop, "echo from-the-laptop > Vault/second.md")
              laptop.succeed("systemctl start vault-sync.service")
              server.succeed("systemctl start vault-sync.service")
              assert "from-the-laptop" in user(server, "cat Vault/second.md")

          with subtest("the tools"):
              for machine in server, laptop:
                  print(user(machine, "fleet-status"))
                  user(machine, "fleet-check")
                  user(machine, "inbox")
                  user(machine, "tmux new -d -s main && sleep 2 && tmux list-sessions && cat .ssh/config")
                  user(machine, "hx --version && claude --version && jq --version")
                  user(machine, "test -e Vault/skills/fleet/SKILL.md && test -e Vault/skills/fleet/machine.md")
                  machine.succeed("jq . /etc/fleet/access.json")
                  assert "0 loaded" in machine.succeed("systemctl --failed")

          with subtest("fleet-pull waits while the machine runs something that is not on main"):
              server.succeed("git init -q -b main /srv/fleet && cd /srv/fleet && git -c user.name=t -c user.email=t@t commit -q --allow-empty -m test")
              server.succeed("git config --global url./srv/fleet.insteadOf https://github.com/${config.fleet.repo}.git")
              print(server.succeed("systemctl start fleet-pull.service; journalctl -u fleet-pull -o cat"))
              server.succeed("grep \"the machine runs\" /var/lib/fleet/held")
              assert "fleet-pull waits" in user(server, "inbox")

          with subtest("a login on the laptop's first console becomes Sway"):
              laptop.wait_until_tty_matches("1", "login: ")
              laptop.send_chars("${user}\n")
              laptop.wait_until_tty_matches("1", "Password: ")
              laptop.send_chars("test\n")
              laptop.wait_for_file("/run/user/1000/wayland-1")
              laptop.wait_until_succeeds("pgrep -u ${user} bar-status && pgrep -u ${user} swayidle")
              laptop.send_key("meta_l-ret")
              laptop.wait_until_succeeds("pgrep -u ${user} -x foot")
              laptop.sleep(4)
              laptop.send_chars("tmux\n")
              laptop.sleep(4)
              laptop.screenshot("sway")
              print(laptop.succeed("cat /home/${user}/.sway.log"))
        '';
      };
    };
}
