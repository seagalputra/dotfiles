-- Snacks features LazyVim leaves off, manual sessions, markdown rendering, and
-- which-key group names from the old config. Repos are named owner/repo so
-- lazyvim-nix can pin the user plugins from nixpkgs; LazyVim's own specs merge
-- by name.
return {
  {
    "folke/snacks.nvim",
    opts = {
      image = { enabled = true },
      terminal = { enabled = true },
      lazygit = { enabled = true },
    },
  },
  {
    "folke/which-key.nvim",
    opts = function(_, opts)
      opts.spec = opts.spec or {}
      table.insert(opts.spec, { "<leader>o", group = "tools" })
      table.insert(opts.spec, { "<leader>s", group = "session" })
    end,
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    opts = {
      -- "hide" conceals the closing fence, and with it the Snacks image (mermaid) drawn below
      code = { border = "thin" },
    },
  },
}
