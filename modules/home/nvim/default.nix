# LazyVim, provided declaratively by lazyvim-nix (https://github.com/pfassina/lazyvim-nix).
# Default configuration; the only change is the theme: rex-theme.nvim keeps
# Neovim in sync with the Rex terminal's theme (see lazyvim/plugins/rex-theme.lua).
{ flake, ... }:
{
  imports = [ flake.inputs.lazyvim.homeManagerModules.default ];

  programs.lazyvim = {
    enable = true;

    # Prefer nixpkgs' cached plugins and prebuilt treesitter parsers. "latest"
    # builds LazyVim's pinned commits from source when nixpkgs differs.
    pluginSource = "nixpkgs";

    configFiles = ./lazyvim;
  };

  programs.neovim.defaultEditor = true; # EDITOR=nvim
}
