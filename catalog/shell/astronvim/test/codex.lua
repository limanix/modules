local api = vim.api
local plugin = assert(require("lazy.core.config").plugins["codecompanion.nvim"], "Codex editor plugin is missing")
assert(
  plugin.dir:match("^/nix/store/.+/codecompanion%.nvim$") and vim.fn.isdirectory(plugin.dir) == 1,
  "CodeCompanion plugin source is not bundled in the Nix store"
)
assert(not package.loaded.codecompanion, "CodeCompanion loaded before its command or key was used")
assert(vim.fn.executable("codex-acp") == 1, "Codex ACP fixture is missing")
for _, key in ipairs({ "<Space>Ao", "<Space>Ar" }) do
  assert(vim.fn.maparg(key, "n") ~= "", "missing Codex mapping: " .. key)
end
assert(vim.fn.maparg("<Space>Ae", "x") ~= "", "missing Codex visual edit mapping")

local function press(keys)
  api.nvim_feedkeys(vim.keycode(keys), "mx", false)
end

local original = { "local value = 1", "value = value + 1", "return value" }
local proposed = { original[1], "value = value + 2", original[3] }
local file = vim.fn.getcwd() .. "/codex-example.lua"
vim.fn.writefile(original, file)
vim.cmd.edit(vim.fn.fnameescape(file))
local editor = api.nvim_get_current_win()
local buffer = api.nvim_get_current_buf()

-- Exercise the real chat without starting the ACP subprocess or signing in.
local connected_chat
package.preload["codecompanion.interactions.chat.acp.handler"] = function()
  return {
    new = function(chat)
      connected_chat = chat
      return { ensure_connection = function() return false end }
    end,
  }
end
press("<Space>Ao")
assert(package.loaded.codecompanion, "the Codex chat mapping did not load CodeCompanion")
local companion = require("codecompanion")
local chat = assert(companion.last_chat(), "the Codex chat mapping did not open a chat")
assert(vim.wait(5000, function() return connected_chat == chat end), "the chat did not use ACP")
assert(chat.adapter.name == "codex" and chat.adapter.type == "acp", "the chat selected the wrong adapter")
assert(chat.adapter.commands.default[1] == "codex-acp", "the Codex adapter uses the wrong executable")
assert(chat.adapter.defaults.auth_method == "chat-gpt", "the Codex adapter did not select ChatGPT sign-in")
assert(vim.fn.exists(":CodeCompanionCodeReview") == 2, "Codex code review command is missing")
assert(vim.fn.maparg("<Space>Ar", "n"):find("CodeCompanionCodeReview", 1, true), "the Codex review mapping is incorrect")

api.nvim_set_current_win(editor)
press("2GV<Space>At")
local chat_text = table.concat(api.nvim_buf_get_lines(chat.bufnr, 0, -1, false), "\n")
local selected_code = table.concat({ "```lua", original[2], "```" }, "\n")
assert(chat_text:find(selected_code, 1, true), "the Codex chat did not receive the visual selection")
companion.close_last_chat()

vim.cmd.checkhealth("codecompanion")
local health = table.concat(api.nvim_buf_get_lines(0, 0, -1, false), "\n")
assert(health:find("plenary.nvim installed", 1, true), health)
assert(health:find("markdown parser installed", 1, true), health)
assert(health:find("markdown_inline parser installed", 1, true), health)
assert(not health:find("ERROR", 1, true), health)
api.nvim_set_current_win(editor)
api.nvim_set_current_buf(buffer)

-- Supply a prompt and an ACP result locally while leaving the selection and diff UI real.
require("codecompanion.interactions.inline.ui").open_input = function(_, opts)
  opts.on_submit("Increment the selected value")
end
require("codecompanion.interactions.inline.adapters.acp").new = function(args)
  local inline = args.inline
  assert(inline.adapter.name == "codex", "the inline editor selected the wrong adapter")
  assert(vim.deep_equal(inline.target.editable, { first = 2, last = 2 }), "the inline edit lost the visual selection")
  return {
    submit = function(_, _, callbacks) callbacks.on_done({ lines = proposed }) end,
  }
end

local function review(key, expected)
  press("2GV<Space>Ae")
  assert(
    vim.wait(5000, function() return vim.fn.maparg(key, "n", false, true).buffer == 1 end),
    "the inline edit did not open a diff"
  )
  press(key)
  local actual = api.nvim_buf_get_lines(buffer, 0, -1, false)
  assert(vim.deep_equal(actual, expected), "unexpected Codex diff result: " .. vim.inspect(actual))
end

review("g3", original)
review("g2", proposed)
