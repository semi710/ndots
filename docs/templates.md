# Project templates

Start a project without adopting an ndots host configuration. A template copies
files into your project once. You own that copy, and changes to ndots do not
overwrite your work.

## Start a Go project

Use Nix with flakes enabled. Choose a directory name that does not already exist.

```bash
nix flake new --template github:semi710/ndots#go hello-go
cd hello-go
nix develop
just run
```

The shell provides Go, `gopls`, Delve, `golangci-lint` and `just`. The `run`
recipe executes `main.go`. Run `exit` to leave the shell.

For an existing **empty** directory, use `nix flake init --template github:semi710/ndots#go`
instead of `nix flake new`. In a Git repository, make sure the generated Nix
files are tracked before running `nix develop`.

## Choose a starting point

Replace `#go` with one of these names. Each link opens the source so you can
inspect what will be copied before you start.

| Template | What you get | First step in the new directory |
| --- | --- | --- |
| [go](https://github.com/semi710/ndots/tree/HEAD/templates/go) | Go starter with formatting, linting and debugging tools | `nix develop -c just run` |
| [python](https://github.com/semi710/ndots/tree/HEAD/templates/python) | Python, uv, BasedPyright and a sample script | `nix develop -c just run` |
| [node](https://github.com/semi710/ndots/tree/HEAD/templates/node) | Node.js and a Vite starter site | `nix develop -c vite` |
| [docs](https://github.com/semi710/docs-theme/tree/v1/template) | MkDocs Material site with a [live preview](https://docs.semi.sh/preview/) | `just doc` |
| [ios](https://github.com/semi710/ndots/tree/HEAD/templates/ios) | SwiftUI project with XcodeGen and SwiftFormat | Follow the included README. Building requires macOS and Xcode. |
| [workmux](https://github.com/semi710/ndots/tree/HEAD/templates/workmux) | A `.workmux.yaml` for worktrees and tmux sessions | Review the pane commands before use. This template has no development shell. |

## Start a documentation site

```bash
nix flake new -t github:semi710/ndots#docs my-docs
cd my-docs
just doc
```

The `docs` output comes from the [docs-theme flake](https://github.com/semi710/docs-theme).
There is no separate copy in ndots. The generated project needs no sibling
checkout. Use `nix run .#docs -- serve` if you do not have `just`.
See the [publishing guide](https://docs.semi.sh/quickstart/) for GitHub Pages.

## List available templates

List the templates exported by the revision you are using:

```bash
nix eval github:semi710/ndots#templates --apply builtins.attrNames --json
```

If you only need a tool, [run a package directly](packages/index.md#using-packages).
To expose tools through an existing package set, [use an overlay](architecture.md#overlays).
