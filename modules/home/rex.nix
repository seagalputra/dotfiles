# Rex, configured from the dotfiles checkout. The directory is linked out of
# the Nix store so `rex config reload` sees edits without a rebuild.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
  rexDir = "${config.home.homeDirectory}/Documents/sources/dotfiles/modules/home/rex";
in
lib.mkIf isDarwin {
  home.file = {
    ".config/rex".source = config.lib.file.mkOutOfStoreSymlink rexDir;
    # Rex's CLI lives inside the app bundle. Putting it on PATH also makes the
    # Claude/Codex session hooks work; they call `rex` by name.
    ".local/bin/rex".source =
      config.lib.file.mkOutOfStoreSymlink "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex";
  };
}
