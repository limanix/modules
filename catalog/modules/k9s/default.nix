{
  config,
  pkgs,
  ...
}:
let
  inherit (config.lmx.capabilities) theme;
  base = import ./package.nix { inherit pkgs; };
  skin = pkgs.writeText "k9s-${theme.name}.yaml" (builtins.toJSON (import ./skin.nix theme.palette));
  themed = pkgs.symlinkJoin {
    inherit (base)
      name
      pname
      version
      meta
      ;
    paths = [ base ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    passthru = {
      inherit skin;
      unwrapped = base;
    };
    postBuild = ''
      wrapProgram "$out/bin/k9s" --set-default LMX_K9S_FALLBACK_SKIN ${skin}
    '';
  };
in
{
  imports = [ ./help.nix ];

  environment.systemPackages = [ (if theme.name == "system" then pkgs.k9s else themed) ];
}
