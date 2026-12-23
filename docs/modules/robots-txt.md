# robots.txt

This is a NixOS module for generating `robots.txt`, to be served through nginx.

Each `environment.robots-txt.<name>` instance gets rendered as `/etc/robots-txt/<name>/robots.txt`,
and may be configured to be served as `/robots.txt` on one or more nginx virtualhosts.

## Usage

Define one or more instances:

```nix
environment.robots-txt."my-service" = {
  # Defaults to true, but makes it easy to toggle on/off or make conditional.
  enable = true;

  # Which nginx virtual hosts should serve this file on `/robots.txt`.
  virtualHosts = {
    "my-service.pvv.ntnu.no" = true;
    "my-other-service.pvv.ntnu.no" = true;
  };

  # This is a shorthand to ban a whole bunch of known AI crawlers, see anti-scraper-rules.nix
  enableAntiScrapingRules = true;

  # Defaults to [ "/" ], but you can adjust it to only ban certain paths.
  antiScrapingRulesPaths = [
    "/private"
    "/private2/hemli"
  ];

  # Which robots.txt rules to add to the file.
  rules = [
    {
      pre_comment = "Crawlers begone from the API, pretty please";
      User-agent = "*";
      Disallow = [ "/api/" "/search" ];
      post_comment = "End of rules for the API";
    }
  ];

  # If you need to configure the path, otherwise -> "/etc/robots-txt/my-service/robots.txt"
  target = "my-custom-path"; # /etc/robots-txt/my-custom-path/robots.txt
};
```

See `hosts/kommode/services/gitea/nginx.nix` (https://git.pvv.ntnu.no/robots.txt) for a real-world example.

See also https://www.rfc-editor.org/rfc/rfc9309.pdf
