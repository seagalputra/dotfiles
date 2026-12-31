# LazyVim, provided declaratively by lazyvim-nix (https://github.com/pfassina/lazyvim-nix).
# Default configuration only: no extras and no custom config files yet.
{ flake, ... }:
{
  imports = [ flake.inputs.lazyvim.homeManagerModules.default ];

  programs.lazyvim = {
    enable = true;

    # Prefer nixpkgs' cached plugins and prebuilt treesitter parsers. "latest"
    # builds LazyVim's pinned commits from source when nixpkgs differs.
    pluginSource = "nixpkgs";
  };

  programs.neovim.defaultEditor = true; # EDITOR=nvim
}
