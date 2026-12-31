-- Neovim <-> Rex theme sync: every Rex theme as rex-<id> (rex-merino-dark),
-- two-way sync with the Rex terminal, separate dark/light slots, transparent
-- background inside Rex. Sync needs the `rex` CLI on PATH (fish puts it back
-- from $REX_BIN_DIR, modules/home/fish.nix) and Remote Control on in Rex.
return {
  {
    "Christian-SC26/rex-theme.nvim",
    lazy = false,
    priority = 1000,
    opts = {},
    keys = {
      { "<leader>uC", function() require("rex-theme").pick() end, desc = "Colorscheme (rex-theme)" },
      { "<leader>uB", function() require("rex-theme").toggle_transparent() end, desc = "Transparent background" },
    },
  },
  -- rex-theme picks the colorscheme itself (Rex's current theme wins on start).
  { "LazyVim/LazyVim", opts = { colorscheme = function() end } },
}
