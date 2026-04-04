{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.kubeedge;
in

{

  imports = [ ./options.nix ];

  options.services.kubeedge = {
    verbosity = lib.mkOption {
      type = lib.types.ints.unsigned;
      default = 0;
      description = "The log level of kubeedge.";
      example = 4;
    };
    dataDir = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/kubeedge";
      description = "The dedicated directory for kubeedge.";
      example = "/etc/kubeedge";
    };
    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to open all required network ports.";
      example = false;
    };
  };

  config = lib.mkIf cfg.edge.enable {

    # IMPORTANT: Both services have to run as root
    # to be able to access the containerd socket.
    # users.users.kubeedge = { };
    # users.groups.kubeedge = { };

    # ISSUE: After the edgecore service stops/restarts
    # the containers remain. Among the containers mosquitto listening on port 1884.
    # This is a problem because edgecore tries to bind to that port again and fails.
    # NOTE: However this is only an issue when ussing a local mosquitto server (hence the 1884 port).
    # SOLUTION: Use the external mosquitto option, which also installed and managmend by edgecore.
    # I have no idea what the difference is, expect that one of them works and the other one does not.

    networking.firewall = lib.mkIf cfg.openFirewall rec {
      allowedTCPPorts = lib.lists.remove null (
        with cfg.edge.config;
        [
          modules.serviceBus.port
          modules.edged.tailoredKubeletConfig.readOnlyPort
          30080
        ]
      );
      allowedUDPPorts = allowedTCPPorts;
    };

    # ISSUE: KubeEdge fails to deploy flannel on the edge nodes.
    # According to https://github.com/kubeedge/kubeedge/issues/5987#issuecomment-2505100707
    # flannel is not supposed to be run on edge nodes.
    # However, flannel (or another CNI) is necessary to schulde containers/pods on these nodes.
    # SOLUTION: This can be solved by enabling the flannel services provided nixpkgs.
    # The error will stil be printed, because edgecore doesn't know that flannel already runs.
    # "Error syncing pod, skipping" err="failed to \"StartContainer\" for \"kube-flannel\" with CrashLoopBackOff: \"back-off 5m0s restarting failed container=kube-flannel pod=kube-flannel-<removed>\"" pod="kube-system/kube-flannel-<removed>" podUID="<removed-id>"
    # NOTE: I wasn't able to use the, in the GitHub issue mentioned, solution,
    # because I couldn't find the configuration of kube-flannel.

    virtualisation.containerd = {
      enable = true; # Containerd is a dependency of edgecore AND keadm.
      settings.plugins."io.containerd.grpc.v1.cri".cni.bin_dir = "${
        pkgs.symlinkJoin {
          name = "cni-plugins-with-flannel";
          paths = with pkgs; [
            cni-plugin-flannel
            cni-plugins
          ];
        }
      }/bin";
    };

    services.flannel = {
      enable = true;
      network = "10.244.0.0/16"; # Default network
    };

    environment.systemPackages = [ pkgs.kubeedge ];

    boot.kernelModules = [ "ip_vs" ];

    # keadm stop and removes containers (containerd calls a running container a tasks).
    # ctr -n k8s.io c rm $(ctr -n k8s.io c ls -q) # Removes all runing containers
    # ctr -n k8s.io i rm $(ctr -n k8s.io i ls -q) # Removes all container images
    # ctr ns rm k8s.io # Remove the namespace (only succesful if everything else was already deleted)
    systemd.services.edgecore =
      let
        script = pkgs.writeShellScript "edgecore.sh" ''
          ${pkgs.kubeedge}/bin/edgecore \
          --config ${cfg.edge.dataDir}/edgecore.yaml \
          -v ${builtins.toString cfg.verbosity}
        '';
        # The config file cannot be read only,
        # because the projectID has to be substituted.
        preStart = pkgs.writeShellScript "edgecore-preStart.sh" ''
          rm ${cfg.edge.dataDir}/edgecore.yaml # This is necessary to update the configuration file.
          PROJECTID="$(${pkgs.yq-go}/bin/yq -p yaml -o json /etc/kubeedge/config/edgecore.yaml | ${pkgs.jq}/bin/jq -r '.modules.edgeHub.projectID')"
          cat ${builtins.toFile "edgecore.yaml" (builtins.toJSON cfg.edge.config)} > ${cfg.edge.dataDir}/edgecore.yaml
          ${pkgs.gnused}/bin/sed -i "s#REPLACE_ME_WITH_PROJECT_ID#$PROJECTID#g" ${cfg.edge.dataDir}/edgecore.yaml
          # To allow easy modification of configuration file
          # the token has to be removed if it is not the initial connection.
          if [ -e ${cfg.edge.dataDir}/ca/rootCA.crt ]; then
            ${pkgs.gnused}/bin/sed -i "s#\"token\": .*#\"token\": \"\"#g" ${cfg.edge.dataDir}/edgecore.yaml
          fi
        '';
      in
      {
        wantedBy = [ "multi-user.target" ];
        after = [
          "network.target"
          "keadm.service"
        ];
        preStart = "${preStart}";
        script = "${script}";
        path = with pkgs; [
          iptables
          busybox # mount command is needed.
        ];
        serviceConfig = {
          # The following settings are copied from the generated service file (keadm).
          Restart = "always";
          RestartSec = 10;
          # KillMode = "process"; # This causes some issues.
          Type = "simple";
        };
      };

    systemd.tmpfiles.rules = [
      "d ${cfg.edge.dataDir} 1700 root root"
      "d ${cfg.edge.dataDir}/ca 1700 root root"
      "d ${cfg.edge.dataDir}/certs 1700 root root"
      "d ${cfg.edge.dataDir}/manifests 1700 root root"
    ];

    # NOTE: Why is keadm necessary?
    # keadm downloads (just downloading) some containers
    # that edgecore later relies on (these images can be pulled by edgecore too).
    # Furthermore, keadm automaticly fetches the correct projectID
    # (edgecore cannot fetch this information and will not work without it).
    #
    # The images are:
    # > ctr -n k8s.io images ls | awk -F' ' '{print $1}'
    # REF
    # docker.io/kubeedge/installation-package:v1.22.1
    # docker.io/kubeedge/installation-package@sha256:78cbc3c15a50575070269927ff0ebd412b69e359c14d87b1c11c4f8b99999bf6
    # registry.k8s.io/pause:3.10.2
    # registry.k8s.io/pause@sha256:f548e0e8e3dc1896ca956272154dde3314e8cc4fde0a57577ee9fa1c63f5baf4
    # sha256:109f754f37af67ada69813f3ce03065f7ce3f6ea912275f62c468fc0afeda0d7
    # sha256:3884a337192318652b28de0de1aeb07f446a14f220feb5066f03e93f23ea3b60
    systemd.services.keadm =
      let
        script = pkgs.writeShellScript "keadm.sh" ''
          if [ -e /etc/kubeedge/config/edgecore.yaml ]; then
            echo "/etc/kubeedge/config/edgecore.yaml already exists"
            exit 0
          fi
          ${pkgs.kubeedge}/bin/keadm join \
          --cloudcore-ipport=${cfg.edge.cloudHub.address}:${builtins.toString cfg.edge.cloudHub.webSocketPort} \
          --token=${cfg.edge.token} \
          --kubeedge-version=${cfg.edge.config.edgecoreVersion} \
          -v ${builtins.toString cfg.verbosity};
          exit 0
        '';
      in
      {
        wantedBy = [ "multi-user.target" ];
        after = [
          "containerd.service"
          "network.target"
        ];
        script = "${script}";
        # keadm relies on bash as well as pidof (part of busybox package) to check
        # if edgecore is already running.
        # See https://github.com/kubeedge/kubeedge/blob/v1.22.1/keadm/cmd/keadm/app/cmd/util/common_others.go#L38-L51
        # See (constants) https://github.com/kubeedge/api/blob/main/apis/common/constants/default.go#L109
        # The command is: pidof edgecore
        path = with pkgs; [
          bash
          busybox # keadm needs pidof
        ];
        serviceConfig = {
          # The generated systemd services has no purpose,
          # because edgecore is managed by NixOS.
          TemporaryFileSystem = [
            # This creates an empty /etc/systemd/system directory that is writable.
            # This directory is only visiable to this service/process.
            # This is necessary, because keadm creates the service file
            # before generating the edgecore config file and because
            # /etc/systemd/system is on NixOS read-only.
            "/etc/systemd/system:rw"
          ];
          # This command has to only run once (per machine).
          # Also, systemd consideres this service up after
          # the main process ended (see manpage).
          # This means every service (edgecore) after keadm
          # starts when every thing needed is in place.
          Type = "oneshot";
        };
      };

  };

}
