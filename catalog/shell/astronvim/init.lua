-- nvim-treesitter counts only parsers in its install_dir as installed, AstroNvim
-- enables only installed languages, and :TSInstall writes into that directory.
-- Keep it writable and link the catalog's parsers and queries into it. Links into
-- an earlier catalog build are replaced or removed; :TSInstall parsers stay.
local function link_parsers(source, install_dir, treesitter)
  local uv = vim.uv
  local function catalog_link(path)
    local target = uv.fs_readlink(path)
    return target ~= nil and target:find("-astronvim-parsers/", 1, true) ~= nil
  end
  local function revision_file(name) return install_dir .. "/parser-info/" .. vim.fn.fnamemodify(name, ":r") .. ".revision" end
  local function sync(kind)
    local from, to = source .. "/" .. kind, install_dir .. "/" .. kind
    vim.fn.mkdir(to, "p")
    local wanted = {}
    for name in vim.fs.dir(from) do
      local link, target = to .. "/" .. name, from .. "/" .. name
      wanted[name] = true
      if catalog_link(link) and uv.fs_readlink(link) ~= target then uv.fs_unlink(link) end
      if not uv.fs_lstat(link) then uv.fs_symlink(target, link) end
    end
    for name in vim.fs.dir(to) do
      if not wanted[name] and catalog_link(to .. "/" .. name) then
        uv.fs_unlink(to .. "/" .. name)
        if kind == "parser" then uv.fs_unlink(revision_file(name)) end
      end
    end
  end
  sync("parser")
  sync("queries")

  local ok, parsers = pcall(dofile, treesitter .. "/lua/nvim-treesitter/parsers.lua")
  if not ok then return end
  vim.fn.mkdir(install_dir .. "/parser-info", "p")
  for name in vim.fs.dir(install_dir .. "/parser") do
    local entry = parsers[vim.fn.fnamemodify(name, ":r")]
    local revision = entry and entry.install_info and entry.install_info.revision
    local file = revision_file(name)
    if revision and catalog_link(install_dir .. "/parser/" .. name)
      and table.concat(vim.fn.filereadable(file) == 1 and vim.fn.readfile(file, "b") or {}, "\n") ~= revision then
      vim.fn.writefile({ revision }, file, "b")
    end
  end
end

local function use_mac_clipboard()
  if vim.fn.executable("pbcopy") ~= 1 then return end
  local osc52 = require("vim.ui.clipboard.osc52")
  local last = { {}, "v" }
  local function copy(register)
    local direct = osc52.copy(register)
    return function(lines, regtype)
      last = { lines, regtype }
      if vim.env.TMUX then
        vim.fn.system({ "pbcopy" }, table.concat(lines, "\n"))
      else
        direct(lines, regtype)
      end
    end
  end
  local function paste() return last end
  vim.g.clipboard = {
    name = "LimaNix",
    copy = { ["+"] = copy("+"), ["*"] = copy("*") },
    paste = { ["+"] = paste, ["*"] = paste },
  }
end

local function set_up_debuggers(debuggers)
  local dap = require("dap")
  local adapters = require("mason-nvim-dap.mappings.adapters")
  local configurations = require("mason-nvim-dap.mappings.configurations")
  local filetypes = require("mason-nvim-dap.mappings.filetypes")
  for name, debugger in pairs(debuggers) do
    local adapter = vim.deepcopy(adapters[name])
    if adapter and not dap.adapters[name] then
      local launcher = adapter.executable or adapter
      launcher.command = debugger.command
      require("mason-nvim-dap").default_setup({
        name = name,
        adapters = adapter,
        configurations = configurations[name],
        filetypes = filetypes[name],
      })
    end
  end
end

local function enable_parsers_after_changes()
  local install = require("nvim-treesitter.install")
  for _, name in ipairs({ "install", "update", "uninstall" }) do
    local change = install[name]
    install[name] = function(...)
      local task = change(...)
      task:await(vim.schedule_wrap(function()
        local treesitter = require("astrocore.treesitter")
        treesitter.installed(true)
        for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
          local filetype = vim.bo[buffer].filetype
          if vim.api.nvim_buf_is_loaded(buffer) and filetype ~= "" and not treesitter.is_enabled(buffer) then
            vim.api.nvim_buf_call(buffer, function()
              vim.api.nvim_exec_autocmds("FileType", { group = "astrocore_treesitter", pattern = filetype, modeline = false })
            end)
          end
        end
      end))
      return task
    end
  end
end

return function(paths, theme)
  use_mac_clipboard()
  vim.opt.rtp:prepend(paths.lazy)
  vim.fn.mkdir(vim.fn.stdpath("state"), "p")
  local parser_dir = vim.fn.stdpath("data") .. "/site"
  link_parsers(paths.parsers, parser_dir, paths.plugins["nvim-treesitter/nvim-treesitter"] or "")

  local specs = {
    {
      "AstroNvim/AstroNvim",
      dir = paths.astro,
      import = "astronvim.plugins",
      opts = { pin_plugins = false },
    },
  }
  for repository, directory in pairs(paths.plugins) do
    table.insert(specs, { repository, dir = directory, optional = true, build = false })
  end
  if vim.fn.executable("claude") == 1 then
    table.insert(specs, {
      "coder/claudecode.nvim",
      cmd = {
        "ClaudeCode",
        "ClaudeCodeAdd",
        "ClaudeCodeSend",
        "ClaudeCodeDiffAccept",
        "ClaudeCodeDiffDeny",
      },
      keys = {
        { "<Leader>Ac", "<cmd>ClaudeCode<cr>", desc = "Toggle Claude Code" },
        { "<Leader>Ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Add buffer to Claude Code" },
        { "<Leader>As", "<cmd>ClaudeCodeSend<cr>", mode = "x", desc = "Send selection to Claude Code" },
        { "<Leader>Aa", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept Claude Code diff" },
        { "<Leader>Ad", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Reject Claude Code diff" },
      },
      dependencies = { { "folke/snacks.nvim", opts = { terminal = { enabled = true } } } },
      opts = {},
    })
  end
  if vim.fn.executable("codex-acp") == 1 then
    table.insert(specs, {
      "olimorris/codecompanion.nvim",
      cmd = { "CodeCompanion", "CodeCompanionChat", "CodeCompanionCodeReview" },
      keys = {
        { "<Leader>Ao", "<cmd>CodeCompanionChat Toggle<cr>", desc = "Toggle Codex chat" },
        { "<Leader>At", ":CodeCompanionChat Add<cr>", mode = "x", desc = "Add selection to Codex chat" },
        { "<Leader>Ae", ":CodeCompanion<cr>", mode = "x", desc = "Ask Codex to edit selection" },
        { "<Leader>Ar", "<cmd>CodeCompanionCodeReview<cr>", desc = "Review Codex changes" },
      },
      dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
      opts = {
        adapters = { acp = { extend = { codex = { defaults = { auth_method = "chat-gpt" } } } } },
        interactions = { chat = { adapter = "codex" }, inline = { adapter = "codex" } },
      },
    })
  end

  local system = theme.name == "system"
  local flavour = theme.dark and "mocha" or "latte"
  if theme.colorscheme then
    vim.o.background = theme.dark and "dark" or "light"
    vim.list_extend(specs, {
      {
        name = "theme",
        dir = theme.plugin,
        lazy = false,
        priority = 1000,
      },
      { "AstroNvim/astroui", opts = { colorscheme = theme.colorscheme } },
    })
  else
    vim.list_extend(specs, {
      {
        "catppuccin/nvim",
        name = "catppuccin",
        dir = paths.catppuccin,
        lazy = false,
        priority = 1000,
        opts = system and {
          flavour = "auto",
          background = { light = "latte", dark = "mocha" },
          transparent_background = true,
        } or { flavour = flavour, color_overrides = { [flavour] = theme.catppuccin } },
      },
      { "AstroNvim/astroui", opts = { colorscheme = system and "catppuccin-nvim" or "catppuccin-" .. flavour } },
    })
  end
  vim.list_extend(specs, {
    {
      "AstroNvim/astrocore",
      opts = function(_, opts)
        opts.treesitter.auto_install = false
        opts.treesitter.ensure_installed = {}
        local mappings = opts.mappings.n
        mappings["<Leader>?"] = { function() dofile(paths.shortcuts)() end, desc = "Show contextual shortcuts" }
        mappings["<M-h>"] = { function() require("smart-splits").resize_left(3) end, desc = "Resize left" }
        mappings["<M-j>"] = { function() require("smart-splits").resize_down(3) end, desc = "Resize down" }
        mappings["<M-k>"] = { function() require("smart-splits").resize_up(3) end, desc = "Resize up" }
        mappings["<M-l>"] = { function() require("smart-splits").resize_right(3) end, desc = "Resize right" }
      end,
    },
    {
      "AstroNvim/astrolsp",
      opts = function(_, opts)
        opts.servers = opts.servers or {}
        opts.config = opts.config or {}
        for server, configuration in pairs(paths.servers) do
          if not vim.tbl_contains(opts.servers, server) then table.insert(opts.servers, server) end
          local command = configuration.cmd
          if server == "jdtls" and type(command) == "table" and vim.islist(command) and #command > 0 then
            local strings = true
            for _, argument in ipairs(command) do
              if type(argument) ~= "string" then strings = false; break end
            end
            if strings then
              configuration = vim.tbl_extend("force", configuration, {
                cmd = function(dispatchers, config)
                  local environment = config.cmd_env
                  if config.root_dir then
                    environment = vim.tbl_extend("force", environment or {}, { LMX_JDTLS_ROOT = config.root_dir })
                  end
                  return vim.lsp.rpc.start(vim.deepcopy(command), dispatchers, {
                    cwd = config.cmd_cwd,
                    env = environment,
                    detached = config.detached,
                  })
                end,
              })
            end
          end
          opts.config[server] = vim.tbl_deep_extend("force", opts.config[server] or {}, configuration)
        end
      end,
    },
    {
      "nvim-treesitter/nvim-treesitter",
      opts = { install_dir = parser_dir },
      config = function(_, opts)
        require("nvim-treesitter").setup(opts)
        enable_parsers_after_changes()
      end,
    },
    {
      "mfussenegger/nvim-dap",
      config = function(...)
        require("astronvim.plugins.configs.nvim-dap")(...)
        set_up_debuggers(paths.debuggers)
      end,
    },
    { "mrjones2014/smart-splits.nvim", lazy = false },
    { "nvim-mini/mini.icons", lazy = false, priority = 1000 },
    { "mason-org/mason.nvim", lazy = false, opts = { PATH = "append" } },
    {
      "mason-org/mason-lspconfig.nvim",
      event = function() return {} end,
      opts = { automatic_enable = false },
    },
    { "WhoIsSethDaniel/mason-tool-installer.nvim", opts = { run_on_start = false, ensure_installed = {} } },
    { "saghen/blink.cmp", opts = { fuzzy = { implementation = "prefer_rust", prebuilt_binaries = { download = false } } } },
  })

  local config = vim.fn.stdpath("config")
  if vim.fn.isdirectory(config .. "/lua/plugins") == 1 or vim.fn.filereadable(config .. "/lua/plugins.lua") == 1 then
    table.insert(specs, { import = "plugins" })
  end

  require("lazy").setup(specs, {
    lockfile = vim.fn.stdpath("state") .. "/lazy-lock.json",
    install = { missing = false },
    checker = { enabled = false },
    change_detection = { notify = false },
    rocks = { enabled = false },
  })

  local polish = config .. "/lua/polish.lua"
  if vim.fn.filereadable(polish) == 1 then dofile(polish) end
end
