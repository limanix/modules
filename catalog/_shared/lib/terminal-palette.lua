return function(palette)
  local group = vim.api.nvim_create_augroup("LimaNixTerminalPalette", { clear = true })
  -- Neovim reads these buffer-local colors after TermOpen, ahead of colorscheme globals.
  vim.api.nvim_create_autocmd("TermOpen", {
    group = group,
    desc = "Apply the LimaNix terminal palette",
    callback = function(event)
      local buffer = vim.b[event.buf]
      for index, color in ipairs(palette) do
        local key = ("terminal_color_%d"):format(index - 1)
        if buffer[key] == nil then buffer[key] = color end
      end
    end,
  })
end
