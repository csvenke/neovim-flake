{
  lib,
  clangStdenv,
  fetchurl,
  fetchFromGitHub,
  makeWrapper,
  autoPatchelfHook,
  clang,
}:

let
  stdenv = clangStdenv;
  version = "0.0.19";

  platformUrls = {
    x86_64-linux = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-linux-x86_64.tar.gz";
    aarch64-linux = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-linux-arm64.tar.gz";
    aarch64-darwin = "https://github.com/anomalyco/blood/releases/download/v${version}/blood-${version}-macos-arm64.tar.gz";
  };

  platformHashes = {
    x86_64-linux = "sha256-HtnBoi8mpd4EkBoM0qxOXchvx03BFRIx0wzAH4ihucg=";
    aarch64-linux = "sha256-JI0XnE1CwjigWrhQi13iye4yeCKQUyJ06AVjk+RtHpA=";
    aarch64-darwin = "sha256-fLtV2uWdciTi0fscaiBKTTYBBcJY96ig5GNjfO2SISg=";
  };

  # On Linux, autoPatchelfHook modifies the ELF binary, which invalidates the
  # prebuilt std-store's K2 seal (bound to the exact compiler binary bytes).
  # Re-seal std-store against the patched binary in postFixup from the matching
  # v0.0.19 std/ source.
  stdSrc = fetchFromGitHub {
    owner = "anomalyco";
    repo = "blood";
    tag = "v${version}";
    sparseCheckout = [ "std" ];
    hash = "sha256-eTpMvQESLK0i12r3CCGjDv2RTn+emBRB0a9Va6+rg5s=";
  };
in

stdenv.mkDerivation {
  pname = "blood";
  inherit version;

  src = fetchurl {
    url = platformUrls.${stdenv.hostPlatform.system};
    hash = platformHashes.${stdenv.hostPlatform.system};
  };

  dontStrip = true;
  dontAutoPatchelf = true;

  nativeBuildInputs = [
    makeWrapper
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [
    autoPatchelfHook
  ];

  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [
    stdenv.cc.cc.lib
  ];

  unpackPhase = ''
    runHook preUnpack
    mkdir -p source
    tar -xzf "$src" -C source
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p $out/lib/blood $out/bin
    cp -r source/. $out/lib/blood/
    chmod +x $out/lib/blood/blood

    makeWrapper $out/lib/blood/blood $out/bin/blood \
      --suffix PATH : ${lib.makeBinPath [ clang ]}

    runHook postInstall
  '';

  postFixup = lib.optionalString stdenv.hostPlatform.isLinux ''
    rm -rf "$out/lib/blood/std-store"
    autoPatchelf "$out/lib/blood"
    std_ws="$TMPDIR/blood-std-ws"
    mkdir -p "$std_ws" "$TMPDIR/blood-home"
    cp -r "${stdSrc}/std" "$std_ws/std"
    chmod -R u+w "$std_ws/std"
    printf 'Workspace { members: ["std"] }\n' > "$std_ws/workspace.blood"
    (
      cd "$std_ws"
      HOME="$TMPDIR/blood-home" BLOOD_STD_STORE=0 BLOOD_CALLS=off BLOOD_DIRECT_LD=0 \
        BLOOD_CC="${stdenv.cc}/bin/clang" \
        "$out/lib/blood/blood" build --std-store "$out/lib/blood/std-store"
    )
    chmod -R u+rwX,go+rX,go-w "$out/lib/blood/std-store"
  '';

  meta = {
    description = "Blood programming language compiler, toolchain, and LSP";
    homepage = "https://github.com/anomalyco/blood";
    license = lib.licenses.mit;
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];
    mainProgram = "blood";
  };
}
