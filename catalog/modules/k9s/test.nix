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
    verify
    ;
  defaults = evaluate [ ./default.nix ];
  themed = evaluate [
    ./default.nix
    { lmx.capabilities.theme.name = "solarized-light"; }
  ];
  otherTheme = evaluate [
    ./default.nix
    { lmx.capabilities.theme.name = "catppuccin-mocha"; }
  ];
  inherit (themed.config.lmx.capabilities.theme) palette;
  base = import ./package.nix { inherit pkgs; };
  packageFor =
    configuration:
    lib.findFirst (
      candidate: (candidate.pname or "") == "k9s"
    ) null configuration.config.environment.systemPackages;
  package = packageFor themed;
  skin = (builtins.fromJSON package.skin.text).k9s;
  goChecks = base.overrideAttrs (previous: {
    name = "${base.name}-checks";
    inherit (base) goModules;
    doCheck = pkgs.k9s.doCheck;
    preCheck = (previous.preCheck or "") + ''
      cp ${./test/fallback_skin_test.go} internal/ui/limanix_skin_test.go
      cp ${./test/view_colors_test.go} internal/view/limanix_colors_test.go
      export LMX_K9S_TEST_SKIN=${package.skin}
    '';
    checkFlags = (previous.checkFlags or [ ]) ++ [ "-v" ];
    checkPhase = ''
      set -o pipefail
      (
        ${previous.checkPhase}
      ) 2>&1 | tee "$TMPDIR/k9s-check.log"
      grep -F -- '--- PASS: TestLimaNixFallbackSkin (' "$TMPDIR/k9s-check.log"
      grep -F -- '--- PASS: TestLimaNixViewColors (' "$TMPDIR/k9s-check.log"
    '';
    installPhase = ''touch "$out"'';
  });
  productionInputs = builtins.getContext ((base.postPatch or "") + (base.preCheck or ""));
  checkInputs = builtins.getContext goChecks.preCheck;
  limanixInputs = builtins.getContext "${package.skin}${./test/fallback_skin_test.go}${./test/view_colors_test.go}";
in
{
  eval = {
    system = verify "the system theme installs unmodified K9s" (
      installed defaults pkgs.k9s && !(defaults.config.environment.variables ? K9S_SKIN)
    ) defaults;
    named = verify "a named theme supplies a fallback skin only to K9s" (
      !installed themed pkgs.k9s
      && !(themed.config.environment.variables ? K9S_SKIN)
      && !(themed.config.environment.variables ? LMX_K9S_FALLBACK_SKIN)
      && skin.body.fgColor == palette.foreground
      && skin.body.bgColor == palette.background
      && skin.frame.border.focusColor == palette.accent
      && skin.dialog.bgColor == palette.surface
      && skin.views.table.cursorBgColor == palette.selection
      && skin.views.xray.cursorColor == palette.foreground
      &&
        skin.views.charts.resourceColors.memory == [
          palette.purple
          palette.orange
        ]
      && skin.views.logs.bgColor == palette.background
      && skin.views.yaml.keyColor == palette.blue
    ) themed;
    buildIsolation =
      verify "named themes share a production package and run tests only in the catalog"
        (
          !(base.doCheck or true)
          && goChecks.doCheck
          && goChecks.drvPath != base.drvPath
          && goChecks.goModules.drvPath == base.goModules.drvPath
          && package.unwrapped.drvPath == base.drvPath
          && (packageFor otherTheme).unwrapped.drvPath == base.drvPath
          && (packageFor otherTheme).skin.drvPath != package.skin.drvPath
          && lib.all (path: builtins.hasAttr path checkInputs && !builtins.hasAttr path productionInputs) (
            builtins.attrNames limanixInputs
          )
        )
        themed;
  };
  run.go = goChecks;
  run.commands =
    pkgs.runCommand "k9s-commands"
      {
        nativeBuildInputs = [
          (profileFor themed)
          pkgs.jq
        ];
      }
      ''
        export HOME="$TMPDIR/home" K9S_CONFIG_DIR="$TMPDIR/config" K9S_LOGS_DIR="$TMPDIR/logs"
        mkdir -p "$HOME" "$K9S_LOGS_DIR"
        grep -F 'export LMX_K9S_FALLBACK_SKIN=' "$(command -v k9s)" \
          | grep -F ${lib.escapeShellArg (toString package.skin)}
        k9s version -s | grep -F ${lib.escapeShellArg package.version}
        jq -e --arg expected ${lib.escapeShellArg palette.background} \
          '.k9s.body.bgColor == $expected' ${package.skin}
        touch "$out"
      '';
  builds = {
    k9s = base;
    k9sGoModules = base.goModules;
    themedK9s = package;
  };
}
