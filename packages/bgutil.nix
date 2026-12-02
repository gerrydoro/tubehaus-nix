{
  lib,
  fetchurl,
  unzip,
  python3,
  stdenv,
}:

stdenv.mkDerivation {
  pname = "bgutil-ytdlp-pot-provider";
  version = "2.0.2";

  # This package provides the yt-dlp plugin only
  # The server binary should be run via Docker/podman
  src = fetchurl {
    url = "https://github.com/Brainicism/bgutil-ytdlp-pot-provider/releases/download/2.0.2/bgutil-ytdlp-pot-provider.zip";
    hash = "sha256-omuYC/bY6EANjyFEXapNg4G/YYPSDwvjCTkfhrMeJ+8=";
  };

  nativeBuildInputs = [ unzip ];

  dontBuild = true;

  installPhase = ''
    unzip -o $src -d $out
    # Install yt-dlp plugin (python version is 3.12 in nixpkgs unstable)
    mkdir -p $out/lib/python3.12/site-packages/yt_dlp_plugins/extractor
    cp extractor/*.py $out/lib/python3.12/site-packages/yt_dlp_plugins/extractor/
  '';

  meta = with lib; {
    description = "PO token provider for yt-dlp to access YouTube live streams (yt-dlp plugin)";
    homepage = "https://github.com/Brainicism/bgutil-ytdlp-pot-provider";
    license = licenses.mit;
    maintainers = with maintainers; [ ];
    platforms = platforms.linux;
  };
}
