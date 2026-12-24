{
  fetchFromGitHub,
  stdenv,
  tree-sitter,
}:

let
  version = "0.0.19+rev=5386830";

  src = fetchFromGitHub {
    owner = "anomalyco";
    repo = "tree-sitter-blood";
    rev = "53868306130cb4039580b2d12bf9d57684f93ab8";
    hash = "sha256-5QUow1++wPsIuoDDuCIO/WQfLENPzgGqlgAFRE8BxIc=";
  };

  grammar = tree-sitter.buildGrammar {
    language = "blood";
    inherit version src;
  };
in

stdenv.mkDerivation {
  pname = "tree-sitter-blood";
  inherit version;

  dontUnpack = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/parser $out/queries/blood
    ln -s ${grammar}/parser $out/parser/blood.so
    cp ${src}/queries/highlights.scm $out/queries/blood/highlights.scm

    runHook postInstall
  '';

  meta.homepage = "https://github.com/anomalyco/tree-sitter-blood";
}
