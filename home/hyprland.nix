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

      -- Super+Return membuka herdr; Super+T tetap kitty biasa
      hl.unbind("SUPER + Return")
      hl.bind("SUPER + Return", hl.dsp.exec_cmd("kitty --class herdr -o window_margin_width=6 -e herdr"), {description = "App: Herdr"} )

      hl.unbind("SUPER + C")
      hl.bind("SUPER + C", hl.dsp.exec_cmd("zeditor"), {description = "App: Zed"} )
    '';
  };

  # Bawaannya blur hanya di atas alpha 0.79, sedangkan panel kanan memakai 0.6.
  # Harus tetap di atas alpha bayangannya (0.3), supaya bayangan tidak ikut blur.
  xdg.configFile."hypr/custom/rules.lua" = lib.mkForce {
    text = ''
      hl.layer_rule({ match = { namespace = "quickshell:sidebarRight" }, ignore_alpha = 0.45})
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
