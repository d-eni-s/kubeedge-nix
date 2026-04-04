# Generate single config files

- cloud01tal
```sh
talosctl machineconfig patch controlplane.yaml -p registry.yaml -p @time.yaml -p @tailscale.patch.yaml -p @sans.patch.yaml -p @hostname-cloud01tal.patch.yaml -p @networking.patch.yaml -p @monitoring.patch.yaml -o ../machines/cloud01tal.yaml
talosctl machineconfig patch controlplane.yaml -p registry.yaml -p @time.yaml -p @sans.patch.yaml -p @hostname-cloud01tal.patch.yaml -p @networking.patch.yaml -p @monitoring.patch.yaml -o ../machines/cloud01tal-without-tailscale.yaml
```
- edge02tal
```sh
talosctl machineconfig patch worker.yaml -p @tailscale.patch.yaml -p registry.yaml -p @time.yaml -p hostname-edge02tal.patch.yaml -p @networking.patch.yaml -p @monitoring.patch.yaml -o ../machines/edge02tal.yaml
talosctl machineconfig patch worker.yaml -p registry.yaml -p @time.yaml -p hostname-edge02tal.patch.yaml -p @networking.patch.yaml -p @monitoring.patch.yaml -o ../machines/edge02tal-without-tailscale.yaml
```
