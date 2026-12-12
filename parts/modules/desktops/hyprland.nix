_: {
  flake.modules.nixos.hyprland = import ../../../modules/nixos/desktops/hyprland;
  flake.modules.homeManager.hyprland = import ../../../modules/home-manager/desktops/hyprland;
}
