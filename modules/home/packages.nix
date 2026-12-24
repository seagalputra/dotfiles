# Command-line tools. Tools with their own module (tmux, starship, direnv, ...) are
# installed by it.
{ lib, pkgs, ... }:
{
  home.packages =
    with pkgs;
    [
      clang-tools # clang-format
      d2
      gh
      lazygit
      ripgrep
      shellcheck
    ]
    ++ lib.optionals stdenv.hostPlatform.isDarwin [
      libimobiledevice # iOS devices
      mole-cleaner # `mo`
      orbstack # docker, compose, buildx and kubectl included
      xcodegen
    ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [
      docker-client # compose and buildx included
      kubectl
    ];

  home.sessionPath = [ "$HOME/.local/bin" ]; # claude
}
