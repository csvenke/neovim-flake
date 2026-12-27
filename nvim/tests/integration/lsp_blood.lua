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
        assert.are.equal(":///,://", vim.bo[context.bufnr].comments)
        assert.is_true(vim.bo[context.bufnr].expandtab)
        assert.are.equal(4, vim.bo[context.bufnr].shiftwidth)
        assert.are.equal("v:lua.require'blood.indent'.get(v:lnum)", vim.bo[context.bufnr].indentexpr)

        local ok, parser = pcall(vim.treesitter.get_parser, context.bufnr, "blood")
        assert.is_true(ok)
        assert.is_truthy(parser)

        local ok_hl, hl_query = pcall(vim.treesitter.query.get, "blood", "highlights")
        assert.is_true(ok_hl)
        assert.is_truthy(hl_query)

        local ok_folds, folds_query = pcall(vim.treesitter.query.get, "blood", "folds")
        assert.is_true(ok_folds)
        assert.is_truthy(folds_query)

        local indent_buf = vim.api.nvim_create_buf(false, true)
        vim.bo[indent_buf].filetype = "blood"
        vim.api.nvim_buf_set_lines(indent_buf, 0, -1, false, {
          "struct User {",
          "id: i64,",
          "}",
          "enum Msg {",
          "Ping,",
          "}",
          "fn main() {",
          "    let x = foo(",
          "1,",
          ")",
          "}",
        })

        local blood_indent = require("blood.indent")
        vim.api.nvim_buf_call(indent_buf, function()
          assert.are.equal(4, blood_indent.get(2))
          assert.are.equal(4, blood_indent.get(5))
          assert.are.equal(4, blood_indent.get(8))
          assert.are.equal(8, blood_indent.get(9))
        end)
        vim.api.nvim_buf_delete(indent_buf, { force = true })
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
