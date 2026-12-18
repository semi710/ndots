let
  # xddxdd kernel prebuilts: the attic moved from attic.xuyh0120.win to
  # cache.lantian.pub AND rotated its signing key (docs/binary-cache.md).
  # cache.xinux.uz stays as the community mirror (issue #89).
  # Caveat: probing <cache>/nix/store/<path>.narinfo with plain curl
  # returns a false 404 through the CDN even for cached paths - use
  # `nix path-info --store <url> <path>` instead. Also, a substituter only
  # takes effect once the generation adding it is switched in, so the
  # deploy that introduces a new cache still builds; pre-seed that one
  # generation with `nix copy --from <url> <paths>` to skip it.
  # cache.nixos.asia removed entirely 2026-10-31: whole host now times out
  # at TCP connect (not just the 502 /juspay endpoint from 2026-10-26);
  # every path lookup burned 5x15s timeouts. Re-add when the host responds.
  substituters = [
    "https://nix-community.cachix.org"
    "https://cache.nixos.org/"
    "https://nvix.cachix.org"
    "https://nija.cachix.org"
    "https://hyprland.cachix.org"
    "https://cache.lantian.pub/lantian"
    "https://cache.xinux.uz"
    "https://cache.numtide.com"
  ];
  keys = [
    "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    "hydra.nixos.org-1:CNHJZBh9K4tP3EKF6FkkgeVYsS3ohTl+oS0Qa8bezVs="
    "nvix.cachix.org-1:qVYAfj2oiH0DF3pSs8OfPYI6B0mAZ+h5mMajN+EOL2E="
    "nija.cachix.org-1:wJRNRxBn1M1SAgzVv5ZAMe07ky6bkSSznMH0tEOFdcA="
    "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
    "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
    "cache.xinux.uz:BXCrtqejFjWzWEB9YuGB7X2MV4ttBur1N8BkwQRdH+0="
    "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
  ];

in
{
  nix.settings = {
    inherit substituters;
    trusted-substituters = substituters;
    trusted-public-keys = keys;
  };
}
