# Music with a MIDI keyboard (an Arturia MiniLab 3). Surge XT is a synthesizer, to play. Two programs teach: in Neothesia
# the notes of a song fall onto a keyboard, and Piano Booster shows them as sheet music, with a beginner course that it
# puts in ~/Music.
{
  nixos.pc =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        neothesia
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
