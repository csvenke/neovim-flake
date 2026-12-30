-- Filesystem helpers only. Editor/workspace transitions live under config.runtime.
local M = {}

---@param path string
local function stat(path)
  return vim.uv.fs_stat(vim.fs.normalize(path))
end

---@param directory string
function M.is_directory(directory)
  local directory_stat = stat(directory)
  return directory_stat ~= nil and directory_stat.type == "directory"
end

---@param file string
function M.is_file(file)
  local file_stat = stat(file)
  return file_stat ~= nil and file_stat.type == "file"
end

return M
