# Settings for every NixOS machine: Nix itself, the primary user, their shell and Home
# Manager config.
{ flake, pkgs, ... }:
let
  inherit (flake) self;
  user = "seagalputra";
in
{
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  users.users.${user} = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
    shell = pkgs.fish;
  };
  home-manager.users.${user}.imports = [ (self + /configurations/home/${user}.nix) ];
  # Files that are in the way are moved aside, not overwritten.
  home-manager.backupFileExtension = "before-nix";

  programs.fish.enable = true;
  networking.networkmanager.enable = true;

  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true; # DOCKER_HOST, for docker-client
  };

  programs.nix-ld.enable = true; # claude, from its own installer
}
