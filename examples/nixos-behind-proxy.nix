# Example NixOS configuration for TubeHaus behind nginx/Traefik/another Caddy
# TubeHaus Caddy only listens on localhost, external proxy handles HTTPS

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

    bind = "127.0.0.1"; # Only listen on localhost
    port = 3010;

    # Public URL is the external proxy's address
    publicUrl = "https://tube.example.com";

    stateDir = "/var/lib/tubehaus";
    downloadDir = "/var/lib/tubehaus/dl";

    warp = {
      enable = true;
      proxyAddress = "127.0.0.1:40000";
      rotate = true;
    };

    sabr = {
      mode = "1";
      port = 3033;
    };

    bgutil = {
      enable = true;
    };

    # Require accounts (external proxy can also add auth)
    accounts = true;
    maxAccounts = 4;
  };

  services.tubehaus.caddy = {
    enable = true;

    # Listen only on localhost, no TLS (external proxy handles it)
    site = ":80";
    httpBind = "127.0.0.1:8080";
    httpsBind = "127.0.0.1:8443";

    # Let external proxy handle auth, or use "accounts" for TubeHaus auth
    auth = "accounts";

    upstream = "127.0.0.1:3010";
  };

  # No firewall ports needed - external proxy handles public access
  networking.firewall.enable = true;

  # Example nginx configuration (add to your nginx config):
  #
  # server {
  #     listen 80;
  #     listen [::]:80;
  #     server_name tube.example.com;
  #     return 301 https://$host$request_uri;
  # }
  #
  # server {
  #     listen 443 ssl;
  #     listen [::]:443 ssl;
  #     http2 on;
  #     server_name tube.example.com;
  #
  #     ssl_certificate     /etc/letsencrypt/live/tube.example.com/fullchain.pem;
  #     ssl_certificate_key /etc/letsencrypt/live/tube.example.com/privkey.pem;
  #
  #     client_max_body_size 25m;
  #
  #     location / {
  #         proxy_pass http://127.0.0.1:8080;
  #         proxy_http_version 1.1;
  #         proxy_set_header Host $host;
  #         proxy_set_header X-Real-IP $remote_addr;
  #         proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
  #         proxy_set_header X-Forwarded-Proto $scheme;
  #         proxy_set_header Connection "";
  #
  #         proxy_buffering off;
  #         proxy_request_buffering off;
  #         proxy_read_timeout 1h;
  #         proxy_send_timeout 1h;
  #     }
  # }
}
