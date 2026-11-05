;;; init.el --- shared Emacs config  -*- lexical-binding: t; -*-

;; Machine-specific settings (paths, proxy). Not tracked in git.
(let ((local (expand-file-name "local.el" user-emacs-directory)))
  (when (file-exists-p local) (load local)))

;; Hand-installed packages live in lisp/.
(add-to-list 'load-path (expand-file-name "lisp" user-emacs-directory))
