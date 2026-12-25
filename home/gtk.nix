{ pkgs, lib, config, ... }:

let
  iconTheme = "Material-Folders";
  schemas = pkgs.gsettings-desktop-schemas;

  # Tanpa schema, `gsettings` gagal dengan "No schemas installed", jadi
  # switchwall.sh tidak pernah bisa memberi tahu GTK soal mode gelap/terang.
  gsettings = pkgs.writeShellScriptBin "gsettings" ''
    export GSETTINGS_SCHEMA_DIR="''${GSETTINGS_SCHEMA_DIR:-${schemas}/share/gsettings-schemas/${schemas.name}/glib-2.0/schemas}"
    export GIO_EXTRA_MODULES="${pkgs.dconf.lib}/lib/gio/modules''${GIO_EXTRA_MODULES:+:$GIO_EXTRA_MODULES}"
    exec ${pkgs.glib.bin}/bin/gsettings "$@"
  '';

  # Folder Papirus dengan warna Material You dari wallpaper. Dipanggil oleh
  # applycolor.sh setiap wallpaper berganti dan saat home-manager switch.
  folder-theme = pkgs.writers.writePython3Bin "folder-theme" { doCheck = false; } ''
    import os
    import re
    import shutil
    import tempfile
    from pathlib import Path

    SOURCE = Path("${pkgs.papirus-icon-theme}/share/icons/Papirus/64x64/places")
    HOME = Path.home()
    STATE = Path(os.environ.get("XDG_STATE_HOME") or HOME / ".local/state")
    ICONS = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share") / "icons"
    TARGET = ICONS / "${iconTheme}"

    colors = {}
    scss = STATE / "quickshell/user/generated/material_colors.scss"
    if scss.exists():
        colors = dict(re.findall(r"^\$(\w+):\s*(#[0-9a-fA-F]{6})", scss.read_text(), re.M))

    front = colors.get("primary", "#5294e2")
    emblem = colors.get("onPrimary", "#1d344f")
    back = "#" + "".join(f"{int(int(front[i:i + 2], 16) * 0.68):02x}" for i in (1, 3, 5))
    recolor = {"#5294e2": front, "#4877b1": back, "#1d344f": emblem}

    ICONS.mkdir(parents=True, exist_ok=True)
    work = Path(tempfile.mkdtemp(prefix=".folder-theme-", dir=ICONS))
    places = work / "scalable/places"
    places.mkdir(parents=True)

    # Biru adalah warna bawaan Papirus; nama lain (folder.svg, folder-music.svg,
    # inode-directory.svg, ...) hanya symlink ke sana.
    for icon in SOURCE.glob("*.svg"):
        real = icon.resolve().name
        if not re.match(r"(folder|user)-blue\b", real):
            continue
        svg = icon.read_text()
        for old, new in recolor.items():
            svg = re.sub(old, new, svg, flags=re.I)
        (places / icon.name).write_text(svg)

    (work / "index.theme").write_text("""[Icon Theme]
    Name=${iconTheme}
    Comment=Papirus dengan warna wallpaper
    Inherits=Papirus-Dark,Papirus,Adwaita,hicolor
    Directories=scalable/places

    [scalable/places]
    Context=Places
    Size=64
    MinSize=16
    MaxSize=512
    Type=Scalable
    """)

    work.chmod(0o755)
    shutil.rmtree(TARGET, ignore_errors=True)
    work.rename(TARGET)
  '';
in
{
  home.packages = [ (lib.hiPrio gsettings) folder-theme ];

  gtk = {
    iconTheme = {
      name = iconTheme;
      package = pkgs.papirus-icon-theme;
    };
    gtk3.extraConfig.gtk-theme-name = "adw-gtk3-dark";
  };
  dconf.settings."org/gnome/desktop/interface".icon-theme = iconTheme;

  home.activation.gtkTheme = config.lib.dag.entryAfter [ "installPackages" "dconfSettings" ] ''
    run ${lib.getExe folder-theme}
    # Hanya kalau belum pernah diatur, supaya pilihan gelap/terang tidak tertimpa
    if [ -z "$(${pkgs.dconf}/bin/dconf read /org/gnome/desktop/interface/color-scheme)" ]; then
      run ${lib.getExe gsettings} set org.gnome.desktop.interface color-scheme prefer-dark
      run ${lib.getExe gsettings} set org.gnome.desktop.interface gtk-theme adw-gtk3-dark
    fi
  '';
}
