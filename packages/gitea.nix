{
  gitea,
  fetchFromGitHub,
  fetchPnpmDeps,
  pnpm_12
}:
(gitea.override { pnpm_11 = pnpm_12; }).overrideAttrs (finalAttrs: prevAttrs: {
  version = "29.0.0";

  src = fetchFromGitHub {
    owner = "go-gitea";
    repo = "gitea";
    tag = "v${finalAttrs.version}";
    hash = "sha256-7REAoRaODvZK7b3MBUMCE4/bU4rn+umLHFc74/zYSUA=";
  };

  vendorHash = "sha256-UCYY+UXSbulvIzWonygsGdXXQxrOCk+SMHjpzkqMhM4=";

  frontend = prevAttrs.frontend.overrideAttrs (finalFrontendAttrs: _: {
    postPatch = ''
      substituteInPlace package.json \
        --replace-fail '"pnpm": ">= 12.30.1"' '"pnpm": ">= 12.9.0"'
    '';

    pnpmDeps = fetchPnpmDeps {
      inherit (finalFrontendAttrs) pname version src;
      pnpm = pnpm_12;
      fetcherVersion = 4;
      postPatch = ''
        substituteInPlace package.json \
          --replace-fail '"pnpm": ">= 12.30.1"' '"pnpm": ">= 12.9.0"'
      '';
      hash = "sha256-rJGpuSKpDGyhVDyvRZ1UcI2a76+IYR/9FhMtu2IvPeA=";
    };
  });
})
