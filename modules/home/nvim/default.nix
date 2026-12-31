# LazyVim, provided declaratively by lazyvim-nix (https://github.com/pfassina/lazyvim-nix).
# Default configuration, except the theme: Merino Dark, matching the Rex terminal.
{ flake, lib, ... }:
let
  # Rex's Merino Dark theme, read from the app's design tokens:
  #   /Applications/Rex.app/Contents/Resources/SuperUI_SuperDesignTokens.bundle/
  #     Contents/Resources/themes.json  (id "merino-dark")
  # The UI shades are the theme's `--super-*` tokens; ANSI 0-15 are its terminal
  # palette, and base09/base0F are colors from its generated 256-color ramp.
  palette = {
    base00 = "#0d1117"; # background (terminalBackground)
    base01 = "#131519"; # statusline, cursorline (sidebar)
    base02 = "#1e2023"; # floats, popups (raised)
    base03 = "#6e7681"; # comments, line numbers (ANSI 8)
    base04 = "#82878c"; # dark foreground (textSecondary)
    base05 = "#e6edf3"; # foreground (text)
    base06 = "#eff8ff"; # brightest text (terminalCursorText)
    base07 = "#ffffff"; # ANSI 15
    base08 = "#ff7b72"; # red (ANSI 1)
    base09 = "#f18728"; # orange (256-color 214)
    base0A = "#d29922"; # yellow (ANSI 3)
    base0B = "#3fb950"; # green (ANSI 2)
    base0C = "#39c5cf"; # cyan (ANSI 6)
    base0D = "#58a6ff"; # blue (ANSI 4)
    base0E = "#bc8cff"; # magenta (ANSI 5)
    base0F = "#a57132"; # brown (256-color 136)
  };

  # The palette, exposed to Lua as config.palette (plugins/colorscheme.lua in
  # ./lazyvim uses it). Keeps the Rex tokens in one place, in Nix.
  paletteLua = ''
    -- Generated from modules/home/nvim/default.nix; do not edit.
    return {
    ${lib.concatMapStrings (name: "  ${name} = \"${palette.${name}}\",\n") (builtins.attrNames palette)}
    }
  '';
in
{
  imports = [ flake.inputs.lazyvim.homeManagerModules.default ];

  xdg.configFile."nvim/lua/config/palette.lua".text = paletteLua;

  programs.lazyvim = {
    enable = true;

    # Prefer nixpkgs' cached plugins and prebuilt treesitter parsers. "latest"
    # builds LazyVim's pinned commits from source when nixpkgs differs.
    pluginSource = "nixpkgs";

    configFiles = ./lazyvim;
  };

  programs.neovim.defaultEditor = true; # EDITOR=nvim
}
