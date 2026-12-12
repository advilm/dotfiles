_: {
  flake.modules.nixos.niri = import ../../../modules/nixos/desktops/niri;
  flake.modules.homeManager.niri = import ../../../modules/home-manager/desktops/niri;
}
