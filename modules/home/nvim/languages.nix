# Language servers and formatters.
#
# Servers mostly use `package = null` so a project devShell can provide its own
# version; Home Manager's language-tools.nix supplies the fallback on PATH.
_:
let
  picker = fn: {
    __raw = "function() Snacks.${fn}() end";
  };
in
{
  plugins.lspconfig.enable = true;

  lsp.servers =
    let
      fromPath = {
        enable = true;
        package = null; # from the project's devShell, or Home Manager fallback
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

      clangd = fromPath;
      rust_analyzer = fromPath // {
        config.settings."rust-analyzer".check.command = "clippy";
      };
      eslint = fromPath;
      yamlls = fromPath;

      jsonls.enable = true;
      marksman.enable = true;
      taplo.enable = true;
      dockerls.enable = true;
      docker_compose_language_service.enable = true;
      nixd.enable = true;
      fish_lsp.enable = true; # also formats, with fish_indent
    };

  # Neovim already maps K, grn, gra, grr, gri and [d / ]d.
  lsp.keymaps = [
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

  plugins.conform-nvim = {
    enable = true;
    autoInstall.enable = false; # from the project's devShell or Home Manager fallback
    settings = {
      notify_no_formatters = false;
      format_on_save = {
        timeout_ms = 5000;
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
        elixir = [ "mix" ];
        rust = [ "rustfmt" ];
        c = [ "clang-format" ];
        cpp = [ "clang-format" ];
      };
    };
  };
}
