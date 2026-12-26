# Music with a MIDI keyboard (an Arturia MiniLab 3): Surge XT, a synthesizer.
{
  nixos.pc =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        surge-xt
        (makeDesktopItem {
          name = "surge-xt";
          desktopName = "Surge XT";
          comment = "Synthesizer";
          exec = ''"Surge XT"'';
          categories = [
            "AudioVideo"
            "Audio"
            "Midi"
          ];
        })
      ];
    };
}
