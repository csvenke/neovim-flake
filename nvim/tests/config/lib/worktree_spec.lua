local Worktree = require("config.lib.worktree")

describe("config.lib.worktree", function()
  describe("Worktree.new", function()
    it("ensures name is never nil by defaulting to empty string", function()
      local wt = Worktree.new({
        name = nil,
        path = "/some/path",
      })

      assert.are.equal("", wt.name)
      assert.is_not_nil(wt.name)
    end)

    it("uses provided name when not nil", function()
      local wt = Worktree.new({
        name = "my-worktree",
        path = "/some/path",
      })

      assert.are.equal("my-worktree", wt.name)
    end)
  end)

  describe("from_sap", function()
    it("parses worktree path, head sha, short sha, and branch", function()
      local wt = Worktree.from_sap({
        path = "/home/user/repo/main",
        head = "abc123def456789012345678901234567890abcd",
        branch = "feature/my-feature",
        bare = false,
        detached = false,
        locked = false,
        lock_reason = vim.NIL,
        prunable = false,
        prunable_reason = vim.NIL,
      })

      assert.are.equal("/home/user/repo/main", wt.path)
      assert.are.equal("main", wt.name)
      assert.are.equal("abc123def456789012345678901234567890abcd", wt.sha)
      assert.are.equal("abc123d", wt.short_sha)
      assert.are.equal("feature/my-feature", wt.branch)
      assert.is_false(wt.bare)
      assert.is_false(wt.detached)
    end)

    it("converts vim.NIL branch to nil for detached worktrees", function()
      local wt = Worktree.from_sap({
        path = "/home/user/repo/swift-zephyr",
        head = "abc123def456789012345678901234567890abcd",
        branch = vim.NIL,
        bare = false,
        detached = true,
        locked = false,
        prunable = false,
      })

      assert.is_true(wt.detached)
      assert.is_nil(wt.branch)
    end)

    it("detects bare worktree with empty head and vim.NIL branch", function()
      local wt = Worktree.from_sap({
        path = "/home/user/repo.git",
        head = "",
        branch = vim.NIL,
        bare = true,
        detached = false,
        locked = false,
        prunable = false,
      })

      assert.is_true(wt.bare)
      assert.is_nil(wt.branch)
      assert.are.equal("0000000", wt.short_sha)
    end)

    it("detects locked and prunable states", function()
      local wt = Worktree.from_sap({
        path = "/home/user/repo/stale-wt",
        head = "abc123def456789012345678901234567890abcd",
        branch = vim.NIL,
        bare = false,
        detached = true,
        locked = true,
        prunable = true,
      })

      assert.is_true(wt.locked)
      assert.is_true(wt.prunable)
    end)

    it("handles paths containing spaces", function()
      local wt = Worktree.from_sap({
        path = "/home/user/my repo/feature branch",
        head = "abc123def456789012345678901234567890abcd",
        branch = "main",
      })

      assert.are.equal("/home/user/my repo/feature branch", wt.path)
      assert.are.equal("feature branch", wt.name)
    end)

    it("handles missing path by defaulting path and name to empty string", function()
      local wt = Worktree.from_sap({
        head = "abc123def456789012345678901234567890abcd",
        branch = "main",
      })

      assert.are.equal("", wt.path)
      assert.are.equal("", wt.name)
    end)

    it("handles path without slash", function()
      local wt = Worktree.from_sap({
        path = "myworktree",
        head = "abc123def456789012345678901234567890abcd",
        branch = "main",
      })

      assert.are.equal("myworktree", wt.path)
      assert.are.equal("myworktree", wt.name)
    end)
  end)

  describe("to_display_string", function()
    it("includes name, sha, and branch in output", function()
      local wt = Worktree.new({
        name = "main",
        short_sha = "abc123d",
        branch = "main",
      })
      local display = wt:to_display_string(10, 12)

      assert.is_truthy(display:find("main", 1, true))
      assert.is_truthy(display:find("abc123d", 1, true))
    end)

    it("shows detached HEAD indicator when detached", function()
      local wt = Worktree.new({
        name = "wt",
        short_sha = "abc123d",
        detached = true,
      })
      local display = wt:to_display_string(10, 20)

      assert.is_truthy(display:find("detached HEAD", 1, true))
    end)

    it("shows locked indicator when locked", function()
      local wt = Worktree.new({
        name = "wt",
        short_sha = "abc123d",
        branch = "feature",
        locked = true,
      })
      local display = wt:to_display_string(10, 12)

      assert.is_truthy(display:find("locked", 1, true))
    end)

    it("shows prunable indicator when prunable", function()
      local wt = Worktree.new({
        name = "wt",
        short_sha = "abc123d",
        branch = "feature",
        prunable = true,
      })
      local display = wt:to_display_string(10, 12)

      assert.is_truthy(display:find("prunable", 1, true))
    end)
  end)
end)
