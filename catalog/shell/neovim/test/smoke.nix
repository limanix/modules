{
  pkgs,
  profile,
  themeEditor,
  terminalPalette,
}:
let
  themeCheck =
    palette:
    pkgs.writeText "neovim-theme.lua" ''
      local ok, failure = pcall(function()
        local palette = vim.json.decode([==[${builtins.toJSON palette}]==])
        if #palette > 0 then
          local normal = vim.api.nvim_get_hl(0, { name = "Normal" })
          assert(vim.g.colors_name == "solarized" and normal.bg == 0xfdf6e3,
            "Solarized Light did not set its editor background")
        end
        dofile("${./terminal-palette.lua}")(palette)
      end)
      if not ok then
        vim.api.nvim_err_writeln(tostring(failure))
        vim.cmd.cquit()
      end
    '';
in
pkgs.runCommand "neovim-headless-aliases"
  {
    nativeBuildInputs = [
      profile
      pkgs.coreutils
    ];
  }
  ''
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
    for editor in nvim vi vim; do
      export LMX_EDITOR_OUTPUT="$TMPDIR/$editor.txt"
      timeout --kill-after=5s 30 "$editor" --headless -u NONE -n \
        -c 'lua vim.api.nvim_buf_set_lines(0, 0, -1, false, { "LimaNix editor check" }); vim.cmd("write " .. vim.fn.fnameescape(vim.env.LMX_EDITOR_OUTPUT))' \
        -c 'qa!'
      test "$(cat "$LMX_EDITOR_OUTPUT")" = 'LimaNix editor check'
    done
    timeout --kill-after=5s 30 nvim --headless -i NONE -n \
      -c 'luafile ${themeCheck [ ]}' -c 'qa!'
    timeout --kill-after=5s 30 ${themeEditor}/bin/nvim --headless -i NONE -n \
      -c 'luafile ${themeCheck terminalPalette}' -c 'qa!'
    touch "$out"
  ''
