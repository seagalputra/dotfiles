# Language toolchains, language servers, formatters and debug adapters.
#
# These are fallbacks on the user PATH; a project's devShell prepends its own
# binaries, so the project's versions still win when they exist.
{ pkgs, ... }:
{
  home.packages = with pkgs; [
    # Go
    go
    gopls
    gotools # goimports
    gofumpt
    delve

    # JavaScript / TypeScript
    nodejs
    typescript
    vtsls
    prettier
    eslint
    vscode-langservers-extracted # eslint LSP

    # Python
    python3
    pyright
    ruff
    black

    # Elixir
    beamPackages.elixir
    elixir-ls

    # Rust
    rustc
    cargo
    clippy
    rustfmt
    rust-analyzer
    cargo-nextest # neotest-rust

    # C / C++
    clang
    clang-tools # clangd, clang-format, clang-tidy
    cmake
    ninja
    gtest

    # Other editors servers/formatters
    lua-language-server
    stylua
    yaml-language-server
    nixfmt
    shfmt
    djlint
  ];
}
