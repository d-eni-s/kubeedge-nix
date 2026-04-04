# NOTE: The service "wait-online" needs at least one interface that is not "no-carrier".
# NOTE: This module does NOT start DNS server.
{ lib, ... }:
{

  networking.useDHCP = false; # Managed by systemd
  networking.networkmanager.enable = lib.mkForce false;
  systemd.network.enable = true;
  systemd.network.wait-online.timeout = 30;
  services.timesyncd.enable = true;

  systemd.network = {
    links = {
      # Renaming interfaces requires a reboot.
      "10-tud" = {
        matchConfig.MACAddress = "bc:24:11:e8:65:ed";
        linkConfig.Name = "tud";
      };
      "10-router" = {
        matchConfig.MACAddress = "bc:24:11:f4:97:94";
        linkConfig.Name = "router";
      };
      "10-kubeedgeworker" = {
        matchConfig.MACAddress = " bc:24:11:39:3e:0c";
        linkConfig.Name = "kubeedgeworker";
      };
      "10-talosmaster" = {
        matchConfig.MACAddress = "bc:24:11:a9:a4:5d";
        linkConfig.Name = "talosmaster";
      };
      "10-imagecache" = {
        matchConfig.MACAddress = "bc:24:11:ab:4d:9e";
        linkConfig.Name = "imagecache";
      };
      "10-talosworker" = {
        matchConfig.MACAddress = "bc:24:11:de:05:f0";
        linkConfig.Name = "talosworker";
      };
    };

    netdevs."20-br0".netdevConfig = {
      Name = "br0";
      Kind = "bridge";
    };

    networks = {
      "30-tud" = {
        name = "tud";
        DHCP = "yes";
      };
      "30-talosworker" = {
        linkConfig.RequiredForOnline = "no";
        bridge = [ "br0" ];
        name = "talosworker";
      };
      "30-talosmaster" = {
        linkConfig.RequiredForOnline = "no";
        bridge = [ "br0" ];
        name = "talosmaster";
      };
      "30-kubeedgeworker" = {
        linkConfig.RequiredForOnline = "no";
        bridge = [ "br0" ];
        name = "kubeedgeworker";
      };
      "30-imagecache" = {
        linkConfig.RequiredForOnline = "no";
        bridge = [ "br0" ];
        name = "imagecache";
      };
      "30-router" = {
        linkConfig.RequiredForOnline = "no";
        bridge = [ "br0" ];
        name = "router";
      };
      "30-br0" = {
        linkConfig.RequiredForOnline = "no";
        name = "br0";
        DHCP = "yes";
      };
    };
  };

}
