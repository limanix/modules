{
  evalSystem,
  pkgs,
  lib,
}:
let
  inherit (import ../../_shared/test/helpers.nix { inherit evalSystem pkgs lib; })
    evaluate
    verify
    installed
    installedAsDeclared
    sourceFor
    ;
  lineTests = import ../../_shared/test/lines.nix {
    inherit evalSystem pkgs lib;
    moduleDirectory = ./.;
    checkLine =
      { configuration, ... }:
      import ./test/check.nix {
        inherit (configuration) config;
        hasPackage = installed configuration;
      };
    runLine =
      { configuration, ... }:
      (import ./test/smoke.nix {
        inherit pkgs;
        inherit (configuration) config;
      }).commands;
  };
  inherit (lineTests) metadata lines;
  defaults = lineTests.configurations.${metadata.default};
  entry = ./versions + "/${metadata.default}.nix";
  catalog = evaluate [
    entry
    ../../toolchains/rust/default.nix
  ];
  themed = evaluate [
    entry
    { lmx.capabilities.theme.name = "solarized-light"; }
  ];
  themeCheck = pkgs.writeText "astronvim-theme.lua" ''
    assert(vim.g.colors_name == "solarized", "Solarized Light did not load")
    assert(vim.api.nvim_get_hl(0, { name = "Normal" }).bg == 0xfdf6e3,
      "Solarized Light did not set its editor background")
    dofile("${../neovim/test/terminal-palette.lua}")(
      vim.json.decode([==[${builtins.toJSON themed.config.lmx.capabilities.theme.terminalPalette}]==]))
  '';
  personalThemeCheck = pkgs.writeText "astronvim-personal-theme.lua" ''
    assert(vim.g.lmx_personal and not package.loaded.lazy, "personal init did not replace bundled setup")
    dofile("${../neovim/test/terminal-palette.lua}")({})
  '';
  suppliedGopls = pkgs.writeShellScriptBin "gopls" ''
    test "$#" -ge 1 && test "$1" = --catalog-smoke || exit 64
    shift
    exec ${pkgs.gopls}/bin/gopls "$@"
  '';
  suppliedTool = {
    package = suppliedGopls;
    command = "${suppliedGopls}/bin/gopls";
    args = [ "--catalog-smoke" ];
    languages = [ "go" ];
  };
  thirdParty = evaluate [
    entry
    {
      environment.systemPackages = [
        pkgs.go
        suppliedGopls
      ];
      lmx.capabilities.languageSupport = {
        tools.gopls = suppliedTool;
        languages.go.parsers = [ "go" ];
      };
    }
  ];
  capability = configuration: configuration.config.lmx.capabilities.languageSupport;
  serverName = import ./server-name.nix;
  ownedPackages =
    configuration:
    import ./packages.nix {
      inherit pkgs lib;
      version = builtins.head configuration.config.lmx.internal.astronvim.versions;
      codecompanion = (sourceFor configuration "unstable").packages.vimPlugins.codecompanion-nvim;
      parsers = lib.unique (
        lib.concatMap (language: language.parsers) (
          builtins.attrValues (capability configuration).languages
        )
      );
    };
  basePackages = ownedPackages defaults;
  catalogPackages = ownedPackages catalog;
  thirdPartyPackages = ownedPackages thirdParty;
  applicationCheckPlugins =
    plugin:
    let
      annotated = plugin.overrideAttrs (previous: {
        passthru = (previous.passthru or { }) // {
          lmxCheckPlugins = (previous.checkInputs or [ ]) ++ (previous.nativeCheckInputs or [ ]);
        };
      });
    in
    assert lib.assertMsg (
      annotated.drvPath == plugin.drvPath
    ) "AstroNvim: check plugin metadata must preserve the original derivation";
    builtins.filter (
      input: lib.isDerivation input && (input.vimPlugin or false)
    ) annotated.lmxCheckPlugins;
  withPluginDependencies =
    plugin:
    [ plugin ]
    ++ lib.concatMap withPluginDependencies (
      (plugin.dependencies or [ ]) ++ applicationCheckPlugins plugin
    );
  pluginPackages = lib.concatMap withPluginDependencies (
    lib.concatMap (packages: builtins.attrValues packages.plugins) [
      basePackages
      catalogPackages
      thirdPartyPackages
    ]
    ++ [
      pkgs.vimPlugins.catppuccin-nvim
      pkgs.vimPlugins.nvim-solarized-lua
    ]
    ++ lib.optional (!(basePackages.plugins ? "folke/lazy.nvim")) pkgs.vimPlugins.lazy-nvim
  );
  pluginBuilds = builtins.listToAttrs (
    map (plugin: {
      name = "plugin${builtins.hashString "sha256" (builtins.unsafeDiscardStringContext plugin.drvPath)}-${metadata.default}";
      value = plugin;
    }) pluginPackages
  );
  features = builtins.removeAttrs (import ./test/smoke.nix {
    inherit pkgs;
    inherit (defaults) config;
  }) [ "commands" ];
in
{
  eval = lineTests.eval // {
    theme = verify "the colorscheme follows the guest's theme" (
      lib.hasInfix ''"colorscheme":"solarized"'' themed.config.programs.neovim.configure.customLuaRC
      && lib.hasInfix ''"name":"system"'' defaults.config.programs.neovim.configure.customLuaRC
    ) themed;
    optionalProviders = verify "language providers remain optional" (
      (capability defaults).tools == { }
      && (capability defaults).languages == { }
      && !installed defaults (capability catalog).tools.rust-analyzer.package
    ) defaults;
    catalogProvider = verify "a catalog declaration supplies the editor's selected tool and parser" (
      catalog.config.programs.neovim.enable
      && installedAsDeclared catalog (capability catalog).tools.rust-analyzer.package
      && builtins.elem "rust" (capability catalog).languages.rust.parsers
    ) catalog;
    thirdPartyProvider = verify "the editor accepts a supplied executable and its arguments" (
      thirdParty.config.programs.neovim.enable
      && (capability thirdParty).tools.gopls.command == suppliedTool.command
      && (capability thirdParty).tools.gopls.args == suppliedTool.args
      && installedAsDeclared thirdParty suppliedGopls
      && (capability thirdParty).languages.go.parsers == [ "go" ]
    ) thirdParty;
    serverNames = verify "consumer server names preserve both translations and the identity fallback" (
      serverName "rust-analyzer" == "rust_analyzer"
      && serverName "typescript-language-server" == "ts_ls"
      && serverName "gopls" == "gopls"
      && serverName "custom-server" == "custom-server"
    ) defaults;
  };
  fails = lib.optionalAttrs (builtins.length lines >= 2) {
    twoLines = {
      modules = map (line: ./versions + "/${line}.nix") (lib.take 2 lines);
      message = "astronvim: select one line";
    };
  };
  run =
    lineTests.run
    // features
    // {
      theme =
        let
          inherit
            (import ./test/smoke-helpers.nix {
              inherit (themed) config;
              inherit pkgs;
            })
            checkLua
            runEditor
            ;
        in
        runEditor "astronvim-theme" themed.config.programs.neovim.finalPackage ''
          run_nvim -c ${lib.escapeShellArg (checkLua themeCheck)}
          printf 'vim.g.lmx_personal = true\n' > "$XDG_CONFIG_HOME/nvim/init.lua"
          run_nvim -c ${lib.escapeShellArg (checkLua personalThemeCheck)}
        '';
      lspCommands = pkgs.runCommand "astronvim-lsp-commands" { } ''
        export HOME="$TMPDIR/home" XDG_CONFIG_HOME="$TMPDIR/config"
        export XDG_DATA_HOME="$TMPDIR/data" XDG_STATE_HOME="$TMPDIR/state" XDG_CACHE_HOME="$TMPDIR/cache"
        export LMX_INIT=${./init.lua}
        ${pkgs.neovim-unwrapped}/bin/nvim --headless -u NONE -i NONE -l ${./test/jdtls-command.lua}
        touch "$out"
      '';
      languageServer = import ./test/integration.nix {
        inherit pkgs;
        inherit (defaults) config;
        configurations = { inherit catalog thirdParty; };
      };
    };
  builds = {
    "astro-${metadata.default}" = basePackages.astro;
    "parsers-${metadata.default}" = basePackages.treesitter;
    "catalogParsers-${metadata.default}" = catalogPackages.treesitter;
    "thirdPartyParsers-${metadata.default}" = thirdPartyPackages.treesitter;
    "editor-${metadata.default}" = defaults.config.programs.neovim.finalPackage;
    "themedEditor-${metadata.default}" = themed.config.programs.neovim.finalPackage;
    "catalogEditor-${metadata.default}" = catalog.config.programs.neovim.finalPackage;
    "thirdPartyEditor-${metadata.default}" = thirdParty.config.programs.neovim.finalPackage;
  }
  // pluginBuilds;
}
