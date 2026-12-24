{
  lib,
  buildNpmPackage,
  fetchurl,
  makeWrapper,
}:
buildNpmPackage (finalAttrs: {
  pname = "quint-language-server";
  version = "0.21.0";

  # Use the compiled package from npm: the repository's source does not build
  # on its own, because complete.ts imports a type from vscode-languageclient,
  # which the server does not declare as a dependency.
  src = fetchurl {
    url = "https://registry.npmjs.org/@informalsystems/quint-language-server/-/quint-language-server-${finalAttrs.version}.tgz";
    hash = "sha256-rPUtBx2EickgINMRigN61sN47iblw8nVNFekmeAn1G0=";
  };

  # The npm package has no lockfile, so take it from the "VSCode Release
  # v0.21.0" commit. The repository tags only the quint CLI. Update the commit
  # together with the version.
  packageLock = fetchurl {
    url = "https://raw.githubusercontent.com/quint-co/quint/6bf7318b64674b643494f06c0a6d2c29e233971c/vscode/quint-vscode/server/package-lock.json";
    hash = "sha256-TkFzzqhIB0Uj3mzXRfXCuh0YghQmNUAreqw459lbVUI=";
  };

  postPatch = ''
    cp ${finalAttrs.packageLock} package-lock.json
  '';

  npmDepsHash = "sha256-/mAjoA/OSbyQx2xYcODnQbDxB3FP/o5wIxAl9uTYdMs=";

  # Already compiled. The "prepare" script would compile again during npm pack.
  dontNpmBuild = true;
  npmPackFlags = [ "--ignore-scripts" ];

  nativeBuildInputs = [ makeWrapper ];

  # The server writes its logs to $HOME with no option to move them, so point
  # HOME at the XDG state directory for this process only.
  postFixup = ''
    wrapProgram $out/bin/quint-language-server \
      --run 'export HOME="''${XDG_STATE_HOME:-$HOME/.local/state}/quint"' \
      --run 'mkdir -p "$HOME"'
  '';

  meta = {
    description = "Language server for the Quint specification language";
    homepage = "https://github.com/quint-co/quint";
    license = lib.licenses.asl20;
    mainProgram = "quint-language-server";
  };
})
