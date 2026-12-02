# Example NixOS configuration for TubeHaus on a home LAN (no domain, HTTP only)
# No Cloudflare WARP needed on home connection

{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    # inputs.tubehaus.nixosModules.tubehaus-server
    # inputs.tubehaus.nixosModules.tubehaus-caddy
  ];

  services.tubehaus = {
    enable = true;

    bind = "0.0.0.0";
    port = 3010;

    # Public URL for LAN access (e.g., http://192.168.1.10:8080)
    publicUrl = "http://192.168.1.10:8080";

    stateDir = "/var/lib/tubehaus";
    downloadDir = "/var/lib/tubehaus/dl";

    # WARP disabled for home network
    warp = {
      enable = false;
    };

    sabr = {
      mode = "1";
      port = 3033;
    };

    bgutil = {
      enable = true;
    };

    # Family setup with accounts
    # accounts = true;
    # maxAccounts = 4;
  };

  services.tubehaus.caddy = {
    enable = true;

    # Serve plain HTTP on port 8080
    site = ":80";
    httpBind = "8080";
    httpsBind = "8443"; # unused but required

    auth = "none"; # No auth on home LAN

    upstream = "127.0.0.1:3010";
  };

  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ 8080 ];
  };
}
