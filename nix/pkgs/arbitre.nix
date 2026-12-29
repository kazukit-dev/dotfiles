# Remove once `nixpkgs` has arbitre cached for both aarch64-darwin and aarch64-linux.
{
  fetchurl,
  stdenvNoCC,
}:
let
  version = "3.1.0";
  sources = {
    aarch64-darwin = {
      platform = "darwin_arm64";
      hash = "sha256-kwRZ2Y4wBsXR2zdYlxl18IDS5JYAQVpIyFbZXwI/UuQ=";
    };
    aarch64-linux = {
      platform = "linux_arm64";
      hash = "sha256-4K2qSRxAWR5iIMJ8MFEkvPnd6NDI39kmSWWpLnuJMVY=";
    };
  };
  source = sources.${stdenvNoCC.hostPlatform.system};
in
stdenvNoCC.mkDerivation {
  pname = "arbitre";
  inherit version;

  src = fetchurl {
    url = "https://github.com/jdx/arbitre/releases/download/v${version}/arbitre_${version}_${source.platform}.tar.gz";
    inherit (source) hash;
  };

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    install -Dm755 arbitre "$out/bin/arbitre"
    runHook postInstall
  '';

  # Stripping would invalidate the code signature of the macOS binary.
  dontFixup = true;

  meta = {
    mainProgram = "arbitre";
    platforms = builtins.attrNames sources;
  };
}
