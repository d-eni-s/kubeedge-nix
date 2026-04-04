{ lib, config, ... }:
{
  services.chrony = lib.mkIf (config.networking.hostName != "data") {
    enable = true;
    # https://stackoverflow.com/questions/51244769/how-can-i-get-a-dev-ptp0-ptp-hardware-clock-on-a-vm-running-linux
    extraConfig = ''
      refclock PHC /dev/ptp0 poll 2
    '';
  };
}
