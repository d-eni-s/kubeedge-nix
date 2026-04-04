{

  description = "Kubeedge: A Kubernetes Native Edge Computing Framework";

  inputs = {

    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";

    flake-utils.url = "github:numtide/flake-utils";

    krops.url = "github:Mic92/krops";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      krops,
      disko,
    }@inputs:

    let
      replaceToken = "37fc3987d15f98135507e6c5633d399f285f34852b8af4e1a8548bf6026a3212.eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODM0NzU2Mzd9.mmyNt3WbFI8coj-y7rjmJuzHO22yXBKwAAUgXlO6ZPQ";
    in
    {

      overlays.default = import ./overlays;

      nixosModules.default = {
        imports = [ ./nixosModules ];
        nixpkgs.overlays = [ self.overlays.default ];
      };

      nixosConfigurations = {
        kubeedgeworkerWithTailscaleAndWithoutEdge = nixpkgs.lib.nixosSystem {
          modules = [
            ./nixosConfigurations
            ./nixosConfigurations/edge
            self.nixosModules.default # KubeEdge
            disko.nixosModules.disko
            {
              networking.hostName = "kubeedgeworker";
              services.kubeedge.edge.enable = nixpkgs.lib.mkForce false;
            }
          ];
        };
        kubeedgeworkerWithoutTailscaleAndWithoutEdge = nixpkgs.lib.nixosSystem {
          modules = [
            ./nixosConfigurations
            ./nixosConfigurations/edge
            self.nixosModules.default # KubeEdge
            disko.nixosModules.disko
            {
              services.tailscale.enable = nixpkgs.lib.mkForce false;
              networking.hostName = "kubeedgeworker";
              services.kubeedge.edge.enable = nixpkgs.lib.mkForce false;
            }
          ];
        };
        kubeedgeworkerWithoutTailscaleAndWithEdge = nixpkgs.lib.nixosSystem {
          modules = [
            ./nixosConfigurations
            ./nixosConfigurations/edge
            self.nixosModules.default # KubeEdge
            disko.nixosModules.disko
            {
              services.tailscale.enable = nixpkgs.lib.mkForce false;
              networking.hostName = "kubeedgeworker";
              services.kubeedge.edge = {
                config.modules.edged.nodeIP = "10.0.0.32";
                token = replaceToken;
              };
            }
          ];
        };
        kubeedgeworkerWithTailscaleAndWithEdge = nixpkgs.lib.nixosSystem {
          modules = [
            ./nixosConfigurations
            ./nixosConfigurations/edge
            self.nixosModules.default # KubeEdge
            disko.nixosModules.disko
            {
              networking.hostName = "kubeedgeworker";
              services.kubeedge.edge = {
                config.modules.edged.nodeIP = "10.0.0.32";
                # It is OK that this token is different,
                # because this configuration is not used during a test.
                token = "37fc3987d15f98135507e6c5633d399f285f34852b8af4e1a8548bf6026a3212.eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODQ4MTQ4Mzd9.VmRMrl-W6DRQxNrIChvNvNcd_KGOx_ypBnZtoDXsml4";
              };
            }
          ];
        };
        kubeedgeworkerWithoutTailscaleAndWithDifferentEdge = nixpkgs.lib.nixosSystem {
          modules = [
            ./nixosConfigurations
            ./nixosConfigurations/edge
            self.nixosModules.default # KubeEdge
            disko.nixosModules.disko
            {
              networking.hostName = "kubeedgeworker";
              services.tailscale.enable = nixpkgs.lib.mkForce false;
              services.kubeedge.edge = {
                config.modules.edged.nodeIP = "10.0.0.32";
                token = replaceToken;
                config.modules.edged.hostnameOverride = "kubeedgeworker2"; # Difference
              };
            }
          ];
        };
        emulator = nixpkgs.lib.nixosSystem {
          modules = [
            ./nixosConfigurations
            ./nixosConfigurations/emulator
            disko.nixosModules.disko
            {
              networking.hostName = "emulator";
            }
          ];
        };
        service = nixpkgs.lib.nixosSystem {
          modules = [
            ./nixosConfigurations
            ./nixosConfigurations/service-vm
            disko.nixosModules.disko
            {
              networking.hostName = "service";
            }
          ];
        };
        data = nixpkgs.lib.nixosSystem {
          modules = [
            ./nixosConfigurations
            ./nixosConfigurations/data
            disko.nixosModules.disko
            {
              networking.hostName = "data";
            }
          ];
        };
      };

    }

    // (flake-utils.lib.eachDefaultSystem (
      system:

      let
        pkgs = import nixpkgs {
          system = system;
          overlays = [ self.overlays.default ];
        };
        root = "/home/snd/documents/uni/bachelor/abschlussarbeit/dev/kubeedge-nix";
        dataRoot = "/home/snd/documents/uni/bachelor/abschlussarbeit/dev/data/metrics";
        ssho = "-i ${root}/.ssh/mars -o IdentitiesOnly=yes";
        hyper = "denis@localhost -p 11111";
        ROUTER = "141.76.40.228";
        KUBEEDGEWORKER = "141.76.40.224";
        TALOSWORKER = "141.76.40.241";
        TALOSMASTER = "141.76.40.243";
        EMULATOR = "141.76.40.253";

        removeNginx = pkgs.writeShellScript "removeNginx.sh" ''
          TYPE=$1

          # Remove Nginx container and images from all nodes (Supported with +1.13 https://github.com/siderolabs/talos/discussions/10300#discussioncomment-15648923)
          ssh ${ssho} ${hyper} "
            kubectl delete daemonset.apps/nginx-daemonset
            kubectl delete service/nginx-svc
            bash /home/denis/removeNginx.sh 44
            bash /home/denis/removeNginx.sh 20
          "
          # NOTE: Nginx is removed form kubeedgeworker by deleting the containerd directory
        '';

        installNginx = pkgs.writeShellScript "installNginx.sh" ''
          TYPE=$1
          # - Install Nginx 1.30
          if [ "$TYPE" = "updating-a-service" ] || [ "$TYPE" = "adding-a-node" ] || [ "$TYPE" = "stopping-a-node" ] || [ "$TYPE" = "updating-a-node" ] || [ "$TYPE" = "removing-a-node" ]; then
            ssh ${ssho} ${hyper} 'kubectl apply -f /home/denis/talos/services/nginx-deamonset-1-30.yaml'
            # Sleep is not necessary for node related tests, because after the installation of nginx kubeedgeworker is prepared (with a lot of sleeps)
            if [ "$TYPE" = "updating-a-service" ]; then
              sleep 30
            fi
          fi
          # - Install Nginx 1.31
          if [ "$TYPE" = "removing-a-service" ]; then
            ssh ${ssho} ${hyper} 'kubectl apply -f /home/denis/talos/services/nginx-deamonset-1-31.yaml'
            sleep 30
          fi
        '';

        cleanup = pkgs.writeShellScript "cleanup.sh" ''
          TYPE=$1
          DELAY=$2

          # Remove delay
          ${addOrRemoveDelay} $DELAY "del"
          if [ "$DELAY" = "d" ]; then
            ${addOrRemoveDisruption} $DELAY "del"
          fi

          # Remove nginx from cluster and all nodes
          ${removeNginx} $TYPE

          # Remove undesired nodes
          ssh ${ssho} ${hyper} '
            kubectl delete node kubeedgeworker --ignore-not-found=true
            kubectl delete node kubeedgeworker2 --ignore-not-found=true
            kubectl get nodes
          '

          # Start tailscale
          ssh ${ssho} ${hyper} '
            ssh root@${KUBEEDGEWORKER} "systemctl start tailscaled"
            ssh root@${ROUTER} "systemctl start tailscaled"
            talosctl --talosconfig=/home/denis/talos/talosconfig -e ${TALOSMASTER} apply-config -f /home/denis/talos/machines/edge02tal.yaml -n ${TALOSWORKER}
            talosctl --talosconfig=/home/denis/talos/talosconfig -e ${TALOSMASTER} apply-config -f /home/denis/talos/machines/cloud01tal.yaml -n ${TALOSMASTER}
          '

          # Add default route on router
          ssh ${ssho} ${hyper} '
            ssh root@${ROUTER} "ip route add default via 141.76.40.1 dev tud"
          '

          # kill ssh connection cloud01tal
          kill $(${pkgs.lsof}/bin/lsof -ti:22222)

          # kill ssh connection hypervisor
          kill $(${pkgs.lsof}/bin/lsof -ti:11111)

          # Perform special clean up for kubeedgeworker
          NIX_SSHOPTS="-p 33333 ${ssho}" nixos-rebuild boot --flake ".#kubeedgeworkerWithTailscaleAndWithoutEdge" --target-host root@localhost

          # Kill ssh connection to kubeedgeworker
          kill $(${pkgs.lsof}/bin/lsof -ti:33333)

          # Stop kubeedgeworker
          ssh ${ssho} root@drksl-rdxcm-1.tail7af219.ts.net 'qm shutdown 101'
          sleep 30

          # Restore modified config files
          git restore ${root}/flake.nix
        '';

        fetchdata = pkgs.writeShellScript "fetchdata.sh" ''
          TYPE=$1
          DELAY=$2
          START=$3
          END=$4
          RUN=$5
          STARTU=$6

          ${pkgs.coreutils}/bin/mkdir -p ${dataRoot}/$RUN
          ${pkgs.coreutils}/bin/mkdir -p ${dataRoot}/$RUN/$TYPE
          ${pkgs.coreutils}/bin/mkdir -p ${dataRoot}/$RUN/$TYPE/$DELAY

          fetch_data() {
            ${pkgs.coreutils}/bin/mkdir -p ${dataRoot}/$RUN/$TYPE/$DELAY/$1
            ${pkgs.curl}/bin/curl -sS -G "http://data.tail97079e.ts.net/prometheus/api/v1/query_range" \
            --data-urlencode "query=$3" \
            --data-urlencode "start=$START.000Z" \
            --data-urlencode "end=$END.000Z" \
            --data-urlencode 'step=1s' > ${dataRoot}/$RUN/$TYPE/$DELAY/$1/$2.json;
          }

          RATEINTERVAL="1m"

          # Memory
          fetch_data memory talosworker "(node_memory_MemTotal_bytes{instance=\"${TALOSWORKER}:9100\"} - node_memory_MemFree_bytes{instance=\"${TALOSWORKER}:9100\"} - node_memory_Cached_bytes{instance=\"${TALOSWORKER}:9100\"} + node_memory_Buffers_bytes{instance=\"${TALOSWORKER}:9100\"} + node_memory_SReclaimable_bytes{instance=\"${TALOSWORKER}:9100\"})/(1024*1024)"
          fetch_data memory talosmaster "(node_memory_MemTotal_bytes{instance=\"${TALOSMASTER}:9100\"} - node_memory_MemFree_bytes{instance=\"${TALOSMASTER}:9100\"} - node_memory_Cached_bytes{instance=\"${TALOSMASTER}:9100\"} + node_memory_Buffers_bytes{instance=\"${TALOSMASTER}:9100\"} + node_memory_SReclaimable_bytes{instance=\"${TALOSMASTER}:9100\"})/(1024*1024)"
          fetch_data memory edgenode "(node_memory_MemTotal_bytes{instance=\"${KUBEEDGEWORKER}:9100\"} - node_memory_MemFree_bytes{instance=\"${KUBEEDGEWORKER}:9100\"} - node_memory_Cached_bytes{instance=\"${KUBEEDGEWORKER}:9100\"} + node_memory_Buffers_bytes{instance=\"${KUBEEDGEWORKER}:9100\"} + node_memory_SReclaimable_bytes{instance=\"${KUBEEDGEWORKER}:9100\"})/(1024*1024)"
          fetch_data memory cloudcore "(container_memory_usage_bytes{container=\"cloudcore\"})/(1024*1024)"
          fetch_data memory edgecore "(namedprocess_namegroup_memory_bytes{groupname=\"edgecore\", memtype=\"resident\"})/(1024*1024)"

          # CPU
          fetch_data cpu talosworker "100 * (1 - (avg by (instance) (rate(node_cpu_seconds_total{mode=\"idle\",instance=\"${TALOSWORKER}:9100\"}[$RATEINTERVAL]))))"
          fetch_data cpu talosmaster "100 * (1 - (avg by (instance) (rate(node_cpu_seconds_total{mode=\"idle\",instance=\"${TALOSMASTER}:9100\"}[$RATEINTERVAL]))))"
          fetch_data cpu edgenode "100 * (1 - (avg by (instance) (rate(node_cpu_seconds_total{mode=\"idle\",instance=\"${KUBEEDGEWORKER}:9100\"}[$RATEINTERVAL]))))"
          fetch_data cpu cloudcore "100 * rate(container_cpu_usage_seconds_total{container=\"cloudcore\"}[$RATEINTERVAL])"
          fetch_data cpu edgecore "100 * sum by (instance) (rate(namedprocess_namegroup_cpu_seconds_total{groupname=\"edgecore\"}[$RATEINTERVAL]))"

          # Network
          fetch_data network_rx talosworker "-1 * rate(node_network_receive_bytes_total{instance=\"${TALOSWORKER}:9100\",device=\"eth1\"}[$RATEINTERVAL])*(8/1024)"
          fetch_data network_tx talosworker "rate(node_network_transmit_bytes_total{instance=\"${TALOSWORKER}:9100\",device=\"eth1\"}[$RATEINTERVAL])*(8/1024)"
          fetch_data network_rx talosmaster "-1 * rate(node_network_receive_bytes_total{instance=\"${TALOSMASTER}:9100\",device=\"eth1\"}[$RATEINTERVAL])*(8/1024)"
          fetch_data network_tx talosmaster "rate(node_network_transmit_bytes_total{instance=\"${TALOSMASTER}:9100\",device=\"eth1\"}[$RATEINTERVAL])*(8/1024)"
          fetch_data network_rx edgenode "-1 * rate(node_network_receive_bytes_total{instance=\"${KUBEEDGEWORKER}:9100\",device=\"enp2s4\"}[$RATEINTERVAL])*(8/1024)"
          fetch_data network_tx edgenode "rate(node_network_transmit_bytes_total{instance=\"${KUBEEDGEWORKER}:9100\",device=\"enp2s4\"}[$RATEINTERVAL])*(8/1024)"
          fetch_data network_rx edgecore "-1 * rate(node_network_receive_bytes_total{instance=\"${KUBEEDGEWORKER}:9100\",device=\"veth-host\"}[$RATEINTERVAL])*(8/1024)"
          fetch_data network_tx edgecore "rate(node_network_transmit_bytes_total{instance=\"${KUBEEDGEWORKER}:9100\",device=\"veth-host\"}[$RATEINTERVAL])*(8/1024)"
          fetch_data network_rx cloudcore "-1 * (sum by (pod) (rate(container_network_receive_bytes_total{pod=\"cloudcore-768c7f64d5-8sfp5\"}[$RATEINTERVAL]))*(8/1024))"
          fetch_data network_tx cloudcore "sum by (pod) (rate(container_network_transmit_bytes_total{pod=\"cloudcore-768c7f64d5-8sfp5\"}[$RATEINTERVAL]))*(8/1024)"

          # Nginx Start Time
          if [ "$TYPE" = "deploying-a-service" ]; then
            fetch_data nginx_start_time edgecore "container_start_time_seconds{image=\"docker.io/library/nginx:1.30\", instance=\"${KUBEEDGEWORKER}:8080\"} - $STARTU"
            fetch_data nginx_start_time talosworker "container_start_time_seconds{image=\"docker.io/library/nginx:1.30\", instance=\"${TALOSWORKER}:8080\"} - $STARTU"
            fetch_data nginx_start_time talosmaster "container_start_time_seconds{image=\"docker.io/library/nginx:1.30\", instance=\"${TALOSMASTER}:6443\"} - $STARTU"
          elif [ "$TYPE" = "updating-a-service" ]; then
            fetch_data nginx_start_time edgecore "container_start_time_seconds{image=\"docker.io/library/nginx:1.31\", instance=\"${KUBEEDGEWORKER}:8080\"} - $STARTU"
            fetch_data nginx_start_time talosworker "container_start_time_seconds{image=\"docker.io/library/nginx:1.31\", instance=\"${TALOSWORKER}:8080\"} - $STARTU"
            fetch_data nginx_start_time talosmaster "container_start_time_seconds{image=\"docker.io/library/nginx:1.31\", instance=\"${TALOSMASTER}:6443\"} - $STARTU"
          elif [ "$TYPE" = "adding-a-node" ]; then
            # Only kubeedgeworker required
            fetch_data nginx_start_time edgenode "container_start_time_seconds{image=\"docker.io/library/nginx:1.30\", instance=\"${KUBEEDGEWORKER}:8080\"} - $STARTU"
          # Nginx Last Seen
          elif [ "$TYPE" = "removing-a-service" ]; then
            fetch_data nginx_last_seen edgenode "container_last_seen{image=\"docker.io/library/nginx:1.31\", instance=\"${KUBEEDGEWORKER}:8080\"} - $STARTU"
            fetch_data nginx_last_seen talosworker "container_last_seen{image=\"docker.io/library/nginx:1.31\", instance=\"${TALOSWORKER}:8080\"} - $STARTU"
            fetch_data nginx_last_seen talosmaster "container_last_seen{image=\"docker.io/library/nginx:1.31\", instance=\"${TALOSMASTER}:6443\"} - $STARTU"
          fi
        '';

        fetchlogs = pkgs.writeShellScript "fetchlogs.sh" ''
          TYPE=$1
          DELAY=$2
          START=$3
          STARTD="$4"
          RUN=$5

          DIR="${dataRoot}/$RUN/$TYPE/$DELAY/logs"

          ${pkgs.coreutils}/bin/mkdir -p ${dataRoot}/$RUN
          ${pkgs.coreutils}/bin/mkdir -p ${dataRoot}/$RUN/$TYPE
          ${pkgs.coreutils}/bin/mkdir -p ${dataRoot}/$RUN/$TYPE/$DELAY
          ${pkgs.coreutils}/bin/mkdir -p ${dataRoot}/$RUN/$TYPE/$DELAY/logs

          # journalctl time format: 2012-10-30 18:17:16
          ssh ${ssho} ${hyper} "ssh root@${KUBEEDGEWORKER} 'journalctl --no-pager -u containerd --since \"$STARTD\"'" > $DIR/containerd.log
          ssh ${ssho} ${hyper} "ssh root@${KUBEEDGEWORKER} 'journalctl --no-pager -u edgecore --since \"$STARTD\"'" > $DIR/edgecore.log
          ssh ${ssho} ${hyper} "ssh root@${KUBEEDGEWORKER} 'journalctl --no-pager -u keadm --since \"$STARTD\"'" > $DIR/keadm.log
          ssh ${ssho} ${hyper} "kubectl logs --since-time=\"$START\"Z pod/cloudcore-768c7f64d5-8sfp5 -n kubeedge" > $DIR/cloudcore.log
        '';

        deploykubeedgeworkerWithDesiredState = pkgs.writeShellScript "deploykubeedgeworkerWithDesiredState.sh" ''
          TYPE=$1

          # Start kubeedgeworker
          ssh ${ssho} root@drksl-rdxcm-1.tail7af219.ts.net 'qm start 101'
          sleep 30

          # Forward localhost:33333 to kubeedgeworker:22 via SSH
          kill $(${pkgs.lsof}/bin/lsof -ti:33333)
          ssh ${ssho} -fN -L localhost:33333:${KUBEEDGEWORKER}:22 denis@drksl-rdxcm-1.tail7af219.ts.net

          # Remove old artefacts of edgecore
          ssh ${ssho} ${hyper} '
            ssh root@${KUBEEDGEWORKER} "systemctl stop edgecore keadm tailscaled containerd"
            ssh root@${KUBEEDGEWORKER} "rm -fr /etc/kubeedge"
            ssh root@${KUBEEDGEWORKER} "rm -f /var/lib/kubeedge/edge/ca/*"
            ssh root@${KUBEEDGEWORKER} "rm -f /var/lib/kubeedge/edge/certs/*"
            ssh root@${KUBEEDGEWORKER} "rm -f /var/lib/kubeedge/edge/manifests/*"
            ssh root@${KUBEEDGEWORKER} "rm -f /var/lib/kubeedge/edge/edgecore.db"
            ssh root@${KUBEEDGEWORKER} "rm -fr /var/lib/kubeedge/mqtt"
            ssh root@${KUBEEDGEWORKER} "rm -fr /var/lib/containerd"
            ssh root@${KUBEEDGEWORKER} "rm -fr /var/lib/kubelet"
            ssh root@${KUBEEDGEWORKER} "rm -fr /var/lib/etcd"
            ssh root@${KUBEEDGEWORKER} "rm -fr /var/lib/cni"
            ssh root@${KUBEEDGEWORKER} "mkdir -p /etc/kubeedge"
            ssh root@${KUBEEDGEWORKER} "nix-collect-garbage -d"
          '

          # Fetch a new token from cloudcore
          git restore ${root}/flake.nix
          TOKEN="$(kubectl --kubeconfig=${root}/talos/kubeconfig22222 get secret -n kubeedge tokensecret -o=jsonpath='{.data.tokendata}' | base64 -d)"
          ESC_TOKEN="$(printf '%s' "$TOKEN" | sed 's/[\/&]/\\&/g')"
          sed -i "s|37fc3987d15f98135507e6c5633d399f285f34852b8af4e1a8548bf6026a3212.eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODM0NzU2Mzd9.mmyNt3WbFI8coj-y7rjmJuzHO22yXBKwAAUgXlO6ZPQ|$ESC_TOKEN|g" ${root}/flake.nix

          # Deploy kubeedge worker with the desired state before the test
          # Reboot is necessary, because stopped services will be started
          if [ "$TYPE" = "adding-a-node" ]; then
            NIX_SSHOPTS="-p 33333 ${ssho}" nixos-rebuild boot --flake ".#kubeedgeworkerWithoutTailscaleAndWithoutEdge" --target-host root@localhost
          else 
            NIX_SSHOPTS="-p 33333 ${ssho}" nixos-rebuild boot --flake ".#kubeedgeworkerWithoutTailscaleAndWithEdge" --target-host root@localhost
          fi
          ssh ${ssho} root@drksl-rdxcm-1.tail7af219.ts.net 'qm reboot 101'
          sleep 40
        '';

        buildNixOSThatWillBeUsedInTheTest = pkgs.writeShellScript "buildNixOSThatWillBeUsedInTheTest.sh" ''
          TYPE=$1
          if [ "$TYPE" = "updating-a-node" ]; then
            nixos-rebuild build --flake ".#kubeedgeworkerWithoutTailscaleAndWithDifferentEdge"
          elif [ "$TYPE" = "adding-a-node" ]; then
            nixos-rebuild build --flake ".#kubeedgeworkerWithoutTailscaleAndWithEdge"
          fi
        '';

        prepareKubeEdgeWorker = pkgs.writeShellScript "prepareKubeEdgeWorker.sh" ''
          TYPE=$1

          ${deploykubeedgeworkerWithDesiredState} $TYPE

          ssh ${ssho} ${hyper} 'kubectl get nodes'

          # Remove default via tud network
          ssh ${ssho} ${hyper} '
            ssh root@${KUBEEDGEWORKER} "ip route del default via 141.76.40.1 dev enp0s11"
            ssh root@${KUBEEDGEWORKER} "ip route"
          '

          # Prepare the kubeedgeworker configuration that will be deployed during the actual test
          if [ "$TYPE" = "adding-a-node" ] || [ "$TYPE" = "updating-a-node" ]; then
            ${buildNixOSThatWillBeUsedInTheTest} $TYPE
          fi
        '';

        stop-tailscale = pkgs.writeShellScript "stop-tailscale.sh" ''

          # Copy the required config files and scripts
          scp -i ${root}/.ssh/mars -o IdentitiesOnly=yes ${root}/talos/machines/* denis@drksl-rdxcm-1.tail7af219.ts.net:/home/denis/talos/machines
          scp -i ${root}/.ssh/mars -o IdentitiesOnly=yes ${root}/removeNginx.sh denis@drksl-rdxcm-1.tail7af219.ts.net:/home/denis

          # Stop tailscale
          ssh ${ssho} ${hyper} '
            ssh root@${KUBEEDGEWORKER} "systemctl stop tailscaled"
            ssh root@${ROUTER} "systemctl stop tailscaled"
            talosctl --talosconfig=/home/denis/talos/talosconfig -e ${TALOSMASTER} apply-config -f /home/denis/talos/machines/edge02tal-without-tailscale.yaml -n 10.0.0.44
            talosctl --talosconfig=/home/denis/talos/talosconfig -e ${TALOSMASTER} apply-config -f /home/denis/talos/machines/cloud01tal-without-tailscale.yaml -n 10.0.0.20
          '
        '';

        preperations = pkgs.writeShellScript "preperations.sh" ''
          TYPE=$1
          DELAY=$2

          # Forward localhost:11111 to hypervisor:22 via SSH
          kill $(${pkgs.lsof}/bin/lsof -ti:11111)
          ssh ${ssho} -fN -L localhost:11111:localhost:22 denis@drksl-rdxcm-1.tail7af219.ts.net

          # Forward localhost:22222 to cloud01tal:6443 via SSH
          kill $(${pkgs.lsof}/bin/lsof -ti:22222)
          ssh ${ssho} -fN -L localhost:22222:${TALOSMASTER}:6443 denis@drksl-rdxcm-1.tail7af219.ts.net

          # Remove default on router
          ssh ${ssho} ${hyper} '
            ssh root@${ROUTER} "ip route del default via 141.76.40.1 dev tud"
            ssh root@${ROUTER} "ip route del default via 141.76.40.1 dev tud"
            ssh root@${ROUTER} "ip route"
          '

          # Ensure only talos machines are members of the cluster
          ssh ${ssho} ${hyper} '
            kubectl delete node kubeedgeworker --ignore-not-found=true
            kubectl delete node kubeedgeworker2 --ignore-not-found=true
            kubectl get nodes
          '

          ${prepareKubeEdgeWorker} $TYPE

          # Remove default via tud network from Edge00Nix
          ssh ${ssho} ${hyper} '
            ssh root@${KUBEEDGEWORKER} "ip route del default via 141.76.40.1 dev enp0s11"
            ssh root@${KUBEEDGEWORKER} "ip route"
          '

          ${stop-tailscale}

          # Set up nginx (or remove it)
          ${removeNginx} $TYPE
          ${installNginx} $TYPE

          # Again: Ensure only talos machines are members of the cluster
          if [ "$TYPE" = "adding-a-node" ]; then
            ssh ${ssho} ${hyper} '
              kubectl delete node kubeedgeworker --ignore-not-found=true
              kubectl delete node kubeedgeworker2 --ignore-not-found=true
              kubectl get nodes
            '
          fi

          sleep 1m # Prometheus needs to collect enough data before performing the test

          # Add delay
          ${addOrRemoveDelay} $DELAY "add"
        '';

        addOrRemoveDelay = pkgs.writeShellScript "addOrRemoveDelay.sh" ''
          DELAY=$1
          DO=$2 # del or add
          if [ "$DELAY" != "0" ] && [ "$DELAY" != "d" ]; then
            ssh ${ssho} ${hyper} '
              ssh root@${EMULATOR} "tc qdisc '"$DO"' dev talosworker root netem delay '"$DELAY"'ms"
              ssh root@${EMULATOR} "tc qdisc '"$DO"' dev talosmaster root netem delay '"$DELAY"'ms"
              ssh root@${EMULATOR} "tc qdisc '"$DO"' dev router root netem delay '"$DELAY"'ms"
              ssh root@${EMULATOR} "tc qdisc '"$DO"' dev kubeedgeworker root netem delay '"$DELAY"'ms"
              ssh root@${EMULATOR} "tc qdisc '"$DO"' dev imagecache root netem delay '"$DELAY"'ms"
            '
          fi
        '';

        addOrRemoveDisruption = pkgs.writeShellScript "addOrRemoveDisruption.sh" ''
          TYPE=$1
          DO=$2 # del or add
          sleep 5s
          if [ "$DO" = "add" ]; then
            ssh ${ssho} ${hyper} '
              ssh root@${EMULATOR} "ip link set talosworker down"
              ssh root@${EMULATOR} "ip link set talosmaster down"
              ssh root@${EMULATOR} "ip link set router down"
              ssh root@${EMULATOR} "ip link set kubeedgeworker down"
              ssh root@${EMULATOR} "ip link set imagecache down"
            '
          elif [ "$DO" = "del" ]; then
            ssh ${ssho} ${hyper} '
              ssh root@${EMULATOR} "ip link set talosworker up"
              ssh root@${EMULATOR} "ip link set talosmaster up"
              ssh root@${EMULATOR} "ip link set router up"
              ssh root@${EMULATOR} "ip link set kubeedgeworker up"
              ssh root@${EMULATOR} "ip link set imagecache up"
            '
          fi
        '';

        theTest = pkgs.writeShellScript "theTest.sh" ''
          TYPE=$1
          if [ "$TYPE" = "deploying-a-service" ]; then
            ssh ${ssho} ${hyper} 'kubectl apply -f /home/denis/talos/services/nginx-deamonset-1-30.yaml'
          elif [ "$TYPE" = "updating-a-service" ]; then
            ssh ${ssho} ${hyper} 'kubectl apply -f /home/denis/talos/services/nginx-deamonset-1-31.yaml'
          elif [ "$TYPE" = "removing-a-service" ]; then
            ssh ${ssho} ${hyper} 'kubectl delete -f /home/denis/talos/services/nginx-deamonset-1-31.yaml'
          elif [ "$TYPE" = "adding-a-node" ]; then
            NIX_SSHOPTS="-p 33333 ${ssho}" nixos-rebuild switch --flake ".#kubeedgeworkerWithoutTailscaleAndWithEdge" --target-host root@localhost
          elif [ "$TYPE" = "stopping-a-node" ]; then
            ssh ${ssho} root@localhost -p 33333 -- systemctl stop edgecore
          elif [ "$TYPE" = "updating-a-node" ]; then
            NIX_SSHOPTS="-p 33333 ${ssho}" nixos-rebuild switch --flake ".#kubeedgeworkerWithoutTailscaleAndWithDifferentEdge" --target-host root@localhost
          elif [ "$TYPE" = "removing-a-node" ]; then
            ssh ${ssho} ${hyper} 'kubectl delete node kubeedgeworker'
          fi
        '';

        collect-pod-status = pkgs.writeShellScript "collect-pod-status.sh" ''
          TYPE=$1
          DELAY=$2
          DURATION=$3
          RUN=$4

          mkdir -p ${dataRoot}/$RUN
          mkdir -p ${dataRoot}/$RUN/$TYPE
          mkdir -p ${dataRoot}/$RUN/$TYPE/$DELAY
          mkdir -p ${dataRoot}/$RUN/$TYPE/$DELAY/pod-status/

          echo "Start Pod-Collection:$(date -u '+%Y-%m-%dT%H:%M:%S')"
          INDEX=0
          FILE="${root}/.stop-pod-status"

          while [ ! -f "$FILE" ]; do
            OUTPUTFILE="${dataRoot}/$RUN/$TYPE/$DELAY/pod-status/$INDEX.json"
            ${podstatus} --kubeconfig=${root}/talos/kubeconfig22222 > $OUTPUTFILE;
            sleep 1s
            INDEX=$((INDEX + 1))
          done
          echo "End Pod-Collection:$(date -u '+%Y-%m-%dT%H:%M:%S')"
          rm $FILE
        '';

        collect-node-status = pkgs.writeShellScript "collect-node-status.sh" ''
          TYPE=$1
          DELAY=$2
          RUN=$3
          STARTU=$4

          mkdir -p ${dataRoot}/$RUN
          mkdir -p ${dataRoot}/$RUN/$TYPE
          mkdir -p ${dataRoot}/$RUN/$TYPE/$DELAY
          mkdir -p ${dataRoot}/$RUN/$TYPE/$DELAY/node-status/

          FILE="${dataRoot}/$RUN/$TYPE/$DELAY/node-status/$STARTU.json"
          ${nodestatus} --kubeconfig=${root}/talos/kubeconfig22222 > $FILE;
        '';

        fetcholddata = pkgs.writeShellScriptBin "fetcholddata" ''
          LOGFILE=$1

          mapfile -t tests < <( cat $LOGFILE | awk '
            {
              run=""; delay=""; type=""; start=""; end="";

              if (match($0, /RUN:[[:space:]]*([^[:space:]]+)/, a)) run=a[1]
              if (match($0, /DELAY:[[:space:]]*([^[:space:]]+)/, a)) delay=a[1]
              if (match($0, /TYPE:[[:space:]]*([^[:space:]]+)/, b))  type=b[1]

              if (match($0, /Start:[[:space:]]*([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2})/, s)) start=s[1]
              if (match($0, /End:[[:space:]]*([0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2})/, e)) end=e[1]

              if (run   != "") R=run
              if (delay != "") D=delay
              if (type  != "") T=type
              if (start != "") S=start
              if (end   != "") E=end

              # Emit when complete
              if (R != "" && D != "" && T != "" && S != "" && E != "") {
                print R "\t" D "\t" T "\t" S "\t" E
                R=""; D=""; T=""; S=""; E=""
              }
            }'
          )


          for TEST in "''${tests[@]}"; do
            IFS=$'\t' read -r RUN DELAY TYPE START END <<< "$TEST"
            STARTU=$(date -ud "$START" +%s)
            fetchdata $TYPE $DELAY $START $END $RUN $STARTU
          done
        '';

        podstatus = pkgs.writeShellScript "podstatus.sh" ''
          kubectl get pods -o json $1 | jq '
            .items[] |
            {
              name: .metadata.name,
              phase: (
                (
                  (.status.containerStatuses[0].state | to_entries[0] | .value.reason?)
                  // (.status.containerStatuses[0].state | keys[0])
                  // "unknown"
                )
              ),
              node: .spec.nodeName,
            }'
        '';

        nodestatus = pkgs.writeShellScript "nodestatus.sh" ''
          kubectl get nodes -o json  $1 | jq '[.items[] | {node: .metadata.name, readyLastTransitionTime: (.status.conditions[] | select(.type=="Ready") | .lastTransitionTime), ready: (.status.conditions[] | select(.type=="Ready") | .status)}]'
        '';

        podstatusBin = pkgs.writeShellScriptBin "podstatus" ''
          ${podstatus}
        '';

        echotoken = pkgs.writeShellScriptBin "echotoken" ''
          echo ${replaceToken}
        '';

        nodestatusBin = pkgs.writeShellScriptBin "nodestatus" ''
          ${nodestatus}
        '';

        fetchdataBin = pkgs.writeShellScriptBin "fetchdata" ''
          TYPE=$1
          DELAY=$2
          START=$3
          END=$4
          RUN=$5
          STARTU=$6

          ${fetchdata} "$TYPE" "$DELAY" "$START" "$END" "$RUN" "$STARTU"
        '';

        collect-metrics = pkgs.writeShellScript "collect-metrics.sh" ''
          TYPE=$1
          DELAY=$2
          DURATION=$3
          RUN=$4

          # Store start
          STARTD="$(date '+%Y-%m-%d %H:%M:%S')"
          START=$(date -u '+%Y-%m-%dT%H:%M:%S')
          STARTU=$(date +%s)
          echo ""
          echo "Start: $START"

          # Collect Pod-Status Data (detached)
          ${collect-pod-status} $TYPE $DELAY $DURATION $RUN &

          # Perform the actual test
          ${theTest} $TYPE &

          if [ "$DELAY" = "d" ]; then
            ${addOrRemoveDisruption} $TYPE "add" &
          fi

          # Wait a certain amount until (hopefuly) the test succeded or failed
          sleep "$DURATION"s

          # Store end (Keep in mind that Prometheus uses UTC+0)
          END=$(date -u '+%Y-%m-%dT%H:%M:%S')
          echo "End: $END"
          echo ""

          touch ${root}/.stop-pod-status

          # Fetching data
          ${collect-node-status} $TYPE $DELAY $RUN $STARTU
          ${fetchdata} $TYPE $DELAY "$START" "$END" $RUN $STARTU
          ${fetchlogs} $TYPE $DELAY "$START" "$STARTD" $RUN # Yes, START and STARTD
        '';

      in

      {

        packages = {
          default = pkgs.kubeedge;
          kubeedge = pkgs.kubeedge;
          kubeedge-crds = pkgs.kubeedge-crds;
        };

        apps = import ./apps {
          inherit inputs self;
          lib = pkgs.lib;
        };

        devShells.default = pkgs.mkShell (
          let
            performtest = pkgs.writeShellScriptBin "performtest" ''
              # Input
              TYPES=("deploying-a-service" "updating-a-service" "removing-a-service" "adding-a-node" "stopping-a-node" "updating-a-node" "removing-a-node")
              DELAYS=("d" "0" "6" "63" "500" "2500" "5000" "10000")
              RUNS=("0" "1" "2" "3" "4" "5" "6" "7" "8" "9")

              if [ $# -ne 0 ]; then
                TYPES=("$1")
                DELAYS=("$2")
                RUNS=("$3")
              fi

              ssh ${ssho} root@data.tail97079e.ts.net "systemctl start prometheus"

              for RUN in "''${RUNS[@]}"; do
                for TYPE in "''${TYPES[@]}"; do
                  for DELAY in "''${DELAYS[@]}"; do

                    DURATION="180" # This is roughly the timespan in the final charts
                    if [ "$TYPE" = "adding-a-node" ]; then
                      DURATION="600" # 10 minutes
                    fi

                    echo
                    echo -e "RUN: $RUN DELAY: $DELAY TYPE: $TYPE"
                    echo

                    # Preperations
                    ${preperations} $TYPE $DELAY

                    # Start collecting metrics in the background
                    ${collect-metrics} $TYPE $DELAY $DURATION $RUN

                    # Clean-up
                    ${cleanup} $TYPE $DELAY
                  done
                done
              done

              ssh ${ssho} root@data.tail97079e.ts.net "systemctl stop prometheus"
            '';
          in
          {
            # IMPORTANT: configs will be copied to the nix-store.
            TALOSCONFIG = ./talos/talosconfig;
            KUBECONFIG = ./talos/kubeconfig;
            packages = with pkgs; [
              talosctl
              crane
              kubectl
              kubeedge
              performtest
              vscodium
              (python3.withPackages (
                ps: with ps; [
                  notebook
                  matplotlib
                  seaborn
                  pandas
                  numpy
                ]
              ))
              fetcholddata
              podstatusBin
              nodestatusBin
              nixos-rebuild-ng
              jq
              git
              echotoken
              fetchdataBin
            ];
          }
        );

      }

    ));

}
