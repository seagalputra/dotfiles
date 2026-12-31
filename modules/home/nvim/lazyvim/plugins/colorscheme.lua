-- Merino Dark: mini.base16 with the palette generated from Nix
-- (config/palette.lua, written by modules/home/nvim/default.nix), plus the
-- Rex highlight overrides that used to run in nixvim's luaConfig.post.
-- The ColorScheme autocmd reapplies them whenever LazyVim (or :colorscheme)
-- loads the scheme.
local palette = require("config.palette")

local function apply_rex_highlights()
  vim.g.colors_name = "merino-dark"
  -- Gutter (line numbers, signs, folds) on the editor background, not on a lighter strip.
  -- The cursor line keeps its highlight there (CursorLineNr, CursorLineSign).
  for _, name in ipairs({
    "SignColumn", "LineNr", "LineNrAbove", "LineNrBelow", "FoldColumn",
    "GitSignsAdd", "GitSignsChange", "GitSignsDelete", "GitSignsUntracked",
  }) do
    local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
    hl.bg = nil
    vim.api.nvim_set_hl(0, name, hl)
  end

  -- Rex's UI surfaces and selection colors (see the palette above).
  local function hl(name, opts)
    vim.api.nvim_set_hl(0, name, opts)
  end

  -- Terminal text selection inverts; UI lists use the accent color.
  hl("Visual", { fg = "#0d1117", bg = "#e6edf3" })
  hl("VisualNOS", { link = "Visual" })
  hl("PmenuSel", { fg = "#0d1117", bg = "#2f81f7" })
  -- Snacks otherwise links its focused row to Visual, which is terminal-style.
  hl("SnacksPickerListCursorLine", { fg = "#0d1117", bg = "#2f81f7" })

  hl("Search", { fg = "#0d1117", bg = "#d29922" })
  hl("IncSearch", { fg = "#0d1117", bg = "#f18728" })
  hl("CurSearch", { link = "IncSearch" })
  hl("Substitute", { link = "Search" })

  hl("StatusLine", { fg = "#e6edf3", bg = "#131519" })
  hl("StatusLineNC", { fg = "#82878c", bg = "#131519" })
  hl("WinSeparator", { fg = "#2e3135", bg = "#0d1117" })
  hl("VertSplit", { link = "WinSeparator" })

  hl("Pmenu", { fg = "#e6edf3", bg = "#1e2023" })
  hl("PmenuSbar", { bg = "#2e3135" })
  hl("PmenuThumb", { bg = "#424549" })
  hl("NormalFloat", { fg = "#e6edf3", bg = "#1e2023" })
  hl("FloatBorder", { fg = "#2e3135", bg = "#1e2023" })
  hl("FloatTitle", { fg = "#e6edf3", bg = "#1e2023", bold = true })

  hl("Cursor", { fg = "#0d1117", bg = "#2f81f7" })
  hl("CursorIM", { link = "Cursor" })
  hl("TermCursor", { link = "Cursor" })

  hl("MatchParen", { fg = "#3485fa", bold = true })
  hl("LspReferenceText", { bg = "#142134" })
  hl("LspReferenceRead", { link = "LspReferenceText" })
  hl("LspReferenceWrite", { link = "LspReferenceText" })

  hl("DiagnosticError", { fg = "#ff7b72" })
  hl("DiagnosticWarn", { fg = "#d29922" })
  hl("DiagnosticInfo", { fg = "#58a6ff" })
  hl("DiagnosticHint", { fg = "#39c5cf" })
  hl("GitSignsChange", { fg = "#58a6ff" })
end

vim.api.nvim_create_autocmd("ColorScheme", {
  group = vim.api.nvim_create_augroup("MerinoDark", { clear = true }),
  callback = apply_rex_highlights,
})

-- nvim-mini/mini-base16 resolves to nixpkgs' mini-base16 package in lazyvim-nix.
-- mini.base16's setup() applies the palette directly (it creates no :colorscheme),
-- so LazyVim's colorscheme option is a function instead of a scheme name.
return {
  {
    "nvim-mini/mini-base16",
    lazy = false,
    priority = 1000,
  },
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = function()
        require("mini.base16").setup({ palette = palette, plugins = { default = true } })
        apply_rex_highlights()
      end,
    },
  },
}
