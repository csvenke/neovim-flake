local text = require("config.lib.text")
local icons = require("config.lib.icons")

---@class WorktreeArgs
---@field name? string
---@field path? string
---@field sha? string
---@field short_sha? string
---@field branch? string
---@field bare? boolean
---@field detached? boolean
---@field locked? boolean
---@field prunable? boolean

---@class SapWorktreeEntry
---@field path? string
---@field head? string
---@field branch? string|vim.NIL
---@field bare? boolean
---@field detached? boolean
---@field locked? boolean
---@field lock_reason? string|vim.NIL
---@field prunable? boolean
---@field prunable_reason? string|vim.NIL

---@class Worktree
---@field name string
---@field path string
---@field sha string
---@field short_sha string
---@field branch string?
---@field bare boolean
---@field detached boolean
---@field locked boolean
---@field prunable boolean
---@field display string
---@field to_display_string fun(self: Worktree, max_name_length: number, max_branch_length: number): string
---@field is_active fun(self: Worktree): boolean

local Worktree = {}
Worktree.__index = Worktree

---@param value unknown
---@return string?
local function nullable_string(value)
  if type(value) ~= "string" or value == "" then
    return nil
  end
  return value
end

---@param args WorktreeArgs
---@return Worktree
function Worktree.new(args)
  local self = setmetatable({
    name = args.name or "",
    path = args.path or "",
    sha = args.sha or "0000000000000000000000000000000000000000",
    short_sha = args.short_sha or "0000000",
    branch = args.branch,
    bare = args.bare or false,
    detached = args.detached or false,
    locked = args.locked or false,
    prunable = args.prunable or false,
    display = "",
  }, Worktree)

  return self
end

---@param entry SapWorktreeEntry
---@return Worktree
function Worktree.from_sap(entry)
  local worktree_path = nullable_string(entry.path)
  local name = nil
  if worktree_path then
    name = worktree_path:match("([^/]+)$") or "unknown"
  end

  local head = nullable_string(entry.head)
  local short_sha = head and head:sub(1, 7) or nil
  local branch = nullable_string(entry.branch)

  return Worktree.new({
    name = name,
    path = worktree_path,
    sha = head,
    short_sha = short_sha,
    branch = branch,
    bare = entry.bare == true,
    detached = entry.detached == true,
    locked = entry.locked == true,
    prunable = entry.prunable == true,
  })
end

---@param max_name_length number
---@param max_branch_length number
---@return string
function Worktree:to_display_string(max_name_length, max_branch_length)
  local items = {}

  if self.name then
    table.insert(items, icons.git .. " ")
    table.insert(items, text.pad_right(self.name, max_name_length))
    table.insert(items, "|")
  end

  if self.short_sha then
    table.insert(items, self.short_sha)
  end

  if self.detached then
    table.insert(items, text.pad_right("(detached HEAD)", max_branch_length))
  elseif self.branch then
    table.insert(items, text.pad_right(string.format("[%s]", self.branch), max_branch_length))
  end

  if self.locked then
    table.insert(items, "locked")
  end

  if self.prunable then
    table.insert(items, "prunable")
  end

  return table.concat(items, " ")
end

function Worktree:is_active()
  return vim.fs.normalize(vim.fn.getcwd()) == vim.fs.normalize(self.path)
end

return Worktree
