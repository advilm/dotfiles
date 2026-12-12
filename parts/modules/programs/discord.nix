_: {
  flake.registry.discord.homeManager = _settings: { pkgs, ... }: {
    home.packages = [ pkgs.discord ];
  };
}
