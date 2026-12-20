{ pkgs, config, ... }:
{
  users.users.vegardbm = {
    isNormalUser = true;
    description = "noe";
    extraGroups = [
      "wheel"
      "drift"
      "nix-builder-users"
    ];
    shell = if config.programs.zsh.enable then pkgs.zsh else pkgs.bash;
    packages = with pkgs; [
      btop
      eza
    ];
    openssh.authorizedKeys.keys = [
      "ssh-mldsa44-ed25519 AAAAE3NzaC1tbGRzYTQ0LWVkMjU1MTkAAAVAmOSq0/aTdSnnos5FMWUNWhF43FThMhyad2BAm5enczOUI9MUNabQ45HKjStgdW1terG31GA4SwT1SgYUJtPoHMSfPtUivHLaP+TvJBKCwuOrfT/zLEF0WgqGdH+Vc6E4y5YwazztUNd1+YAiczlTRYTJyvrb1149j7LnimY9lbBNq3a1aKzotK52be1ivAL8EdeNXui4IvdqlQOpF+KMyGO0XrRAUnHN0iaeqzEsFKWkTVXlCm7R3Cd7dYmtlxMEMtDUyjLjrEW2wX/aViN0vK833m8AH+R8GN+klL6RHGxMEYT3WJi+qz5TUfZbDOtXGCa4LHLwg8r0casyttOVIdui2j6vo28yacj7/1JtF79pieWzrrdlkI5LQdPkMpMPhWkQMEI/TBG08lnWmnwk/bJXvVUsHqygsnxaspP+SpwNtfJVyPIuHBFjdqBVszlNVrTRgCrNlpakfqIFoihsXQzdN7f6Ce6PYivTxyp/JTNMWmBgj+PLsolKMmNAyY4qYN4Qn8148yLxLYEnPb7bQPMjc4a3bAxotsbJi3+pdigU3Se5tc2qpccYOpe7akKIgIuVvlk2z2FRyRiXoI3teOS22HjkPuC/Ng2aCflcIyR7kwGG0CBgzRBx1WNH0A5GW4P6xUhnHee4fJ439MdEn2tmn//Ks3F6kuqln4NuiYLdGlSkdH+mfv2rA0TfqPa/jY4IjMTXxdBZm56lARJCTwstDgumjCCSIDTJokG4XxUspbrvuqvB8GP+gbj/GMm0KYBxsr301jlHvoCnO61iFP2ggQ7CVCXOzNjUHzsMMQHGcYudpAruj9WfROfZGO2dQhkncKdnCclicBVhdGiZnEjUW2lNmy3wjw9YQuqx1LpBpXLu+CDKKCxTIkUNgYFBQ+QmYUmFaBQSQKZ1Glg4uuDFv9mhThghIykx72ZhB+w8hp9A0fzL+jJP3iChSPMZNDsx+njXpN0J1A9Ib0ei98DI4K29DX/KXFhY3oCvmoXYNv2pTtbb2gqmfNMtuNXlIElYUxT31FJGmLA4LIQP3dyOdcQfQ+5W1ZX14LbsjBaRWWyWlJJEs98zJNj4TI578CXDZ2F63ZfpOcjDyoZ1eYCktkL3aYGYLe0r4vbTrot6n5En1iYkQ0Pdb3hnnkFwF39fMWKwhEO9Q67JzTYWh6eUbJ9Q37A1jl5J+ehJ4m46Gmz5nlIUs/2cTQGjLV937OMUdH+4GOgcrbPMVn2AZhX1ny0x2A7DljHEwV61Uvks1jp63jaHn4QrBUVcqxHvcqCLP0Htx6wH54Wxnda39q59tPq2wJtakXFFOFH6XFV6hqSYzxWBi19RYboCCLYTS8qMDDkAsJavdWtmKMrSIBD3WDmO18m2tWpG/42zgM9QBVeTRWjo/LxY8eUpH/WnJuBE+E5i7WLnZM6QD4gKywMfVrj9jwbTee3ZsPJZgTE6KjFBWlmDQmAPv7LwxxakX1ztFQdVS9fDFWvAAr3+PPLBd1CVjLN3ke2gvnckjd7ssPb4Ur6TU6CJHm0RgpwaFM45BOvhcuzvcUphl4uNb8a4FezWTFXP7CtBWgVLAK1OZzjxr75c5Cv4mxm1u8db3u++cJBz8Nt3fhOjOiJqN5sNLBNRbBcT0tY6rP2aOT/KOK5xPaDacFkY8T/RWNbj1OEv3yBvYdJavRQ5L6yNVbOkQTjFDLyRfjs7aDTwN6SeUso4GricR9q0LjIpfnakztzGwXg+BNOb2EFzWRJkENcmI44fip72MIidLvhY0Slvufvr5QzW5TNW1tBLbwEO vegardbm@talos"
    ];
  };
}
