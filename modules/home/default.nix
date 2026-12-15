# Everything the user gets, on every OS. One file per area.
{
  imports = [
    ./packages.nix
    ./language-tools.nix
    ./git.nix
    ./nvim
    ./fish.nix
    ./tmux.nix
    ./starship.nix
    ./ghostty.nix
    ./xfce4-terminal.nix
    ./direnv.nix
    ./opencode.nix
    ./rex.nix
  ];
}
