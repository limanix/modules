return function(palette)
  local buffer = vim.api.nvim_create_buf(false, true)
  vim.g.terminal_color_4 = "#112233"
  vim.api.nvim_open_term(buffer, {})
  for index = 0, 15 do
    local key = ("terminal_color_%d"):format(index)
    assert(vim.b[buffer][key] == palette[index + 1], "unexpected terminal color " .. index)
  end
  assert(vim.g.terminal_color_4 == "#112233", "global terminal color was changed")

  local personal = vim.api.nvim_create_buf(false, true)
  vim.b[personal].terminal_color_4 = "#445566"
  vim.api.nvim_create_autocmd("TermOpen", {
    buffer = personal,
    once = true,
    callback = function(event) vim.b[event.buf].terminal_color_5 = "#778899" end,
  })
  vim.api.nvim_open_term(personal, {})
  assert(vim.b[personal].terminal_color_4 == "#445566", "personal terminal color was changed")
  assert(vim.b[personal].terminal_color_5 == "#778899", "personal TermOpen override was ignored")
end
