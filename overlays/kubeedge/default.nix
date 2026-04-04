{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:
buildGoModule rec {
  pname = "kubeedge";
  version = "v1.22.1";

  src = fetchFromGitHub {
    owner = pname;
    repo = pname;
    rev = version;
    hash = "sha256-b23kUwlQKMcu5vw3Dx9fU0tdABHLYrZiGSIZ34/bPRA=";
  };

  # Eventhough a vendor directory is provided by the repository,
  # the directory is out of sync with the go.mod file.
  # As a consequence, nix refuses to build.
  preBuild = ''
    export GOWORK=off
  '';
  deleteVendor = true;
  vendorHash = "sha256-lIiZRBcGrV5NjaMnXK4tZgJH6LgBaNieAYbE3z8oJ44=";

  subPackages = [
    "cloud/cmd/cloudcore"
    "cloud/cmd/admission"
    "cloud/cmd/controllermanager"
    "cloud/cmd/csidriver"
    "cloud/cmd/iptablesmanager"
    "edge/cmd/edgecore"
    # Only the programs above this comment are part of the offical release.
    "edge/cmd/edgemark"
    "edgesite/cmd/edgesite-agent"
    "edgesite/cmd/edgesite-server"
    "keadm/cmd/keadm"
  ];

  meta = with lib; {
    license = licenses.asl20;
    homepage = "https://kubeedge.io/";
  };
}
