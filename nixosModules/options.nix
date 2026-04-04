{
  config,
  lib,
  ...
}:

let
  kubeedge = config.services.kubeedge;
  cfg = kubeedge.edge;
in

{

  options.services.kubeedge.edge = {

    enable = lib.mkEnableOption "Kubeedge Edge Side";

    dataDir = lib.mkOption {
      type = lib.types.path;
      default = "${kubeedge.dataDir}/edge";
      description = ''
        The dedicated directory for the cloudside of kubeedge.
        This distinction is helpful if cloudcore and edgecore run on the same host.
      '';
      example = "${cfg.dataDir}"; # Kubeedge itself does not provide a seperate path in the defaults.
    };

    token = lib.mkOption {
      type = lib.types.str;
    };

    cloudHub = {
      address = lib.mkOption {
        type = lib.types.nonEmptyStr;
        # No default
        description = ''
          The address of CloudHub.
        '';
        example = "10.0.0.2";
      };
      port = lib.mkOption {
        type = lib.types.port;
        default = 10002;
        description = ''
          The port to access CloudHub.
        '';
        example = 10002;
      };
      webSocketPort = lib.mkOption {
        type = lib.types.port;
        default = 10000;
        description = ''
          The port to access CloudHub websocket.
        '';
        example = 10000;
      };
      quicPort = lib.mkOption {
        type = lib.types.port;
        default = 10001;
      };
      edgeStreamPort = lib.mkOption {
        type = lib.types.port;
        default = 10004;
      };
    };

    # nix run nixpkgs#nix-converter -- -f cloud.yaml -l yaml > config.nix
    # config.yaml is configuration file with all default.
    # cloudcore --defaultconfig > cloud.yaml
    config = {
      apiVersion = lib.mkOption {
        type = lib.types.enum [
          "edgecore.config.kubeedge.io/v1alpha2"
        ];
        default = "edgecore.config.kubeedge.io/v1alpha2";
        description = "The API version of the manifest.";
      };
      database = {
        aliasName = lib.mkOption {
          type = lib.types.nonEmptyStr;
          default = "default";
          description = "Alias for the database.";
        };
        dataSource = lib.mkOption {
          type = lib.types.path;
          default = "${cfg.dataDir}/edgecore.db";
          example = "${cfg.dataDir}/edgecore.db";
          description = "Location of the EdgeCore database.";
        };
        driverName = lib.mkOption {
          # Even though this option is optional
          # (according to the --minconfig)
          # I think it's not a good idea to allow null.
          type = lib.types.enum [ "sqlite3" ];
          default = "sqlite3";
          description = "The database engine to use.";
        };
      };
      edgecoreVersion = lib.mkOption {
        type = lib.types.str;
        # TODO: ???
        default = "v1.22.1";
      };
      kind = lib.mkOption {
        type = lib.types.enum [ "EdgeCore" ];
        default = "EdgeCore";
      };
      modules = {
        dbTest = {
          enable = lib.mkEnableOption "dbtest";
        };
        deviceTwin = {
          dmiSockPath = lib.mkOption {
            type = lib.types.path;
            default = "${cfg.dataDir}/dmi.sock";
            example = "${cfg.dataDir}/dmi.sock";
            description = "Location of the DMI socket.";
          };
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true; # Default in --defaultconfig
            example = false;
            description = "Whether to enable device twin.";
          };
        };
        edgeHub = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true; # Default in --defaultconfig
            example = false;
            description = "Whether to enable EdgeHub.";
          };
          heartbeat = lib.mkOption {
            type = lib.types.int;
            default = 15;
          };
          httpServer = lib.mkOption {
            type = lib.types.nonEmptyStr;
            default = "https://${cfg.cloudHub.address}:${builtins.toString cfg.cloudHub.port}";
            example = "https://10.0.0.4:10002";
            description = "URL for the connection to CloudHub.";
          };
          messageBurst = lib.mkOption {
            type = lib.types.int;
            default = 60;
          };
          messageQPS = lib.mkOption {
            type = lib.types.int;
            default = 30;
          };
          projectID = lib.mkOption {
            type = lib.types.str;
            default = "REPLACE_ME_WITH_PROJECT_ID";
          };
          quic = {
            enable = lib.mkEnableOption "Quic";
            handshakeTimeout = lib.mkOption {
              type = lib.types.int;
              default = 30;
            };
            readDeadline = lib.mkOption {
              type = lib.types.int;
              default = 15;
            };
            server = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "${cfg.cloudHub.address}:${builtins.toString cfg.cloudHub.quicPort}";
            };
            writeDeadline = lib.mkOption {
              type = lib.types.int;
              default = 15;
            };
          };
          rotateCertificates = lib.mkOption {
            type = lib.types.bool;
            default = true;
          };
          tlsCaFile = lib.mkOption {
            type = lib.types.path;
            default = "${cfg.dataDir}/ca/rootCA.crt";
          };
          tlsCertFile = lib.mkOption {
            type = lib.types.path;
            default = "${cfg.dataDir}/certs/server.crt";
          };
          tlsPrivateKeyFile = lib.mkOption {
            type = lib.types.path;
            default = "${cfg.dataDir}/certs/server.key";
          };
          token = lib.mkOption {
            type = lib.types.str;
            default = cfg.token;
            description = ''
              Edgecore uses the token for the initial conntection to the cloud site and to exchange certificates and keys.
              After the conntetion was succesful kubeedge removes the token from the configuration file to indicate that the initial conntection has already been initiated.
            '';
          };
          websocket = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = true;
            };
            handshakeTimeout = lib.mkOption {
              type = lib.types.int;
              default = 30;
            };
            readDeadline = lib.mkOption {
              type = lib.types.int;
              default = 15;
            };
            server = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "${cfg.cloudHub.address}:${builtins.toString cfg.cloudHub.webSocketPort}";
            };
            writeDeadline = lib.mkOption {
              type = lib.types.int;
              default = 15;
            };
          };
        };
        edgeStream = {
          # According to https://release-1-22.docs.kubeedge.io/docs/advanced/debug
          # in order for EdgeStream to work kube-proxy should not run on the edge nodes.
          # However, it works without it.
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = ''
              Enable EdgeStream. If enabled logs via kubectl can be obtained.
            '';
          };
          handshakeTimeout = lib.mkOption {
            type = lib.types.int;
            default = 30;
          };
          readDeadline = lib.mkOption {
            type = lib.types.int;
            default = 15;
          };
          server = lib.mkOption {
            type = lib.types.nonEmptyStr;
            default = "${cfg.cloudHub.address}:${builtins.toString cfg.cloudHub.edgeStreamPort}";
          };
          tlsTunnelCAFile = lib.mkOption {
            type = lib.types.path;
            default = "${cfg.dataDir}/ca/rootCA.crt";
          };
          tlsTunnelCertFile = lib.mkOption {
            type = lib.types.path;
            default = "${cfg.dataDir}/certs/server.crt";
          };
          tlsTunnelPrivateKeyFile = lib.mkOption {
            type = lib.types.path;
            default = "${cfg.dataDir}/certs/server.key";
          };
          writeDeadline = lib.mkOption {
            type = lib.types.int;
            default = 15;
          };
        };
        edged = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
          };
          # For some reason the option nodeIP is nowhere mentioned,
          # except in the out dateded docs:
          # https://kubeedge-docs.readthedocs.io/_/downloads/en/latest/pdf/
          # However this option is helpful/necessary when multi-homing.
          nodeIP = lib.mkOption {
            type = lib.types.nullOr lib.types.nonEmptyStr;
            default = null;
          };
          hostnameOverride = lib.mkOption {
            type = lib.types.nonEmptyStr;
            default = config.networking.hostName;
          };
          maxContainerCount = lib.mkOption {
            type = lib.types.int;
            default = -1;
          };
          maxPerPodContainerCount = lib.mkOption {
            type = lib.types.int;
            default = 1;
          };
          minimumGCAge = lib.mkOption {
            type = lib.types.nonEmptyStr;
            default = "0s";
          };
          podSandboxImage = lib.mkOption {
            type = lib.types.enum [
              "kubeedge/pause-arm:3.6" # arm
              "kubeedge/pause-arm64:3.6" # arm64
              "kubeedge/pause:3.6" # x86
            ];
            default = "kubeedge/pause:3.6"; # ?
            example = "kubeedge/pause:3.6";
            description = ''
              The architecture of the host.
              - `kubeedge/pause-arm:3.6` for arm
              - `kubeedge/pause-arm64:3.6`" for arm64
              - `kubeedge/pause:3.6` for x86
            '';
          };
          registerNodeNamespace = lib.mkOption {
            type = lib.types.nonEmptyStr;
            default = "default";
          };
          registerSchedulable = lib.mkOption {
            type = lib.types.bool;
            default = true;
          };
          reportEvent = lib.mkOption {
            type = lib.types.bool;
            default = false;
          };
          rootDirectory = lib.mkOption {
            type = lib.types.path;
            default = "/var/lib/kubelet";
          };
          tailoredKubeletConfig = {
            address = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "127.0.0.1";
            };
            cgroupDriver = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "cgroupfs";
            };
            cgroupsPerQOS = lib.mkOption {
              type = lib.types.bool;
              default = true;
            };
            clusterDomain = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "cluster.local";
            };
            configMapAndSecretChangeDetectionStrategy = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "Get";
            };
            containerLogMaxFiles = lib.mkOption {
              type = lib.types.int;
              default = 5;
            };
            containerLogMaxSize = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "10Mi";
            };
            containerLogMaxWorkers = lib.mkOption {
              type = lib.types.int;
              default = 1;
            };
            containerLogMonitorInterval = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "10s";
            };
            containerRuntimeEndpoint = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "unix:///run/containerd/containerd.sock";
            };
            contentType = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "application/json";
            };
            cpuCFSQuota = lib.mkOption {
              type = lib.types.bool;
              default = true;
            };
            cpuCFSQuotaPeriod = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "100ms";
            };
            cpuManagerPolicy = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "none";
            };
            cpuManagerReconcilePeriod = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "10s";
            };
            enableControllerAttachDetach = lib.mkOption {
              type = lib.types.bool;
              default = true;
            };
            enableDebugFlagsHandler = lib.mkOption {
              type = lib.types.bool;
              default = true;
            };
            enableDebuggingHandlers = lib.mkOption {
              type = lib.types.bool;
              default = true;
            };
            enableProfilingHandler = lib.mkOption {
              type = lib.types.bool;
              default = true;
            };
            enableSystemLogHandler = lib.mkOption {
              type = lib.types.bool;
              default = true;
            };
            enforceNodeAllocatable = lib.mkOption {
              type = lib.types.listOf lib.types.nonEmptyStr;
              default = [ "pods" ];
            };
            eventBurst = lib.mkOption {
              type = lib.types.int;
              default = 100;
            };
            eventRecordQPS = lib.mkOption {
              type = lib.types.int;
              default = 50;
            };
            evictionHard = {
              "imagefs.available" = lib.mkOption {
                type = lib.types.nonEmptyStr;
                default = "15%";
              };
              "imagefs.inodesFree" = lib.mkOption {
                type = lib.types.nonEmptyStr;
                default = "5%";
              };
              "memory.available" = lib.mkOption {
                type = lib.types.nonEmptyStr;
                default = "100Mi";
              };
              "nodefs.available" = lib.mkOption {
                type = lib.types.nonEmptyStr;
                default = "10%";
              };
              "nodefs.inodesFree" = lib.mkOption {
                type = lib.types.nonEmptyStr;
                default = "5%";
              };
            };
            evictionPressureTransitionPeriod = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "5m0s";
            };
            failCgroupV1 = lib.mkOption {
              type = lib.types.bool;
              default = false;
            };
            failSwapOn = lib.mkOption {
              type = lib.types.bool;
              default = false;
            };
            fileCheckFrequency = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "20s";
            };
            hairpinMode = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "promiscuous-bridge";
            };
            imageGCHighThresholdPercent = lib.mkOption {
              type = lib.types.int;
              default = 85;
            };
            imageGCLowThresholdPercent = lib.mkOption {
              type = lib.types.int;
              default = 80;
            };
            imageMaximumGCAge = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "0s";
            };
            imageMinimumGCAge = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "2m0s";
            };
            imageServiceEndpoint = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "unix:///run/containerd/containerd.sock";
            };
            iptablesDropBit = lib.mkOption {
              type = lib.types.int;
              default = 15;
            };
            iptalesMasqueradeBit = lib.mkOption {
              type = lib.types.int;
              default = 14;
            };
            localStorageCapacityIsolation = lib.mkOption {
              type = lib.types.bool;
              default = true;
            };
            logging = {
              flushFrequency = lib.mkOption {
                type = lib.types.nonEmptyStr;
                default = "5s";
              };
              format = lib.mkOption {
                type = lib.types.nonEmptyStr;
                default = "text";
              };
              options = {
                json = {
                  infoBufferSize = lib.mkOption {
                    type = lib.types.nonEmptyStr;
                    default = "0";
                  };
                };
                text = {
                  infoBufferSize = lib.mkOption {
                    type = lib.types.nonEmptyStr;
                    default = "0";
                  };
                };
              };
              verbosity = lib.mkOption {
                type = lib.types.int;
                default = 0;
              };
            };
            makeIPTablesUtilChains = lib.mkOption {
              type = lib.types.bool;
              default = true;
            };
            maxOpenFiles = lib.mkOption {
              type = lib.types.int;
              default = 1000000;
            };
            maxPods = lib.mkOption {
              type = lib.types.int;
              default = 110;
            };
            memoryManagerPolicy = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "None";
            };
            memorySwap = lib.mkOption {
              type = lib.types.attrs;
              default = { };
            };
            memoryThrottlingFactor = lib.mkOption {
              type = lib.types.float;
              default = 0.9;
            };
            nodeLeaseDurationSeconds = lib.mkOption {
              type = lib.types.int;
              default = 40;
            };
            nodeStatusMaxImages = lib.mkOption {
              type = lib.types.int;
              default = 0;
            };
            odeStatusReportFrequency = lib.mkOption {
              type = lib.types.str;
              default = "5m0s";
            };
            nodetatusUpdateFrequency = lib.mkOption {
              type = lib.types.str;
              default = "10s";
            };
            oomScoreAdj = lib.mkOption {
              type = lib.types.int;
              default = -999;
            };
            podLogsDir = lib.mkOption {
              type = lib.types.path;
              default = "/var/log/pods";
            };
            podPidsLimit = lib.mkOption {
              type = lib.types.int;
              default = -1;
            };
            readOnlyPort = lib.mkOption {
              type = lib.types.port;
              default = 10350;
            };
            # TODO: Add option for manual configuration.
            # https://release-1-22.docs.kubeedge.io/docs/setup/config#node---manual-registration
            registerNode = lib.mkOption {
              type = lib.types.bool;
              default = true;
            };
            registryBurst = lib.mkOption {
              type = lib.types.int;
              default = 10;
            };
            registryPullQPS = lib.mkOption {
              type = lib.types.int;
              default = 5;
            };
            resolvConf = lib.mkOption {
              type = lib.types.path;
              default = "/etc/resolv.conf";
            };
            runtimeRequestTimeout = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "2m0s";
            };
            seccompDefault = lib.mkOption {
              type = lib.types.bool;
              default = false;
            };
            serializeImagePulls = lib.mkOption {
              type = lib.types.bool;
              default = true;
            };
            hutdownGracePeriod = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "0s";
            };
            shutownGracePeriodCriticalPods = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "0s";
            };
            staticPodPath = lib.mkOption {
              type = lib.types.path;
              default = "${cfg.dataDir}/manifests";
            };
            streamingConnectionIdleTimeout = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "4h0m0s";
            };
            syncFrequency = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "1m0s";
            };
            topologyManagerPolicy = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "none";
            };
            topologyManagerScope = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "container";
            };
            volumePluginDir = lib.mkOption {
              type = lib.types.path;
              default = "/usr/libexec/kubernetes/kubelet-plugins/volume/exec/";
            };
            volumeStatsAggPeriod = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "1m0s";
            };
          };
        };
        eventBus = {
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true; # Default in --defaultconfig
            example = false; # Default in --minconfig
            description = "Whether to enable the Event Bus.";
          };
          eventBusTLS = {
            enable = lib.mkEnableOption "EventBus TLS";
            tlsMqttCAFile = lib.mkOption {
              type = lib.types.path;
              default = "${cfg.dataDir}/ca/rootCA.crt";
            };
            tlsMqttCertFile = lib.mkOption {
              type = lib.types.path;
              default = "${cfg.dataDir}/certs/server.crt";
            };
            tlsMqttPrivateKeyFile = lib.mkOption {
              type = lib.types.path;
              default = "${cfg.dataDir}/certs/server.key";
            };
          };
          mqttMode = lib.mkOption {
            # Meaning of the different modes https://kubeedge-anvith.readthedocs.io/en/latest/setup/setup.html
            # https://github.com/kubeedge/kubeedge/blob/v1.22.1/hack/local-up-kubeedge.sh#L282
            type = lib.types.int;
            # default = 2;
            default = 0;
            example = 0;
          };
          mqttPassword = lib.mkOption {
            type = lib.types.str;
            default = "";
          };
          mqttPubClientID = lib.mkOption {
            type = lib.types.str;
            default = "";
          };
          mqttQOS = lib.mkOption {
            type = lib.types.int;
            default = 0;
          };
          mqttRetain = lib.mkOption {
            type = lib.types.bool;
            default = false;
          };
          mqttServerExternal = lib.mkOption {
            type = lib.types.nonEmptyStr;
            default = "tcp://127.0.0.1:1883";
          };
          mqttServerInternal = lib.mkOption {
            type = lib.types.nonEmptyStr;
            default = "tcp://127.0.0.1:1884";
          };
          mqttSessionQueueSize = lib.mkOption {
            type = lib.types.int;
            default = 100;
          };
          mqttSubClientID = lib.mkOption {
            type = lib.types.str;
            default = "";
          };
          mqttUsername = lib.mkOption {
            type = lib.types.str;
            default = "";
          };
        };
        metaManager = {
          contextSendGroup = lib.mkOption {
            type = lib.types.nonEmptyStr;
            default = "hub";
          };
          contextSendModule = lib.mkOption {
            type = lib.types.nonEmptyStr;
            default = "websocket";
          };
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
          };
          metaServer = {
            apiAudiences = lib.mkOption {
              type = lib.types.nullOr lib.types.nonEmptyStr;
              default = null;
            };
            dummyServer = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "169.254.30.10:10550";
            };
            enable = lib.mkEnableOption "Meta Server";
            server = lib.mkOption {
              type = lib.types.nonEmptyStr;
              default = "127.0.0.1:10550";
            };
            serviceAccountIssuers = lib.mkOption {
              type = (lib.types.listOf lib.types.nonEmptyStr);
              default = [
                "https://kubernetes.default.svc.cluster.local"
              ];
            };
            serviceAccountKeyFiles = lib.mkOption {
              type = lib.types.nullOr lib.types.nonEmptyStr;
              default = null;
            };
            tlsCaFile = lib.mkOption {
              type = lib.types.path;
              default = "${cfg.dataDir}/ca/rootCA.crt";
            };
            tlsCertFile = lib.mkOption {
              type = lib.types.path;
              default = "${cfg.dataDir}/certs/server.crt";
            };
            tlsPrivateKeyFile = lib.mkOption {
              type = lib.types.path;
              default = "${cfg.dataDir}/certs/server.key";
            };
          };
          remoteQueryTimeout = lib.mkOption {
            type = lib.types.int;
            default = 60;
          };
        };
        serviceBus = {
          # https://github.com/kubeedge/kubeedge/blob/v1.22.1/hack/local-up-kubeedge.sh#L283
          enable = lib.mkOption {
            type = lib.types.bool;
            default = true;
          };
          port = lib.mkOption {
            type = lib.types.port;
            default = 9060;
          };
          server = lib.mkOption {
            type = lib.types.nullOr lib.types.nonEmptyStr;
            default = "127.0.0.1";
          };
          timeout = lib.mkOption {
            type = lib.types.int;
            default = 60;
          };
        };
        taskManager.enable = lib.mkEnableOption "Task Manager";
      };
    };

  };

}
