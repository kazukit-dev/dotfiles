{
  fetchurl,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "arbitre-bin";
  version = "3.1.0";

  src = fetchurl {
    url = "https://github.com/jdx/arbitre/releases/download/v${finalAttrs.version}/arbitre_${finalAttrs.version}_linux_arm64.tar.gz";
    hash = "sha256-4K2qSRxAWR5iIMJ8MFEkvPnd6NDI39kmSWWpLnuJMVY=";
  };

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    install -Dm755 arbitre "$out/bin/arbitre"
    runHook postInstall
  '';

  meta = {
    mainProgram = "arbitre";
    platforms = [ "aarch64-linux" ];
  };
})
