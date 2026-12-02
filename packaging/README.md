# Packages

Files for app stores and package managers. Most are rewritten on each release by
[`scripts/packaging.mjs`](../scripts/packaging.mjs) (desktop apps) or by hand (self-hosting stores).

## NixOS

A native NixOS module is available in the `tubehaus-nix` flake (separate repository):

```sh
# flake.nix input
tubehaus = {
  url = "github:biolend83/tubehaus-nix";
  inputs.nixpkgs.follows = "nixpkgs";
};

# NixOS configuration
{ config, pkgs, ... }:
{
  imports = [
    inputs.tubehaus.nixosModules.tubehaus-server
    inputs.tubehaus.nixosModules.tubehaus-caddy
  ];

  services.tubehaus = {
    enable = true;
    publicUrl = "https://tube.example.com";
    warp.enable = false;
    accounts = true;
    maxAccounts = 4;
  };

  services.tubehaus.caddy = {
    enable = true;
    site = "tube.example.com";
    auth = "accounts";
    upstream = "127.0.0.1:3010";
  };
}
```

Features:
- **Native package**: builds server, yt-dlp, deno, whisper.cpp, ffmpeg, WARP from source
- **systemd**: proper service with DynamicUser, StateDirectory, hardening
- **Caddy**: generates Caddyfile with auth (accounts/basic/auto), TLS, reverse proxy
- **Declarative config**: all settings via module options, no .env needed
- **WARP optional**: enable for cloud/VPS, disable for home LAN
- **bgutil**: runs via podman (Docker image) for live stream PO tokens

The same package is also installable via `nix shell .#tubehaus-server` or `nix run .#tubehaus-server -- --doctor`.

## The desktop and phone apps

| Folder | Store |
|---|---|
| [`winget/`](winget) | Windows Package Manager (sent to microsoft/winget-pkgs) |
| [`chocolatey/`](chocolatey) | Chocolatey: `choco pack chocolatey/tubehaus.nuspec`, then `choco push` with an API key |
| [`aur/`](aur) | Arch Linux AUR, package `tubehaus-bin` |
| [`../Casks`](../Casks), [`../bucket`](../bucket) | Homebrew tap and Scoop bucket in this repository |

## The server, for self-hosting stores

In the stores, the server side of TubeHaus is **two images that run together** (not two editions to choose from):

- `ghcr.io/biolend83/tubehaus`: **the server** (library, captions, offline saves, watch-together rooms). It has no web pages and isn't opened in a browser. (The docker compose setup in this repository pairs it with the plain `caddy` image and the `web/` folder instead of tubehaus-web.)
- `ghcr.io/biolend83/tubehaus-web`: **the web app and its Caddy front door**, the only container with a published port. It serves the pages and routes everything else to the server, found through `TUBEHAUS_SERVER` (`host:port`).

A store app is just the pair: the server asks YouTube itself (since 1.6; before that a store app also ran Invidious, invidious-companion and PostgreSQL). It runs with `HT_WARP=0` (no Cloudflare WARP inside, so no extra capabilities).

| Folder | Store | How it is installed |
|---|---|---|
| [`umbrel/tubehaus`](umbrel/tubehaus) | Umbrel | one app, two containers, port 8796 through `app_proxy` |
| [`casaos/TubeHaus`](casaos/TubeHaus) | CasaOS | one app, two containers, port 8796 |
| [`unraid/`](unraid) | Unraid Community Applications | two templates, **TubeHaus** (server) and **TubeHaus-Web**: install both |
| TrueNAS | [truenas/apps](https://github.com/truenas/apps) `ix-dev/community/tubehaus` | one app, two containers |

The same set without any store: [`deploy/docker-compose.home.yml`](../deploy/docker-compose.home.yml).

Both images get the same version on each server release (`v1.5.0` → `:1.5.0`); keep them on the same version.
