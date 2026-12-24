vim.loader.enable()

local has_messagesopt_timeout = pcall(function()
  vim.opt.messagesopt:append("timeout:1200")
end)

local ui2_opts = {
  msg = {
    targets = {
      emsg = "msg",
      echoerr = "msg",
      lua_error = "msg",
      rpc_error = "msg",
    },
  },
}

if not has_messagesopt_timeout then
  ui2_opts.msg.msg = {
    timeout = 1200,
  }
end

require("vim._core.ui2").enable(ui2_opts)

require("config")
