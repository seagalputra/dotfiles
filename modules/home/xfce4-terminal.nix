# Xfce's terminal, turned on in the machine config of a desktop with Xfce
# (`programs.xfce4-terminal.enable = true`). Only overrides; it opens tmux like Ghostty and
# takes Ghostty's default colors, which Neovim and tmux follow.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  tmux = lib.getExe config.programs.tmux.package;
  tmuxAttach = pkgs.writeShellScript "xfce4-terminal-tmux" ''
    ${tmux} attach-session || ${tmux} new-session -s base
  '';
in
{
  options.programs.xfce4-terminal.enable = lib.mkEnableOption "Xfce's terminal settings";

  config = lib.mkIf config.programs.xfce4-terminal.enable {
    xfconf.settings.xfce4-terminal = {
      run-custom-command = true;
      custom-command = "${tmuxAttach}";
      color-background = "#282c34";
      # `ghostty +show-config --default | grep -E '^palette = ([0-9]|1[0-5])='`
      color-palette = lib.concatStringsSep ";" [
        "#1d1f21"
        "#cc6666"
        "#b5bd68"
        "#f0c674"
        "#81a2be"
        "#b294bb"
        "#8abeb7"
        "#c5c8c6"
        "#666666"
        "#d54e53"
        "#b9ca4a"
        "#e7c547"
        "#7aa6da"
        "#c397d8"
        "#70c0b1"
        "#eaeaea"
      ];
    };
  };
}
