{ pkgs }:
let
  stock = pkgs.k9s.overrideAttrs (
    final: _: {
      version = "0.60.0";
      src = pkgs.fetchFromGitHub {
        owner = "derailed";
        repo = "k9s";
        tag = "v${final.version}";
        hash = "sha256-Hm6a73cYKjetLe9dfUJObFyzmtdjUrMJ671q0GFsiig=";
      };
      vendorHash = "sha256-TJmkQS/WHL2aNwhhMspsexLFj0h+ByIXd3Q12/xC4Ac=";
    }
  );
in
{
  inherit stock;
  patched = stock.overrideAttrs (previous: {
    inherit (stock) goModules;
    patches = (previous.patches or [ ]) ++ [
      ./fallback-skin.patch
      ./view-colors.patch
    ];
    doCheck = false;
  });
}
