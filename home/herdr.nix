{ pkgs, lib, inputs, config, ... }:

let
  herdr = inputs.herdr.packages.${pkgs.stdenv.hostPlatform.system}.default;

  # Menulis config herdr dengan warna Material You dari wallpaper. Dipanggil
  # oleh applycolor.sh setiap wallpaper berganti dan saat home-manager switch.
  herdr-theme = pkgs.writeShellApplication {
    name = "herdr-theme";
    runtimeInputs = [ herdr pkgs.coreutils pkgs.gawk ];
    text = ''
      colors="''${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/user/generated/material_colors.scss"
      target="''${XDG_CONFIG_HOME:-$HOME/.config}/herdr/config.toml"

      mkdir -p "$(dirname "$target")"
      tmp="$(mktemp "$target.XXXXXX")"
      trap 'rm -f "$tmp"' EXIT
      cat ${../config/herdr.toml} > "$tmp"

      if [ -s "$colors" ]; then
        awk -F'[$:; ]+' '
          { color[$2] = $3 }
          function put(token, name) { if (name in color) printf "%s = \"%s\"\n", token, color[name] }
          END {
            print "\n[theme]\nname = \"catppuccin\"\n\n[theme.custom]"
            put("accent", "primary")
            put("panel_bg", "term0")
            put("sidebar_bg", "surfaceContainer")
            put("active_row_bg", "secondaryContainer")
            put("selection_bg", "surfaceContainerHighest")
            put("surface0", "surfaceContainerHigh")
            put("surface1", "surfaceContainerHighest")
            put("surface_dim", "outlineVariant")
            put("overlay0", "outline")
            put("overlay1", "onSurfaceVariant")
            put("text", "onSurface")
            put("subtext0", "onSurfaceVariant")
            put("blue", "primary")
            put("mauve", "tertiary")
            put("teal", "term6")
            put("green", "success")
            put("red", "error")
            # Kuning dan oranye tetap, supaya status agent mudah dibedakan.
            print "yellow = \"#e8c987\"\npeach = \"#f0b48a\""
          }
        ' "$colors" >> "$tmp"
      else
        printf '\n[theme]\nname = "terminal"\n' >> "$tmp"
      fi

      chmod 644 "$tmp"
      mv "$tmp" "$target"
      herdr server reload-config >/dev/null 2>&1 || true
    '';
  };
in
{
  home.packages = [ herdr herdr-theme ];

  home.activation.herdrTheme = config.lib.dag.entryAfter [ "installPackages" ] ''
    run ${lib.getExe herdr-theme}
  '';

  xdg.desktopEntries.herdr = {
    name = "Herdr";
    genericName = "AI Agent Terminal Workspace";
    comment = "Terminal workspace manager for AI coding agents";
    exec = "kitty --class herdr -o window_margin_width=6 -e herdr";
    icon = "utilities-terminal";
    terminal = false;
    categories = [ "Development" "Utility" "TerminalEmulator" ];
  };
}
