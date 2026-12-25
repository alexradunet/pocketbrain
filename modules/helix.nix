# Helix (`hx`), the editor everywhere. Learn it: hx --tutor
{
  nixos.base.environment.variables = {
    EDITOR = "hx";
    VISUAL = "hx";
  };

  home.base.programs.helix = {
    enable = true;
    settings = {
      theme = "catppuccin_mocha"; # the palette tmux uses
      editor = {
        true-color = true; # the terminals used over SSH have it, but don't always announce it
        # Space y / Space p use tmux buffers, like `clip`; tmux passes copies on to the SSH client.
        clipboard-provider = "tmux";
        bufferline = "multiple";
        line-number = "relative";
        color-modes = true;
        cursor-shape = {
          insert = "bar";
          select = "underline";
        };
        indent-guides.render = true;
      };
    };
  };
}
