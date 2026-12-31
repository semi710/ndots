# app-sync: version control for GUI apps that cannot be configured
# declaratively (no override file, no config the app reads at start).
# Each registered app has an _app-export-<name> recipe; the pre-commit
# drift hook stages live drift into misc/<name>/ on every commit, this
# recipe commits and pushes. Restore is per app: defaults-domain apps
# get a seed module (see modules/home/darwin/keycastr.nix), the rest
# restore with their own import.
#
# registry:
#   vorssaint - CLI settings export, version-only (app reimports itself)
#   keycastr  - defaults domain io.github.keycastr, seeded on missing
#   uvim      - defaults domain io.github.celve.uvim (autolearn beliefs), seeded on missing
app-sync: app-sync-stage
    #!/usr/bin/env bash
    set -euo pipefail
    if git diff --cached --quiet -- misc/; then
      echo "app-sync: no changes"
      exit 0
    fi
    git commit -m "chore(apps): sync GUI app settings" -- misc/
    git push

# Stage live config drift from every registered app into misc/ so it
# rides the next commit (pre-commit drift hook, parts/default.nix).
# Commit and push stay manual (just app-sync). Never fails - an app
# that is missing or has no export just skips.
app-sync-stage:
    #!/usr/bin/env bash
    set -euo pipefail
    just _app-sync-app vorssaint misc/vorssaint/settings.plist
    just _app-sync-app keycastr misc/keycastr/io.github.keycastr.plist
    just _app-sync-app uvim misc/uvim/io.github.celve.uvim.plist

# Stage one app's live drift. Skips silently when the export fails
# (app not installed) or the snapshot is already current.
_app-sync-app app dest:
    #!/usr/bin/env bash
    set -euo pipefail
    tmp=$(mktemp)
    trap 'rm -f "$tmp"' EXIT
    if ! just _app-export-{{app}} "$tmp" >/dev/null 2>&1; then
      exit 0
    fi
    mkdir -p "$(dirname "{{dest}}")"
    if [ -f "{{dest}}" ] && git diff --no-index --quiet "{{dest}}" "$tmp" 2>/dev/null; then
      exit 0
    fi
    cp "$tmp" "{{dest}}"
    git add "{{dest}}"
    echo "app-sync: staged {{dest}} drift"

# Export the live vorssaint config, canonicalized, to the given path. The
# raw export shuffles JSON key order between runs; canonicalize (sorted
# keys + sorted JSON-in-string values) so the file is byte-stable and
# diff-based guards mean something.
_app-export-vorssaint out:
    #!/usr/bin/env bash
    set -euo pipefail
    /Applications/Vorssaint.app/Contents/MacOS/Vorssaint --export-settings "{{out}}" >/dev/null
    python3 misc/vorssaint/canonicalize.py "{{out}}" > "{{out}}.c" && mv "{{out}}.c" "{{out}}"

# Export the live uvim prefs domain. Same plutil pipeline as keycastr:
# byte-stable, no canonicalizer. Carries the autolearn beliefs, so a fresh
# machine does not have to re-learn where writes fail per app.
_app-export-uvim out:
    #!/usr/bin/env bash
    set -euo pipefail
    plutil -convert xml1 ~/Library/Preferences/io.github.celve.uvim.plist -o "{{out}}"

# Export the live keycastr prefs domain. plutil output is byte-stable
# across cfprefsd rewrites (verified 2026-12-31: key order preserved), so
# no canonicalization pass is needed. NSColor blobs stay opaque XML data.
_app-export-keycastr out:
    #!/usr/bin/env bash
    set -euo pipefail
    plutil -convert xml1 ~/Library/Preferences/io.github.keycastr.plist -o "{{out}}"

# Deploy - auto-detects local or remote, NixOS or home-manager:
#   just deploy                            → current machine (darwin/nixos/HM)
#   just deploy <user>@<alias>             → ssh matchBlocks (zen, ballu): user/port/jump baked in,
#                                             port flag omitted so the config wins
#   just deploy <user>@<alias> <ref>       → deploy that commit/branch/tag instead of the
#                                             working tree (HM targets only)
#   extra args classify freely: a port is -p2222 / -p 2222 / port=2222 / 2222,
#   anything else is a ref - order does not matter
deploy target="" commit="" port="":
    @if [ -z "{{target}}" ]; then \
        if [ "$(uname -s)" = "Darwin" ]; then \
            nh darwin switch . -H $(hostname -s); \
        elif [ -f /etc/NIXOS ]; then \
            nh os switch .; \
        else \
            just home "$(whoami)"; \
        fi; \
    else \
        t="{{target}}"; u=""; h="$t"; \
        case "$t" in *@*) u="${t%%@*}"; h="${t##*@}";; esac; \
        c=""; p=""; \
        for a in "{{commit}}" "{{port}}"; do \
            case "$a" in \
                "") ;; \
                -p) ;; \
                -p[0-9]*) p="${a#-p}";; \
                port=*) p="${a#port=}";; \
                [0-9]|[0-9][0-9]|[0-9][0-9][0-9]|[0-9][0-9][0-9][0-9]|[0-9][0-9][0-9][0-9][0-9]) p="$a";; \
                *) c="$a";; \
            esac; \
        done; \
        pf=${p:+-p $p}; \
        cm="-o ControlMaster=auto -o ControlPath=/tmp/just-deploy-%r@%h:%p -o ControlPersist=300 -o ServerAliveInterval=30 -o ServerAliveCountMax=20"; \
        sshc="ssh $cm -o ConnectTimeout=10 $pf"; \
        info=$($sshc "$t" 'echo "$(test -f /etc/NIXOS && echo yes || echo no):$(hostname -s):$(uname -s):$(uname -m)"' 2>/dev/null) || \
            { echo "✗ can't reach $t on port $p"; exit 1; }; \
        is_nixos=$(echo "$info" | cut -d: -f1); \
        rh=$(echo "$info" | cut -d: -f2); \
        os=$(echo "$info" | cut -d: -f3); \
        arch=$(echo "$info" | cut -d: -f4); \
        if [ "$is_nixos" = "yes" ]; then \
            if [ -n "$c" ]; then echo "✗ commit pinning is HM-only for now"; exit 1; fi; \
            if [ -z "$u" ]; then \
                u=$(nix eval --raw .#nixosConfigurations.$rh.config.users.users --apply 'users: builtins.concatStringsSep " " (builtins.filter (n: users.${n}.isNormalUser or false) (builtins.attrNames users))' 2>/dev/null) || \
                    { echo "✗ can't lookup user for $rh"; exit 1; }; \
                case "$u" in \
                    *\ *) echo "✗ multiple users on $rh: $u - use: just deploy <user>@$h"; exit 1 ;; \
                esac; \
            fi; \
            nh os switch .#$rh --target-host $u@$h --build-host $u@$h --elevation-strategy passwordless; \
        elif [ "$os" = "Linux" ]; then \
            if [ -z "$u" ]; then \
                echo "✗ user required for HM deploy: just deploy <user>@$h"; exit 1; \
            fi; \
            d=""; src="."; \
            if [ -n "$c" ]; then \
                d=$(mktemp -d); \
                git archive --format=tar --output="$d/ref.tar" "$c" || { rm -rf "$d"; echo "✗ no such ref: $c"; exit 1; }; \
                tar -xf "$d/ref.tar" -C "$d" && rm -f "$d/ref.tar"; \
                src="$d"; \
            fi; \
            rsync -az --delete --exclude='.git' --exclude='result' --exclude='.direnv' -e "$sshc" "$src"/ "$u@$h:/tmp/ndots/"; \
            [ -n "$d" ] && rm -rf "$d"; \
            $sshc "$u@$h" \
                "cd /tmp/ndots && NIX_CONFIG='accept-flake-config = true' nix build .#legacyPackages.$arch-linux.homeConfigurations.$u.activationPackage && ./result/activate"; \
        else \
            echo "✗ $os on $h - remote deploy not supported"; exit 1; \
        fi; \
    fi

# nh cannot address nix-wire's legacyPackages.homeConfigurations.<name>, so
# deploy home-manager only from this flake, standalone HM, any host
home user="nikhil":
    nix build --accept-flake-config .#legacyPackages.$(nix eval --impure --raw --expr builtins.currentSystem).homeConfigurations.{{user}}.activationPackage && ./result/activate

# Dry build (eval only, no compilation)
build host:
    @case "{{host}}" in \
        jp-mbp) nh darwin build . -H jp-mbp --dry ;; \
        *) nh os build .#{{host}} --dry ;; \
    esac

# Build ISO
iso:
    nix build .#iso

# Fetch ZMK firmware from semi710/zmk-config CI (waits for in-progress run; downloads to zmk/out/)
zmk:
    rid=$(gh run list -R semi710/zmk-config -w "Build ZMK Firmware" -L1 --json databaseId -q '.[0].databaseId') && \
    gh run watch "$rid" --exit-status -i 5 && \
    gh run download "$rid" -R semi710/zmk-config -n firmware -D zmk/out

# Build ZMK firmware locally via nix
zmk-build:
    nix build .#zmk

# Serve docs locally (http://0.0.0.0:<random-port>)
doc:
    PORT=$(shuf -i 8000-9000 -n 1) && echo "→ http://0.0.0.0:$PORT" && nix run .#docs -- serve -a 0.0.0.0:$PORT --quiet 2>&1 | grep -v "│"

# Format nix files
fmt:
    treefmt

# Update flake lock (all inputs, or one: just update s-ai)
update input="":
    nix flake update {{input}}

# Eval every deploy target - host toplevels and local home configs. nix
# flake check does NOT evaluate these, which is how nixpkgs rename fallout
# (pnpm_11-style) reaches a deploy instead of a check
check:
    #!/usr/bin/env bash
    set -euo pipefail
    sys=$(nix eval --impure --raw --expr builtins.currentSystem)
    fail=0
    run() { # run <label> <attr-path>
      local out
      if out=$(nix eval --raw "$2.drvPath" --accept-flake-config 2>&1); then
        echo "  ok    $1"
      else
        echo "  FAIL  $1"
        echo "$out" | tail -4 | sed 's/^/        /'
        fail=1
      fi
    }
    for u in $(nix eval --json ".#legacyPackages.$sys.homeConfigurations" --apply builtins.attrNames | jq -r '.[]'); do
      run "home/$u" ".#legacyPackages.$sys.homeConfigurations.$u.activationPackage"
    done
    for h in $(nix eval --json .#nixosConfigurations --apply builtins.attrNames | jq -r '.[]'); do
      [ "$h" = "anywhere" ] && continue # template, needs generated hardware config
      run "nixos/$h" ".#nixosConfigurations.$h.config.system.build.toplevel"
    done
    for h in $(nix eval --json .#darwinConfigurations --apply builtins.attrNames | jq -r '.[]'); do
      run "darwin/$h" ".#darwinConfigurations.$h.config.system.build.toplevel"
    done
    [ "$fail" -eq 0 ] && echo "all deploy targets evaluate" || { echo "eval failures above"; exit 1; }

# Garbage collect - all profiles (needs sudo)
gc:
    sudo nh clean all
