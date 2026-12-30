{
  pkgs,
  lib,
  stdenv,
  nib,
  sap,
}:

with pkgs;
[
  ### Core ###
  gcc
  ripgrep
  fd
  findutils
  wget
  curl
  unzip
  gzip
  gnumake
  gnutar
  gnused
  gnugrep
  xdg-utils

  ### Direnv ###
  direnv
  nix-direnv

  ### Git ###
  git
  sap

  ### Lsp ###
  libfaketime

  ### Lua ###
  lua-language-server
  stylua

  ### Nix ###
  nib
  nixfmt

  ### Bash ###
  bash-language-server
  shfmt
  shellcheck

  ### Python ###
  pyright
  ruff

  ### kdl ###
  kdlfmt

  ### Markdown ###
  markdown-oxide

  ### Yaml ###
  yaml-language-server

  ### TOML ###
  taplo

  ### Json, eslint, markdown, css, html ###
  vscode-langservers-extracted

  ### css variables ###
  css-variables-language-server

  ### Prettier ###
  prettierd

  ### Javascript/Typescript ###
  typescript-language-server

  ### Angular ###
  angular-language-server

  ### Tailwindcss ###
  tailwindcss-language-server

  ### Dotnet ###
  roslyn-ls
  netcoredbg

  ### Java ###
  jdt-language-server

  ### Haskell ###
  haskell-language-server

  ### Rust ###
  rust-analyzer

  ### Go ###
  gopls

  ### Gleam ###
  gleam

  ### Elixir ###
  beamPackages.elixir
  beamPackages.elixir-ls

  ### Kotlin ###
  kotlin-lsp

  ### Blood ###
  blood

  ### Database ###
  sqlcmd
]
++ lib.optionals stdenv.hostPlatform.isLinux [
  inotify-tools
  xclip
  wl-clipboard
]
