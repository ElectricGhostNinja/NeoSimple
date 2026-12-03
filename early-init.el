;;; early-init.el --- Runs before the GUI and package system start -*- lexical-binding: t; -*-

;; Speed up startup: don't garbage-collect while loading, restore after.
(setq gc-cons-threshold most-positive-fixnum)
(add-hook 'emacs-startup-hook
          (lambda () (setq gc-cons-threshold (* 32 1024 1024))))

;; Bigger read chunks help LSP servers, which send lots of JSON.
(setq read-process-output-max (* 4 1024 1024))

;; Hide toolbars before the first frame is drawn (avoids a flash).
(push '(menu-bar-lines . 0) default-frame-alist)
(push '(tool-bar-lines . 0) default-frame-alist)
(push '(vertical-scroll-bars) default-frame-alist)

(setq inhibit-startup-screen t
      frame-inhibit-implied-resize t)

;;; early-init.el ends here
