# Debugging with nvim-dap.
#
# Each selected language has local launch, local attach and remote configs.
# .vscode/launch.json files are picked up automatically by nvim-dap.
{ lib, pkgs, ... }:
let
  pythonDebug = pkgs.python3.withPackages (ps: [ ps.debugpy ]);
  jsDebug = lib.getExe pkgs.vscode-js-debug;
  codelldb = lib.getExe' pkgs.vscode-extensions.vadimcn.vscode-lldb.adapter "codelldb";
  elixirDebug = lib.getExe' pkgs.elixir-ls "elixir-debug-adapter";
  delve = lib.getExe pkgs.delve;
in
{
  plugins = {
    dap.enable = true;

    dap-go = {
      enable = true;
      settings.delve.path = delve;
    };

    dap-python = {
      enable = true;
      adapterPythonPath = lib.getExe pythonDebug;
      settings.console = "integratedTerminal";
    };

    dap-ui.enable = true;
    dap-virtual-text.enable = true;
  };

  extraConfigLuaPost = ''
    local dap = require("dap")
    local dapui = require("dapui")
    local js_debug_command = "${jsDebug}"
    local codelldb_command = "${codelldb}"
    local elixir_debug_command = "${elixirDebug}"
    local python_debug_command = "${lib.getExe pythonDebug}"

    local function input(prompt, default)
      return vim.fn.input(prompt, default or "")
    end

    local function input_port(prompt, default)
      return tonumber(input(prompt, default)) or tonumber(default)
    end

    local function pick_process()
      return require("dap.utils").pick_process()
    end

    local function split_args(value)
      return vim.split(value, "%s+", { trimempty = true })
    end

    -- nvim-dap resolves functions in configuration values when a session starts.

    -- Go remote attach. Use a server adapter with no local dlv: the debuggee
    -- must be running with `dlv --headless --listen=...` (or forwarded by SSH).
    dap.adapters["go-remote"] = function(callback, config)
      local connect = config.connect or config
      callback({
        type = "server",
        host = connect.host or "127.0.0.1",
        port = assert(connect.port, "go remote attach needs a port"),
      })
    end

    table.insert(dap.configurations.go, {
      type = "go-remote",
      name = "Attach remote (dlv --headless)",
      request = "attach",
      mode = "remote",
      connect = function()
        return {
          host = input("Remote host [127.0.0.1]: ", "127.0.0.1"),
          port = input_port("Remote port [38697]: ", "38697"),
        }
      end,
      substitutePath = function()
        local remote = input("Remote project path (empty = same as local): ", "")
        if remote == "" then
          return nil
        end
        return { { from = vim.fn.getcwd(), to = remote } }
      end,
    })

    -- Python attach to a local PID. debugpy injects itself when processId is set.
    dap.adapters["python-pid"] = {
      type = "executable",
      command = python_debug_command,
      args = { "-m", "debugpy.adapter" },
      options = { source_filetype = "python" },
    }

    table.insert(dap.configurations.python, {
      type = "python-pid",
      name = "Attach to process (PID)",
      request = "attach",
      processId = pick_process,
      justMyCode = false,
      cwd = "''${workspaceFolder}",
    })

    -- JavaScript / TypeScript via vscode-js-debug.
    local function js_adapter()
      return {
        type = "server",
        host = "127.0.0.1",
        port = "''${port}",
        executable = {
          command = js_debug_command,
          args = { "''${port}" },
        },
      }
    end

    dap.adapters["pwa-node"] = js_adapter()
    dap.adapters["pwa-chrome"] = js_adapter()

    local js_filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" }
    local js_configs = {
      {
        type = "pwa-node",
        name = "Launch current file",
        request = "launch",
        program = "''${file}",
        cwd = "''${workspaceFolder}",
        sourceMaps = true,
        skipFiles = { "<node_internals>/**" },
      },
      {
        type = "pwa-node",
        name = "Launch current file (arguments)",
        request = "launch",
        program = "''${file}",
        args = function()
          return split_args(input("Arguments: ", ""))
        end,
        cwd = "''${workspaceFolder}",
        sourceMaps = true,
        skipFiles = { "<node_internals>/**" },
      },
      {
        type = "pwa-node",
        name = "Attach to process (PID)",
        request = "attach",
        processId = pick_process,
        cwd = "''${workspaceFolder}",
      },
      {
        type = "pwa-node",
        name = "Attach remote (Node inspector)",
        request = "attach",
        address = function()
          return input("Remote host [127.0.0.1]: ", "127.0.0.1")
        end,
        port = function()
          return input_port("Remote port [9229]: ", "9229")
        end,
        localRoot = "''${workspaceFolder}",
        remoteRoot = function()
          return input("Remote project path: ", vim.fn.getcwd())
        end,
        sourceMaps = true,
        restart = false,
      },
      {
        type = "pwa-chrome",
        name = "Launch Chrome (http://localhost:3000)",
        request = "launch",
        url = "http://localhost:3000",
        webRoot = "''${workspaceFolder}",
        sourceMaps = true,
      },
      {
        type = "pwa-chrome",
        name = "Attach Chrome (remote URL)",
        request = "attach",
        url = function()
          return input("Browser URL: ", "http://localhost:3000")
        end,
        webRoot = "''${workspaceFolder}",
        sourceMaps = true,
      },
    }

    for _, ft in ipairs(js_filetypes) do
      dap.configurations[ft] = vim.deepcopy(js_configs)
    end

    -- C / C++ / Rust via codelldb.
    dap.adapters.codelldb = {
      type = "server",
      port = "''${port}",
      executable = {
        command = codelldb_command,
        args = { "--port", "''${port}" },
      },
    }

    local native_configs = {
      {
        type = "codelldb",
        name = "Launch executable",
        request = "launch",
        program = function()
          return input("Path to executable: ", vim.fn.getcwd() .. "/")
        end,
        cwd = "''${workspaceFolder}",
        stopOnEntry = false,
      },
      {
        type = "codelldb",
        name = "Launch executable (arguments)",
        request = "launch",
        program = function()
          return input("Path to executable: ", vim.fn.getcwd() .. "/")
        end,
        args = function()
          return split_args(input("Arguments: ", ""))
        end,
        cwd = "''${workspaceFolder}",
        stopOnEntry = false,
      },
      {
        type = "codelldb",
        name = "Attach to process (PID)",
        request = "attach",
        pid = pick_process,
        cwd = "''${workspaceFolder}",
      },
      {
        type = "codelldb",
        name = "Attach remote (gdb-remote / lldb-server)",
        request = "attach",
        targetCreateCommands = function()
          local program = input("Local executable path: ", vim.fn.getcwd() .. "/")
          return { "target create " .. program }
        end,
        processCreateCommands = function()
          local host = input("Remote host [127.0.0.1]: ", "127.0.0.1")
          local port = input_port("Remote debug port [1234]: ", "1234")
          return { "gdb-remote " .. host .. ":" .. port }
        end,
      },
      {
        type = "codelldb",
        name = "Launch remote (lldb-server platform)",
        request = "launch",
        program = function()
          return input("Local executable path: ", vim.fn.getcwd() .. "/")
        end,
        initCommands = function()
          local platform = input("Remote platform [remote-linux]: ", "remote-linux")
          local host = input("Remote host [127.0.0.1]: ", "127.0.0.1")
          local port = input_port("Remote lldb-server port [12345]: ", "12345")
          return {
            "platform select " .. platform,
            "platform connect connect://" .. host .. ":" .. port,
          }
        end,
        cwd = "''${workspaceFolder}",
      },
    }

    local native_filetypes = { "c", "cpp", "rust" }
    for _, ft in ipairs(native_filetypes) do
      dap.configurations[ft] = vim.deepcopy(native_configs)
    end

    -- Elixir via ElixirLS debug adapter.
    dap.adapters.mix_task = function(callback, config)
      local adapter = {
        type = "executable",
        command = elixir_debug_command,
        args = {},
      }
      local extra_opts = config.elsElixirOpts or (config.env and config.env.ELS_ELIXIR_OPTS)
      if extra_opts then
        adapter.options = { env = { ELS_ELIXIR_OPTS = extra_opts } }
      end
      callback(adapter)
    end

    dap.defaults.elixir.exception_breakpoints = {}

    dap.configurations.elixir = {
      {
        type = "mix_task",
        name = "mix test",
        request = "launch",
        task = "test",
        taskArgs = { "--trace" },
        startApps = true,
        projectDir = "''${workspaceFolder}",
        requireFiles = {
          "test/**/test_helper.exs",
          "test/**/*_test.exs",
        },
      },
      {
        type = "mix_task",
        name = "mix task (prompt)",
        request = "launch",
        task = function()
          return input("Mix task: ", "test")
        end,
        taskArgs = function()
          return split_args(input("Task args: ", ""))
        end,
        projectDir = "''${workspaceFolder}",
        startApps = true,
      },
      {
        type = "mix_task",
        name = "Attach remote node",
        request = "attach",
        projectDir = "''${workspaceFolder}",
        remoteNode = function()
          return input("Remote node (name@host): ", "")
        end,
        debugAutoInterpretAllModules = false,
        debugInterpretModulesPatterns = function()
          local patterns = input("Module patterns (comma separated): ", "MyApp.*,MyAppWeb.*")
          return vim.split(patterns, ",%s*", { trimempty = true })
        end,
        elsElixirOpts = function()
          local name = input("Local node name [elixir_ls_dap]: ", "elixir_ls_dap")
          local cookie = input("Erlang cookie: ", "")
          return "--sname " .. name .. " --cookie " .. cookie
        end,
      },
    }

    -- Map VSCode launch.json adapter types to Neovim filetypes.
    require("dap.ext.vscode").type_to_filetypes = vim.tbl_extend("force",
      require("dap.ext.vscode").type_to_filetypes or {},
      {
        go = { "go" },
        delve = { "go" },
        ["go-remote"] = { "go" },
        python = { "python" },
        debugpy = { "python" },
        ["python-pid"] = { "python" },
        ["pwa-node"] = js_filetypes,
        ["pwa-chrome"] = js_filetypes,
        codelldb = native_filetypes,
        lldb = native_filetypes,
        mix_task = { "elixir" },
      })

    -- Open the UI automatically while debugging.
    dap.listeners.before.attach.dapui_config = function()
      dapui.open()
    end
    dap.listeners.before.launch.dapui_config = function()
      dapui.open()
    end
    dap.listeners.before.event_terminated.dapui_config = function()
      dapui.close()
    end
    dap.listeners.before.event_exited.dapui_config = function()
      dapui.close()
    end
  '';

  keymaps = [
    {
      key = "<leader>db";
      action.__raw = "function() require('dap').toggle_breakpoint() end";
      options.desc = "Toggle breakpoint";
    }
    {
      key = "<leader>dB";
      action.__raw = "function() require('dap').set_breakpoint(vim.fn.input('Breakpoint condition: ')) end";
      options.desc = "Conditional breakpoint";
    }
    {
      key = "<leader>dc";
      action.__raw = "function() require('dap').continue() end";
      options.desc = "Continue / start debugging";
    }
    {
      key = "<leader>di";
      action.__raw = "function() require('dap').step_into() end";
      options.desc = "Step into";
    }
    {
      key = "<leader>do";
      action.__raw = "function() require('dap').step_over() end";
      options.desc = "Step over";
    }
    {
      key = "<leader>dO";
      action.__raw = "function() require('dap').step_out() end";
      options.desc = "Step out";
    }
    {
      key = "<leader>dt";
      action.__raw = "function() require('dap').terminate() end";
      options.desc = "Terminate";
    }
    {
      key = "<leader>du";
      action.__raw = "function() require('dapui').toggle() end";
      options.desc = "Toggle debugger UI";
    }
    {
      key = "<leader>de";
      action.__raw = "function() require('dapui').eval() end";
      options.desc = "Evaluate expression";
    }
    {
      key = "<leader>dr";
      action.__raw = "function() require('dap').repl.open() end";
      options.desc = "Open debug REPL";
    }
  ];
}
