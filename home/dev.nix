{ pkgs, ... }:

{
  programs.git = {
    enable = true;
    settings.user = {
      name = "hylmithecoder";
      email = "hylmimuhammadfiarymahdi@gmail.com";
    };
  };

  # Jalankan `gh auth login` sekali; setelah itu git push HTTPS ikut jalan.
  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
  };

  home.packages = with pkgs; [
    neovim

    # Bahasa & toolchain
    nodejs
    bun
    go
    rustup # rustc/cargo: `rustup default stable`
    php
    phpPackages.composer
    jdk17
    gcc
    gnumake
    cmake
    pkg-config
    sqlite

    # Tools terminal
    android-tools
    htop
    ncdu
    file
    lsof
    dig
    nmap
    usbutils
  ];
}
