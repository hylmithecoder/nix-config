{ config, lib, pkgs, ... }:

let
  # Versi dikunci oleh nixpkgs. SDK-nya read-only, jadi tambah versi platform,
  # build-tools, atau NDK di sini, bukan lewat sdkmanager.
  android = pkgs.androidenv.composeAndroidPackages {
    platformVersions = [ "36" "37.0" "latest" ]; # 37.0 dipakai .NET Android
    buildToolsVersions = [ "35.0.0" "36.0.0" "latest" ];
    includeNDK = true;
    ndkVersions = [ "latest" ];
    includeEmulator = false;
    includeSystemImages = false;
  };
  androidHome = "${android.androidsdk}/libexec/android-sdk";

  # .NET dari installer Microsoft di ~/.dotnet (bukan paket Nix), supaya
  # `dotnet workload install` bisa menulis ke sana.
  dotnetRoot = "${config.home.homeDirectory}/.dotnet";
  # Library yang dicari .NET saat jalan dan tidak ada di nix-ld bawaan sistem.
  dotnetLibs = lib.makeLibraryPath (with pkgs; [
    icu
    krb5
    lttng-ust
  ]);
in
{
  home.sessionPath = [ dotnetRoot "${dotnetRoot}/tools" ];

  home.sessionVariables = {
    ANDROID_HOME = androidHome;
    ANDROID_SDK_ROOT = androidHome;
    ANDROID_NDK_HOME = "${androidHome}/ndk-bundle";
    ANDROID_NDK_ROOT = "${androidHome}/ndk-bundle";
    DOTNET_ROOT = dotnetRoot;
    # .NET Android minta JDK 21+; `java` di PATH tetap 17. MSBuild membaca
    # variabel ini sebagai properti.
    JavaSdkDirectory = pkgs.jdk21.home;
    NIX_LD_LIBRARY_PATH = "${dotnetLibs}:/run/current-system/sw/share/nix-ld/lib";
  };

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
    (lib.setPrio 20 android.androidsdk) # adb/fastboot tetap dari android-tools (prioritas 10)
    gradle_9
    htop
    ncdu
    file
    lsof
    dig
    nmap
    usbutils
  ];
}
