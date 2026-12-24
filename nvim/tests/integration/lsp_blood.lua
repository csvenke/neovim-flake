-- luacheck: globals describe it assert

local bootstrap = require("integration_test.bootstrap")
local runner = require("integration_test.lsp_runner")

runner.define({
  describe = "Blood integration test",
  it = "attaches and resolves local definitions",
  client_name = "blood",
  timeout_ms = 30000,
  request_timeout_ms = 2000,
  probes = {
    {
      type = "attach",
      assert = function(client, context)
        assert.are.equal("blood", client.name)
        assert.are.equal("blood", vim.bo[context.bufnr].filetype)
        assert.are.equal("// %s", vim.bo[context.bufnr].commentstring)
        local ok, parser = pcall(vim.treesitter.get_parser, context.bufnr, "blood")
        assert.is_true(ok)
        assert.is_truthy(parser)
      end,
    },
    {
      type = "definition",
      path_suffix = "main.blood",
      prepare = function(context)
        bootstrap.set_cursor(context.bufnr, "greet()", { occurrence = 2 })
      end,
      assert = function(definition, context)
        local uri = definition.targetUri or definition.uri

        assert.is_truthy(uri)
        assert.is_truthy(vim.uri_to_fname(uri):find(context.workspace_root, 1, true))
      end,
    },
  },
})
