# emacs.d

Shared Emacs config for my Linux and macOS machines. Works with Emacs 29+.

## Layout

| Path | Tracked | Purpose |
|---|---|---|
| `init.el` | yes | Shared config |
| `lisp/` | yes | Hand-installed packages |
| `lisp/mojo-hl/` | submodule | Mojo mode (my fork, branch `lexical-binding`) |
| `lisp/markdown-mode/` | submodule | Markdown mode; eglot uses it to render hover docs |
| `local.el` | no | Per-machine settings: paths, proxy |
| `custom.el` | no | Customize's auto-generated settings |

## Requirements: Emacs 29 or newer

```bash
emacs --version | head -1
```

Emacs 29 is the first version with eglot and `use-package` built in, and the
bundled packages use 29-only functions. On older versions startup fails with
errors like `Symbol's function definition is void: defvar-keymap`.

If the system Emacs is older (RHEL-family boxes often ship 27 or 28), install a
user-local one with pixi, which installs conda-forge packages under your home
directory. No sudo needed.

```bash
curl -fsSL https://pixi.sh/install.sh | sh
# open a new shell so ~/.pixi/bin is on PATH, then:
pixi global install emacs
emacs --version | head -1
```

`~/.pixi/bin` comes before `/usr/bin` on PATH, so plain `emacs` runs the new
version. Update it with `pixi global update emacs`.

Alternatives: `module avail emacs` on shared or HPC systems, or
`brew install emacs` on macOS.

Also see section at the bottom for more pixi stuff if you run into network
issues.

## New machine setup

```bash
# A ~/.emacs file takes precedence over ~/.emacs.d/init.el, so move it aside.
mv ~/.emacs ~/.emacs.old 2>/dev/null
mv ~/.emacs.d ~/.emacs.d.old 2>/dev/null

git clone --recursive ssh://git@code.sei.cmu.edu:7999/~jgwohlbier/emacs.d.git ~/.emacs.d
# If you forgot --recursive:
cd ~/.emacs.d && git submodule update --init
```

Then create `~/.emacs.d/local.el` (see below) and install the language servers you need.

## local.el

```elisp
;;; local.el --- machine-specific settings  -*- lexical-binding: t; -*-
;; Path to the Modular source checkout (enables the Mojo language server).
(setq my/modular-root "~/modular")   ; Mac: "~/Desktop/devel/modular"

;; Only on networks that need the SEI proxy:
;; (setq url-proxy-services
;;       '(("no_proxy" . "^\\(localhost\\|127\\..*\\|.*\\.sei\\.cmu\\.edu\\)")
;;         ("http"  . "cloudproxy.sei.cmu.edu:80")
;;         ("https" . "cloudproxy.sei.cmu.edu:80")))
```

## Language servers

eglot starts each server only if it is on the PATH, so install just what a machine needs.

### uv (installs the Python-based servers)

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh

# or on macOS
brew install uv
```

Tools land in `~/.local/bin`; run `uv tool update-shell` if it is not on PATH.

### C/C++/CUDA: clangd

```bash
which clangd
sudo apt install clangd        # Ubuntu
brew install llvm              # macOS (or use Xcode's: xcrun --find clangd)
```

Projects need a `compile_commands.json` at the root
(CMake: `-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`, then symlink it).

If clangd reports `'vector' file not found` on Ubuntu, it picked a GCC
version whose C++ headers are not installed. Compare:

```bash
ls /usr/lib/gcc/x86_64-linux-gnu/
dpkg -l 'libstdc++-*-dev' | grep ^ii
```

Install the headers for the newest version (e.g. `sudo apt install libstdc++-14-dev`),
or pin clangd to an installed one:

```bash
mkdir -p ~/.config/clangd
printf 'CompileFlags:\n  Add: [--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/13]\n' > ~/.config/clangd/config.yaml
```

### Fortran: fortls

```bash
uv tool install fortls
```

Keep test files out of `/tmp`; fortls indexes the whole project root and
`/tmp` is huge. Diagnostics may not refresh after edits; `M-x eglot-reconnect`
forces a re-check, and `gfortran -fsyntax-only` is the authoritative check.

### Python: pyright

```bash
uv tool install pyright
```

The first run downloads its own Node.js, so the first startup is slow.

### Mojo: mojo-lsp-server (built from the Modular source tree)

```bash
cd "$MODULAR_ROOT" && ./bazelw build //Mojo/tools/mojo-lsp-server:mojo-lsp-server
```

`init.el` uses `bazel-bin/Mojo/tools/mojo-lsp-server/mojo-lsp-server` under
`my/modular-root`, with `-I Mojo/stdlib`. After a rebuild, `M-x eglot-reconnect`.

## Maintenance

A plain `git pull` updates the submodule pointers but not the submodules
themselves. Pull with:

```bash
git pull --recurse-submodules
# or make it the default once per machine:
git config --global submodule.recurse true
```

To pull new commits from a submodule's tracked branch:

```bash
git submodule update --remote lisp/mojo-hl
```

Useful eglot commands: `M-x eglot-reconnect`, `eglot-events-buffer`,
`eglot-stderr-buffer`, `flymake-show-buffer-diagnostics`.

## pixi

Written 2026-11-05 (blueback: normal network; fran: DREN WCF TLS-inspecting filter).

### Install (normal network)

```bash
curl -fsSL https://pixi.sh/install.sh | sh        # installs to ~/.pixi/bin
```

### Install behind a TLS-inspecting filter (fran)

`pixi.sh` / `pixi.prefix.dev` are blocked (TLS handshake reset, curl exit 35),
but GitHub is reachable. And the filter re-signs TLS with a DoD CA that pixi's
bundled (webpki) root list doesn't contain, so package downloads fail with
`invalid peer certificate: UnknownIssuer` until pixi is told to use the system
CA store.

```bash
ARCH=$(uname -m)                                   # x86_64 or aarch64
mkdir -p ~/.pixi/bin && cd ~/.pixi/bin
curl -fLO https://github.com/prefix-dev/pixi/releases/latest/download/pixi-$ARCH-unknown-linux-musl.tar.gz
tar xzf pixi-$ARCH-unknown-linux-musl.tar.gz && rm pixi-$ARCH-unknown-linux-musl.tar.gz
./pixi --version

./pixi config set --global tls-root-certs system   # values: webpki (default) | system
```
(or per shell: `export PIXI_TLS_ROOT_CERTS=system`)

PATH (shell rc):
```bash
export PATH="$HOME/.pixi/bin:$PATH"
```

Test:
```bash
cd $(mktemp -d) && pixi init . && pixi add python=3.12 && pixi run python -V
```

If it still says `UnknownIssuer`, the system store lacks the filter CA:
check `trust list | grep -i -A2 'DoD WCF'`, or try
`export SSL_CERT_FILE=/etc/pki/tls/certs/ca-bundle.crt`.
Last resort (insecure): `pixi config set --global tls-no-verify true`.

### Update

`pixi self-update` downloads from the blocked host on fran; re-run the
GitHub download above instead (or the script `tmp_pixi.sh`, which does the
download, the TLS setting, the PATH line and the test).

### Cache warning (Lustre home)

pixi warns that `~/.cache/rattler` is on a parallel filesystem and redirects
the cache to `/tmp` for each run (harmless, but re-downloads). To keep one
cache: `export PIXI_CACHE_DIR=<local or scratch path>` (scratch may be purged
= re-download, not breakage).
