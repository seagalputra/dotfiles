# Neovim, configured with nixvim (https://nix-community.github.io/nixvim/).
# A nixvim module, imported by `programs.nixvim` in default.nix. Plugins come from Nix;
# nothing is downloaded at runtime. Kept lean: add plugins when they are needed.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Rex's Merino Dark theme, read from the app's design tokens:
  #   /Applications/Rex.app/Contents/Resources/SuperUI_SuperDesignTokens.bundle/
  #     Contents/Resources/themes.json  (id "merino-dark")
  # The UI shades are the theme's `--super-*` tokens; ANSI 0-15 are its terminal
  # palette, and base09/base0F are colors from its generated 256-color ramp.
  palette = {
    base00 = "#0d1117"; # background (terminalBackground)
    base01 = "#131519"; # statusline, cursorline (sidebar)
    base02 = "#1e2023"; # floats, popups (raised)
    base03 = "#6e7681"; # comments, line numbers (ANSI 8)
    base04 = "#82878c"; # dark foreground (textSecondary)
    base05 = "#e6edf3"; # foreground (text)
    base06 = "#eff8ff"; # brightest text (terminalCursorText)
    base07 = "#ffffff"; # ANSI 15
    base08 = "#ff7b72"; # red (ANSI 1)
    base09 = "#f18728"; # orange (256-color 214)
    base0A = "#d29922"; # yellow (ANSI 3)
    base0B = "#3fb950"; # green (ANSI 2)
    base0C = "#39c5cf"; # cyan (ANSI 6)
    base0D = "#58a6ff"; # blue (ANSI 4)
    base0E = "#bc8cff"; # magenta (ANSI 5)
    base0F = "#a57132"; # brown (256-color 136)
  };

  picker = fn: { __raw = "function() Snacks.${fn}() end"; };

  # nixpkgs bundles Chromium with mmdc only where Chromium builds; on macOS use the installed Chrome.
  mmdc =
    if pkgs.stdenv.hostPlatform.isDarwin then
      pkgs.writeShellScriptBin "mmdc" ''
        export PUPPETEER_EXECUTABLE_PATH="''${PUPPETEER_EXECUTABLE_PATH:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
        exec ${lib.getExe pkgs.mermaid-cli} "$@"
      ''
    else
      pkgs.mermaid-cli;
in
{
  globals = {
    mapleader = " ";
    maplocalleader = "\\";
  };

  opts = {
    number = true;
    relativenumber = true;
    signcolumn = "yes";
    cursorline = true;
    scrolloff = 4;
    wrap = true;
    linebreak = true;
    breakindent = true;
    splitright = true;
    splitbelow = true;
    ignorecase = true;
    smartcase = true;
    mouse = "a";
    clipboard = "unnamedplus";
    undofile = true;
    confirm = true;
    tabstop = 4;
    shiftwidth = 4;
    softtabstop = 4;
    expandtab = true;
    smartindent = true;
  };

  # Rex pipes the clipboard through the terminal (OSC 52), so yanks reach the Mac
  # even when Neovim runs on a remote host over ssh. Other terminals, and tmux
  # (which owns its clipboard), keep their own provider.
  extraConfigLuaPre = ''
    local osc52_terminal = vim.env.TERM_PROGRAM == "rex" or vim.env.SSH_CONNECTION ~= nil
    if osc52_terminal and vim.env.TMUX == nil then
      local osc52 = require("vim.ui.clipboard.osc52")
      vim.g.clipboard = {
        name = "OSC 52",
        copy = {
          ["+"] = osc52.copy("+"),
          ["*"] = osc52.copy("*"),
        },
        paste = {
          ["+"] = osc52.paste("+"),
          ["*"] = osc52.paste("*"),
        },
      }
    end
  '';

  # Claude runs in a Rex pane instead of a terminal buffer inside Neovim.
  extraConfigLua = ''
    -- tmux started from a Rex pane inherits REX_BLOCK; it must keep tmux behaviour.
    local function in_rex()
      return vim.env.REX_BLOCK ~= nil and vim.env.REX_BLOCK ~= "" and vim.env.TMUX == nil
    end

    local function rex_json(argv)
      local ok, result = pcall(function()
        local out = vim.system(argv, { text = true }):wait().stdout
        if out == nil or out == "" then
          return nil
        end
        return vim.json.decode(out)
      end)
      if not ok then
        return nil
      end
      return result
    end

    local function rex_claude_block()
      if not in_rex() then
        return nil
      end
      local who = rex_json({ "rex", "whoami", "--json" })
      local list = rex_json({ "rex", "block", "ls", "--json" })
      if who == nil or list == nil then
        return nil
      end
      for _, block in ipairs(list.blocks or {}) do
        if block.label == "claude" and block.window_id == who.window_id then
          return block.block_id
        end
      end
      return nil
    end

    function _G.rex_claude_focus()
      local id = rex_claude_block()
      if id == nil then
        return false
      end
      vim.system({ "rex", "focus", id })
      return true
    end

    function _G.rex_claude_focus_key()
      if in_rex() then
        _G.rex_claude_focus()
      else
        vim.cmd("ClaudeCodeFocus")
      end
    end

    function _G.rex_claude_open()
      if not in_rex() then
        vim.cmd("ClaudeCode")
        return
      end
      if _G.rex_claude_focus() then
        return
      end

      local port = nil
      local ok, claudecode = pcall(require, "claudecode")
      if ok and claudecode.state ~= nil then
        port = claudecode.state.port
      end

      local argv = {
        "rex", "split",
        "-b", vim.env.REX_BLOCK,
        "--split=right",
        "--ratio", "35",
        "--label", "claude",
        "-c", vim.fn.getcwd(),
      }
      if port ~= nil then
        table.insert(argv, "--env")
        table.insert(argv, "CLAUDE_CODE_SSE_PORT=" .. tostring(port))
      end
      table.insert(argv, "--")
      table.insert(argv, "claude")
      vim.system(argv)
    end
  '';

  clipboard.providers.xclip.enable = !pkgs.stdenv.hostPlatform.isDarwin; # for unnamedplus

  colorschemes.mini-base16 = {
    enable = true;
    settings = {
      inherit palette;
      plugins.default = true;
    };
    # Gutter (line numbers, signs, folds) on the editor background, not on a lighter strip.
    # The cursor line keeps its highlight there (CursorLineNr, CursorLineSign).
    luaConfig.post = ''
      vim.g.colors_name = "merino-dark"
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
    '';
  };

  plugins = {
    mini-icons = {
      enable = true;
      mockDevIcons = true;
    };
    mini-pairs.enable = true;
    which-key = {
      enable = true;
      settings.spec = [
        {
          __unkeyed-1 = "<leader>a";
          group = "ai (claude)";
        }
        {
          __unkeyed-1 = "<leader>b";
          group = "buffer";
        }
        {
          __unkeyed-1 = "<leader>c";
          group = "code";
        }
        {
          __unkeyed-1 = "<leader>f";
          group = "find";
        }
        {
          __unkeyed-1 = "<leader>g";
          group = "git";
        }
      ];
    };
    gitsigns.enable = true;
    lualine.enable = true;
    snacks = {
      enable = true;
      settings = {
        picker.enabled = true;
        explorer.enabled = true;
        bufdelete.enabled = true;
        image.enabled = true;
      };
    };

    treesitter = {
      enable = true;
      highlight.enable = true;
      indent.enable = true;
      grammarPackages = with config.plugins.treesitter.package.builtGrammars; [
        bash
        c_sharp
        css
        diff
        dockerfile
        eex
        elixir
        embedded_template
        fish
        gitcommit
        go
        gomod
        gosum
        heex
        html
        javascript
        jsdoc
        json
        lua
        luadoc
        markdown
        markdown_inline
        nix
        python
        query
        regex
        ruby
        sql
        svelte
        toml
        tsx
        typescript
        vim
        vimdoc
        yaml
      ];
    };

    render-markdown = {
      enable = true;
      # "hide" conceals the closing fence, and with it the Snacks image (mermaid) drawn below
      settings.code.border = "thin";
    };

    lspconfig.enable = true; # default configs for the servers in `lsp.servers`
    blink-cmp = {
      enable = true;
      settings.keymap.preset = "enter";
    };
    conform-nvim = {
      enable = true;
      autoInstall.enable = false; # from the project's devShell
      settings = {
        notify_no_formatters = false;
        format_on_save = {
          timeout_ms = 1000;
          lsp_format = "fallback";
        };
        formatters_by_ft = {
          go = [
            "goimports"
            "gofumpt"
          ];
          python = [ "black" ];
          lua = [ "stylua" ];
          nix = [ "nixfmt" ];
          sh = [ "shfmt" ];
          htmldjango = [ "djlint" ];
          javascript = [ "prettier" ];
          javascriptreact = [ "prettier" ];
          typescript = [ "prettier" ];
          typescriptreact = [ "prettier" ];
          css = [ "prettier" ];
          html = [ "prettier" ];
          json = [ "prettier" ];
          yaml = [ "prettier" ];
          markdown = [ "prettier" ];
        };
      };
    };

    claudecode = {
      enable = true;
      # The tmux pane's @claude_ide_port points Claude Code at this Neovim
      # (prefix a, tmux.nix). In Rex, <leader>ac opens a Rex pane and passes
      # CLAUDE_CODE_SSE_PORT there instead (extraConfigLua below).
      luaConfig.post = ''
        local claudecode = require("claudecode")
        local selection = require("claudecode.selection")

        local pane = vim.env.TMUX_PANE
        if pane and claudecode.state.port then
          vim.system({ "tmux", "set-option", "-p", "-t", pane, "@claude_ide_port", tostring(claudecode.state.port) })
          vim.api.nvim_create_autocmd("VimLeavePre", {
            callback = function()
              vim.system({ "tmux", "set-option", "-pu", "-t", pane, "@claude_ide_port" }):wait()
            end,
          })
        end

        -- Selections are only sent when they change; send the current one to a new client too.
        local process_mention_queue = claudecode.process_mention_queue
        claudecode.process_mention_queue = function(from_new_connection)
          process_mention_queue(from_new_connection)
          if from_new_connection then
            vim.defer_fn(function()
              local latest = selection.get_latest_selection()
              if latest then
                selection.send_selection_update(latest)
              end
            end, claudecode.state.config.connection_wait_delay)
          end
        end
      '';
    };
  };

  # claudecode would add nixpkgs' claude-code; use the `claude` already on PATH instead.
  dependencies.claude-code.enable = false;

  withRuby = false;
  withPython3 = false;

  extraPackages = with pkgs; [
    nixfmt
    shfmt
    imagemagick # snacks image
    mmdc
  ];

  lsp = {
    servers =
      let
        fromPath = {
          enable = true;
          package = null; # from the project's devShell
        };
      in
      {
        gopls = fromPath;
        vtsls = fromPath;
        pyright = fromPath;
        ruff = fromPath;
        ruby_lsp = fromPath;
        svelte = fromPath;
        lua_ls = fromPath;
        roslyn_ls = fromPath;
        elixirls = fromPath // {
          config.cmd = [ "elixir-ls" ]; # lspconfig has no default command for it
        };

        jsonls.enable = true;
        marksman.enable = true;
        taplo.enable = true;
        dockerls.enable = true;
        docker_compose_language_service.enable = true;
        nixd.enable = true;
        fish_lsp.enable = true; # also formats, with fish_indent
      };
    # Neovim already maps K, grn, gra, grr, gri and [d / ]d.
    keymaps = [
      {
        key = "gd";
        lspBufAction = "definition";
        options.desc = "Goto definition";
      }
      {
        key = "gr";
        action = picker "picker.lsp_references";
        options.desc = "References";
      }
      {
        key = "gy";
        lspBufAction = "type_definition";
        options.desc = "Goto type definition";
      }
      {
        mode = [
          "n"
          "x"
        ];
        key = "<leader>ca";
        lspBufAction = "code_action";
        options.desc = "Code action";
      }
      {
        key = "<leader>cr";
        lspBufAction = "rename";
        options.desc = "Rename";
      }
      {
        key = "<leader>cd";
        action.__raw = "vim.diagnostic.open_float";
        options.desc = "Line diagnostics";
      }
    ];
  };

  keymaps = [
    # Find (Snacks picker)
    {
      key = "<leader><space>";
      action = picker "picker.files";
      options.desc = "Find files";
    }
    {
      key = "<leader>ff";
      action = picker "picker.files";
      options.desc = "Find files";
    }
    {
      key = "<leader>/";
      action = picker "picker.grep";
      options.desc = "Grep";
    }
    {
      key = "<leader>fb";
      action = picker "picker.buffers";
      options.desc = "Buffers";
    }
    {
      key = "<leader>fr";
      action = picker "picker.recent";
      options.desc = "Recent files";
    }
    {
      key = "<leader>e";
      action = picker "explorer";
      options.desc = "File explorer";
    }
    {
      key = "<leader>cf";
      action.__raw = "function() require('conform').format({ lsp_format = 'fallback' }) end";
      options.desc = "Format";
    }

    # Buffers and windows
    {
      key = "[b";
      action = "<cmd>bprevious<cr>";
      options.desc = "Previous buffer";
    }
    {
      key = "]b";
      action = "<cmd>bnext<cr>";
      options.desc = "Next buffer";
    }
    {
      key = "<leader>bd";
      action = picker "bufdelete";
      options.desc = "Delete buffer";
    }
    {
      key = "<C-h>";
      action = "<C-w>h";
    }
    {
      key = "<C-j>";
      action = "<C-w>j";
    }
    {
      key = "<C-k>";
      action = "<C-w>k";
    }
    {
      key = "<C-l>";
      action = "<C-w>l";
    }

    # Editing
    {
      mode = [
        "n"
        "i"
        "x"
        "s"
      ];
      key = "<C-s>";
      action = "<cmd>write<cr><esc>";
      options.desc = "Save";
    }
    {
      mode = [
        "n"
        "i"
      ];
      key = "<esc>";
      action = "<cmd>nohlsearch<cr><esc>";
      options.desc = "Clear search highlight";
    }

    # Claude Code (claudecode.nvim). In Rex, Claude lives in a Rex pane; elsewhere
    # (tmux, standalone) it keeps the plugin's own terminal.
    {
      key = "<leader>ac";
      action.__raw = "function() rex_claude_open() end";
      options.desc = "Toggle Claude";
    }
    {
      key = "<leader>af";
      action.__raw = "function() rex_claude_focus_key() end";
      options.desc = "Focus Claude";
    }
    {
      key = "<leader>ab";
      action = "<cmd>ClaudeCodeAdd %<cr>";
      options.desc = "Add buffer to Claude";
    }
    {
      mode = "x";
      key = "<leader>as";
      action = "<cmd>ClaudeCodeSend<cr>";
      options.desc = "Send selection to Claude";
    }
    {
      key = "<leader>aa";
      action = "<cmd>ClaudeCodeDiffAccept<cr>";
      options.desc = "Accept diff";
    }
    {
      key = "<leader>ad";
      action = "<cmd>ClaudeCodeDiffDeny<cr>";
      options.desc = "Deny diff";
    }
  ];
}
