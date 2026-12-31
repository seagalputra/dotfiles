# LazyVim, provided declaratively by lazyvim-nix (https://github.com/pfassina/lazyvim-nix).
# The editor config is LazyVim's own Lua layout under ./lazyvim (configFiles); only
# the theme is generated from the Nix palette below, so the Rex tokens stay here.
{
  flake,
  lib,
  pkgs,
  ...
}:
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

  # nixpkgs bundles Chromium with mmdc only where Chromium builds; on macOS use the installed Chrome.
  mmdc =
    if pkgs.stdenv.hostPlatform.isDarwin then
      pkgs.writeShellScriptBin "mmdc" ''
        export PUPPETEER_EXECUTABLE_PATH="''${PUPPETEER_EXECUTABLE_PATH:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
        exec ${lib.getExe pkgs.mermaid-cli} "$@"
      ''
    else
      pkgs.mermaid-cli;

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

    extras = {
      ai.claudecode.enable = true;
      coding.blink.enable = true;

      editor = {
        snacks-picker.enable = true;
        snacks-explorer.enable = true;
        overseer.enable = true;
      };

      lang = {
        clangd.enable = true;
        docker.enable = true;
        elixir.enable = true;
        git.enable = true;
        go.enable = true;
        json.enable = true;
        markdown.enable = true;
        nix.enable = true;
        python.enable = true;
        ruby.enable = true;
        rust.enable = true;
        sql.enable = true;
        svelte.enable = true;
        toml.enable = true;
        typescript.enable = true;
        yaml.enable = true;
      };
    };

    # LazyVim extras provide most parsers; these are the ones from the old
    # config that no core set or extra covers.
    treesitterParsers = with pkgs.vimPlugins.nvim-treesitter-parsers; [
      c_sharp
      cpp
      css
      dockerfile
      embedded_template
      fish
      gitcommit
    ];

    extraPackages = [
      pkgs.imagemagick # snacks image
      mmdc
    ];
  };
}
