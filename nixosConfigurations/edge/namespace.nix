{
  pkgs,
  lib,
  config,
  ...
}:
{

  boot.kernel.sysctl."net.ipv4.ip_forward" = true;

  networking.firewall.extraCommands = lib.mkAfter ''
    iptables -A FORWARD -i veth-host -s 10.0.1.0/24 -j ACCEPT
    iptables -A FORWARD -o veth-host -d 10.0.1.0/24 -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT
    iptables -t nat -A POSTROUTING -s 10.0.1.0/24 -j MASQUERADE
  '';

  networking.firewall.trustedInterfaces = [ "veth-host" ];

  systemd.services.edgecore-namespace =
    let
      # https://linuxvox.com/blog/virtual-networking-devices-in-linux/
      preStart = pkgs.writeShellScript "edgecore-namespace-preStart.sh" ''
        ${pkgs.iproute2}/bin/ip netns del edgecore
        ${pkgs.iproute2}/bin/ip link del veth-host
        exit 0
      '';
      script = pkgs.writeShellScript "edgecore-namespace.sh" ''
        ${pkgs.iproute2}/bin/ip netns add edgecore
        ${pkgs.iproute2}/bin/ip link add veth-host type veth peer name veth-edgecore
        ${pkgs.iproute2}/bin/ip link set veth-edgecore netns edgecore
        ${pkgs.iproute2}/bin/ip addr add 10.0.1.1/24 dev veth-host
        ${pkgs.iproute2}/bin/ip link set veth-host up
        ${pkgs.iproute2}/bin/ip netns exec edgecore ${pkgs.iproute2}/bin/ip link set lo up
        ${pkgs.iproute2}/bin/ip netns exec edgecore ${pkgs.iproute2}/bin/ip addr add 10.0.1.2/24 dev veth-edgecore
        ${pkgs.iproute2}/bin/ip netns exec edgecore ${pkgs.iproute2}/bin/ip link set veth-edgecore up
        ${pkgs.iproute2}/bin/ip netns exec edgecore ${pkgs.iproute2}/bin/ip route add default via 10.0.1.1 dev veth-edgecore
      '';
    in
    {
      wantedBy = [ "multi-user.target" ];
      after = [
        "network.target"
      ];
      preStart = "${preStart}";
      script = "${script}";
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
    };

  systemd.services.edgecore = lib.mkIf config.services.kubeedge.edge.enable {
    after = [ "edgecore-namespace.service" ];
    serviceConfig.NetworkNamespacePath = "/run/netns/edgecore";
  };

}
