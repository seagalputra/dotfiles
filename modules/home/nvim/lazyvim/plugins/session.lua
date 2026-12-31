-- Manual, on-demand sessions (LazyVim's own persistence.nvim is left unused).
return {
  {
    "rmagatti/auto-session",
    lazy = false,
    opts = {
      auto_save = false,
      auto_restore = false,
      auto_create = false,
      session_lens = { picker = "snacks" },
    },
  },
}
