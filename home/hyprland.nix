{ pkgs, lib, ... }:

{
  # Dotfiles end-4 (Hyprland lua + Quickshell). Binary Hyprland-nya sendiri
  # dipasang oleh NixOS lewat system/laptop.nix.
  programs.illogical-impulse = {
    enable = true;
    seed.shellConfig = ../config/illogical-impulse.json;
    seed.hypridle = ../config/hypridle.conf;
  };

  xdg.configFile."hypr/custom/variables.lua" = lib.mkForce {
    text = ''
      terminal = "kitty"
      codeEditor = "zeditor"
      officeSoftware = "onlyoffice-desktopeditors"
    '';
  };

  xdg.configFile."hypr/custom/keybinds.lua" = lib.mkForce {
    text = ''
      hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), {description = "Edit user keybinds"} )
    '';
  };

  # Dialog password untuk pkexec. Service-nya menempel ke
  # graphical-session.target, yang tidak pernah aktif kalau Hyprland dijalankan
  # tanpa UWSM, jadi harus di-start sendiri.
  services.hyprpolkitagent.enable = true;
  xdg.configFile."hypr/custom/execs.lua" = lib.mkForce {
    text = ''
      hl.on("hyprland.start", function ()
          hl.exec_cmd("sleep 2 && systemctl --user start hyprpolkitagent.service")
      end)
    '';
  };

  home.pointerCursor = {
    enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Classic"; # sama dengan setcursor di dotfiles end-4
    size = 24;
    gtk.enable = true;
    x11.enable = true;
  };

  home.packages = with pkgs; [
    satty
    kdePackages.dolphin
    kdePackages.dolphin-plugins
    kdePackages.kio-extras
    kdePackages.breeze
    kdePackages.plasma-integration
    nautilus
    sushi
    loupe
  ];

  programs.fish = {
    enable = true;
    shellInit = ''
      set -gx BUN_INSTALL "$HOME/.bun"
      fish_add_path "$HOME/.bun/bin"
      set -gx PATH "$HOME/.local/bin" $PATH
    '';
  };
}
