{
  config,
  pkgs,
  ...
}:
let
  inherit (import ./smoke-helpers.nix { inherit config pkgs; }) checkLua runEditor;
  editor = config.programs.neovim.finalPackage;
  startupCheck = pkgs.writeText "astronvim-startup.lua" ''
    assert(package.loaded.lazy, "bundled Lazy startup did not run")
    assert(vim.g.colors_name:match("^catppuccin"), "default Catppuccin theme did not load")
    assert(vim.api.nvim_get_hl(0, { name = "Normal" }).bg == nil,
      "the system theme hides the terminal's background: "
        .. vim.api.nvim_exec2("verbose highlight Normal", { output = true }).output)
    dofile("${../../neovim/test/terminal-palette.lua}")({})
    assert(require("lazy.core.config").plugins.AstroNvim, "AstroNvim is absent")
    assert(vim.fn.exists(":ClaudeCode") == 0, "Claude Code is available without its CLI")
    assert(vim.fn.exists(":CodeCompanionChat") == 0, "Codex chat is available without its ACP adapter")
    for name, plugin in pairs(require("lazy.core.config").plugins) do
      assert(plugin.dir:match("^/nix/store/"), "plugin source is outside the Nix store: " .. name)
      assert(vim.fn.fnamemodify(plugin.dir, ":t") == name,
        "plugin source basename breaks require-triggered loading: " .. name)
    end
    local buffer = vim.api.nvim_get_current_buf()
    assert(vim.wait(10000, function()
      return vim.treesitter.highlighter.active[buffer] ~= nil
    end), "Lua buffer has no active Tree-sitter highlighting")
    for _, key in ipairs({ "<Space>e", "<Space>ff", "<Space>gg", "<C-h>", "<C-j>", "<C-k>", "<C-l>", "<M-h>", "<M-j>", "<M-k>", "<M-l>" }) do
      -- Neovim exposes the applied Ctrl-j mapping as the newline key.
      local applied = key == "<C-j>" and "<NL>" or key
      assert(vim.fn.maparg(applied, "n") ~= "", "missing key binding: " .. key)
    end
    assert(require("lazy.core.config").options.install.missing == false)
    assert(require("lazy.core.config").options.checker.enabled == false)

    vim.keymap.set("n", "<Space>ff", "<Nop>", { buffer = buffer })
    vim.keymap.set("n", "<F6>", function() end, { buffer = buffer, desc = "Find files" })
    local shortcuts = vim.fn.maparg("<Space>?", "n", false, true).callback
    assert(type(shortcuts) == "function", "shortcuts mapping is missing")
    shortcuts()
    local picker = require("snacks").picker.get({ source = "lmx_shortcuts" })[1]
    assert(picker and vim.wait(5000, function() return #picker:items() > 0 end), "shortcuts picker did not open")
    local findFiles
    for _, item in ipairs(picker:items()) do
      assert(item.group ~= "LSP", "shortcuts offered LSP actions without a server")
      if item.desc == "Find files" then findFiles = item end
    end
    assert(findFiles and findFiles.lhs == "<F6>", "shortcuts did not show the effective mapping")

    local dispatched, input = false, vim.api.nvim_input
    vim.api.nvim_input = function(keys)
      if keys ~= "<F6>" then return input(keys) end
      dispatched = vim.api.nvim_get_current_buf() == buffer
      return #keys
    end
    picker.opts.confirm(picker, findFiles)
    local restored = vim.wait(5000, function() return dispatched end)
    vim.api.nvim_input = input
    assert(restored, "shortcut was not sent to the original buffer")
  '';
  personalCheck =
    kind:
    pkgs.writeText "astronvim-personal-${kind}.lua" ''
      assert(vim.g.lmx_personal == "${kind}")
      assert(not package.loaded.lazy)
    '';
  polishCheck = pkgs.writeText "astronvim-polish.lua" ''
    assert(vim.g.lmx_polish, "personal polish.lua did not run")
  '';
  pluginsCheck = pkgs.writeText "astronvim-personal-plugins.lua" ''
    assert(vim.g.lmx_personal_plugin, "personal plugin specification did not run")
    assert(package.loaded.lazy, "personal plugin configuration replaced bundled setup")
    assert(vim.g.colors_name == "astrodark", "personal theme did not override Catppuccin")
  '';

  clipboardCheck = pkgs.writeText "astronvim-clipboard.lua" ''
    assert(vim.g.clipboard and vim.g.clipboard.name == "LimaNix", "platform clipboard was not configured")
    vim.fn.setreg("+", { "one", "two" }, "V")
    assert(vim.fn.getreg("+") == "one\ntwo\n", "put does not use the last yank")
    if vim.env.TMUX then
      local copied = table.concat(vim.fn.readfile(vim.env.TMPDIR .. "/clipboard", "b"), "\n")
      assert(copied == "one\ntwo\n", "yank in tmux did not reach pbcopy: " .. vim.inspect(copied))
    else
      assert(vim.fn.filereadable(vim.env.TMPDIR .. "/clipboard") == 0, "yank outside tmux used pbcopy")
    end
  '';
  claudeFixture = pkgs.writeShellScriptBin "claude" ''
    printf '%s\n' "$ENABLE_IDE_INTEGRATION" "$FORCE_CODE_TERMINAL" "$CLAUDE_CODE_SSE_PORT" > "$TMPDIR/claude-launch"
    exec sleep 60
  '';
  codexFixture = pkgs.writeShellScriptBin "codex-acp" "exit 1";

in
{
  # Cover pbcopy in tmux and OSC 52 outside it; paste must not query the terminal.
  clipboard = runEditor "astronvim-clipboard" editor ''
    mkdir -p "$TMPDIR/bin"
    printf '#!%s\ncat > "$TMPDIR/clipboard"\n' "$(command -v sh)" > "$TMPDIR/bin/pbcopy"
    printf '#!%s\ntouch "$TMPDIR/pasted"\n' "$(command -v sh)" > "$TMPDIR/bin/pbpaste"
    chmod +x "$TMPDIR/bin/pbcopy" "$TMPDIR/bin/pbpaste"
    export PATH="$TMPDIR/bin:$PATH"
    printf 'local value = 1\n' > example.lua
    # Outside tmux, Neovim sends OSC 52 to its UI itself: commands it starts have no terminal.
    run_nvim example.lua -c ${pkgs.lib.escapeShellArg (checkLua clipboardCheck)}
    TMUX=/tmp/tmux-1000/default,1,0 run_nvim example.lua -c ${pkgs.lib.escapeShellArg (checkLua clipboardCheck)}
    test ! -e "$TMPDIR/pasted"
  '';
  commands = runEditor "astronvim-startup" editor ''
    printf 'local value = 1\n' > example.lua
    run_nvim example.lua -c ${pkgs.lib.escapeShellArg (checkLua startupCheck)}
  '';
  claude = runEditor "astronvim-claude" editor ''
    export PATH="${claudeFixture}/bin:$PATH"
    run_nvim -c ${pkgs.lib.escapeShellArg (checkLua ./claude.lua)}
  '';
  codex = runEditor "astronvim-codex" editor ''
    export PATH="${codexFixture}/bin:$PATH"
    run_nvim -c ${pkgs.lib.escapeShellArg (checkLua ./codex.lua)}
  '';
  personalLua = runEditor "astronvim-personal-lua" editor ''
    printf 'vim.g.lmx_personal = "lua"\n' > "$XDG_CONFIG_HOME/nvim/init.lua"
    printf 'let g:lmx_personal = "vim"\n' > "$XDG_CONFIG_HOME/nvim/init.vim"
    cp "$XDG_CONFIG_HOME/nvim/init.lua" "$TMPDIR/init.lua"
    cp "$XDG_CONFIG_HOME/nvim/init.vim" "$TMPDIR/init.vim"
    run_nvim -c ${pkgs.lib.escapeShellArg (checkLua (personalCheck "lua"))}
    cmp "$XDG_CONFIG_HOME/nvim/init.lua" "$TMPDIR/init.lua"
    cmp "$XDG_CONFIG_HOME/nvim/init.vim" "$TMPDIR/init.vim"
  '';
  personalVim = runEditor "astronvim-personal-vim" editor ''
    printf 'let g:lmx_personal = "vim"\n' > "$XDG_CONFIG_HOME/nvim/init.vim"
    cp "$XDG_CONFIG_HOME/nvim/init.vim" "$TMPDIR/init.vim"
    run_nvim -c ${pkgs.lib.escapeShellArg (checkLua (personalCheck "vim"))}
    cmp "$XDG_CONFIG_HOME/nvim/init.vim" "$TMPDIR/init.vim"
  '';
  polish = runEditor "astronvim-polish" editor ''
    mkdir -p "$XDG_CONFIG_HOME/nvim/lua"
    printf 'vim.g.lmx_polish = true\n' > "$XDG_CONFIG_HOME/nvim/lua/polish.lua"
    run_nvim -c ${pkgs.lib.escapeShellArg (checkLua polishCheck)}
  '';
  personalPlugins = runEditor "astronvim-personal-plugins" editor ''
    mkdir -p "$XDG_CONFIG_HOME/nvim/lua/plugins"
    cat > "$XDG_CONFIG_HOME/nvim/lua/plugins/check.lua" <<'LUA'
    return {
      { "AstroNvim/astroui", opts = { colorscheme = "astrodark" } },
      {
        "AstroNvim/astrocore",
        opts = function() vim.g.lmx_personal_plugin = true end,
      },
    }
    LUA
    run_nvim -c ${pkgs.lib.escapeShellArg (checkLua pluginsCheck)}
  '';
}
