{
  lib,
  python3,
  ffmpeg,
  yt-dlp,
  deno,
  whisper-cpp,
  cloudflare-warp,
  socat,
  makeWrapper,
  gnugrep,
  gawk,
  coreutils,
  stdenv,
  src ? ./.,
}:

stdenv.mkDerivation {
  pname = "tubehaus-server";
  version = "2.2.0";

  src = src;

  nativeBuildInputs = [
    makeWrapper
    gnugrep
    gawk
    coreutils
  ];

  buildInputs = [
    python3
    ffmpeg
    yt-dlp
    deno
    whisper-cpp
    cloudflare-warp
    socat
  ];

  dontBuild = true;
  dontInstallCheck = true;

  installPhase = ''
        mkdir -p $out/server
        cp -r server/* $out/server/

        mkdir -p $out/bin
        cp deploy/entrypoint.sh $out/bin/tubehaus-entrypoint.sh
        chmod +x $out/bin/tubehaus-entrypoint.sh

        # Create wrapper for tubehaus-server
        cat > $out/bin/tubehaus-server <<'EOF'
    #!/bin/sh
    # TubeHaus server wrapper - sets up environment and runs the server

    # Find dependencies in PATH
    export PATH="@ffmpeg@/bin:@yt-dlp@/bin:@deno@/bin:@whisper-cpp@/bin:@cloudflare-warp@/bin:@socat@/bin:$${PATH}"

    # Set default environment variables
    export HT_BIND="$${HT_BIND:-0.0.0.0}"
    export HT_PORT="$${HT_PORT:-3010}"
    export HT_STATE="$${HT_STATE:-/var/lib/tubehaus}"
    export HT_YT_PROXY="$${HT_YT_PROXY:-127.0.0.1:40000}"
    export HT_WARP_ROTATE="$${HT_WARP_ROTATE:-1}"
    export HT_YTDLP="$${HT_YTDLP:-yt-dlp}"
    export HT_WHISPER_BIN="$${HT_WHISPER_BIN:-@whisper-cpp@/bin/whisper-cli}"
    export HT_WHISPER_MODEL="$${HT_WHISPER_MODEL:-@whisper-cpp@/share/whisper-cpp/ggml-base-q5_1.bin}"
    export HT_DOWNLOAD_DIR="$${HT_DOWNLOAD_DIR:-/var/lib/tubehaus/dl}"

    # Ensure state directory exists
    mkdir -p "$$HT_STATE"
    mkdir -p "$$HT_DOWNLOAD_DIR"

    # Run the entrypoint which handles WARP and starts the server
    exec "@out@/bin/tubehaus-entrypoint.sh"
    EOF

        # Substitute paths
        sed -i "s|@ffmpeg@|${ffmpeg}|g" $out/bin/tubehaus-server
        sed -i "s|@yt-dlp@|${yt-dlp}|g" $out/bin/tubehaus-server
        sed -i "s|@deno@|${deno}|g" $out/bin/tubehaus-server
        sed -i "s|@whisper-cpp@|${whisper-cpp}|g" $out/bin/tubehaus-server
        sed -i "s|@cloudflare-warp@|${cloudflare-warp}|g" $out/bin/tubehaus-server
        sed -i "s|@socat@|${socat}|g" $out/bin/tubehaus-server
        sed -i "s|@out@|$out|g" $out/bin/tubehaus-server

        chmod +x $out/bin/tubehaus-server

        # Create wrapper for tubehaus-doctor
        cat > $out/bin/tubehaus-doctor <<'EOF'
    #!/bin/sh
    export PATH="@ffmpeg@/bin:@yt-dlp@/bin:@deno@/bin:@whisper-cpp@/bin:@cloudflare-warp@/bin:@socat@/bin:$${PATH}"
    export HT_YTDLP="$${HT_YTDLP:-yt-dlp}"
    export HT_WHISPER_BIN="$${HT_WHISPER_BIN:-@whisper-cpp@/bin/whisper-cli}"
    export HT_WHISPER_MODEL="$${HT_WHISPER_MODEL:-@whisper-cpp@/share/whisper-cpp/ggml-base-q5_1.bin}"
    export HT_STATE="$${HT_STATE:-/var/lib/tubehaus}"

    mkdir -p "$$HT_STATE"
    exec python3 "@out@/server/tubehaus_server.py" --doctor
    EOF

        sed -i "s|@ffmpeg@|${ffmpeg}|g" $out/bin/tubehaus-doctor
        sed -i "s|@yt-dlp@|${yt-dlp}|g" $out/bin/tubehaus-doctor
        sed -i "s|@deno@|${deno}|g" $out/bin/tubehaus-doctor
        sed -i "s|@whisper-cpp@|${whisper-cpp}|g" $out/bin/tubehaus-doctor
        sed -i "s|@cloudflare-warp@|${cloudflare-warp}|g" $out/bin/tubehaus-doctor
        sed -i "s|@socat@|${socat}|g" $out/bin/tubehaus-doctor
        sed -i "s|@out@|$out|g" $out/bin/tubehaus-doctor

        chmod +x $out/bin/tubehaus-doctor
  '';

  meta = with lib; {
    description = "TubeHaus server - YouTube API backend with shared library, live captions, and offline saves";
    homepage = "https://github.com/biolend83/tubehaus";
    license = licenses.agpl3;
    maintainers = with maintainers; [ ];
    platforms = platforms.linux;
  };
}
