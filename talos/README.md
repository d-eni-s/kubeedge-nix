# Deploying Talos master, Talos worker, and CloudCore

> [!NOTE]
> "edge02tal" = Talos worker
>
> "cloud01tal" = Talos master
>
> These names are the result of evolution of the test setup.
> It would be beneficial to use other names, but we stick to them in order to not break things.

> [!NOTE]
> Some steps are marked as not necessary.
> They are still included in this documentation to provide a better understanding of the setup
> and as a reminder.

## Talos master

> [!IMPORTANT]
> Step 1 to 6 need to be executed on the vm-host, because the machines that coordinates the tests has no direct access to the Talos master during the installation.

1. Follow the steps of the official documentation for Talos Linux 1.13 on how to set up a Talos master on Proxmox.
- At the end, `kubeconfig`, `talosconfig`, `controlplane.yaml`, `worker.yaml` should be available on the vm-host.
- During the installation do the following modifications:
    - The documentation recommends to set "Machine" to "q35", but this will cause problems.
    - Use talosctl option "--kubernetes-version" to specify version `1.31.12`.
    - Use talosctl option "--talos-version" to specify version `1.13.0`.
        - NOTE: it only affects the live version of Talos Linux and not the configuration. As a consequence, the installer image defined in the `worker.yaml` and `controlplane.yaml` needs to be modified. 
```sh
talosctl gen config ... --kubernetes-version=1.31.12  --talos-version=1.13.0
sed -i s/<version-of-iso>/1\.13\.0/g worker.yaml
sed -i s/<version-of-iso>/1\.13\.0/g controlplane.yaml
```

2. Enable Tailscale on the device
- `extensions.yaml` contains all extensions that need to be installed. Query the ID of this configuration.
```sh
curl -X POST --data-binary @extensions.yaml https://factory.talos.dev/schematics -H "Content-Type: application/yaml"
> 7d4c31cbd96db9f90c874990697c523482b2bae27fb4631d5583dcd9c281b1ff
```
- Install Tailscale (and the QEMU-guest agent)
- After the reboot the master should be available via Tailscale
```sh
talosctl upgrade --image factory.talos.dev/installer/7d4c31cbd96db9f90c874990697c523482b2bae27fb4631d5583dcd9c281b1ff:v1.13.0 -m powercycle -e <public-address-of-talosmaster> -n <cluster-address-of-talosmaster> --talosconfig=<path-to-talosconfig-file>
```

3. Get the name of the network interfaces that is connected to the emulator and update it in the configuration file `networking.patch.yaml`
```sh
talosctl get addresses -n <public-address-of-talosmaster> -e <public-address-of-talosmaster> --talosconfig=<path-to-talosconfig-file>
```

4. Copy `kubeconfig`, `talosconfig`, `controlplane.yaml` and `worker.yaml` to the local repository
```sh
scp <user>s@<vm-host-tailscale-address>:/home/<user>/<...>/{kubeconfig,talosconfig,controlplane.yaml,worker.yaml} .
```

5. Generate the machine configurations
- [See](/talos/config/README.md)

6. Apply the machine config
- This step needs to be executed on the vm-host, because the master is not connected to the Tailscale network yet.
    - Copy the `cloud01tal.yaml` to vm-host.
- The machine will reboot after applying the configuration
- IMPORTANT:
  - The public IP address can change after reboot
  - From now on, the endpoint and node (cluster) address will be different
```sh
talosctl apply-config -f cloud01tal.yaml  -n <cluster-address-of-talosmaster> -e <public-address-of-talosmaster> --talosconfig=<path-to-talosconfig-file>
```

7. Add nodes and endpoints to the **local** `talosconfig`
```sh
talosctl config nodes <cluster-address-of-talosmaster> --talosconfig=<path-to-talosconfig-file>
talosctl config endpoints <tailscale-ip-address-of-talosmaster> --talosconfig=<path-to-talosconfig-file>
```

8. Use Tailscale IP address in kubeconfig and talosconfig in order to access the cluster via Tailscale

9. Define the environment variables to allow easy usage of the config files
- NOTE: Both files will be added in plain text to the Nix-store if these variables are added to the configuration of the Nix Shell in `flake.nix`
```sh
TALOSCONFIG=<path-to-talosconfig-file>
KUBECONFIG=<path-to-kubeconfig-file>
```

## Talos worker

> [!IMPORTANT]
> All steps assume that the Talos master has been configured and is accessible via Tailscale.

1. Follow the steps of the official documentation for Talos Linux 1.13 on how to set up a Talos worker.
2. Apply the custom worker config. This step configures the Talos worker with the necessary custom settings.
- NOTE: This step assumes that the machine configurations have been generated ([see step 5 on how to set up the Talos master](/talos/README.md#talos-master))
```sh
talosctl apply-config -f edge02tal-without-tailscale.yaml -n <cluster-address-of-talosworker> --talosconfig=<path-to-talosconfig-file>
```

## CloudCore

> [!IMPORTANT]
> Most of the steps do not work on NixOS machines, because keadm requires apt, yum, or pacman for some steps.
> Recommendation: Install the binary from the GitHub repo on a Fedora VM

> [!IMPORTANT]
> All steps assume that the Talos master has been configured and that the Kubernetes cluster is accessible via Tailscale.

- Download [keadm](https://kubeedge.io/docs/setup/install-with-keadm/) (the program can easily be installed by using the Nix Shell that is defined by `flake.nix`, but keadm does not work on NixOS)

1. (Not necessary, because it is already part of the config) Allow KubeEdge to start privileged containers
```gitdiff
index 9b6c66d..02a60c1 100644
--- a/talos/controlplane.yaml
+++ b/talos/controlplane.yaml
@@ -275,6 +275,7 @@ cluster:
                 exemptions:
                     namespaces:
                         - kube-system
+                        - kubeedge
                     runtimeClasses: []
                     usernames: []
                 kind: PodSecurityConfiguration
```
- Apply the modification to the Talos master
```sh
talosctl apply-config -f controlplane.yaml ...
```
2. Allow the Talos master to deploy the CloudCore Pod on the control plane
- See [FAQ](https://kubeedge.io/docs/faq/setup/#cloudcore-in-pending-status)
```sh
kubectl taint nodes --all node-role.kubernetes.io/control-plane-
```
3. Follow the steps of the official documentation for KubeEdge 1.22 on how to set up CloudCore.
- Deploy CloudCore on the Talos master (example)
```sh
keadm init --advertise-address=<cluster-addrss-of-talosmaster> --kubeedge-version=v1.22.1 --kube-config=/root/talos/kubeconfig
```
- Generate the manifest (examples)
```sh
keadm manifest generate --skip-crds --advertise-address="<cluster-address-of-talosmaster>" --kube-config=/root/talos/kubeconfig > /root/cloudcore-without-crds.yaml
```
```sh
keadm manifest generate --advertise-address="<cluster-address-of-talosmaster>" --kube-config=/root/talos/kubeconfig > /root/cloudcore-with-crds.yaml
```
5. (This step is not required to be able to perform the tests) Copy both configuration files to the local directory
- Example:
```sh
scp root@<vm-host>:/root/cloudcore-with{out-crds,-crds}.yaml ./cloudcore/
```
6. (This step is not required to be able to perform the tests) Get the token
- Example:
```sh
keadm gettoken --kube-config=/root/talos/kubeconfig
```
