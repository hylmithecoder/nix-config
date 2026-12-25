{ inputs, system }:

final: prev: {
  wf-recorder = prev.wf-recorder.override { ffmpeg_8 = prev.ffmpeg_6; };

  beeper = (import inputs.nixpkgs-beeper {
    inherit system;
    config.allowUnfree = true;
  }).beeper;

  # "Glic" adalah nama internal Gemini in Chrome, yang di Linux belum aktif
  # bawaan. Chrome hanya memakai --enable-features terakhir, jadi
  # WaylandWindowDecorations dari wrapper nixpkgs harus diulang di sini.
  google-chrome = (import inputs.nixpkgs-chrome {
    inherit system;
    config.allowUnfree = true;
  }).google-chrome.override {
    commandLineArgs = "--enable-features=WaylandWindowDecorations,Glic";
  };

  # Launcher upstream menyimpan binary di ~/.local/share/discord-phoenix lalu
  # menghapus isi lain di folder itu setiap start, termasuk sesi login Discord
  # Phoenix sendiri. Binary dipindah ke discord-phoenix-bin.
  discord-phoenix = final.symlinkJoin {
    name = "discord-phoenix";
    paths = [ prev.discord-phoenix ];
    inherit (prev.discord-phoenix) meta;
    postBuild = ''
      target="$(readlink -f "$out/bin/discord-phoenix")"
      rm "$out/bin/discord-phoenix"
      substitute "$target" "$out/bin/discord-phoenix" \
        --replace-fail 'data="''${XDG_DATA_HOME:-$HOME/.local/share}/discord-phoenix"' \
                       'data="''${XDG_DATA_HOME:-$HOME/.local/share}/discord-phoenix-bin"'
      chmod +x "$out/bin/discord-phoenix"
    '';
  };
}
