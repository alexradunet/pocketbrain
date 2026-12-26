# Both machines, started together in VMs, doing what matters: logins, the vault, niri, the tools.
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
                  user(machine, "zmx run main -d echo from-the-session && sleep 2 && pane read main | grep -x from-the-session && cat .ssh/config")
                  user(machine, "zmx run ends -d true && sleep 2 && zmx kill ends && sleep 3")
                  machine.fail("coredumpctl list zmx") # it crashed whenever a session ended
                  user(machine, "hx --version && yazi --version && claude --version && jq --version && barec --version")
                  user(machine, "test -e Vault/skills/fleet/SKILL.md && test -e Vault/skills/fleet/machine.md")
                  machine.succeed("jq . /etc/fleet/access.json")
                  assert "0 loaded" in machine.succeed("systemctl --failed")

          with subtest("Termux, with the vault"):
              server.succeed("termux-config > /tmp/setup && chmod 644 /tmp/setup")
              laptop.succeed("mkdir -p /tmp/termux/usr/bin /tmp/termux/home && printf '#!/bin/sh\\n' > /tmp/termux/usr/bin/dpkg && chmod +x /tmp/termux/usr/bin/dpkg && chown -R ${user} /tmp/termux")
              user(laptop, f"{ssh} ${user}@server cat /tmp/setup > /tmp/termux/setup")
              termux = "env HOME=/tmp/termux/home PREFIX=/tmp/termux/usr PATH=/tmp/termux/usr/bin:$PATH"
              user(laptop, f"{termux} sh /tmp/termux/setup")
              user(laptop, "grep catppuccin /tmp/termux/home/.config/helix/config.toml && test -x /tmp/termux/usr/bin/fleet-apply")
              key = user(laptop, f"{termux} vault-sync key 2>/dev/null").strip()
              assert key.endswith("vault@tablet"), key
              server.succeed(
                  f"echo 'restrict,command=\"${shell}/bin/vault-git-shell\" {key}' >> /etc/ssh/test-keys"
              )
              user(laptop, f"{termux} vault-sync join ${user}@server")
              user(laptop, f"echo from-the-tablet > /tmp/termux/home/Vault/third.md && {termux} vault-sync")
              server.succeed("systemctl start vault-sync.service")
              assert "from-the-tablet" in user(server, "cat Vault/third.md")

          with subtest("fleet-pull waits while the machine runs something that is not on main"):
              server.succeed("git init -q -b main /srv/fleet && cd /srv/fleet && git -c user.name=t -c user.email=t@t commit -q --allow-empty -m test")
              server.succeed("git config --global url./srv/fleet.insteadOf https://github.com/${config.fleet.repo}.git")
              print(server.succeed("systemctl start fleet-pull.service; journalctl -u fleet-pull -o cat"))
              server.succeed("grep \"the machine runs\" /var/lib/fleet/held")
              assert "fleet-pull waits" in user(server, "inbox")

          with subtest("a login on the laptop's first console becomes niri"):
              laptop.wait_until_tty_matches("1", "login: ")
              laptop.send_chars("${user}\n")
              laptop.wait_until_tty_matches("1", "Password: ")
              laptop.send_chars("test\n")
              laptop.wait_for_file("/run/user/1000/wayland-1")
              laptop.wait_until_succeeds("pgrep -u ${user} waybar && pgrep -u ${user} swayidle")
              laptop.sleep(4)
              laptop.send_key("meta_l-ret")
              laptop.wait_for_file("/home/${user}/.local/state/term/last") # foot itself ends at once without a screen
              laptop.succeed("systemctl --user -M ${user}@ is-active niri waybar swayidle")

          # On a console niri wants a real GPU, so above it has no screen. Inside another compositor it draws without one.
          with subtest("an agent can read, type and see on niri"):
              def screen(command, display="wayland-2"):
                  return user(laptop, f"export XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY={display} NIRI_SOCKET=$(ls /run/user/1000/niri.{display}.*.sock); {command}")

              screen(
                  "systemd-run --user --unit=nested -E WLR_BACKENDS=headless -E WLR_RENDERER=pixman -E WLR_LIBINPUT_NO_DEVICES=1 ${pkgs.cage}/bin/cage -- niri",
                  "wayland-1",
              )
              laptop.wait_for_file("/run/user/1000/wayland-2")
              laptop.sleep(4)
              screen("niri msg action spawn -- waybar")
              screen("niri msg action spawn -- foot")
              laptop.sleep(6)
              windows = screen("niri msg --json windows")
              assert "\"foot\"" in windows, windows
              screen("wtype \"touch typed\" -k Return")
              laptop.wait_for_file("/home/${user}/typed")
              # Terminals of `term`, here and on the server, read and filled by `pane`; closing one leaves it running.
              for app, args in ("foot.t2", ""), ("foot.server.laptop-3", "server"):
                  screen(f"term {args}")
                  laptop.wait_until_succeeds(f"pgrep -u ${user} -f \"^foot -a {app} \"")
                  laptop.sleep(4)
                  assert "beside" in screen("pane")
                  screen("echo \"echo pasted-$((40+2))\" | pane paste")
                  assert "pasted-42" in screen("pane read")
              screen("niri msg action close-window")
              server.wait_until_succeeds("su - ${user} -c 'XDG_RUNTIME_DIR=/run/user/1000 zmx ls | grep laptop-3 | grep -q clients=0'")
              screen("term server --back")
              server.wait_until_succeeds("su - ${user} -c 'XDG_RUNTIME_DIR=/run/user/1000 zmx ls | grep laptop-3 | grep -q clients=1'")
              screen("barec-window")
              laptop.wait_until_succeeds("su - ${user} -c 'XDG_RUNTIME_DIR=/run/user/1000 zmx ls | grep name=barec | grep -q clients=1'")
              screen("niri msg action spawn -- foot -a yazi yazi")
              laptop.wait_until_succeeds("pgrep -u ${user} -x \"yazi|.yazi-wrapped\"")
              for program, app in ("nmgui", "com.network.manager"), ("blueman-manager", "blueman-manager"):
                  screen(f"niri msg action spawn -- {program}")
                  laptop.wait_until_succeeds(f"su - ${user} -c 'NIRI_SOCKET=$(ls /run/user/1000/niri.wayland-2.*.sock) niri msg --json windows' | grep -F {app}")
              screen("wlrctl pointer move 10 10")
              screen("niri msg action screenshot-window --path /tmp/window.png")
              laptop.wait_for_file("/tmp/window.png")
              screen("niri msg action spawn -- fuzzel")
              laptop.sleep(3)
              screen("grim /tmp/niri.png")
              laptop.copy_from_machine("/tmp/niri.png")
              laptop.copy_from_machine("/tmp/window.png")
        '';
      };
    };
}
