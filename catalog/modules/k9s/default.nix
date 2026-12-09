{
  config,
  pkgs,
  ...
}:
let
  inherit (config.lmx.capabilities) theme;
  inherit (import ./package.nix { inherit pkgs; }) stock patched;
  skin = pkgs.writeText "k9s-${theme.name}.yaml" (builtins.toJSON (import ./skin.nix theme.palette));
  themed = pkgs.symlinkJoin {
    inherit (patched)
      name
      pname
      version
      meta
      ;
    paths = [ patched ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    passthru = {
      inherit skin;
      unwrapped = patched;
    };
    postBuild = ''
      wrapProgram "$out/bin/k9s" --set-default LMX_K9S_FALLBACK_SKIN ${skin}
    '';
  };
in
{
  imports = [ ./help.nix ];

  environment.systemPackages = [ (if theme.name == "system" then stock else themed) ];
}
