# Music with a MIDI keyboard (an Arturia MiniLab 3). Surge XT is a synthesizer, to play. Piano Booster teaches: it shows
# the notes and waits for the right ones, with a beginner course that it puts in ~/Music.
{
  nixos.pc =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        pianobooster
        unzip # Piano Booster unpacks its course with it, on the first start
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

      # Where Piano Booster looks for its sounds: without them it is silent.
      systemd.tmpfiles.rules = [
        "L+ /usr/share/soundfonts/FluidR3_GM.sf2 - - - - ${pkgs.soundfont-fluid}/share/soundfonts/FluidR3_GM2-2.sf2"
      ];
    };
}
