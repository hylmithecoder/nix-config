{
  description = "Home Manager setup untuk laptop baru Hylmi (Hyprland, Zed, Discord Phoenix, Steam, OnlyOffice)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Beeper menolak versi lama, jadi dipisah supaya bisa di-update sendiri:
    #   nix flake update nixpkgs-beeper
    nixpkgs-beeper.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Chrome juga dipisah supaya cepat dapat versi stable terbaru:
    #   nix flake update nixpkgs-chrome
    nixpkgs-chrome.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Dipakai modules/illogical-impulse (Hyprland + Quickshell end-4)
    quickshell = {
      url = "git+https://git.outfoxxed.me/outfoxxed/quickshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dotfiles = {
      url = "git+https://github.com/end-4/dots-hyprland?submodules=1";
      flake = false;
    };

    discord-phoenix = {
      url = "git+https://tangled.org/@perny.dev/discord-phoenix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    herdr.url = "github:herdrdev/herdr/v0.9.5";
  };

  outputs = { self, nixpkgs, home-manager, ... } @ inputs:
    let
      system = "x86_64-linux";
      username = "hylmi"; # ganti di sini kalau user di laptop baru berbeda

      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        config.android_sdk.accept_license = true; # untuk SDK/NDK di home/dev.nix
        overlays = [
          inputs.discord-phoenix.overlays.default
          (import ./overlay.nix { inherit inputs system; })
        ];
      };
    in {
      homeConfigurations.${username} = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = { inherit inputs username; };
        modules = [
          (import ./modules/illogical-impulse {
            inputs = { inherit (inputs) quickshell nur dotfiles; };
          })
          ./home
        ];
      };

      # Bagian yang butuh root (lihat README). Juga bisa di-import langsung
      # sebagai file dari /etc/nixos/configuration.nix tanpa flake.
      nixosModules.default = ./system/laptop.nix;
    };
}
