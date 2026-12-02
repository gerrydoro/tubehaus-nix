{
  config,
  lib,
  pkgs,
  tubehaus-server,
  bgutil,
  ...
}:

let
  # Helper to create systemd service environment variables from module options
  mkEnvVars =
    cfg:
    lib.filterAttrs (k: v: v != null) (
      lib.optionalAttrs (cfg.enable) {
        HT_BIND = cfg.bind;
        HT_PORT = toString cfg.port;
        HT_STATE = cfg.stateDir;
        HT_PUBLIC_URL = if cfg.publicUrl != "" then cfg.publicUrl else null;
        HT_YT_PROXY = if cfg.warp.enable then cfg.warp.proxyAddress else null;
        HT_WARP_ROTATE = if cfg.warp.enable then (if cfg.warp.rotate then "1" else "0") else null;
        HT_YTDLP = "${pkgs.yt-dlp}/bin/yt-dlp";
        HT_WHISPER_BIN = "${pkgs.whisper-cpp}/bin/whisper-cli";
        HT_WHISPER_MODEL = "${pkgs.whisper-cpp}/share/whisper-cpp/ggml-base-q5_1.bin";
        HT_DOWNLOAD_DIR = cfg.downloadDir;
        HT_SABR = cfg.sabr.mode;
        HT_SABR_PORT = toString cfg.sabr.port;
        HT_LIBRETRANSLATE = if cfg.libreTranslateUrl != "" then cfg.libreTranslateUrl else null;
        HT_PUBLIC_PROXIES = toString cfg.publicProxies;
        HT_MAX_BODY_MB = toString cfg.maxBodyMb;
        HT_MAX_CONNECTIONS = toString cfg.maxConnections;
        HT_ADMIN_TOKEN = if cfg.adminToken != "" then cfg.adminToken else null;
        HT_VID_PREFETCH = toString cfg.videoPrefetch;
        # Settings page options (can be overridden in .env)
        HT_PUBLIC_MODE = if cfg.publicMode != null then (if cfg.publicMode then "1" else "0") else null;
        HT_ACCOUNTS = if cfg.accounts != null then (if cfg.accounts then "1" else "0") else null;
        HT_MAX_ACCOUNTS = if cfg.maxAccounts != null then toString cfg.maxAccounts else null;
        HT_GUESTS = if cfg.guests != null then (if cfg.guests then "1" else "0") else null;
        HT_SAVED_MAX_GB = if cfg.savedMaxGb != null then toString cfg.savedMaxGb else null;
        HT_MAX_VIEWERS = if cfg.maxViewers != null then toString cfg.maxViewers else null;
        HT_MAX_HEIGHT = if cfg.maxHeight != null then toString cfg.maxHeight else null;
        HT_RATE_PER_MIN = if cfg.ratePerMin != null then toString cfg.ratePerMin else null;
        HT_NAME = if cfg.name != "" then cfg.name else null;
        HT_LINKS = if cfg.links != "" then cfg.links else null;
        HT_SUB_LANG = if cfg.subLang != "" then cfg.subLang else null;
        HT_WHISPER_LANG = if cfg.whisperLang != "" then cfg.whisperLang else null;
        HT_OIDC_ISSUER = if cfg.oidc.issuer != "" then cfg.oidc.issuer else null;
        HT_OIDC_CLIENT_ID = if cfg.oidc.clientId != "" then cfg.oidc.clientId else null;
        HT_OIDC_CLIENT_SECRET = if cfg.oidc.clientSecret != "" then cfg.oidc.clientSecret else null;
        HT_OIDC_NAME = if cfg.oidc.name != "" then cfg.oidc.name else null;
        HT_OIDC_ONLY = if cfg.oidc.only != null then (if cfg.oidc.only then "1" else "0") else null;
      }
    );

in
{
  options = {
    services.tubehaus = {
      enable = lib.mkEnableOption "TubeHaus server";

      # Network
      bind = lib.mkOption {
        type = lib.types.str;
        default = "0.0.0.0";
        description = "Address to bind the server to";
      };
      port = lib.mkOption {
        type = lib.types.port;
        default = 3010;
        description = "Port to listen on";
      };

      # Public URL (where browsers open TubeHaus)
      publicUrl = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "Public URL where browsers access TubeHaus (e.g., https://tube.example.com). Empty = derived from Caddy site.";
      };

      # State and storage
      stateDir = lib.mkOption {
        type = lib.types.path;
        default = "/var/lib/tubehaus";
        description = "Directory for library, settings, and subtitle cache";
      };
      downloadDir = lib.mkOption {
        type = lib.types.path;
        default = "/var/lib/tubehaus/dl";
        description = "Directory for offline video downloads";
      };

      # Cloudflare WARP
      warp = {
        enable = lib.mkEnableOption "Cloudflare WARP proxy for YouTube requests";
        proxyAddress = lib.mkOption {
          type = lib.types.str;
          default = "127.0.0.1:40000";
          description = "WARP proxy address (host:port)";
        };
        rotate = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Rotate WARP address when YouTube blocks it";
        };
      };

      # SABR (YouTube's streaming protocol)
      sabr = {
        mode = lib.mkOption {
          type = lib.types.enum [
            "1"
            "first"
            "only"
            "0"
          ];
          default = "1";
          description = "SABR mode: 1=fallback, first=before others, only=always, 0=never";
        };
        port = lib.mkOption {
          type = lib.types.port;
          default = 3033;
          description = "Port for SABR helper (deno)";
        };
      };

      # Optional services
      libreTranslateUrl = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "LibreTranslate URL for translation fallback";
      };

      # Limits
      publicProxies = lib.mkOption {
        type = lib.types.int;
        default = 0;
        description = "Number of public proxies in front (e.g., Cloudflare orange cloud)";
      };
      maxBodyMb = lib.mkOption {
        type = lib.types.int;
        default = 64;
        description = "Maximum request body size in MB";
      };
      maxConnections = lib.mkOption {
        type = lib.types.int;
        default = 256;
        description = "Maximum concurrent connections";
      };
      adminToken = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "Admin token for /y/admin.html (public instances)";
      };
      videoPrefetch = lib.mkOption {
        type = lib.types.int;
        default = 4;
        description = "Number of recommended videos to prefetch (0 = disabled)";
      };

      # Settings page options (null = use settings page, set to override)
      publicMode = lib.mkOption {
        type = lib.types.nullOr lib.types.bool;
        default = null;
        description = "Public instance mode (overrides settings page)";
      };
      accounts = lib.mkOption {
        type = lib.types.nullOr lib.types.bool;
        default = null;
        description = "Require accounts (overrides settings page)";
      };
      maxAccounts = lib.mkOption {
        type = lib.types.nullOr lib.types.int;
        default = null;
        description = "Maximum number of accounts (overrides settings page)";
      };
      guests = lib.mkOption {
        type = lib.types.nullOr lib.types.bool;
        default = null;
        description = "Allow guests when accounts enabled (overrides settings page)";
      };
      savedMaxGb = lib.mkOption {
        type = lib.types.nullOr lib.types.int;
        default = null;
        description = "Maximum GB for saved videos (overrides settings page)";
      };
      maxViewers = lib.mkOption {
        type = lib.types.nullOr lib.types.int;
        default = null;
        description = "Maximum concurrent viewers (overrides settings page)";
      };
      maxHeight = lib.mkOption {
        type = lib.types.nullOr lib.types.int;
        default = null;
        description = "Maximum video height (overrides settings page)";
      };
      ratePerMin = lib.mkOption {
        type = lib.types.nullOr lib.types.int;
        default = null;
        description = "API rate limit per IP per minute (overrides settings page)";
      };
      name = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "Instance name (overrides settings page)";
      };
      links = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "Extra menu links as JSON (overrides settings page)";
      };
      subLang = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "Default subtitle translation language (overrides settings page)";
      };
      whisperLang = lib.mkOption {
        type = lib.types.str;
        default = "";
        description = "Whisper language for live captions (overrides settings page)";
      };

      # OIDC / Single Sign-On
      oidc = {
        issuer = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "OIDC issuer URL";
        };
        clientId = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "OIDC client ID";
        };
        clientSecret = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "OIDC client secret";
        };
        name = lib.mkOption {
          type = lib.types.str;
          default = "";
          description = "OIDC provider display name";
        };
        only = lib.mkOption {
          type = lib.types.nullOr lib.types.bool;
          default = null;
          description = "OIDC only (disable passwords)";
        };
      };

      # bgutil (PO token provider for live streams)
      bgutil = {
        enable = lib.mkEnableOption "bgutil PO token provider for live streams";
      };
    };
  };

  config =
    let
      cfg = config.services.tubehaus;
      envVars = mkEnvVars cfg;
    in
    {
      # Only apply configuration when enabled
      systemd.tmpfiles.rules = lib.mkIf cfg.enable [
        "d ${cfg.stateDir} 0750 tubehaus tubehaus -"
        "d ${cfg.downloadDir} 0750 tubehaus tubehaus -"
        "d /var/lib/cloudflare-warp 0750 tubehaus tubehaus -"
      ];

      # Dynamic user for tubehaus
      users.users.tubehaus = lib.mkIf cfg.enable {
        isSystemUser = true;
        group = "tubehaus";
        home = cfg.stateDir;
        description = "TubeHaus server user";
        extraGroups = [ "podman" ];
      };
      users.groups.tubehaus = lib.mkIf cfg.enable { };
      users.groups.podman = { };

      # TubeHaus server systemd service
      systemd.services.tubehaus = lib.mkIf cfg.enable {
        description = "TubeHaus server";
        after = [ "network-online.target" ] ++ lib.optional cfg.warp.enable "warp-svc.service";
        wants = [ "network-online.target" ];
        serviceConfig = {
          Type = "notify";
          ExecStart = "${tubehaus-server}/bin/tubehaus-server";
          Restart = "always";
          RestartSec = 3;
          User = "tubehaus";
          Group = "tubehaus";
          StateDirectory = "tubehaus";
          Environment = lib.mapAttrsToList (k: v: "${k}=${v}") envVars;
          CapabilityBoundingSet = lib.mkIf cfg.warp.enable [ "CAP_NET_ADMIN" ];
          AmbientCapabilities = lib.mkIf cfg.warp.enable [ "CAP_NET_ADMIN" ];
          NoNewPrivileges = true;
          PrivateTmp = true;
          ProtectSystem = "strict";
          ProtectHome = true;
          ReadWritePaths = [
            cfg.stateDir
            cfg.downloadDir
            "/var/lib/cloudflare-warp"
          ];
          LimitNOFILE = 65536;
        };
      };

      # WARP service (if enabled)
      systemd.services.warp-svc = lib.mkIf (cfg.enable && cfg.warp.enable) {
        description = "Cloudflare WARP service";
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        serviceConfig = {
          Type = "simple";
          ExecStart = "${pkgs.cloudflare-warp}/bin/warp-svc";
          User = "tubehaus";
          Group = "tubehaus";
          Restart = "always";
          RestartSec = 5;
          StateDirectory = "cloudflare-warp";
          CapabilityBoundingSet = [ "CAP_NET_ADMIN" ];
          AmbientCapabilities = [ "CAP_NET_ADMIN" ];
          NoNewPrivileges = true;
          PrivateTmp = true;
        };
      };

      # bgutil service (if enabled) - runs via podman using the Docker image
      systemd.services.tubehaus-bgutil = lib.mkIf (cfg.enable && cfg.bgutil.enable) {
        description = "bgutil PO token provider for yt-dlp (via podman)";
        after = [
          "network-online.target"
          "tubehaus.service"
          "podman.service"
        ];
        wants = [
          "tubehaus.service"
          "podman.service"
        ];
        serviceConfig = {
          Type = "simple";
          ExecStartPre = "${pkgs.podman}/bin/podman pull docker.io/brainicism/bgutil-ytdlp-pot-provider:latest";
          ExecStart = "${pkgs.podman}/bin/podman run --rm --name tubehaus-bgutil \
            --network host \
            --user 1000:1000 \
            docker.io/brainicism/bgutil-ytdlp-pot-provider:latest";
          ExecStop = "${pkgs.podman}/bin/podman stop tubehaus-bgutil";
          User = "tubehaus";
          Group = "tubehaus";
          Restart = "always";
          RestartSec = 5;
        };
      };

      # Health check script
      environment.systemPackages = lib.mkIf cfg.enable [
        tubehaus-server
        pkgs.podman
      ];
    };
}
