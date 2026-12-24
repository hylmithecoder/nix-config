{ pkgs }:

{
  laptop-health = pkgs.callPackage ./laptop-health { };
  illogical-impulse-oneui4-icons = pkgs.callPackage ./illogical-impulse-oneui4-icons { };
  material-symbols               = pkgs.callPackage ./material-symbols { };
}
