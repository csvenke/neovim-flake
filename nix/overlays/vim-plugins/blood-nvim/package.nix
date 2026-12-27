{
  vimUtils,
  fetchFromGitHub,
}:

vimUtils.buildVimPlugin rec {
  pname = "blood-nvim";
  version = "0.0.25";

  src = fetchFromGitHub {
    owner = "anomalyco";
    repo = "blood";
    tag = "v${version}";
    sparseCheckout = [ "editors/nvim" ];
    hash = "sha256-G7l7mulouhUEioJEMa9VTh1JCodhehrh+ZzU5tu7hdE=";
  };

  sourceRoot = "${src.name}/editors/nvim";

  meta.homepage = "https://github.com/anomalyco/blood/tree/dev/editors/nvim";
}
