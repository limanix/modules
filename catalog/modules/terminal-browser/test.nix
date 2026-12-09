{
  evalSystem,
  pkgs,
  lib,
}:
let
  inherit (import ../../_shared/test/helpers.nix { inherit evalSystem pkgs lib; })
    evaluate
    installed
    profileFor
    ;
  configuration = evaluate [ ./default.nix ];
  package = pkgs.callPackage ./package.nix { };
in
{
  eval.package = installed configuration package;

  run.commands =
    pkgs.runCommand "terminal-browser-commands" { nativeBuildInputs = [ (profileFor configuration) ]; }
      ''
        export HOME="$TMPDIR/home" XDG_STATE_HOME="$TMPDIR/state" XDG_CONFIG_HOME="$TMPDIR/config"
        mkdir -p "$HOME"

        test "$(terminal-browser --version)" = 'terminal-browser v${package.version}'
        test "$(terminal-browser config get window.transparent)" = off
        terminal-browser config set window.transparent on
        test "$(terminal-browser config get window.transparent)" = on
        test ! -e "$XDG_STATE_HOME/terminal-browser/setup-version"

        if terminal-browser upgrade > "$TMPDIR/upgrade.log" 2>&1; then
          exit 1
        fi
        grep -F 'Update Terminal Browser through the LimaNix catalog.' "$TMPDIR/upgrade.log"
        touch "$out"
      '';

  builds = {
    terminal-browser = package;
    release = package.src;
  };
}
