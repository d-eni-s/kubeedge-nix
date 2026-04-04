{
  imports = [
    ./adguardhome.nix
    ./router.nix
  ];

  nix.settings.trusted-users = [ "root" ];
}
