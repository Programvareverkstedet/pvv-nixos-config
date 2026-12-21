{ pkgs, lib }:
let
  kebab-case-name = project-name: lib.pipe project-name [
    (builtins.replaceStrings
      lib.upperChars
      (map (x: "-${x}") lib.lowerChars)
    )
    (lib.removePrefix "-")
  ];

  mw-ext = {
    name
  , commit
  , hash
  , tracking-branch ? "REL1_46"
  , kebab-name ? kebab-case-name name
  , fetchgit ? pkgs.fetchgit
  }:
  {
    ${name} = (fetchgit {
      name = "mediawiki-${kebab-name}-source";
      url = "https://gerrit.wikimedia.org/r/mediawiki/extensions/${name}";
      rev = commit;
      inherit hash;
    }).overrideAttrs (_: {
      passthru = { inherit name kebab-name tracking-branch; };
    });
  };
in
# NOTE: to add another extension, you can add an mw-ext expression
#       with an empty (or even wrong) commit and empty hash, and
#       run the update script
lib.mergeAttrsList [
  (mw-ext {
    name = "CodeEditor";
    commit = "e7e1b98f72609d580acc64819a512fdc5cec6fa5";
    hash = "sha256-Q8/6q7kvdKJPxoPVK8PiKt0SZBQ4yEF1mCNI2jFU0gY=";
  })
  (mw-ext {
    name = "CodeMirror";
    commit = "fd920f47754534f318b7f4b8c1a22fa012be290f";
    hash = "sha256-DYHrlmXaRHDWS83dMpwSz6dsIPlVLAYcjQ0vs9v77os=";
  })
  (mw-ext {
    name = "DeleteBatch";
    commit = "77a9801f821da2c6781c42d6ac529baa65b37d39";
    hash = "sha256-VmSF8lkLmOHyuGJhczoc6z1F4jfDrQZo6pbc2uW8sbc=";
  })
  (mw-ext {
    name = "PdfHandler";
    commit = "249172293865ee27f5d1ff92306da07f6b6f2b69";
    hash = "sha256-21iZjQluMxolDPM3CeFlYILXcNxlSvYGy4ATrmR5zlo=";
  })
  (mw-ext {
    name = "PluggableAuth";
    commit = "db5d47ca22a85eac795ee11791cbdf5a7922c0bf";
    hash = "sha256-5+rGdIPLnooOJ2HZ7XnUpr2Ejfjuxw93h7U0Xc1OAVY=";
  })
  (mw-ext {
    name = "Popups";
    commit = "b94a179c69be0308cbf92435f67147410d28a9a5";
    hash = "sha256-jfVqn1smNXiNR+c3m7FlPkrn3xQ230I/nTS7EdPE9DI=";
  })
  (mw-ext {
    name = "Scribunto";
    commit = "a9fb866032d6d39176370a225e0ef726e4df43a9";
    hash = "sha256-WbzCtK2I6+ePu0swhDglbK1FyBazIK7QIN2JjFSAFFA=";
  })
  (mw-ext {
    name = "SimpleSAMLphp";
    kebab-name = "simple-saml-php";
    commit = "1d575cefba23aed3c4981c068eca795a411b5120";
    hash = "sha256-VkhVpcvtE7UcJVftl5NPh23XfgbkG43B5Z5Gb87+9TE=";
  })
  (mw-ext {
    name = "TemplateData";
    commit = "43df6e946343b6fb1937915b6348c70b394fab3d";
    hash = "sha256-7mw9JTv/xwMh6ntAkyO7meri6tEoDgAX0uvl/cX/70c=";
  })
  (mw-ext {
    name = "TemplateStyles";
    commit = "3619301b9a73dfe1563cfbf8d1d800390f19c9da";
    hash = "sha256-u6INmPmDEtBM5aC4zw+3za08m/wHOocG4qgwQQdA+Bo=";
  })
  (mw-ext {
    name = "TemplateSandbox";
    commit = "7615d38ee540b318c75b81471f522608587641c3";
    hash = "sha256-U8wEX2ycQUQjaspt1vkI7734zpy+7GkClgDNQHedae0=";
  })
  (mw-ext {
    name = "UserMerge";
    commit = "fef4c7f42879b5412e9081ad4a6c0365631d68e6";
    hash = "sha256-YUucl9S9CnExJ6YiJ8j0Dw/VdajGw8NNXtPPYUj90VI=";
  })
  (mw-ext {
    name = "VisualEditor";
    commit = "5fc6bfbdc0baf7e18c945b780a52d06fc4d09cba";
    hash = "sha256-rD+LjAMRJjV/f/HyRIJsvR7Lsy4Ga91dqMNhEPnLFis=";
  })
  (mw-ext {
    name = "WikiEditor";
    commit = "796efeafce1c684b880fa102ebfaa35dca78c741";
    hash = "sha256-YB+/Ha35KkU+DWhG7lvq3zCz42rn6jF1HPjC+gv9Hjg=";
  })
]
