{ pkgs, ... }:
let
  removeNginx = pkgs.writeShellScriptBin "removeNginx" ''
    for id in $(${pkgs.containerd}/bin/ctr -n k8s.io i ls | awk "/nginx/ {print \$1}"); do ${pkgs.containerd}/bin/ctr -n k8s.io i rm "$id"; done
  '';
in
{

  boot.loader = {
    grub = {
      enable = true;
      device = "nodev";
      efiSupport = true;
      efiInstallAsRemovable = true;
    };
    efi.canTouchEfiVariables = false; # For VMs without EFI vars (Proxmox default)
  };

  documentation.nixos.enable = false;

  networking.networkmanager.enable = true;

  networking.domain = "tail97079e.ts.net";

  time.timeZone = "Europe/Berlin";

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIINeLEB9yeFmJbY1dWiAZPDZtCEVVL1+W0gYI0XN3O4L openpgp:0x59E78FEC"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICOs7fqzPR+gFXbm4R03KznARhrQa3a2FgumPAdQvWne denis@drksl-rdxcm-1"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINWNLyZ2M0ZFACcIbz2Ec4KJ94s/+oXVjsa9RSLMvh3U denis@mars"
  ];

  environment.systemPackages = with pkgs; [
    wget
    helix
    git
    htop
    jq
    removeNginx
  ];

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "yes";
      PasswordAuthentication = false;
    };
  };

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  system.stateVersion = "26.05"; # Don't touch!!!

}
