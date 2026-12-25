# Helix (`hx`), the editor everywhere. Learn it: hx --tutor
{
  nixos.base.environment.variables = {
    EDITOR = "hx";
    VISUAL = "hx";
  };

  home.base.programs.helix = {
    enable = true;
    settings = {
      theme = "catppuccin_mocha"; # the palette of niri and foot
      editor = {
        true-color = true; # the terminals used over SSH have it, but don't always announce it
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
