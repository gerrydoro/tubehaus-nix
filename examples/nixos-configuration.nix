# Example NixOS configuration for TubeHaus
# Copy this to /etc/nixos/tubehaus.nix and import it in your configuration.nix:
#   imports = [ ./tubehaus.nix ];

{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    # Import the tubehaus modules from the flake
    # If using as a flake input:
    # inputs.tubehaus.nixosModules.tubehaus-server
    # inputs.tubehaus.nixosModules.tubehaus-caddy
    # Or if local:
    # ./modules/tubehaus-server.nix
    # ./modules/tubehaus-caddy.nix
  ];

  # ============================================================
  # TubeHaus Server Configuration
  # ============================================================
  services.tubehaus = {
    enable = true;

    # Network
    bind = "0.0.0.0";
    port = 3010;

    # Public URL where browsers access TubeHaus
    # Set this to your domain (e.g., "https://tube.example.com")
    # Empty = derived from Caddy site configuration
    publicUrl = "https://tube.example.com";

    # State directory (library, settings, subtitle cache)
    stateDir = "/var/lib/tubehaus";

    # Download directory for offline saves
    downloadDir = "/var/lib/tubehaus/dl";

    # ---------------------------------------------------------
    # Cloudflare WARP (recommended for cloud/VPS deployments)
    # ---------------------------------------------------------
    warp = {
      enable = true;
      proxyAddress = "127.0.0.1:40000";
      rotate = true; # Rotate WARP address when YouTube blocks it
    };

    # ---------------------------------------------------------
    # SABR (YouTube's streaming protocol)
    # ---------------------------------------------------------
    sabr = {
      mode = "1"; # "1"=fallback, "first"=before others, "only"=always, "0"=never
      port = 3033;
    };

    # ---------------------------------------------------------
    # Optional: LibreTranslate for translation fallback
    # ---------------------------------------------------------
    # libreTranslateUrl = "https://translate.example.com";

    # ---------------------------------------------------------
    # Limits
    # ---------------------------------------------------------
    publicProxies = 0; # Number of public proxies in front (e.g., Cloudflare orange cloud)
    maxBodyMb = 64; # Max request body size (library imports ~25MB)
    maxConnections = 256; # Max concurrent connections
    adminToken = ""; # Admin token for /y/admin.html (public instances)
    videoPrefetch = 4; # Videos to prefetch (0 = disabled)

    # ---------------------------------------------------------
    # Settings page overrides (null = use settings page)
    # ---------------------------------------------------------
    publicMode = null; # Public instance mode
    accounts = null; # Require accounts
    maxAccounts = null; # Max accounts (e.g., 4 for family)
    guests = null; # Allow guests when accounts enabled
    savedMaxGb = null; # Max GB for saved videos (default 50)
    maxViewers = null; # Max concurrent viewers (0 = unlimited)
    maxHeight = null; # Max video height (0 = unlimited)
    ratePerMin = null; # API rate limit per IP per minute
    name = ""; # Instance name
    links = ""; # Extra menu links as JSON
    subLang = ""; # Default subtitle language
    whisperLang = ""; # Whisper language for live captions

    # ---------------------------------------------------------
    # OIDC / Single Sign-On
    # ---------------------------------------------------------
    oidc = {
      issuer = ""; # OIDC issuer URL
      clientId = ""; # OIDC client ID
      clientSecret = ""; # OIDC client secret
      name = ""; # Provider display name
      only = null; # OIDC only (disable passwords)
    };

    # ---------------------------------------------------------
    # bgutil (PO token provider for live streams)
    # ---------------------------------------------------------
    bgutil = {
      enable = true;
    };
  };

  # ============================================================
  # Caddy Reverse Proxy Configuration
  # ============================================================
  services.tubehaus.caddy = {
    enable = true;

    # Site address - domain for HTTPS, or ":8080" for HTTP on LAN
    site = "tube.example.com";

    # Bind addresses
    # For direct internet exposure:
    httpBind = "80";
    httpsBind = "443";

    # For behind another reverse proxy (nginx, Traefik):
    # httpBind = "127.0.0.1:8080";
    # httpsBind = "127.0.0.1:8443";
    # site = ":80";

    # Authentication mode
    # auto = settings page decides (default)
    # none = no auth, everyone shares one library
    # basic = one shared password (set basicAuth below)
    # accounts = per-user accounts with signup
    auth = "auto";

    # Basic auth credentials (when auth = "basic")
    # Generate hash with: caddy hash-password --plaintext 'yourpassword'
    basicAuth = {
      user = "tubehaus";
      passwordHash = ""; # Fill in with hash from caddy hash-password
    };

    # TubeHaus server upstream
    upstream = "127.0.0.1:3010";

    # Web UI path (automatically set if using the flake)
    # webPath = "/path/to/tubehaus/web";

    # Extra Caddy config
    extraConfig = "";
  };

  # ============================================================
  # Additional System Configuration
  # ============================================================

  # Open firewall ports for Caddy (if not using another proxy)
  networking.firewall = {
    enable = true;
    allowedTCPPorts = [
      80
      443
    ];
  };

  # Enable user namespace for unprivileged containers (if needed)
  # boot.kernel.sysctl."kernel.unprivileged_userns_clone" = 1;

  # Ensure CA certificates are available for HTTPS
  security.pki = {
    certFile = "/etc/ssl/certs/ca-bundle.crt";
  };
}
