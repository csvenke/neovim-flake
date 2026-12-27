--- @type table<string, vim.lsp.Config>
local servers = {
  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/nixd.lua
  nixd = {
    settings = {
      nixd = {
        nixpkgs = {
          expr = "import <nixpkgs> { }",
        },
        formatting = {
          command = { "nixfmt" },
        },
      },
    },
    on_attach = function(client)
      local no_flake = vim.fn.findfile("flake.nix", vim.fn.getcwd()) == ""

      if no_flake then
        return
      end

      ---@diagnostic disable-next-line: undefined-field
      client.config.settings.nixd.nixpkgs.expr = "import (builtins.getFlake (toString ./.)).inputs.nixpkgs {}"
      client:notify("workspace/didChangeConfiguration", {
        settings = client.config.settings,
      })
    end,
  },

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/lua_ls.lua
  lua_ls = {
    root_dir = function(bufnr, on_dir)
      local root = vim.fs.root(bufnr, {
        ".luarc.json",
        ".luarc.jsonc",
        ".git",
        "stylua.toml",
        "selene.toml",
        "selene.yml",
      })
      on_dir(root or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr)))
    end,
    settings = {
      Lua = {
        completion = {
          callSnippet = "Replace",
        },
      },
    },
  },

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/bashls.lua
  bashls = {},

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/hls.lua
  hls = {},

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/jdtls.lua
  jdtls = {},

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/kotlin_lsp.lua
  kotlin_lsp = {
    -- JetBrains EAP builds expire ~30 days after their build date
    cmd = { "faketime", "2026-10-15", "intellij-server", "--stdio" },
  },

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/rust_analyzer.lua
  rust_analyzer = {},

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/ts_ls.lua
  ts_ls = {
    init_options = {
      hostInfo = "neovim",
      preferences = {
        importModuleSpecifierPreference = "relative",
        importModuleSpecifierEnding = "minimal",
      },
    },
  },

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/angularls.lua
  angularls = {
    on_init = function(client)
      -- Defer to ts_ls
      client.server_capabilities.referencesProvider = false
    end,
  },

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/markdown_oxide.lua
  markdown_oxide = {},

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/pyright.lua
  pyright = {},

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/ruff.lua
  ruff = {
    on_init = function(client)
      -- Defer to pyright
      client.server_capabilities.hoverProvider = false
      client.server_capabilities.renameProvider = false
    end,
  },

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/yamlls.lua
  yamlls = {
    settings = {
      yaml = {
        format = { enable = true },
        validate = { enable = true },
        schemas = require("schemastore").yaml.schemas(),
        schemaStore = {
          enable = false,
          url = "",
        },
      },
    },
  },

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/html.lua
  html = {
    filetypes = { "html", "htmlangular", "templ" },
  },

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/cssls.lua
  cssls = {},

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/css_variables.lua
  css_variables = {},

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/jsonls.lua
  jsonls = {
    settings = {
      json = {
        format = { enable = true },
        validate = { enable = true },
        schemas = require("schemastore").json.schemas(),
      },
    },
  },

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/taplo.lua
  taplo = {},

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/tailwindcss.lua
  tailwindcss = {},

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/elixirls.lua
  elixirls = {},

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/gleam.lua
  gleam = {},

  --- https://github.com/anomalyco/blood
  blood = {
    cmd = { "blood", "lsp" },
    filetypes = { "blood" },
    root_markers = { { "workspace.blood" }, { "package.blood" }, ".git" },
  },

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/gopls.lua
  gopls = {
    settings = {
      gopls = {
        analyses = {
          unusedparams = true,
        },
        staticcheck = true,
        gofumpt = true,
      },
    },
  },

  --- https://github.com/neovim/nvim-lspconfig/blob/master/lsp/roslyn_ls.lua
  roslyn_ls = {},
}

return servers
