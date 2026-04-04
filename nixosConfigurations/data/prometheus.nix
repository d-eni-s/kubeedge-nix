{ config, ... }:
{

  services.prometheus = {
    enable = true;
    extraFlags = [ "--log.level=warn" ];
    webExternalUrl = "http://${config.networking.fqdn}/prometheus/";
    globalConfig.scrape_interval = "1s";
    scrapeConfigs = [
      {
        job_name = "node";
        static_configs = [
          {
            targets = [
              "141.76.40.224:${builtins.toString config.services.prometheus.exporters.node.port}" # edge01nix
              "141.76.40.241:9100" # edge02tal
              "141.76.40.243:9100" # cloud01tal
            ];
          }
        ];
      }
      {
        job_name = "cAdvisor-cloud01tal";
        metrics_path = "/api/v1/nodes/cloud01tal/proxy/metrics/cadvisor";
        scheme = "https";
        static_configs = [
          {
            targets = [
              "141.76.40.243:6443"
            ];
          }
        ];
        tls_config = {
          ca_file = builtins.toFile "k8s-ca.crt" ''
            -----BEGIN CERTIFICATE-----
            MIIBizCCATCgAwIBAgIRALPc6XW8h7cpgayF/YhtsNMwCgYIKoZIzj0EAwIwFTET
            MBEGA1UEChMKa3ViZXJuZXRlczAeFw0yNjA2MjQwNzMyMjVaFw0zNjA2MjEwNzMy
            MjVaMBUxEzARBgNVBAoTCmt1YmVybmV0ZXMwWTATBgcqhkjOPQIBBggqhkjOPQMB
            BwNCAATBAtrIl+YzW0EFNsOxgp20eoq5/ZH8NYxXwrk5UP1SmOtIMdxHPjaZqX7M
            BgFuzRJKC/E9gEEGVL49WKj/EaI+o2EwXzAOBgNVHQ8BAf8EBAMCAoQwHQYDVR0l
            BBYwFAYIKwYBBQUHAwEGCCsGAQUFBwMCMA8GA1UdEwEB/wQFMAMBAf8wHQYDVR0O
            BBYEFFzfoIk9ab8FZo8d+wopvj+CDpXyMAoGCCqGSM49BAMCA0kAMEYCIQC7tW9w
            fuNHU/sBMzumqulq3g5iGdpl2YESrqoFrbXS2gIhAMInsgv7pMFGeHBxMFjQlX8h
            G64R+aLP0FY3o7emR8pS
            -----END CERTIFICATE-----
          '';
          cert_file = builtins.toFile "k8s-client.crt" ''
            -----BEGIN CERTIFICATE-----
            MIIBhDCCASqgAwIBAgIQMw8Tz8sRwqzDvxVSkGTv+DAKBggqhkjOPQQDAjAVMRMw
            EQYDVQQKEwprdWJlcm5ldGVzMB4XDTI2MDYyNDA5MTIwMloXDTI3MDYyNDA5MTIx
            MlowKTEXMBUGA1UEChMOc3lzdGVtOm1hc3RlcnMxDjAMBgNVBAMTBWFkbWluMFkw
            EwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEo8CsSpYeop6P5XKFUhQQoRBp2eMdmIKN
            Rwxgfyc/6bvt9D+/O2KOa/p422numTXso7kSD9jH+nt+YvjJ5N4lHaNIMEYwDgYD
            VR0PAQH/BAQDAgWgMBMGA1UdJQQMMAoGCCsGAQUFBwMCMB8GA1UdIwQYMBaAFFzf
            oIk9ab8FZo8d+wopvj+CDpXyMAoGCCqGSM49BAMCA0gAMEUCIQDDtek65rS/H/MN
            Jw7C/SFhxhXCH5bndIvBIXgahXchrwIgN5yYd58nB3C6mcQFdTevlCv/oSkNPxWN
            Y2XmhAYqe50=
            -----END CERTIFICATE-----
          '';
          key_file = builtins.toFile "k8s-client.key" ''
            -----BEGIN EC PRIVATE KEY-----
            MHcCAQEEIO0D41YyZY2InxfGgQ8WMZ7s/S9ancBI22Uw9wQ0RgFCoAoGCCqGSM49
            AwEHoUQDQgAEo8CsSpYeop6P5XKFUhQQoRBp2eMdmIKNRwxgfyc/6bvt9D+/O2KO
            a/p422numTXso7kSD9jH+nt+YvjJ5N4lHQ==
            -----END EC PRIVATE KEY-----
          '';
        };
      }
      {
        job_name = "process";
        static_configs = [
          {
            targets = [
              "141.76.40.224:${builtins.toString config.services.prometheus.exporters.process.port}" # edge01nix
            ];
          }
        ];
      }
      {
        job_name = "cAdvisor-workers";
        static_configs = [
          {
            targets = [
              "141.76.40.224:${builtins.toString config.services.cadvisor.port}" # edge01nix
              "141.76.40.241:8080" # edge02tal
            ];
          }
        ];
      }
    ];
  };

  services.nginx = {
    enable = true;
    virtualHosts.${config.networking.fqdn}.locations."/prometheus/".proxyPass =
      "http://127.0.0.1:${toString config.services.prometheus.port}";
  };

}
