{
  evalSystem,
  pkgs,
  lib,
}:
let
  inherit (import ../../_shared/test/helpers.nix { inherit evalSystem pkgs lib; })
    evaluate
    verify
    installedAsDeclared
    profileFor
    ;
  defaults = evaluate [ ./default.nix ];
  solarized = evaluate [
    ./default.nix
    { lmx.capabilities.theme.name = "solarized-light"; }
  ];
in
{
  eval = {
    defaults = verify "Neovim and its aliases are enabled" (
      defaults.config.programs.neovim.enable
      && defaults.config.programs.neovim.viAlias
      && defaults.config.programs.neovim.vimAlias
      && !defaults.config.programs.neovim.defaultEditor
      && installedAsDeclared defaults defaults.config.programs.neovim.finalPackage
    ) defaults;
    optionalProviders = verify "plain Neovim declares no optional language tools" (
      defaults.config.lmx.capabilities.languageSupport.tools == { }
      && defaults.config.lmx.capabilities.languageSupport.languages == { }
    ) defaults;
  };
  run.commands = import ./test/smoke.nix {
    inherit pkgs;
    profile = profileFor defaults;
    themeEditor = solarized.config.programs.neovim.finalPackage;
    inherit (solarized.config.lmx.capabilities.theme) terminalPalette;
  };
  builds = {
    editor = defaults.config.programs.neovim.finalPackage;
    themedEditor = solarized.config.programs.neovim.finalPackage;
    solarizedColorscheme = pkgs.vimPlugins.nvim-solarized-lua;
  };
}
