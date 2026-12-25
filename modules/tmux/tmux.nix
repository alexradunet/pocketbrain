# tmux, the same everywhere, with sessions that survive a restart. `pane` lets an AI read and fill other
# panes, `clip` copies to the clipboard of the machine you sit at.
{
  nixos.base =
    { pkgs, ... }:
    {
      environment = {
        systemPackages = [
          pkgs.tmux
          (pkgs.writeScriptBin "clip" (builtins.readFile ./clip))
          (pkgs.writeScriptBin "pane" (builtins.readFile ./pane))
          (pkgs.writeScriptBin "tmux-persist" (builtins.readFile ./tmux-persist))
        ];
        etc."tmux.conf".source = ./tmux.conf;
        etc."tmux-resurrect".source =
          let
            plugin = pkgs.tmuxPlugins.resurrect.overrideAttrs (old: {
              patches = (old.patches or [ ]) ++ [ ./pane-titles.patch ]; # panes without a title (PR 583)
            });
          in
          "${plugin}/share/tmux-plugins/resurrect";
      };
    };
}
