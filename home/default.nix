{ username, ... }:

{
  imports = [
    ./hyprland.nix
    ./herdr.nix
    ./gtk.nix
    ./zed.nix
    ./apps.nix
    ./dev.nix
  ];

  home.username = username;
  home.homeDirectory = "/home/${username}";
  home.stateVersion = "26.05"; # jangan diubah setelah instalasi pertama

  # Downloads, Pictures, Documents, dan lainnya
  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    setSessionVariables = true;
  };

  programs.home-manager.enable = true;
}
