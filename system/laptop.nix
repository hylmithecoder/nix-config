# Bagian yang tidak bisa dikerjakan Home Manager karena butuh root.
# Import dari /etc/nixos/configuration.nix di laptop baru.
{ config, lib, pkgs, ... }:

let
  inherit (lib) mkDefault;
in
{
  assertions = [{
    assertion = lib.versionAtLeast config.programs.hyprland.package.version "0.55";
    message = "Dotfiles di laptop-home memakai config Hyprland berbasis Lua; butuh Hyprland 0.55+ (naikkan channel NixOS).";
  }];

  nixpkgs.config.allowUnfree = mkDefault true;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.auto-optimise-store = mkDefault true;

  # Sesi desktop
  services.xserver.enable = mkDefault true; # login screen
  programs.hyprland.enable = true;
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = mkDefault "*";
  };
  environment.sessionVariables.NIXOS_OZONE_WL = mkDefault "1";
  security.pam.services.hyprlock = { };
  programs.dconf.enable = true;
  services.gnome.gnome-keyring.enable = true;

  networking.networkmanager.enable = mkDefault true;
  hardware.bluetooth.enable = mkDefault true;
  services.blueman.enable = mkDefault true;
  services.pipewire = {
    enable = mkDefault true;
    alsa.enable = mkDefault true;
    alsa.support32Bit = mkDefault true;
    pulse.enable = mkDefault true;
  };

  # Dipakai Quickshell dan file manager
  services.upower.enable = mkDefault true;
  services.geoclue2.enable = mkDefault true;
  services.gvfs.enable = mkDefault true;
  services.udisks2.enable = mkDefault true;

  # Steam (paketnya sendiri dari Home Manager)
  hardware.graphics.enable = true;
  hardware.graphics.enable32Bit = true;
  hardware.steam-hardware.enable = true;

  # LocalSend perlu port firewall
  programs.localsend.enable = mkDefault true;

  # Binary non-Nix: Claude Code native, extension/LSP Zed, codex, dll.
  programs.nix-ld.enable = mkDefault true;

  virtualisation.docker.enable = mkDefault true;

  i18n.inputMethod = {
    enable = mkDefault true;
    type = mkDefault "fcitx5";
    fcitx5.addons = with pkgs; [ fcitx5-mozc fcitx5-gtk ];
  };

  fonts = {
    enableDefaultPackages = mkDefault true;
    packages = with pkgs; [
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-color-emoji
      liberation_ttf
      inter
    ];
  };
}
