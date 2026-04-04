# Kubeedge-Nix

## Overview

Nix related:

> [!NOTE]
> The structure and names of these directories are based on "best practices".

- [apps](./apps) contains a script to deploy the NixOS machines (this script was used only at the beginning of the project and not during testing)
- [nixosConfiguration](./nixosConfigurations) contains the NixOS configurations that the machine configurations in `flake.nix` rely on
- [nixosModules](./nixosModules) contains the KubeEdge NixOS module
- [overlays](./overlays) contains the KubeEdge Nix build script
- `flake.nix` and `flake.lock` are required files for Nix flakes
  - `flake.nix` contains the machine configurations and the scripts for the execution of the tests

Talos Linux and KubeEdge related:

- [cloudcore](./cloudcore) contains the configuration of CloudCore
- [talos](./talos) contains the configuration files of the Talos worker, the Talos master, and Nginx
  - [config](./talos/config) contains the configuration files of the Talos machines
  - [machines](./talos/machines) contains full machine configurations that have been generated with `talosctl machineconfig` and the file in [config](./talos/config)

Others:

- [python](./python) contains the Jupyter notebook that was used for the analysis and the generation of the charts
- [metrics](./metrics) contains the raw data that has been collected during the tests
- [logs](./logs) contains the log files of the test script (`performtest`)
- `fetcholdata.sh` and `tm.sh` are outdated scripts (most of the functionality has been integrated into `flake.nix`)
- `removeNginx.sh` is used during the execution of the tests ([see](./README.md#instructions-for-configuring-the-test-environment))

## Setup

- The setup consists of a (virtual) machine that coordinates the tests and a machine (vm-host) that will host other virtual machines.
- The vm-host is only accessible via Tailscale.

## Secrets/remote access

This repository contains a lot of secrets, because the infrastructure is accessible only remotely.
This is OK, because these secrets are not useful without access to the Tailscale network.
The secrets are an [SSH key](./.ssh), [Talos credentials](./talos/talosconfig), Kubernetes credentials (for [Tailscale](./talos/kubeconfig) and [SSH Tunnel](./talos/kubeconfig22222)),
and [Tailscale tokens](./talos/config/tailscale.patch.yaml) (for this project manual approval is required to join the Tailscale network).
However, only the SSH key can probably be reused.

## Instructions for configuring the test environment

> [!IMPORTANT]
> The infrastructure that has been provided for this project was only accessible remotely via Tailscale.
> As a consequence, some configuration steps do not apply under different conditions.

> [!IMPORTANT]
> It is very difficult to provide general installation steps, because the NixOS profiles contain hardware specific configurations (required for every NixOS machine).
> The following steps assume that vanilla NixOS is installed on the NixOS machines and that the hardware configuration files ([hardware.nix](./nixosConfigurations/hardware.nix), [disko.nix](./nixosConfigurations/disko.nix), [bridge.nix](./nixosConfigurations/emulator/bridge.nix), and [router.nix](./nixosConfigurations/service-vm/router.nix)) have been updated or replaced
> and that the user has remote access to root on all machines.

> [!IMPORTANT]
> The following steps assume that they are executed on the NixOS machine that coordinates the tests
> and that the Nix command and Flakes are supported on this device
> (officially, these features are still experimental, but in practice everyone has been using them for years).

1. Ensure that the machine that coordinates the tests can access the root and non-root ("denis") user of the vm-host. This can be accomplished by adding the [public key](./.ssh/mars.pub) to the authorized keys.
  - NOTE: Ensure that the SSH private key can only be accessed by the user (SSH will fail if this is not the case due to the security policy)
  - IMPORTANT: If the non-root user is not "denis" then the scripts needs to be updated.
2. Copy `removeNginx.sh` to the root of the home-directory of the non-root user on the vm-host (I was not able to add this script to the scripts in `flake.nix` due to the escaping characters)
3. Do the same for `cloud01tal-without-tailscale.yaml` and `edge02tal-without-tailscale.yaml`, but the target directory `/home/<non-root-user>/talos`
3. Create 7 VMs (4x NixOS (KubeEdge worker, network emulator, DNS+DHCP, Prometheus), 2x Talos Linux (worker and master), 1x Debian (Harbor)) with Proxmox
4. Create 5 additional Linux Brides
  - Use the Proxmox defaults for the configuration and add every bridge to the network emulator and a VM (except the Prometheus VM)
```conf
auto vmbr1
iface vmbr1 inet manual
	bridge-ports none
	bridge-stp off
	bridge-fd 0
```
5. Download this repository and go to the folder
6. Set up Talos master
  - See [talos](/talos/README.md#talos-master)
7. Set up Talos worker
  - See [talos](/talos/README.md#talos-worker)
8. Set up Harbor
  - See [harbor](./harbor)
9. Deploy CloudCore on the Talos master
  - See [talos](/talos/README.md#cloudcore)
10. Deploy Prometheus
```sh
nixos-rebuild switch --flake ".#data" --target-host root@<address-of-prometheus-vm>
```
11. Configure the service VM (DNS, DHCP)
```sh
nixos-rebuild switch --flake ".#service" --target-host root@<address-of-service-vm>
```
12. Configure the emulator
```sh
nixos-rebuild switch --flake ".#emulator" --target-host root@<address-of-emulator-vm>
```
13. Configure the KubeEdge Worker
  - `flake.nix` contains multiple profiles that have been used at some point in this project
  - The following command deploys a vanilla NixOS machine with the default configuration for this project (technically this machine is then not a KubeEdge worker, because EdgeCore and its dependencies will not installed)
```sh
nixos-rebuild switch --flake ".#kubeedgeworkerWithTailscaleAndWithoutEdge" --target-host root@<address-of-kubeedge-worker-vm>
```
14. Copy the `kubeconfig` file to `/home/<non-root-user>/.kube/config` on the vm-host and replace the (Tailscale) address of the Talos master with the public IP address 
15. Copy the `talosconfig` file to `/home/<non-root-user>/talos/talosconfig` on the vm-host and replace the (Tailscale) address of the Talos master with the public IP address 
16. Update the root and dataRoot paths in `flake.nix`
- The root path is the absolute path of this git repository on the local machine (the machine that coordinates the tests)
- The dataRoot path is the absolute of the directory where metric will be stored
17. Perform the tests
  - Execute `nix develop`. This command starts a Nix Shell. This Shell contains all scripts and packages defined in `flake.nix`.
  - Execute `performtest` to start 10 runs for every combination of test and network condition
    - Options (all 3 are required or none): `performtest <test-type> <network-condition> <run>` (see `flake.nix` for more details)
  - IMPORTANT: Harbor needs to be populated with all containers before the tests can be started. Enable the EdgeCore service at least once on the KubeEdge worker (`nixos-rebuild switch --flake ".#kubeedgeworkerWithTailscaleAndWithEdge" --target-host root@<address>`) and deploy Nginx on the cluster to populate Harbor with all required images.
