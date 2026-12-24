{ pkgs, inputs, ... }:

let
  system = pkgs.stdenv.hostPlatform.system;

  browser = "google-chrome.desktop";
  office = "onlyoffice-desktopeditors.desktop";
  editor = "dev.zed.Zed.desktop";
  images = "org.gnome.Loupe.desktop";
in
{
  home.packages = with pkgs; [
    # Utama
    discord-phoenix
    onlyoffice-desktopeditors
    steam # driver 32-bit + udev controller ada di system/laptop.nix

    # Harian
    google-chrome
    beeper
    vlc
    qalculate-qt
    filezilla
    postman
    scrcpy
    unzip
    zip
    unrar

    inputs.antigravity-nix.packages.${system}.default
    inputs.herdr.packages.${system}.default
  ];

  xdg.desktopEntries.herdr = {
    name = "Herdr";
    genericName = "AI Agent Terminal Workspace";
    comment = "Terminal workspace manager for AI coding agents";
    exec = "kitty -e herdr";
    icon = "utilities-terminal";
    terminal = false;
    categories = [ "Development" "Utility" "TerminalEmulator" ];
  };

  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      wlrobs
      obs-backgroundremoval
      obs-pipewire-audio-capture
      obs-vaapi
      obs-gstreamer
      obs-vkcapture
    ];
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = browser;
      "x-scheme-handler/http" = browser;
      "x-scheme-handler/https" = browser;
      "x-scheme-handler/about" = browser;
      "x-scheme-handler/unknown" = browser;
      "x-scheme-handler/mailto" = browser;
      "x-scheme-handler/discord" = "discord-phoenix.desktop";
      "x-scheme-handler/beeper" = "beepertexts.desktop";
      "inode/directory" = "org.kde.dolphin.desktop";
      "application/pdf" = browser;

      "text/plain" = editor;
      "application/json" = editor;

      "image/png" = images;
      "image/jpeg" = images;
      "image/webp" = images;

      "application/msword" = office;
      "application/vnd.ms-excel" = office;
      "application/vnd.ms-powerpoint" = office;
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document" = office;
      "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" = office;
      "application/vnd.openxmlformats-officedocument.presentationml.presentation" = office;
    };
  };
}
