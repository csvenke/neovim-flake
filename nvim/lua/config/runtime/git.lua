local path = require("config.lib.path")
local Worktree = require("config.lib.worktree")
local workspace = require("config.runtime.workspace")

-- Thin Neovim runtime adapter over `sap` for bare-worktree repositories,
-- plus standard git worktree detection for non-sap callers (e.g. Telescope).
local M = {}

---@return boolean
local function ensure_sap()
  return vim.fn.executable("sap") == 1
end

---@param args string[]
---@param opts? vim.SystemOpts
---@return vim.SystemCompleted?, string?
local function run_sap(args, opts)
  if not ensure_sap() then
    return nil, "sap not available"
  end

  local cmd = { "sap" }
  vim.list_extend(cmd, args)
  local sys_opts = vim.tbl_extend("force", { text = true }, opts or {})
  return vim.system(cmd, sys_opts):wait(), nil
end

---@param result vim.SystemCompleted
---@param fallback string
---@return string
local function extract_error(result, fallback)
  local stderr = vim.trim(result.stderr or "")
  if stderr ~= "" then
    return stderr
  end

  local stdout = vim.trim(result.stdout or "")
  if stdout ~= "" then
    return stdout
  end

  return fallback
end

---@param value unknown
---@param label string
---@return string?, string?
local function validate_arg(value, label)
  if type(value) ~= "string" then
    return nil, "Invalid " .. label
  end

  local trimmed = vim.trim(value)
  if trimmed == "" or trimmed:sub(1, 1) == "-" then
    return nil, "Invalid " .. label
  end

  return trimmed, nil
end

---@return string?, string?
function M.sap_root()
  local result, err = run_sap({ "root" })
  if err or not result then
    return nil, err
  end

  if result.code ~= 0 then
    return nil, extract_error(result, "Not in a sap worktree repository")
  end

  local root = vim.trim(result.stdout or "")
  if root == "" then
    return nil, "Failed to determine sap root"
  end

  return root, nil
end

---@return Worktree[]
function M.worktree_list()
  local result, err = run_sap({ "list", "--json" })
  if err or not result or result.code ~= 0 or not result.stdout then
    return {}
  end

  local ok, decoded = pcall(vim.json.decode, result.stdout)
  if not ok or type(decoded) ~= "table" then
    return {}
  end

  local max_name_length = 0
  local max_branch_length = 0
  local wrapper_length = 2

  ---@type Worktree[]
  local worktrees = {}

  for _, entry in ipairs(decoded) do
    if type(entry) == "table" then
      local worktree = Worktree.from_sap(entry)

      if not worktree.bare then
        max_name_length = math.max(max_name_length, #worktree.name)
        if worktree.detached then
          max_branch_length = math.max(max_branch_length, #"detached HEAD")
        elseif worktree.branch then
          max_branch_length = math.max(max_branch_length, #worktree.branch)
        end
      end

      table.insert(worktrees, worktree)
    end
  end

  for _, worktree in ipairs(worktrees) do
    worktree.display = worktree:to_display_string(max_name_length, max_branch_length + wrapper_length)
  end

  return worktrees
end

---@return Worktree[]
function M.get_worktrees()
  local all_worktrees = M.worktree_list()
  local worktrees = {}

  for _, worktree in ipairs(all_worktrees) do
    if not worktree.bare then
      table.insert(worktrees, worktree)
    end
  end

  table.sort(worktrees, function(a, b)
    return a.name < b.name
  end)

  return worktrees
end

---@class SapBranches
---@field local_branches string[]
---@field remote_branches string[]

---@return SapBranches, string?
function M.branches()
  local empty = { local_branches = {}, remote_branches = {} }
  local result, err = run_sap(
    { "branches", "--json", "--fetch" },
    { timeout = 10000, env = { GIT_TERMINAL_PROMPT = "0" } }
  )
  if err or not result then
    return empty, err
  end

  if result.code ~= 0 then
    result, err = run_sap({ "branches", "--json" })
    if err or not result then
      return empty, err
    end
  end

  if result.code ~= 0 then
    return empty, extract_error(result, "Failed to list branches")
  end

  local ok, decoded = pcall(vim.json.decode, result.stdout or "")
  if not ok or type(decoded) ~= "table" then
    return empty, "Failed to parse branches"
  end

  return {
    local_branches = type(decoded["local"]) == "table" and decoded["local"] or {},
    remote_branches = type(decoded.remote) == "table" and decoded.remote or {},
  },
    nil
end

---@return string?, string?
function M.worktree_add_detached()
  local result, err = run_sap({ "add", "-d", "--no-hooks", "-p" })
  if err or not result then
    return nil, err
  end

  if result.code ~= 0 then
    return nil, extract_error(result, "Failed to add detached worktree")
  end

  local created = vim.trim(result.stdout or "")
  if created == "" then
    return nil, "Failed to add detached worktree"
  end

  return created, nil
end

---@param branch string
---@return string?, string?
function M.worktree_add_new(branch)
  local valid_branch, validation_err = validate_arg(branch, "branch name")
  if not valid_branch then
    return nil, validation_err
  end

  local dir = valid_branch:gsub("/", "-")

  local result, err = run_sap({ "add", "-b", valid_branch, dir, "--no-hooks", "-p" })
  if err or not result then
    return nil, err
  end

  if result.code ~= 0 then
    return nil, extract_error(result, "Failed to add worktree")
  end

  local created = vim.trim(result.stdout or "")
  if created == "" then
    return nil, "Failed to add worktree"
  end

  return created, nil
end

---@param branch string
---@return string?, string?
function M.worktree_add_existing(branch)
  local valid_branch, validation_err = validate_arg(branch, "branch name")
  if not valid_branch then
    return nil, validation_err
  end

  local result, err = run_sap({ "add", "-e", valid_branch, "--no-hooks", "-p" })
  if err or not result then
    return nil, err
  end

  if result.code ~= 0 then
    return nil, extract_error(result, "Failed to add worktree")
  end

  local created = vim.trim(result.stdout or "")
  if created == "" then
    return nil, "Failed to add worktree"
  end

  return created, nil
end

---@param branch string
---@param cwd? string
---@return string?, string?
function M.worktree_assign_branch(branch, cwd)
  local valid_branch, validation_err = validate_arg(branch, "branch name")
  if not valid_branch then
    return nil, validation_err
  end

  local opts = cwd and { cwd = cwd } or nil
  local result, err = run_sap({ "branch", valid_branch }, opts)
  if err or not result then
    return nil, err
  end

  if result.code ~= 0 then
    return nil, extract_error(result, "Failed to assign branch")
  end

  return valid_branch, nil
end

---@param worktree Worktree
---@return Worktree?, string?
function M.worktree_switch(worktree)
  if worktree.prunable then
    return nil, "Can't switch to prunable worktree"
  end
  if not path.is_directory(worktree.path) then
    return nil, "Can't switch to worktree that does not exist"
  end
  if worktree:is_active() then
    return nil, "Can't switch to active worktree"
  end

  workspace.change_current_directory(worktree.path)

  vim.wait(3000, function()
    return worktree:is_active()
  end)

  if not worktree:is_active() then
    return nil, "Failed to switch to worktree"
  end

  return worktree, nil
end

---@param worktree Worktree
---@return Worktree?, string?
function M.worktree_remove(worktree)
  if not ensure_sap() then
    return nil, "sap not available"
  end

  if worktree.locked then
    return nil, "Can't remove locked worktree"
  end
  if worktree:is_active() then
    return nil, "Can't remove active worktree"
  end

  local name, validation_err = validate_arg(worktree.name, "worktree name")
  if not name then
    return nil, validation_err
  end

  local result, err = run_sap({ "remove", name })
  if err or not result then
    return nil, err
  end

  if result.code == 0 then
    return worktree, nil
  end

  local error_msg = extract_error(result, "Failed to remove worktree")
  if error_msg:find("worktree has uncommitted changes", 1, true) then
    local choice =
      vim.fn.confirm("Worktree contains modified or untracked files, use --force to delete it?", "&Yes\n&No", 2)
    if choice ~= 1 then
      return nil, "Worktree removal cancelled"
    end

    local force_result, force_err = run_sap({ "remove", name, "-f" })
    if force_err or not force_result then
      return nil, force_err
    end

    if force_result.code == 0 then
      return worktree, nil
    end

    return nil, extract_error(force_result, "Failed to remove worktree")
  end

  return nil, error_msg
end

---@param worktrees Worktree[]
---@return Worktree?
function M.get_active_worktree(worktrees)
  for _, worktree in ipairs(worktrees) do
    if worktree:is_active() then
      return worktree
    end
  end

  return nil
end

---@class WorktreeSelectArgs
---@field prompt string
---@field on_select fun(worktree: Worktree)
---@field on_empty? fun()

---@param args WorktreeSelectArgs
function M.worktree_select(args)
  local worktrees = M.get_worktrees()

  if #worktrees == 0 then
    if args.on_empty then
      args.on_empty()
    end
    return
  end

  vim.ui.select(
    worktrees,
    {
      prompt = args.prompt,
      ---@param worktree Worktree
      format_item = function(worktree)
        return worktree.display
      end,
    },
    ---@param worktree Worktree?
    function(worktree)
      if worktree then
        args.on_select(worktree)
      end
    end
  )
end

function M.is_inside_worktree()
  local result = vim.system({ "git", "rev-parse", "--is-inside-work-tree" }, { text = true }):wait()
  return result.code == 0 and result.stdout and result.stdout:match("true") ~= nil or false
end

return M
