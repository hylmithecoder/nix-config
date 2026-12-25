# nix-config

Home Manager flake untuk laptop baru: Hyprland (dotfiles end-4 + Quickshell),
Zed, Discord Phoenix, Steam, OnlyOffice, dan paket harian.

## Pasang di laptop baru (NixOS)

Butuh NixOS dengan Hyprland 0.55 atau lebih baru (26.05 ke atas).

1. Clone repo ini:

   ```sh
   nix-shell -p git --run "git clone https://github.com/hylmithecoder/nix-config.git ~/flakes/nix-config"
   ```

2. Pasang bagian yang butuh root. Tambahkan ke `/etc/nixos/configuration.nix`:

   ```nix
   imports = [
     ./hardware-configuration.nix
     /home/hylmi/flakes/nix-config/system/laptop.nix
   ];

   users.users.hylmi = {
     isNormalUser = true;
     extraGroups = [ "networkmanager" "wheel" "docker" ];
   };
   ```

   Lalu `sudo nixos-rebuild switch`.

3. Pasang Home Manager:

   ```sh
   cd ~/flakes/nix-config
   nix run home-manager -- switch --flake .#hylmi -b backup
   ```

4. Reboot, pilih sesi **Hyprland** di layar login.

Kalau username bukan `hylmi`, ganti `username` di `flake.nix`.

## Setelah login pertama

- Wallpaper: `Ctrl+Super+T`
- `gh auth login`
- `rustup default stable`
- Zed: login, lalu isi API key MyRouter di pengaturan Agent
- Discord Phoenix mengunduh client-nya saat pertama dibuka, jadi butuh internet

## Sehari-hari

```sh
home-manager switch --flake ~/flakes/nix-config#hylmi   # terapkan perubahan
nix flake update                                         # update semua
nix flake update nixpkgs-beeper                          # update Beeper saja
```

File baru harus di-`git add` dulu supaya terlihat oleh flake.

## Isi

| File | Isi |
| --- | --- |
| `home/hyprland.nix` | Hyprland, cursor, file manager, fish |
| `home/herdr.nix` | Herdr dan temanya (warna ikut wallpaper) |
| `home/gtk.nix` | Tema GTK, mode gelap/terang, ikon folder (warna ikut wallpaper) |
| `home/zed.nix` | Zed: extension dan settings |
| `home/apps.nix` | Discord Phoenix, Steam, OnlyOffice, Chrome, OBS, aplikasi default |
| `home/dev.nix` | Git, bahasa pemrograman, Android SDK/NDK, JDK 21, path .NET, tools terminal |
| `system/laptop.nix` | Modul NixOS: sesi Hyprland, audio, driver 32-bit Steam, Docker, fcitx5 |
| `modules/illogical-impulse/` | Salinan `illogical-flake` beserta perbaikan lokal |
| `config/` | Isi awal config Quickshell dan hypridle, config herdr, CSS GTK |

File di `config/` hanya disalin kalau targetnya belum ada. Setelah itu
`~/.config/illogical-impulse/config.json` dan `~/.config/hypr/hypridle.conf`
bebas diubah di laptop tanpa tertimpa.
