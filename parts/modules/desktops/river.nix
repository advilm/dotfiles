_: {
  flake.modules.nixos.river = import ../../../modules/nixos/desktops/river;
  flake.modules.homeManager.river = import ../../../modules/home-manager/desktops/river;
}
