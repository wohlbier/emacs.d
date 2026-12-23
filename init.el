;;; init.el --- shared Emacs config  -*- lexical-binding: t; -*-

;; Machine-specific settings (paths, proxy). Not tracked in git.
(let ((local (expand-file-name "local.el" user-emacs-directory)))
  (when (file-exists-p local) (load local)))

;; Keep Customize's auto-generated settings out of this file. Not tracked in git.
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(when (file-exists-p custom-file) (load custom-file))

;; Hand-installed packages live in lisp/.
(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))

;;; General editing
(setq inhibit-startup-screen t
      diff-switches "-u")
(setq-default indent-tabs-mode nil)

(defun remove-trailing-blank-lines ()
  "Delete all blank lines at the end of the buffer."
  (interactive)
  (save-excursion
    (save-restriction
      (widen)
      (goto-char (point-max))
      (delete-blank-lines))))
(add-hook 'before-save-hook #'delete-trailing-whitespace)
(add-hook 'before-save-hook #'remove-trailing-blank-lines)
(add-hook 'text-mode-hook #'turn-on-auto-fill)

;; GUI frames: no tool bar, fixed size and position.
(when (display-graphic-p)
  (setq default-frame-alist '((tool-bar-lines . 0) (height . 60) (left . 50) (top . 50)))
  (setq initial-frame-alist default-frame-alist))

;;; C/C++ (indentation to match gbtl)
(add-to-list 'auto-mode-alist '("\\.cu\\'" . c++-mode))  ; CUDA
(setq c-default-style "bsd")
(add-hook 'c-mode-common-hook (lambda () (setq c-basic-offset 4)))

;;; Mojo: syntax highlighting (submodule) + language server
(add-to-list 'load-path (expand-file-name "lisp/mojo-hl" user-emacs-directory))
(require 'mojo-mode "mojo")
(add-to-list 'auto-mode-alist '("\\.mojo\\'" . mojo-mode))
(add-to-list 'auto-mode-alist '("\\.🔥\\'" . mojo-mode))

(defvar my/modular-root nil "Modular source checkout; set per machine in local.el.")
(when my/modular-root
  (with-eval-after-load 'eglot
    (add-to-list 'eglot-server-programs
                 `(mojo-mode . (,(expand-file-name "bazel-bin/Mojo/tools/mojo-lsp-server/mojo-lsp-server" my/modular-root)
                                "-I" ,(expand-file-name "Mojo/stdlib" my/modular-root)))))
  (add-hook 'mojo-mode-hook #'eglot-ensure))

;;; Language servers (eglot): start only where the server is installed.
(defun my/eglot-if (program &rest hooks)
  "Run `eglot-ensure' in HOOKS if PROGRAM is on the PATH."
  (when (executable-find program)
    (dolist (hook hooks) (add-hook hook #'eglot-ensure))))

;; C/C++/CUDA: clangd. Real projects need a compile_commands.json at the root.
(my/eglot-if "clangd" 'c-mode-hook 'c++-mode-hook)

;; Fortran: fortls. Eglot maps f90-mode by default; add fixed-form too.
(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs '(fortran-mode . ("fortls"))))
(my/eglot-if "fortls" 'f90-mode-hook 'fortran-mode-hook)

;; Python: pyright. mojo-mode derives from python-mode and inherits its hook,
;; so only start eglot in actual python-mode buffers.
(when (executable-find "pyright-langserver")
  (add-hook 'python-mode-hook
            (lambda () (when (eq major-mode 'python-mode) (eglot-ensure)))))

;;; Markdown: also used by eglot to render hover docs and signatures.
(add-to-list 'load-path (expand-file-name "lisp/markdown-mode" user-emacs-directory))
(require 'markdown-mode)
(setq eldoc-echo-area-use-multiline-p t)
