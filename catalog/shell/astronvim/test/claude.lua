local plugin = assert(require("lazy.core.config").plugins["claudecode.nvim"], "Claude Code plugin is missing")
assert(
  plugin.dir:match("^/nix/store/.+/claudecode%.nvim$") and vim.fn.isdirectory(plugin.dir) == 1,
  "Claude Code plugin source is not bundled in the Nix store"
)
assert(not package.loaded.claudecode, "Claude Code loaded before its command or key was used")
for _, key in ipairs({ "<Space>Ac", "<Space>Aa", "<Space>Ad" }) do
  assert(vim.fn.maparg(key, "n") ~= "", "missing Claude Code mapping: " .. key)
end
assert(vim.fn.maparg("<Space>As", "x") ~= "", "missing Claude Code visual selection mapping")
assert(vim.fn.exists(":ClaudeCode") == 2, "Claude Code command is missing")

-- Keep the editor, terminal and diff implementation real. Record IDE messages
-- in memory instead of listening on a socket or signing in to Claude Code.
local mention
local server = {
  state = { port = 12345 },
  start = function() return true, 12345 end,
  stop = function() return true end,
  get_status = function() return { running = true, client_count = 1 } end,
  broadcast = function(method, params)
    if method == "at_mentioned" then mention = params end
    return true
  end,
}
package.preload["claudecode.server.init"] = function() return server end
vim.env.CLAUDE_CONFIG_DIR = vim.env.TMPDIR .. "/claude-config"

local file = vim.fn.getcwd() .. "/claude-example.lua"
local original = { "local value = 1", "value = value + 1", "return value" }
vim.fn.writefile(original, file)
vim.cmd.edit(vim.fn.fnameescape(file))
local editor = vim.api.nvim_get_current_win()

vim.cmd.ClaudeCode()
local launch = vim.env.TMPDIR .. "/claude-launch"
assert(vim.wait(5000, function()
  return vim.fn.filereadable(launch) == 1 and #vim.fn.readfile(launch) == 3
end), "Claude Code did not launch the fixture CLI")
assert(
  vim.deep_equal(vim.fn.readfile(launch), { "true", "true", "12345" }),
  "Claude Code CLI did not receive the IDE environment"
)
vim.api.nvim_set_current_win(editor)

vim.cmd("2,3ClaudeCodeSend")
assert(vim.wait(5000, function() return mention ~= nil end), "Claude Code did not send the selected range")
assert(
  mention.filePath == "claude-example.lua" and mention.lineStart == 1 and mention.lineEnd == 2,
  "Claude Code sent unexpected context: " .. vim.inspect(mention)
)
vim.cmd.ClaudeCodeClose()

local diff = require("claudecode.diff")
local open_diff = require("claudecode.tools.open_diff").handler
local proposal = "return 42\n"
local function resolve_diff(command, expected)
  local name = "Claude test " .. command
  local response
  local request = coroutine.create(function()
    return open_diff({
      old_file_path = file,
      new_file_path = file,
      new_file_contents = proposal,
      tab_name = name,
    })
  end)
  _G.claude_deferred_responses = { [tostring(request)] = function(result) response = result end }
  local ok, failure = coroutine.resume(request)
  assert(ok, vim.inspect(failure))
  assert(coroutine.status(request) == "suspended", "Claude Code diff did not wait for review")
  assert(vim.wo.diff and vim.api.nvim_get_current_line() == "return 42", "Claude Code did not show the proposed edit")
  vim.cmd(command)
  assert(response and response.content[1].text == expected, "unexpected Claude Code diff result: " .. vim.inspect(response))
  assert(
    response.content[2].text == (expected == "FILE_SAVED" and proposal or name),
    "incorrect Claude Code diff response"
  )
  assert(diff.close_diff_by_tab_name(name), "Claude Code could not close the reviewed diff")
end

resolve_diff("ClaudeCodeDiffDeny", "DIFF_REJECTED")
resolve_diff("ClaudeCodeDiffAccept", "FILE_SAVED")
assert(vim.deep_equal(vim.fn.readfile(file), original), "the diff review changed the file before the CLI applied it")
