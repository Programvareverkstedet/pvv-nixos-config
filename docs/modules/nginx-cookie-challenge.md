# nginx cookie challenge

This is a NixOS module helping to keep scrapers away from expensive nginx locations.

Visitors without a certain cookie sent to `/.cookie-challenge/<id>`, which returns an HTML page that when loaded correctly will send you on to `/.cookie-challenge/<id>/continue`, and receive a cookie. This filters away scrapers that ignore HTML/JavaScript semantics.

## Usage

Enable it on the locations you want to protect:

```nix
services.nginx.virtualHosts."my-service.pvv.ntnu.no" = {
  # The cookie requires HTTPS
  forceSSL = true;

  locations."/expensive/" = {
    proxyPass = "http://my-service";

    cookieChallenge = {
      enable = true;

      # Defaults to "pvv_cookie_challenge". You may give multiple locations the same name
      # if you want them to share the same cookie.
      cookie.name = "my_service_challenge";

      # How long until the visitor is challenged again, in seconds. Defaults to a week.
      cookie.maxAge = 24 * 60 * 60;
    };
  };
};
```

See `hosts/kommode/services/gitea/nginx.nix` for a real-world example.
