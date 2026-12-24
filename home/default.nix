{ username, ... }:

{
  imports = [
    ./hyprland.nix
    ./zed.nix
    ./apps.nix
    ./dev.nix
  ];

  home.username = username;
  home.homeDirectory = "/home/${username}";
  home.stateVersion = "26.05"; # jangan diubah setelah instalasi pertama

  programs.home-manager.enable = true;
}
