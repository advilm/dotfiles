_: {
  flake.modules.nixos.common = import ../../modules/nixos/common;
  flake.modules.homeManager.common = import ../../modules/home-manager/common;
}
