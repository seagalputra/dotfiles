# Editor-level IDE features: dashboard, sessions, diagnostics/symbol pickers,
# terminal, Lazygit, tasks and snippets. All work without Rex or tmux.
{ ... }:
let
  picker = fn: {
    __raw = "function() Snacks.${fn}() end";
  };

  # Absolute commands resolve through the user's PATH, so project devShells
  # still take precedence over the Home Manager fallback packages.
  command = cmd: "<cmd>${cmd}<cr>";
in
{
  # Session restore is manual only: save/restore/delete/search from keymaps.
  opts.sessionoptions = "blank,buffers,curdir,folds,help,tabpages,winsize,winpos,terminal,localoptions";

  plugins = {
    friendly-snippets.enable = true;

    auto-session = {
      enable = true;
      settings = {
        enabled = true;
        auto_save = false;
        auto_restore = false;
        auto_create = false;
        session_lens.picker = "snacks";
      };
    };

    overseer.enable = true;

    snacks.settings = {
      terminal.enabled = true;
      lazygit.enabled = true;
    };
  };

  keymaps = [
    # Code navigation and diagnostics
    {
      key = "<leader>cD";
      action = picker "picker.diagnostics";
      options.desc = "Workspace diagnostics";
    }
    {
      key = "<leader>cb";
      action = picker "picker.diagnostics_buffer";
      options.desc = "Buffer diagnostics";
    }
    {
      key = "<leader>cs";
      action = picker "picker.lsp_symbols";
      options.desc = "Document symbols";
    }
    {
      key = "<leader>cS";
      action = picker "picker.lsp_workspace_symbols";
      options.desc = "Workspace symbols";
    }
    {
      key = "<leader>ch";
      action.__raw = ''
        function()
          local bufnr = vim.api.nvim_get_current_buf()
          local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr })
          vim.lsp.inlay_hint.enable(not enabled, { bufnr = bufnr })
        end
      '';
      options.desc = "Toggle inlay hints";
    }

    # Sessions
    {
      key = "<leader>ss";
      action = command "AutoSession save";
      options.desc = "Save session";
    }
    {
      key = "<leader>sr";
      action = command "AutoSession restore";
      options.desc = "Restore session";
    }
    {
      key = "<leader>sd";
      action = command "AutoSession delete";
      options.desc = "Delete session";
    }
    {
      key = "<leader>sl";
      action = command "AutoSession search";
      options.desc = "Search sessions";
    }

    # Git
    {
      key = "<leader>gg";
      action.__raw = "function() Snacks.lazygit() end";
      options.desc = "Lazygit";
    }

    # Tools: terminal and tasks
    {
      key = "<leader>ot";
      action.__raw = "function() Snacks.terminal.toggle() end";
      options.desc = "Toggle terminal";
    }
    {
      key = "<leader>oT";
      action = command "OverseerToggle";
      options.desc = "Task list";
    }
    {
      key = "<leader>oR";
      action = command "OverseerRun";
      options.desc = "Run task";
    }
  ];
}
