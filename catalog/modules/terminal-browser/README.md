# Terminal Browser

Terminal Browser uses Chromium to draw web pages inside the terminal. Use it to
preview an app running in the VM from the same terminal as your shell.
[Upstream project](https://github.com/zenbu-labs/terminal-browser)

## Select

```toml
[nixos]
modules = ["lmx:terminal-browser"]
```

Add the selector to your VM's `nixos.modules` list and
[apply the change](https://docs.limanix.dev/vms/update#apply-a-change).

## Versions

The catalog pins the upstream Linux release for `arm64` and `amd64`, including
its Electron build. This module has no version lines. Update it through LimaNix
with a client that carries a newer catalog.

## Use

Open a shell in the VM from a terminal on the Mac that supports the Kitty
graphics protocol, such as Ghostty or Kitty. Run the browser as the development
user. Chromium uses the guest's unprivileged user namespaces for its sandbox.

```console
terminal-browser open http://localhost:8080
```

The URL refers to port 8080 **inside the VM**. Ctrl-L edits the address, Ctrl-T
opens a tab and Ctrl-Q quits. With the catalog's tmux navigation bindings, press
Ctrl-B then Ctrl-L to send Ctrl-L to the browser. The catalog's tmux
configuration already enables graphics passthrough.

## Theme

The browser's tabs, address bar and menus use the terminal's foreground,
background and ANSI colors. A named LimaNix theme reaches the browser through
the colors set by `limanix shell` or by the catalog's tmux panes. With `system`,
the browser follows your terminal's colors. For a direct shell the terminal must
report its colors before the client can apply and restore them. See
[Themes](https://docs.limanix.dev/config/themes).

## Settings and state

Personal settings and shortcuts live under `~/.config/terminal-browser` and
respect `XDG_CONFIG_HOME`. Chromium profiles are in `terminal-browser-*`
directories under `~/.config` or `XDG_CONFIG_HOME`. The browser database is in a
`terminal-browser-*` directory under `~/.local/share` or `XDG_DATA_HOME`. A new
packaged release can start with a new profile and database.

The launcher defaults `TERMINAL_BROWSER_NO_TELEMETRY` to `1`. To use the
browser's own telemetry settings, set the variable to `0` when launching it. The
upstream editor and agent setup runs only when explicitly requested with
`terminal-browser setup`.
