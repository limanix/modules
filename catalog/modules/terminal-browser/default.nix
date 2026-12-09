{ pkgs, ... }:
{
  imports = [ ./help.nix ];

  environment.systemPackages = [ (pkgs.callPackage ./package.nix { }) ];
}
