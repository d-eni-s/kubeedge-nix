{ config, lib, ... }:

lib.mkIf config.services.kubeedge.edge.enable {

  virtualisation.containerd.settings.plugins."io.containerd.grpc.v1.cri".registry.config_path =
    "/etc/containerd/certs.d";

  # Doesn't work for pulling images directly
  environment.etc."containerd/certs.d/10.0.0.22:80/hosts.toml".text = ''
    server = "http://10.0.0.22:80/v2"

    [host."http://10.0.0.22:80/v2"]
      capabilities = ["pull", "resolve"]

    [host."http://10.0.0.22:80/v2".auth]
      username = "admin"
      password = "Harbor12345"
  '';

  # Rewriting the target works
  environment.etc."containerd/certs.d/docker.io/hosts.toml".text = ''
    server = "https://docker.io"

    [host."http://10.0.0.22:80/v2/mars-cluster-proxy-docker-hub"]
      capabilities = ["pull", "resolve"]
      override_path = true
  '';

  environment.etc."containerd/certs.d/ghcr.io/hosts.toml".text = ''
    server = "https://ghcr.io"

    [host."http://10.0.0.22:80/v2/mars-cluster-proxy-ghcr"]
      capabilities = ["pull", "resolve"]
      override_path = true
  '';
  environment.etc."containerd/certs.d/registry.k8s.io/hosts.toml".text = ''
    server = "https://registry.k8s.io"

    [host."http://10.0.0.22:80/v2/mars-cluster-proxy-k8s"]
      capabilities = ["pull", "resolve"]
      override_path = true
  '';

}
