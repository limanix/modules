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
  eval.package = helpers.installed configuration pkgs.grpcui;

  run.commands =
    pkgs.runCommand "grpcui-commands" { nativeBuildInputs = [ (helpers.profileFor configuration) ]; }
      ''
        test "$(grpcui -version 2>&1 | awk '{ print $NF }')" = ${lib.escapeShellArg pkgs.grpcui.version}
        touch "$out"
      '';
}
