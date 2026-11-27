# Command-line tools. Tools with their own module (tmux, starship, direnv, ...) are
# installed by it.
{ lib, pkgs, ... }:
{
  home.packages =
    with pkgs;
    [
      clang-tools # clang-format
      d2
      docker-client # compose and buildx included
      gh
      kubectl
      lazygit
      ripgrep
      shellcheck
    ]
    ++ lib.optionals stdenv.hostPlatform.isDarwin [
      colima # Docker's VM, `colima start`
      libimobiledevice # iOS devices
      mole-cleaner # `mo`
      xcodegen
    ];

  home.sessionPath = [ "$HOME/.local/bin" ]; # claude, from its own installer
}
