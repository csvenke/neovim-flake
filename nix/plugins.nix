{ pkgs }:

with pkgs.vimPlugins;

[
  # Plugin dependencies
  plenary-nvim
  nui-nvim
  nvim-nio
  nvim-web-devicons

  # notify.nvim
  nvim-notify

  # theme.lua
  nordic-nvim

  # alpha.lua
  alpha-nvim

  # conform.lua
  conform-nvim

  # dadbod.lua
  vim-dadbod
  vim-dadbod-completion
  vim-dadbod-ui

  # debug/
  nvim-dap
  nvim-dap-view
  nvim-dap-virtual-text

  # direnv.lua
  direnv-nvim

  # fidget.lua
  fidget-nvim

  # flash.lua
  flash-nvim

  # gitsigns.lua
  gitsigns-nvim

  # guess-indent.lua
  guess-indent-nvim

  # grapple.lua
  grapple-nvim

  # lsp/init.lua
  nvim-lspconfig
  SchemaStore-nvim
  ## Completion
  blink-cmp
  friendly-snippets
  ## Language specific
  nvim-jdtls

  # lualine.lua
  lualine-nvim

  # mini.lua
  mini-ai
  mini-bufremove
  mini-pairs

  # oil.lua
  oil-nvim

  # smart-splits.lua
  smart-splits-nvim
  smart-splits-backend-tmux

  # telescope.lua
  telescope-nvim
  telescope-fzf-native-nvim
  telescope-ui-select-nvim

  # treesitter.lua
  nvim-treesitter.withAllGrammars
  blood-nvim
  tree-sitter-blood
  nvim-treesitter-context
  nvim-ts-autotag

  # which-key.lua
  which-key-nvim

  # no-neck-pain.lua
  no-neck-pain-nvim

  # fugitive.lua
  vim-fugitive
  diffs-nvim
]
