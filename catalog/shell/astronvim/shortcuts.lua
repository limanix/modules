local groups = {
  { name = "Navigation", actions = {
    { desc = "Toggle Explorer", label = "File explorer" },
    { desc = "Find buffers", label = "Switch buffer" },
    { desc = "Show the definition of current symbol", label = "Go to definition", method = "textDocument/definition" },
  } },
  { name = "Search", actions = {
    { desc = "Find files", label = "Files by name" },
    { desc = "Find words", label = "Text in project" },
    { desc = "Find word under cursor", label = "Word under cursor" },
    { desc = "Search symbols", label = "Symbols in file" },
  } },
  { name = "LSP", actions = {
    { desc = "Search references", label = "Find references", method = "textDocument/references" },
    { desc = "Rename current symbol", label = "Rename symbol", method = "textDocument/rename" },
    { desc = "LSP code action", label = "Code actions", method = "textDocument/codeAction" },
    { desc = "LSP source action", label = "Source actions", method = "textDocument/codeAction" },
    { desc = "Format buffer", label = "Format file", method = "textDocument/formatting" },
  } },
}

local function mappings_by_description(buffer)
  local descriptions, seen = {}, {}
  -- A buffer-local mapping can shadow a global one even if it has no description.
  for _, mappings in ipairs({ vim.api.nvim_buf_get_keymap(buffer, "n"), vim.api.nvim_get_keymap("n") }) do
    table.sort(mappings, function(left, right) return left.lhs < right.lhs end)
    for _, mapping in ipairs(mappings) do
      local lhs, desc = mapping.lhs, mapping.desc
      local rhs = mapping.rhs or ""
      if not seen[lhs] and desc and not descriptions[desc] and not lhs:match("^<Plug>")
        and (mapping.callback or (rhs ~= "" and rhs:lower() ~= "<nop>")) then
        descriptions[desc] = lhs
      end
      seen[lhs] = true
    end
  end
  return descriptions
end

return function()
  local window = vim.api.nvim_get_current_win()
  local buffer = vim.api.nvim_win_get_buf(window)
  local mappings = mappings_by_description(buffer)
  local items = {}
  for _, group in ipairs(groups) do
    for _, action in ipairs(group.actions) do
      local lhs = mappings[action.desc]
      if lhs and (not action.method or #vim.lsp.get_clients({ bufnr = buffer, method = action.method }) > 0) then
        local key = lhs:gsub("<Space>", "Space "):gsub("^ ", "Space ")
        table.insert(items, {
          text = table.concat({ group.name, action.label, key }, " "),
          group = group.name,
          label = action.label,
          desc = action.desc,
          lhs = lhs,
          key = key,
        })
      end
    end
  end

  local title = { "Shortcuts" }
  if vim.bo[buffer].filetype ~= "" then table.insert(title, vim.bo[buffer].filetype) end
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = buffer })) do table.insert(title, client.name) end

  return require("snacks").picker({
    source = "lmx_shortcuts",
    title = table.concat(title, " · "),
    items = items,
    main = { current = true },
    layout = { preset = "dropdown", preview = false, layout = { width = 55, min_width = 0, height = #items + 3 } },
    win = { input = { keys = { ["<Esc>"] = { "close", mode = { "n", "i" } } } } },
    format = function(item)
      return {
        { string.format("%-12s", item.group), "SnacksPickerLabel" },
        { string.format("%-14s ", item.key), "SnacksPickerKeymapLhs" },
        { item.label },
      }
    end,
    confirm = function(picker, item)
      if not item then return end
      picker:norm(function()
        picker:close()
        if vim.api.nvim_get_current_win() == window and vim.api.nvim_get_current_buf() == buffer
          and vim.fn.maparg(item.lhs, "n", false, true).desc == item.desc then
          vim.api.nvim_input(item.lhs)
        end
      end)
    end,
  })
end
