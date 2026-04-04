{

  imports = [
    ./metrics.nix
    ./namespace.nix
    ./kubeedge-deps.nix
  ];

  nix.settings.trusted-substituters = [
    "http://141.76.40.200:5000" # cloud00nix
  ];

  services.kubeedge.edge = {
    enable = true;
    cloudHub.address = "10.0.0.20";
  };

  networking.defaultGateway.address = "10.0.0.1";

  # virtualisation.qemu.guestAgent.enable = true;
  services.qemuGuest.enable = true;

}
