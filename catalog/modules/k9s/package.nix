{ pkgs }:
pkgs.k9s.overrideAttrs (previous: {
  patches = (previous.patches or [ ]) ++ [
    ./fallback-skin.patch
    ./view-colors.patch
  ];
  doCheck = false;
})
