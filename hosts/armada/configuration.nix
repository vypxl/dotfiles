{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ../../nixos
    ../../nixos/modules/oracle-cloud.nix
  ];

  my.auto-upgrade.enable = true;
  my.bundle.default.enable = true;
  my.networking.enable = false;
  my.oracleCloud.enable = true;
  my.ssh.enable = true;
  my.boot.splash = false;
  my.k3s = {
    enable = true;
    openFirewall = false;
    oidc = {
      enable = true;
      issuerUrl = "https://id.meyleh.me";
      clientId = "kubernetes";
    };
    flux = {
      enable = true;
      tokenFile = config.sops.secrets.flux-github-token.path;
      ageKeyFile = "/var/lib/sops-nix/flux.agekey";
      path = "hosts/armada/cluster/flux";
    };
  };

  sops = {
    defaultSopsFile = ./secrets.yaml;
    age.keyFile = "/var/lib/sops-nix/armada.agekey";
    age.sshKeyPaths = [ ];
    gnupg.sshKeyPaths = [ ];
    secrets.flux-github-token = { };

    # nix CLI parses /etc/nix/nix.conf as the invoking user; !include fails silently
    # if the file is root-only (0400). Wheel must be able to read this fragment.
    templates."nix-access-tokens.conf" = {
      content = "access-tokens = github.com=${config.sops.placeholder."flux-github-token"}\n";
      mode = "0440";
      group = config.users.groups.wheel.name;
      restartUnits = [ "nix-daemon.service" ];
    };
  };

  nix.extraOptions = ''
    !include ${config.sops.templates."nix-access-tokens.conf".path}
  '';

  networking = {
    hostName = "armada";
    domain = "lab.vypxl.io";
    networkmanager.enable = true;

    firewall = {
      enable = true;
      trustedInterfaces = [
        "cni0"
        "flannel.1"
      ];
      interfaces.tailscale0.allowedTCPPorts = [
        22
        443
        6443
        25565
      ];
      # OCI normally blocks all ingress. Keep the Terraform /32 SSH recovery path.
      interfaces.eth0.allowedTCPPorts = [ 22 ];
      # K3s can redirect packets before INPUT. Replace only our own table,
      # atomically, without touching kube-proxy or Tailscale rules.
      extraCommands = "${pkgs.nftables}/bin/nft -f ${./edge.nft}";
      rejectPackets = true;
    };
  };

  # Keep cluster DNS independent of Tailscale during boot and recovery.
  environment.etc."k3s-resolv.conf".text = "nameserver 169.254.169.254\n";
  services.k3s.extraFlags = [ "--resolv-conf=/etc/k3s-resolv.conf" ];

  services.openssh.openFirewall = false;
  services.tailscale = {
    enable = true;
    openFirewall = false;
    # Enroll once interactively. tailscaled persists the profile across boots.
    extraSetFlags = [
      "--accept-dns=false"
      "--accept-routes=false"
    ];
  };

  time.timeZone = "Europe/Zurich";

  environment.systemPackages = with pkgs; [
    btop
    curl
    dig
    fzf
    git
    htop
    inetutils
    jq
    ripgrep
  ];

  my.localDockerImages.images.actually-bot = {
    repo = "https://github.com/vypxl/actually_bot.git";
    repoTokenFile = config.sops.secrets.flux-github-token.path;
    branch = "main";
    image = "localhost/actually-bot:latest";
    schedule = "daily";
    importToK3s = true;
    restartKube = [
      { resource = "deployment/actually-bot"; }
    ];
  };

  nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";
  system.stateVersion = "25.11";
}
