---@diagnostic disable: duplicate-set-field
local Worktree = require("config.lib.worktree")

describe("config.runtime.git", function()
  local git
  local path
  local workspace
  local original_getcwd
  local original_wait
  local original_system
  local original_executable
  local original_confirm
  local original_is_directory
  local original_change_current_directory

  ---@param handler fun(cmd: string[], opts?: table): table
  local function stub_system(handler)
    vim.system = function(cmd, opts)
      local res = handler(cmd, opts)
      return {
        wait = function()
          return res
        end,
      }
    end
  end

  before_each(function()
    package.loaded["config.runtime.git"] = nil
    package.loaded["config.runtime.workspace"] = nil

    original_getcwd = vim.fn.getcwd
    original_wait = vim.wait
    original_system = vim.system
    original_executable = vim.fn.executable
    original_confirm = vim.fn.confirm

    vim.fn.executable = function(bin)
      return bin == "sap" and 1 or 0
    end

    path = require("config.lib.path")
    workspace = require("config.runtime.workspace")
    original_is_directory = path.is_directory
    original_change_current_directory = workspace.change_current_directory

    git = require("config.runtime.git")
  end)

  after_each(function()
    vim.fn.getcwd = original_getcwd
    vim.wait = original_wait
    vim.system = original_system
    vim.fn.executable = original_executable
    vim.fn.confirm = original_confirm
    path.is_directory = original_is_directory
    workspace.change_current_directory = original_change_current_directory
  end)

  describe("sap_root", function()
    it("returns trimmed sap root path on success", function()
      stub_system(function(cmd)
        assert.are.same({ "sap", "root" }, cmd)
        return { code = 0, stdout = "/home/user/repo.git\n", stderr = "" }
      end)

      local root, err = git.sap_root()

      assert.are.equal("/home/user/repo.git", root)
      assert.is_nil(err)
    end)

    it("returns nil and error outside a sap repository", function()
      stub_system(function()
        return { code = 1, stdout = "", stderr = "Error: not a bare worktree repository\n" }
      end)

      local root, err = git.sap_root()

      assert.is_nil(root)
      assert.are.equal("Error: not a bare worktree repository", err)
    end)
  end)

  describe("worktree_list and get_worktrees", function()
    it("decodes sap list --json, filters out bare entries, sorts by name, and sets display strings", function()
      local payload = vim.json.encode({
        {
          path = "/repo.git",
          head = "",
          branch = vim.NIL,
          bare = true,
          detached = false,
          locked = false,
          prunable = false,
        },
        {
          path = "/repo.git/zephyr",
          head = "2222222222222222222222222222222222222222",
          branch = vim.NIL,
          bare = false,
          detached = true,
          locked = false,
          prunable = false,
        },
        {
          path = "/repo.git/main",
          head = "1111111111111111111111111111111111111111",
          branch = "main",
          bare = false,
          detached = false,
          locked = true,
          prunable = false,
        },
      })

      stub_system(function(cmd)
        assert.are.same({ "sap", "list", "--json" }, cmd)
        return { code = 0, stdout = payload, stderr = "" }
      end)

      local worktrees = git.get_worktrees()

      assert.are.equal(2, #worktrees)
      assert.are.equal("main", worktrees[1].name)
      assert.are.equal("main", worktrees[1].branch)
      assert.is_true(worktrees[1].locked)
      assert.is_truthy(worktrees[1].display:find("1111111", 1, true))
      assert.is_truthy(worktrees[1].display:find("[main]", 1, true))
      assert.is_truthy(worktrees[1].display:find("locked", 1, true))

      assert.are.equal("zephyr", worktrees[2].name)
      assert.is_nil(worktrees[2].branch)
      assert.is_true(worktrees[2].detached)
      assert.is_truthy(worktrees[2].display:find("detached HEAD", 1, true))
    end)

    it("returns empty list gracefully in non-sap repos", function()
      stub_system(function()
        return { code = 1, stdout = "", stderr = "Error: not a sap repo" }
      end)

      assert.are.same({}, git.get_worktrees())
    end)

    it("returns empty list gracefully on invalid JSON", function()
      stub_system(function()
        return { code = 0, stdout = "not-json", stderr = "" }
      end)

      assert.are.same({}, git.worktree_list())
    end)

    it("returns empty list when sap is not executable", function()
      vim.fn.executable = function()
        return 0
      end

      assert.are.same({}, git.get_worktrees())
    end)
  end)

  describe("branches", function()
    it("decodes local and remote branches from sap branches --json --fetch", function()
      local captured_opts
      stub_system(function(cmd, opts)
        assert.are.same({ "sap", "branches", "--json", "--fetch" }, cmd)
        captured_opts = opts
        return {
          code = 0,
          stdout = vim.json.encode({
            ["local"] = { "feature/draft" },
            remote = { "feature/review-pr" },
          }),
          stderr = "",
        }
      end)

      local result, err = git.branches()

      assert.is_nil(err)
      assert.are.same({ "feature/draft" }, result.local_branches)
      assert.are.same({ "feature/review-pr" }, result.remote_branches)
      assert.are.equal(10000, captured_opts.timeout)
      assert.are.equal("0", captured_opts.env.GIT_TERMINAL_PROMPT)
    end)

    it("falls back to sap branches --json when --fetch fails", function()
      local calls = {}
      stub_system(function(cmd)
        table.insert(calls, cmd)
        if #calls == 1 then
          return { code = 1, stdout = "", stderr = "network unreachable" }
        end
        return {
          code = 0,
          stdout = vim.json.encode({
            ["local"] = { "offline-branch" },
            remote = {},
          }),
          stderr = "",
        }
      end)

      local result, err = git.branches()

      assert.is_nil(err)
      assert.are.equal(2, #calls)
      assert.are.same({ "sap", "branches", "--json", "--fetch" }, calls[1])
      assert.are.same({ "sap", "branches", "--json" }, calls[2])
      assert.are.same({ "offline-branch" }, result.local_branches)
      assert.are.same({}, result.remote_branches)
    end)
  end)

  describe("worktree add and branch assignment", function()
    it("adds a detached worktree via sap add -d --no-hooks -p", function()
      stub_system(function(cmd)
        assert.are.same({ "sap", "add", "-d", "--no-hooks", "-p" }, cmd)
        return { code = 0, stdout = "/repo.git/swift-zephyr\n", stderr = "" }
      end)

      local created, err = git.worktree_add_detached()

      assert.are.equal("/repo.git/swift-zephyr", created)
      assert.is_nil(err)
    end)

    it("adds a new branch worktree with dash-joined directory name", function()
      stub_system(function(cmd)
        assert.are.same({ "sap", "add", "-b", "feature/foo", "feature-foo", "--no-hooks", "-p" }, cmd)
        return { code = 0, stdout = "/repo.git/feature-foo\n", stderr = "" }
      end)

      local created, err = git.worktree_add_new("feature/foo")

      assert.are.equal("/repo.git/feature-foo", created)
      assert.is_nil(err)
    end)

    it("rejects empty or flag-like branch names in worktree_add_new", function()
      local called = false
      stub_system(function()
        called = true
        return { code = 0, stdout = "", stderr = "" }
      end)

      local created1, err1 = git.worktree_add_new("")
      local created2, err2 = git.worktree_add_new("  -f")

      assert.is_false(called)
      assert.is_nil(created1)
      assert.are.equal("Invalid branch name", err1)
      assert.is_nil(created2)
      assert.are.equal("Invalid branch name", err2)
    end)

    it("adds an existing branch worktree via sap add -e", function()
      stub_system(function(cmd)
        assert.are.same({ "sap", "add", "-e", "feature/review-pr", "--no-hooks", "-p" }, cmd)
        return { code = 0, stdout = "/repo.git/feature-review-pr\n", stderr = "" }
      end)

      local created, err = git.worktree_add_existing("feature/review-pr")

      assert.are.equal("/repo.git/feature-review-pr", created)
      assert.is_nil(err)
    end)

    it("assigns a branch via sap branch in the given worktree cwd", function()
      local captured_opts
      stub_system(function(cmd, opts)
        assert.are.same({ "sap", "branch", "feature/new" }, cmd)
        captured_opts = opts
        return { code = 0, stdout = "", stderr = "" }
      end)

      local assigned, err = git.worktree_assign_branch("feature/new", "/repo.git/swift-zephyr")

      assert.are.equal("feature/new", assigned)
      assert.is_nil(err)
      assert.are.equal("/repo.git/swift-zephyr", captured_opts.cwd)
    end)
  end)

  describe("get_active_worktree", function()
    it("returns nil for empty worktree list", function()
      assert.is_nil(git.get_active_worktree({}))
    end)

    it("returns worktree matching current working directory", function()
      vim.fn.getcwd = function()
        return "/home/user/repos/feature"
      end

      local worktrees = {
        Worktree.new({ name = "main", path = "/home/user/repos/main" }),
        Worktree.new({ name = "feature", path = "/home/user/repos/feature" }),
        Worktree.new({ name = "hotfix", path = "/home/user/repos/hotfix" }),
      }
      local result = git.get_active_worktree(worktrees)

      assert.are.equal("feature", result.name)
      assert.are.equal("/home/user/repos/feature", result.path)
    end)

    it("returns nil when no worktree matches current directory", function()
      vim.fn.getcwd = function()
        return "/home/user/other-project"
      end

      local worktrees = {
        Worktree.new({ name = "main", path = "/home/user/repos/main" }),
        Worktree.new({ name = "feature", path = "/home/user/repos/feature" }),
      }

      assert.is_nil(git.get_active_worktree(worktrees))
    end)
  end)

  describe("worktree_switch", function()
    it("delegates active workspace switching to the runtime workspace module", function()
      local switched_to
      local active = false
      local worktree = Worktree.new({ name = "feature", path = "/repo/feature" })

      path.is_directory = function(pathname)
        return pathname == "/repo/feature"
      end
      workspace.change_current_directory = function(pathname)
        switched_to = pathname
        active = true
      end
      worktree.is_active = function()
        return active
      end
      vim.wait = function(_, predicate)
        return predicate()
      end

      local result, err = git.worktree_switch(worktree)

      assert.are.equal(worktree, result)
      assert.is_nil(err)
      assert.are.equal("/repo/feature", switched_to)
    end)

    it("soft-fails when the worktree path does not exist", function()
      local worktree = Worktree.new({ name = "missing", path = "/repo/missing" })

      path.is_directory = function()
        return false
      end

      local result, err = git.worktree_switch(worktree)

      assert.is_nil(result)
      assert.are.equal("Can't switch to worktree that does not exist", err)
    end)
  end)

  describe("worktree_remove", function()
    it("removes a clean worktree via sap remove", function()
      local worktree = Worktree.new({ name = "feature", path = "/repo/feature" })
      vim.fn.getcwd = function()
        return "/repo/main"
      end

      stub_system(function(cmd)
        assert.are.same({ "sap", "remove", "feature" }, cmd)
        return { code = 0, stdout = "", stderr = "" }
      end)

      local removed, err = git.worktree_remove(worktree)

      assert.are.equal(worktree, removed)
      assert.is_nil(err)
    end)

    it("refuses to remove locked or active worktrees", function()
      local locked_wt = Worktree.new({ name = "main", path = "/repo/main", locked = true })
      local active_wt = Worktree.new({ name = "feature", path = "/repo/feature" })
      vim.fn.getcwd = function()
        return "/repo/feature"
      end

      local res1, err1 = git.worktree_remove(locked_wt)
      local res2, err2 = git.worktree_remove(active_wt)

      assert.is_nil(res1)
      assert.are.equal("Can't remove locked worktree", err1)
      assert.is_nil(res2)
      assert.are.equal("Can't remove active worktree", err2)
    end)

    it("prompts and retries with -f when sap reports uncommitted changes", function()
      local worktree = Worktree.new({ name = "dirty-wt", path = "/repo/dirty-wt" })
      local calls = {}
      local confirm_prompt

      vim.fn.getcwd = function()
        return "/repo/main"
      end
      vim.fn.confirm = function(prompt)
        confirm_prompt = prompt
        return 1
      end
      stub_system(function(cmd)
        table.insert(calls, cmd)
        if #calls == 1 then
          return {
            code = 1,
            stdout = "",
            stderr = "Error: worktree has uncommitted changes: /repo/dirty-wt\n",
          }
        end
        return { code = 0, stdout = "", stderr = "" }
      end)

      local removed, err = git.worktree_remove(worktree)

      assert.are.equal(worktree, removed)
      assert.is_nil(err)
      assert.are.equal("Worktree contains modified or untracked files, use --force to delete it?", confirm_prompt)
      assert.are.equal(2, #calls)
      assert.are.same({ "sap", "remove", "dirty-wt" }, calls[1])
      assert.are.same({ "sap", "remove", "dirty-wt", "-f" }, calls[2])
    end)

    it("cancels removal when user declines force-delete prompt", function()
      local worktree = Worktree.new({ name = "dirty-wt", path = "/repo/dirty-wt" })
      local calls = {}

      vim.fn.getcwd = function()
        return "/repo/main"
      end
      vim.fn.confirm = function()
        return 2
      end
      stub_system(function(cmd)
        table.insert(calls, cmd)
        return {
          code = 1,
          stdout = "",
          stderr = "Error: worktree has uncommitted changes: /repo/dirty-wt\n",
        }
      end)

      local removed, err = git.worktree_remove(worktree)

      assert.is_nil(removed)
      assert.are.equal("Worktree removal cancelled", err)
      assert.are.equal(1, #calls)
    end)
  end)
end)
