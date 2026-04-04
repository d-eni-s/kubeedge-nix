# NOTE: The service "wait-online" needs at least one interface that is not "no-carrier".
# NOTE: This module does NOT start DNS server.
{ lib, ... }:
{

  networking.useDHCP = false;
  networking.networkmanager.enable = lib.mkForce false;
  systemd.network.enable = true;
  systemd.network.wait-online.timeout = 30;
  services.timesyncd.enable = true;

  systemd.network = {
    links = {
      # Renaming interfaces requires a reboot.
      "10-tud" = {
        matchConfig.MACAddress = " bc:24:11:3f:b7:0c";
        linkConfig.Name = "tud";
      };
      "10-lan" = {
        matchConfig.MACAddress = "bc:24:11:a3:e2:ff";
        linkConfig.Name = "lan";
      };
    };

    netdevs."20-br0".netdevConfig = {
      Name = "br0";
      Kind = "bridge";
    };

    networks = {
      # NOTE: RequiredForOnline does not mean,
      # that if no device is connected to the (physical) interface,
      # that systemd will still setup the interface properly.
      # It just means wait-online will ignore the failure, if it occurs.
      # To also cover this case ConfigureWithoutCarrier is required.
      # And IgnoreCarrierLoss is pretty self explanatory.
      "30-tud" = {
        name = "tud";
        DHCP = "yes";
      };
      "30-lan" = {
        linkConfig.RequiredForOnline = "no";
        bridge = [ "br0" ];
        name = "lan";
      };
      "30-br0" = {
        linkConfig.RequiredForOnline = "no";
        name = "br0";
        address = [
          "10.0.0.1/24"
        ];
        networkConfig = {
          DHCPServer = "yes";
          ConfigureWithoutCarrier = "yes";
          IgnoreCarrierLoss = "yes";
          IPMasquerade = "ipv4";
          IPv6SendRA = "yes";
        };
        dhcpServerConfig = {
          DNS = "_server_address";
          EmitDNS = "yes";
          EmitRouter = "yes";
        };
        dhcpServerStaticLeases = [
          {
            # Talos Master
            Address = "10.0.0.20";
            MACAddress = "bc:24:11:db:59:c3";
          }
        ];
      };
    };
  };

  networking.nat.enable = true;

  networking.firewall.interfaces.br0.allowedUDPPorts = [
    53
    67
  ];
  networking.firewall.interfaces.br0.allowedTCPPorts = [ 53 ];

}
