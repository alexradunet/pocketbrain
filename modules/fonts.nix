{
  nixos.pc =
    { pkgs, ... }:
    {
      fonts.packages = with pkgs; [
        dejavu_fonts
        nerd-fonts.jetbrains-mono # the terminal's, with icons
        noto-fonts-color-emoji
      ];
    };
}
