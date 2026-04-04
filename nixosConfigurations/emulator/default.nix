{
  imports = [
    ./bridge.nix
  ];

  nix.settings.trusted-users = [ "root" ];
}
