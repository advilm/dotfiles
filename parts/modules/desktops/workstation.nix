_: {
  flake.modules.nixos.workstation = import ../../../modules/nixos/desktops/workstation;
  flake.modules.homeManager.workstation = import ../../../modules/home-manager/desktops/workstation;
}
