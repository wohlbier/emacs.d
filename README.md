# emacs.d

Shared Emacs config for my Linux and macOS machines. Works with Emacs 29+.

## Layout

| Path | Tracked | Purpose |
|---|---|---|
| `init.el` | yes | Shared config |
| `lisp/` | yes | Hand-installed packages |
| `lisp/mojo-hl/` | submodule | Mojo mode (my fork, branch `lexical-binding`) |
| `local.el` | no | Per-machine settings: paths, proxy |
| `custom.el` | no | Customize's auto-generated settings |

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
curl -LsSf https://astral.sh/uv/install.sh | sh   # or on macOS: brew install uv

# or
brew install uv
```

Tools land in `~/.local/bin`; run `uv tool update-shell` if it is not on PATH.

### C/C++/CUDA: clangd

```bash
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

```bash
git submodule update --remote lisp/mojo-hl   # pull new commits from the fork's branch
```

Useful eglot commands: `M-x eglot-reconnect`, `eglot-events-buffer`,
`eglot-stderr-buffer`, `flymake-show-buffer-diagnostics`.
