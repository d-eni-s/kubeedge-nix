{ config, ... }:
{

  services.adguardhome = {
    enable = true;
    openFirewall = true; # Only opens port to web-interface.
  };

  services.nginx.virtualHosts.${config.networking.fqdn}.locations."/dns/" = {
    proxyPass = "http://127.0.0.1:${builtins.toString config.services.adguardhome.port}";
  };

}
