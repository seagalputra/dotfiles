# Test runner: neotest adapters for Go, JS/TS (Vitest + Jest), Python, Elixir,
# Rust and C/C++ GoogleTest.
{ pkgs, ... }:
{
  extraPlugins = [ pkgs.vimPlugins.plenary-nvim ];

  # neotest-gtest creates its data directory on require; make sure the parent
  # exists on a fresh XDG_DATA_HOME before neotest loads its adapters.
  extraConfigLuaPre = ''
    vim.fn.mkdir(vim.fn.stdpath("data") .. "/neotest-gtest", "p")
  '';

  plugins = {
    neotest = {
      enable = true;
      settings = {
        quickfix.enabled = false;
        output = {
          enabled = true;
          open_on_run = true;
        };
      };

      adapters = {
        golang.enable = true;
        python = {
          enable = true;
          settings.dap.justMyCode = false;
        };
        vitest.enable = true;
        jest.enable = true;
        elixir.enable = true;
        rust.enable = true;
        gtest.enable = true;
      };
    };
  };

  # Nixvim's gtest adapter currently emits `require('neotest-gtest')` without
  # calling `.setup()`. Configure it explicitly after neotest has started.
  extraConfigLuaPost = ''
    pcall(function()
      require("neotest-gtest").setup({ debug_adapter = "codelldb" })
    end)
  '';

  keymaps = [
    {
      key = "<leader>tn";
      action.__raw = "function() require('neotest').run.run() end";
      options.desc = "Run nearest test";
    }
    {
      key = "<leader>tf";
      action.__raw = "function() require('neotest').run.run(vim.fn.expand('%')) end";
      options.desc = "Run test file";
    }
    {
      key = "<leader>ta";
      action.__raw = "function() require('neotest').run.run(vim.fn.getcwd()) end";
      options.desc = "Run all tests";
    }
    {
      key = "<leader>td";
      action.__raw = "function() require('neotest').run.run({ strategy = 'dap' }) end";
      options.desc = "Debug nearest test";
    }
    {
      key = "<leader>tl";
      action.__raw = "function() require('neotest').run.run_last() end";
      options.desc = "Run last test";
    }
    {
      key = "<leader>to";
      action.__raw = "function() require('neotest').output_panel.toggle() end";
      options.desc = "Toggle test output";
    }
    {
      key = "<leader>ts";
      action.__raw = "function() require('neotest').summary.toggle() end";
      options.desc = "Toggle test summary";
    }
    {
      key = "<leader>tS";
      action.__raw = "function() require('neotest').run.stop() end";
      options.desc = "Stop test";
    }
    {
      key = "<leader>tw";
      action.__raw = "function() require('neotest').watch.toggle(vim.fn.expand('%')) end";
      options.desc = "Watch test file";
    }
  ];
}
