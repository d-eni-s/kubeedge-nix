{
  lib,
  inputs,
  self,
  ...
}:
{ }
// (builtins.mapAttrs
  (name: program: {
    type = "app";
    program = "${lib.getBin program}";
  })
  (
    inputs.flake-utils.lib.flattenTree {

      deploy = lib.recurseIntoAttrs (
        builtins.mapAttrs (
          # writeCommand is prefered, due to the allocateTTY option.
          # This options adds "-t" to the ssh command, which allows to terminate a bild process
          # (because the ssh session is now interactive).
          hostname: machine:
          (inputs.krops.packages.aarch64-linux.writeCommand "deploy-${hostname}" {
            allocateTTY = true;
            force = true;
            target = inputs.krops.lib.mkTarget "root@${machine.config.networking.fqdn}";
            source = inputs.krops.lib.evalSource (
              lib.singleton {
                config.file = {
                  path = builtins.toString self;
                  useChecksum = true;
                };
              }
            );
            command =
              targetPath: "nixos-rebuild switch --flake ${targetPath}/config#${hostname} -L --keep-going";
          })
        ) self.nixosConfigurations
      );

    }
  )
)
