{
  evalSystem,
  pkgs,
  lib,
}:
let
  helpers = import ../../_shared/test/helpers.nix { inherit evalSystem pkgs lib; };
  configuration = helpers.evaluate [ ./default.nix ];
in
{
  eval.package = helpers.installed configuration pkgs.kind;

  run.commands =
    pkgs.runCommand "kind-commands" { nativeBuildInputs = [ (helpers.profileFor configuration) ]; }
      ''
        test "$(kind version --quiet)" = ${lib.escapeShellArg pkgs.kind.version}
        touch "$out"
      '';
}
