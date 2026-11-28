# This ThinkPad, dual-booting Windows. The directory name must match `hostname -s`.
{
  flake,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    flake.self.nixosModules.default
    flake.inputs.nixos-hardware.nixosModules.lenovo-thinkpad-x270
    ./hardware-configuration.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";
  networking.hostName = "Seagals-ThinkPad-X270";

  # GRUB keeps the kernels on the root partition, so Windows' small EFI partition is
  # enough; os-prober adds Windows to its menu.
  boot.loader = {
    efi.canTouchEfiVariables = true;
    efi.efiSysMountPoint = "/boot/efi";
    grub = {
      enable = true;
      efiSupport = true;
      device = "nodev";
      useOSProber = true;
    };
  };

  time.timeZone = "Asia/Jakarta";
  time.hardwareClockInLocalTime = true; # as Windows keeps it

  services.xserver = {
    enable = true;
    desktopManager.xfce.enable = true;
  };
  home-manager.sharedModules = [ { programs.xfce4-terminal.enable = true; } ];
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  security.rtkit.enable = true; # realtime priority for PipeWire
  hardware.bluetooth.enable = true;
  services.blueman.enable = true;
  services.fwupd.enable = true; # firmware and BIOS updates: `fwupdmgr update`

  # Both batteries charge only below 75% and stop at 80%, which keeps them healthy longer.
  # `sudo tlp fullcharge` charges to 100% once.
  services.tlp.settings = {
    START_CHARGE_THRESH_BAT0 = 75;
    STOP_CHARGE_THRESH_BAT0 = 80;
    START_CHARGE_THRESH_BAT1 = 75;
    STOP_CHARGE_THRESH_BAT1 = 80;
  };

  fonts.packages = [ pkgs.nerd-fonts.symbols-only ]; # the glyphs in starship and tmux

  nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [ "google-chrome" ];
  environment.systemPackages = [ pkgs.google-chrome ];

  # Used for backwards compatibility; read the release notes before changing.
  system.stateVersion = "26.11";
}
