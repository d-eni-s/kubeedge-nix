{
  lib,
  stdenv,
  fetchFromGitHub,
  yq-go,
}:
stdenv.mkDerivation rec {
  pname = "kubeedge-crds";
  version = "v1.22.1";

  src = fetchFromGitHub rec {
    owner = "kubeedge";
    repo = owner;
    rev = version;
    hash = "sha256-b23kUwlQKMcu5vw3Dx9fU0tdABHLYrZiGSIZ34/bPRA=";
  };

  dontBuild = true;

  installPhase = ''
    install -p -m 444 ./build/crds/devices/devices_v1beta1_device.yaml -D -t $out/devices
    install -p -m 444 ./build/crds/devices/devices_v1beta1_devicemodel.yaml -D -t $out/devices
    install -p -m 444 ./build/crds/reliablesyncs/cluster_objectsync_v1alpha1.yaml -D -t $out/reliablesyncs
    install -p -m 444 ./build/crds/reliablesyncs/objectsync_v1alpha1.yaml -D -t $out/reliablesyncs
    install -p -m 444 ./build/crds/router/router_v1_ruleEndpoint.yaml -D -t $out/router
    install -p -m 444 ./build/crds/router/router_v1_rule.yaml -D -t $out/router
    install -p -m 444 ./build/crds/apps/apps_v1alpha1_edgeapplication.yaml -D -t $out/apps
    install -p -m 444 ./build/crds/apps/apps_v1alpha1_nodegroup.yaml -D -t $out/apps
    install -p -m 444 ./build/crds/operations/operations_v1alpha2_nodeupgradejob.yaml -D -t $out/operations
    install -p -m 444 ./build/crds/operations/operations_v1alpha2_configupdatejob.yaml -D -t $out/operations
    install -p -m 444 ./build/crds/operations/operations_v1alpha2_imageprepulljob.yaml -D -t $out/operations

    # The json version of these crds can be used with the addon-manager.
    ${yq-go}/bin/yq -o json ./build/crds/devices/devices_v1beta1_device.yaml > $out/devices/devices_v1beta1_device.json
    ${yq-go}/bin/yq -o json ./build/crds/devices/devices_v1beta1_devicemodel.yaml > $out/devices/devices_v1beta1_devicemodel.json
    ${yq-go}/bin/yq -o json ./build/crds/reliablesyncs/cluster_objectsync_v1alpha1.yaml > $out/reliablesyncs/cluster_objectsync_v1alpha1.json
    ${yq-go}/bin/yq -o json ./build/crds/reliablesyncs/objectsync_v1alpha1.yaml > $out/reliablesyncs/objectsync_v1alpha1.json
    ${yq-go}/bin/yq -o json ./build/crds/router/router_v1_ruleEndpoint.yaml > $out/router/router_v1_ruleEndpoint.json
    ${yq-go}/bin/yq -o json ./build/crds/router/router_v1_rule.yaml > $out/router/router_v1_rule.json
    ${yq-go}/bin/yq -o json ./build/crds/apps/apps_v1alpha1_edgeapplication.yaml > $out/apps/apps_v1alpha1_edgeapplication.json
    ${yq-go}/bin/yq -o json ./build/crds/apps/apps_v1alpha1_nodegroup.yaml > $out/apps//apps_v1alpha1_nodegroup.json
    ${yq-go}/bin/yq -o json ./build/crds/operations/operations_v1alpha2_nodeupgradejob.yaml > $out/operations/operations_v1alpha2_nodeupgradejob.json
    ${yq-go}/bin/yq -o json ./build/crds/operations/operations_v1alpha2_configupdatejob.yaml > $out/operations/operations_v1alpha2_configupdatejob.json
    ${yq-go}/bin/yq -o json ./build/crds/operations/operations_v1alpha2_imageprepulljob.yaml > $out/operations/operations_v1alpha2_imageprepulljob.json
  '';

  meta = with lib; {
    license = licenses.asl20;
    homepage = "https://kubeedge.io/";
  };
}
