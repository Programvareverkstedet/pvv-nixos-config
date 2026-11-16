{ config, lib, pkgs, ... }:
let
  cfg = config.services.pvv-userweb;
in
{
  options.services.pvv-userweb = {
    enable = lib.mkEnableOption "" // {
      default = true;
    };

    debugMode = lib.mkEnableOption "";

    httpdPort = lib.mkOption {
      type = lib.types.port;
      default = 8080;
    };

    apacheLogProcessorPackage = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ./apache-log-processor { };
    };

    homeLetters = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "a" "b" "c" "d" "h" "i" "j" "k" "l" "m" "z" ];
      readOnly = true;
    };

    deniedDirectories = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      description = ''
        List of regexes, matched against path components through `<DirectoryMatch "/''${d}(/|$)">`.
        All matching directores will be denied access.
      '';
      default = [ ];
    };

    deniedFiles = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      description = ''
        List of wildcard patterns, matched against the file basename through `<Files "''${f}">`.
        All matching files will be denied access.
      '';
      default = [ ];
    };

    packages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = _: [ ];
    };

    php.extensions = lib.mkOption {
      type = lib.types.functionTo (lib.types.listOf lib.types.package);
      default = _: [ ];
    };

    php.options = lib.mkOption {
      type = with lib.types; attrsOf (
        nullOr (oneOf [
          bool
          int
          float
          str
        ])
      );
      default = {
        display_errors = "Off";
        display_startup_errors = "Off";
        error_reporting = "E_ALL & ~E_DEPRECATED";
        log_errors = "On";
        max_input_time = "60";
        output_buffering = "4096";
        post_max_size = "40M";
        request_order = "\"GP\"";
        short_open_tag = "Off";
        upload_max_filesize = "40M";
        "zend.assertions" = "-1";
        "zend.exception_ignore_args" = "On";
      };
    };

    # https://nixos.org/manual/nixpkgs/stable/#ssec-php-user-guide-installing-with-extensions
    php.env = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      default = pkgs.php.buildEnv {
        extensions = cfg.php.extensions;
        extraConfig = lib.generators.toKeyValue {
          mkKeyValue = lib.generators.mkKeyValueDefault { } " = ";
        } (lib.filterAttrs (_: v: v != null) cfg.php.options);
      };
    };

    perl.packages = lib.mkOption {
      type = lib.types.functionTo (lib.types.listOf lib.types.package);
      default = _: [ ];
    };

    perl.env = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      default = (pkgs.perl.withPackages cfg.perl.packages).overrideAttrs (prev: {
        # NOTE: `pkgs.perl.propagatedBuildInputs` don't actually propagate through the
        #       wrapper derivation created by `withPackages`. This should compensate
        #       for that.
        postBuild = prev.postBuild + ''
          cp -r '${pkgs.perl}/nix-support' "$out"/nix-support

          for prg in perl perl${pkgs.perl.version}; do
            rm "$out/bin/$prg"
            makeWrapper '${pkgs.perl}'/bin/"$prg" "$out/bin/$prg" \
              --suffix PERL5LIB ':' "$out/${pkgs.perl.libPrefix}" \
              --add-flags "-I$out/${pkgs.perl.libPrefix}"
          done
        '';
      });
    };

    python3.packages = lib.mkOption {
      type = lib.types.functionTo (lib.types.listOf lib.types.package);
      default = _: [ ];
    };

    python3.env = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      default = pkgs.python3.buildEnv.override {
        extraLibs = cfg.python3.packages pkgs.python3Packages;
        ignoreCollisions = true;
      };
    };

    fhsEnv = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      default = let

      in pkgs.buildEnv {
        name = "userweb-env";
        ignoreCollisions = true;
        paths = with pkgs; [
          bash
          config.services.bro.instances.userweb-sendmail.client.package
          cfg.perl.env
          cfg.python3.env
          cfg.php.env
        ] ++ cfg.packages;

        extraOutputsToInstall = [
          "man"
          "doc"
        ];
      };
    };

    environmentListing = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      default = pkgs.runCommand "userweb-environment-listing" { } ''
        ${cfg.python3.env}/bin/python3 '${./environment_listing.py}' \
          --store-dir '${builtins.storeDir}' \
          --fhs-env '${cfg.fhsEnv}' \
          --perl '${cfg.perl.env}/bin/perl' \
          --php '${cfg.php.env}/bin/php' \
          --out "$out"

        cp '${pkgs.writers.writeJSON "denied-paths.json" {
          directories = cfg.deniedDirectories;
          files = cfg.deniedFiles;
        }}' "$out/denied-paths.json"
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    services.pvv-userweb.packages = lib.mkIf cfg.debugMode (with pkgs; [
     glibc.getent
     strace
     systemd
   ]);
  };
}
