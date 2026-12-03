;;; init.el --- Personal Emacs config (Emacs 30) -*- lexical-binding: t; -*-

;;;; ------------------------------------------------------------------
;;;; Packages
;;;; ------------------------------------------------------------------

(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(package-initialize)

;; use-package ships with Emacs 30; make it install missing packages.
(require 'use-package)
(setq use-package-always-ensure t)

;; Keep the Customize UI from scribbling into this file.
(setq custom-file (locate-user-emacs-file "custom.el"))
(load custom-file 'noerror 'nomessage)

;;;; ------------------------------------------------------------------
;;;; Sensible defaults
;;;; ------------------------------------------------------------------

(use-package emacs
  :ensure nil
  :custom
  (ring-bell-function #'ignore)
  (use-short-answers t)                 ; y/n instead of yes/no
  (make-backup-files nil)
  (create-lockfiles nil)
  (auto-save-default nil)
  (indent-tabs-mode nil)
  (tab-width 4)
  (fill-column 80)
  (scroll-conservatively 101)           ; smooth-ish scrolling
  (scroll-margin 3)
  (sentence-end-double-space nil)
  (require-final-newline t)
  (enable-recursive-minibuffers t)
  (tab-always-indent 'complete)         ; TAB indents, then completes
  (column-number-mode t)
  :config
  (global-display-line-numbers-mode 1)
  (dolist (hook '(org-mode-hook term-mode-hook eshell-mode-hook vterm-mode-hook))
    (add-hook hook (lambda () (display-line-numbers-mode 0))))
  (delete-selection-mode 1)             ; typing replaces the selection
  (electric-pair-mode 1)                ; auto-close brackets
  (show-paren-mode 1)
  (global-auto-revert-mode 1)           ; reload files changed on disk
  (savehist-mode 1)                     ; remember minibuffer history
  (save-place-mode 1)                   ; reopen files where you left off
  (recentf-mode 1)
  (pixel-scroll-precision-mode 1)
  (add-hook 'before-save-hook #'delete-trailing-whitespace))

;; Font: the first installed family in this list is used, so the config also
;; works on a machine without JetBrains Mono. Height 110 = 11pt.
;; Installed monospace families: fc-list :spacing=mono family
(defvar my/font-families
  '("JetBrainsMono Nerd Font" "JetBrains Mono" "DejaVu Sans Mono" "Liberation Mono")
  "Preferred monospace fonts, best first.")

(defun my/set-font (&optional frame)
  "Use the first installed font in `my/font-families' on graphical frames.
Runs for every new frame too, so frames from `emacsclient -c' get it."
  (let ((frame (or frame (selected-frame))))
    (when (display-graphic-p frame)
      (when-let* ((family (seq-find (lambda (f) (find-font (font-spec :family f) frame))
                                    my/font-families)))
        (set-face-attribute 'default nil :family family :height 110)))))

(my/set-font)
(add-hook 'after-make-frame-functions #'my/set-font)

;; Pick up PATH from your shell when Emacs is launched from a desktop menu,
;; so it can find rust-analyzer, gopls, etc.
(use-package exec-path-from-shell
  :if (or (daemonp) (display-graphic-p))
  :config (exec-path-from-shell-initialize))

;;;; ------------------------------------------------------------------
;;;; Look and feel
;;;; ------------------------------------------------------------------

(use-package doom-themes
  :config
  (setq doom-themes-enable-bold t
        doom-themes-enable-italic t)
  (doom-themes-org-config))

;; Local themes live in ~/.config/emacs/themes/. Active theme: noctalia.
;; To go back to a doom theme: (load-theme 'doom-one t)
(add-to-list 'custom-theme-load-path (locate-user-emacs-file "themes"))
(load-theme 'noctalia t)

;; Icons for the modeline and start screen. On a machine without the icon
;; font, it is downloaded to ~/.local/share/fonts the first time a graphical
;; frame opens.
(use-package nerd-icons
  :config
  (defun my/nerd-icons-ensure-font (&optional frame)
    (let ((frame (or frame (selected-frame))))
      (when (and (display-graphic-p frame)
                 (not (find-font (font-spec :family nerd-icons-font-family) frame)))
        (nerd-icons-install-fonts t))))
  (my/nerd-icons-ensure-font)
  (add-hook 'after-make-frame-functions #'my/nerd-icons-ensure-font))

(use-package doom-modeline
  :init (doom-modeline-mode 1)
  :custom (doom-modeline-height 28))

(use-package rainbow-delimiters
  :hook (prog-mode . rainbow-delimiters-mode))

;; Built into Emacs 30: shows available keys after a prefix like C-x.
(use-package which-key
  :ensure nil
  :init (which-key-mode 1)
  :custom (which-key-idle-delay 0.4))

;;;; ------------------------------------------------------------------
;;;; Minibuffer completion: vertico + orderless + marginalia + consult
;;;; ------------------------------------------------------------------

(use-package vertico
  :init (vertico-mode 1)
  :custom (vertico-cycle t))

(use-package orderless                  ; match space-separated words in any order
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles partial-completion)))))

(use-package marginalia                 ; annotations next to candidates
  :init (marginalia-mode 1))

(use-package consult
  :bind (("C-x b"   . consult-buffer)
         ("C-s"     . consult-line)
         ("M-s r"   . consult-ripgrep)
         ("M-s f"   . consult-find)
         ("M-g g"   . consult-goto-line)
         ("M-g i"   . consult-imenu)
         ("M-y"     . consult-yank-pop)))

(use-package embark                     ; actions on the thing at point / candidate
  :bind (("C-." . embark-act)
         ("C-h B" . embark-bindings)))

(use-package embark-consult
  :after (embark consult))

;;;; ------------------------------------------------------------------
;;;; In-buffer completion: corfu
;;;; ------------------------------------------------------------------

(use-package corfu
  :init (global-corfu-mode 1)
  :custom
  (corfu-auto t)
  (corfu-auto-delay 0.2)
  (corfu-auto-prefix 2)
  (corfu-cycle t))

(use-package cape                       ; extra completion sources
  :init
  (add-to-list 'completion-at-point-functions #'cape-file)
  (add-to-list 'completion-at-point-functions #'cape-dabbrev))

;;;; ------------------------------------------------------------------
;;;; Programming
;;;; ------------------------------------------------------------------

;; Tree-sitter: use the *-ts-mode variants and offer to install grammars.
(use-package treesit-auto
  :custom (treesit-auto-install 'prompt)
  :config
  (treesit-auto-add-to-auto-mode-alist 'all)
  (global-treesit-auto-mode 1))

(use-package zig-mode)                  ; Zig (no built-in mode)

;; C#: csharp-mode/csharp-ts-mode are built in.
(add-to-list 'auto-mode-alist '("\\.cs\\'" . csharp-ts-mode))

;; Eglot (built-in LSP client). Install the servers separately:
;;   Python  pyright or python-lsp-server   C/C++  clangd
;;   Rust    rust-analyzer                  Go     gopls
;;   Lua     lua-language-server            Zig    zls
;;   C#      csharp-ls or OmniSharp
(use-package eglot
  :ensure nil
  :hook ((python-mode python-ts-mode
          c-mode c-ts-mode c++-mode c++-ts-mode
          rust-mode rust-ts-mode
          go-mode go-ts-mode
          lua-mode lua-ts-mode
          csharp-mode csharp-ts-mode
          zig-mode)
         . eglot-ensure)
  :bind (:map eglot-mode-map
              ("C-c l r" . eglot-rename)
              ("C-c l a" . eglot-code-actions)
              ("C-c l f" . eglot-format-buffer)
              ("C-c l d" . eldoc-doc-buffer))
  :custom
  (eglot-autoshutdown t)                ; stop server when last buffer closes
  (eglot-events-buffer-config '(:size 0)))

;; Errors from LSP show here; jump between them with M-n / M-p.
(use-package flymake
  :ensure nil
  :bind (:map flymake-mode-map
              ("M-n" . flymake-goto-next-error)
              ("M-p" . flymake-goto-prev-error)
              ("C-c ! l" . flymake-show-buffer-diagnostics)))

;; Git.
(use-package magit
  :bind ("C-x g" . magit-status))

(use-package diff-hl                    ; git changes in the fringe
  :hook ((prog-mode . diff-hl-mode)
         (magit-post-refresh . diff-hl-magit-post-refresh)))

;; Projects: built-in project.el. C-x p f = find file, C-x p g = grep, C-x p p = switch.

;;;; ------------------------------------------------------------------
;;;; Org mode
;;;; ------------------------------------------------------------------

(use-package org
  :ensure nil
  :bind (("C-c a" . org-agenda)
         ("C-c c" . org-capture))
  :hook (org-mode . visual-line-mode)
  :custom
  (org-directory "~/org")
  (org-agenda-files '("~/org"))
  (org-default-notes-file "~/org/inbox.org")
  (org-startup-indented t)
  (org-hide-emphasis-markers t)
  (org-pretty-entities t)
  (org-log-done 'time)
  (org-todo-keywords '((sequence "TODO(t)" "NEXT(n)" "WAIT(w)" "|" "DONE(d)" "CANCELLED(c)")))
  (org-capture-templates
   '(("t" "Todo" entry (file "~/org/inbox.org") "* TODO %?\n  %U")
     ("n" "Note" entry (file "~/org/notes.org") "* %?\n  %U"))))

(use-package org-modern                 ; nicer bullets, tags, tables
  :hook (org-mode . org-modern-mode))

;;;; ------------------------------------------------------------------
;;;; Second brain: org-roam
;;;; ------------------------------------------------------------------
;; Linked notes in ~/org/roam, indexed in a SQLite db (built into Emacs).
;;   C-c n f  find or create a note     C-c n i  insert a link to a note
;;   C-c n l  toggle the backlinks pane C-c n c  capture a new note
;;   C-c n d  today's daily note        C-c n D  pick a daily note by date
;;   C-c n t  add a tag                 C-c n a  add an alias

(use-package org-roam
  :init
  (make-directory "~/org/roam/daily" t)
  :custom
  (org-roam-directory (file-truename "~/org/roam"))
  (org-roam-dailies-directory "daily/")
  (org-roam-completion-everywhere t)    ; complete note titles while typing
  (org-roam-node-display-template
   (concat "${title:*} " (propertize "${tags:30}" 'face 'org-tag)))
  (org-roam-capture-templates
   '(("d" "default" plain "%?"
      :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                         "#+title: ${title}\n#+filetags:\n")
      :unnarrowed t)))
  (org-roam-dailies-capture-templates
   '(("d" "default" entry "* %<%H:%M> %?"
      :target (file+head "%<%Y-%m-%d>.org" "#+title: %<%Y-%m-%d %A>\n"))))
  :bind (("C-c n f" . org-roam-node-find)
         ("C-c n i" . org-roam-node-insert)
         ("C-c n l" . org-roam-buffer-toggle)
         ("C-c n c" . org-roam-capture)
         ("C-c n d" . org-roam-dailies-goto-today)
         ("C-c n D" . org-roam-dailies-goto-date)
         ("C-c n j" . org-roam-dailies-capture-today)
         ("C-c n t" . org-roam-tag-add)
         ("C-c n a" . org-roam-alias-add))
  :config
  (org-roam-db-autosync-mode 1))        ; keep the db in sync as you save

;;;; ------------------------------------------------------------------
;;;; Writing
;;;; ------------------------------------------------------------------

(use-package markdown-mode
  :mode ("\\.md\\'" . gfm-mode))

(add-hook 'text-mode-hook #'visual-line-mode)

;;;; ------------------------------------------------------------------
;;;; Mail: mu4e (config in init-mail.el)
;;;; ------------------------------------------------------------------

(load (locate-user-emacs-file "init-mail.el") 'noerror 'nomessage)

;;;; ------------------------------------------------------------------
;;;; Start screen: "NEO SIMPLE" banner
;;;; ------------------------------------------------------------------
;; Shown when Emacs starts (and for `emacsclient -c' with no file).
;; Reopen it with M-x my/splash. In it: a letter runs that menu row, q hides it.
;; Edit the rows in `my/splash-menu'.
;; Colour/weight: customise the `my/splash-banner' face.

(defconst my/splash-banner
  '(("███╗   ██╗ ███████╗  ██████╗ "
     "████╗  ██║ ██╔════╝ ██╔═══██╗"
     "██╔██╗ ██║ █████╗   ██║   ██║"
     "██║╚██╗██║ ██╔══╝   ██║   ██║"
     "██║ ╚████║ ███████╗ ╚██████╔╝"
     "╚═╝  ╚═══╝ ╚══════╝  ╚═════╝ ")
    ("███████╗ ██╗ ███╗   ███╗ ██████╗  ██╗      ███████╗"
     "██╔════╝ ██║ ████╗ ████║ ██╔══██╗ ██║      ██╔════╝"
     "███████╗ ██║ ██╔████╔██║ ██████╔╝ ██║      █████╗  "
     "╚════██║ ██║ ██║╚██╔╝██║ ██╔═══╝  ██║      ██╔══╝  "
     "███████║ ██║ ██║ ╚═╝ ██║ ██║      ███████╗ ███████╗"
     "╚══════╝ ╚═╝ ╚═╝     ╚═╝ ╚═╝      ╚══════╝ ╚══════╝"))
  "Banner blocks; each block is centred on its own.")

(defface my/splash-banner
  '((t :inherit font-lock-keyword-face :weight bold))
  "Face for the start-screen banner.")

(defface my/splash-subtitle
  '((t :inherit shadow))
  "Face for the line under the start-screen banner.")

(defun my/splash--centred (text face)
  "TEXT in FACE, preceded by space that centres it in the window.
The display engine does the centring, so it stays centred when the window
is resized, without redrawing."
  (concat (propertize " " 'display
                      `(space :align-to (- center ,(/ (string-width text) 2.0))))
          (propertize text 'face face)))

;; The menu under the banner: (KEY ICON LABEL COMMAND).
;; KEY works on the start screen; rows can also be clicked.
;; ICON is a nerd-icons octicon name (M-x nerd-icons-insert to browse).
(defvar my/splash-menu
  '(("r" "nf-oct-history"    "Recently opened files" consult-recent-file)
    ("p" "nf-oct-briefcase"  "Open project"          project-switch-project)
    ("n" "nf-oct-note"       "Find note"             org-roam-node-find)
    ("a" "nf-oct-calendar"   "Agenda"                org-agenda)
    ("m" "nf-oct-mail"       "Mail"                  mu4e)
    ("g" "nf-oct-git_branch" "Git status"            magit-status)
    ("c" "nf-oct-tools"      "Open config"           my/open-config))
  "Menu rows on the Neo Simple start screen.")

(defun my/open-config ()
  "Open init.el."
  (interactive)
  (find-file user-init-file))

(defface my/splash-menu
  '((t :inherit default))
  "Face for start-screen menu labels.")

(defface my/splash-menu-key
  '((t :inherit font-lock-constant-face :weight bold))
  "Face for start-screen menu keys.")

(defface my/splash-menu-icon
  '((t :inherit font-lock-keyword-face))
  "Face for start-screen menu icons.")

(defconst my/splash--menu-width 36
  "Columns per menu row: icon, label, key at the right edge.")

(defun my/splash--menu-row (key icon label command)
  "Insert one centred, clickable menu row."
  (let* ((glyph (or (and (fboundp 'nerd-icons-octicon)
                         (ignore-errors (nerd-icons-octicon icon)))
                    "•"))
         (left (concat (propertize glyph 'face 'my/splash-menu-icon)
                       "  " (propertize label 'face 'my/splash-menu)))
         (gap (max 1 (- my/splash--menu-width (string-width left) (string-width key))))
         (row (concat left (make-string gap ?\s)
                      (propertize key 'face 'my/splash-menu-key))))
    (insert (propertize " " 'display
                        `(space :align-to (- center ,(/ my/splash--menu-width 2.0)))))
    (insert-text-button row
                        'action (lambda (_) (call-interactively command))
                        'follow-link t
                        'face nil
                        'mouse-face 'highlight
                        'help-echo (format "%s (%s)" label key))
    (insert "\n")))

(defun my/splash--render (&rest _)
  "Draw the start screen in the current buffer, centred in its window."
  (let* ((inhibit-read-only t)
         (win (get-buffer-window (current-buffer) t))
         (height (if win (window-body-height win) 0))
         (subtitle (format "Emacs %s  ·  started in %s"
                           emacs-version (emacs-init-time "%.2fs")))
         ;; banner rows + blank after each block + 2 lines per menu row
         ;; + blank + subtitle
         (lines (+ (apply #'+ (mapcar #'length my/splash-banner))
                   (length my/splash-banner)
                   (* 2 (length my/splash-menu))
                   2)))
    (erase-buffer)
    ;; Vertically centred, nudged slightly above the middle.
    (insert (make-string (max 0 (1- (/ (- height lines) 2))) ?\n))
    (dolist (block my/splash-banner)
      ;; Pad every row to the block's width so the rows line up.
      (let ((width (apply #'max (mapcar #'string-width block))))
        (dolist (line block)
          (insert (my/splash--centred (string-pad line width) 'my/splash-banner)
                  "\n")))
      (insert "\n"))
    (insert "\n")
    (dolist (item my/splash-menu)
      (apply #'my/splash--menu-row item)
      (insert "\n"))
    (insert (my/splash--centred subtitle 'my/splash-subtitle) "\n")
    (goto-char (point-min))))

(defun my/splash--refresh (win)
  "Redraw the start screen shown in WIN (after a resize or when first shown)."
  (with-current-buffer (window-buffer win)
    (when (derived-mode-p 'my/splash-mode)
      (my/splash--render))))

(define-derived-mode my/splash-mode special-mode "Neo Simple"
  "Major mode for the Neo Simple start screen."
  (setq-local cursor-type nil
              truncate-lines t
              revert-buffer-function #'my/splash--render)
  (display-line-numbers-mode 0)
  (add-hook 'window-size-change-functions #'my/splash--refresh nil t)
  (add-hook 'window-buffer-change-functions #'my/splash--refresh nil t))

;; One-key shortcuts for the menu rows (these replace special-mode's g = redraw).
(dolist (item my/splash-menu)
  (keymap-set my/splash-mode-map (car item) (nth 3 item)))

(defun my/splash ()
  "Show the Neo Simple start screen and return its buffer."
  (interactive)
  (let ((buf (get-buffer-create "*neo-simple*")))
    (with-current-buffer buf
      (unless (derived-mode-p 'my/splash-mode) (my/splash-mode))
      (my/splash--render))
    (when (called-interactively-p 'any) (switch-to-buffer buf))
    buf))

(setq initial-buffer-choice #'my/splash)

;;;; ------------------------------------------------------------------
;;;; App launcher
;;;; ------------------------------------------------------------------
;; Lists installed apps (.desktop files, including Flatpaks) and starts
;; the one you pick. Run from a desktop hotkey with ~/.local/bin/emacs-launcher,
;; which needs the Emacs server running (systemctl --user enable --now emacs).
;; Apps you launched recently are listed first.

(require 'xdg)

(defvar my/app-launcher-history nil)
(with-eval-after-load 'savehist
  (add-to-list 'savehist-additional-variables 'my/app-launcher-history))

(defun my/app-launcher--apps ()
  "Return an alist of (NAME . (ID . COMMENT)) for launchable desktop apps."
  (let ((seen (make-hash-table :test #'equal))
        apps)
    (dolist (dir (cons (xdg-data-home) (xdg-data-dirs)))
      (let ((appdir (expand-file-name "applications" dir)))
        (when (file-directory-p appdir)
          (dolist (file (directory-files-recursively appdir "\\.desktop\\'"))
            ;; Desktop ID: path relative to applications/, with / -> -
            (let ((id (string-replace "/" "-" (file-relative-name file appdir))))
              (unless (gethash id seen)
                (puthash id t seen)
                (let ((entry (ignore-errors (xdg-desktop-read-file file))))
                  (when (and entry
                             (equal (gethash "Type" entry) "Application")
                             (not (equal (gethash "NoDisplay" entry) "true"))
                             (not (equal (gethash "Hidden" entry) "true"))
                             (gethash "Name" entry))
                    (let ((name (gethash "Name" entry)))
                      ;; Two apps with the same name: tell them apart by ID.
                      (when (assoc name apps)
                        (setq name (format "%s (%s)" name (file-name-base id))))
                      (push (cons name (cons id (or (gethash "Comment" entry) "")))
                            apps))))))))))
    (sort apps (lambda (a b) (string-lessp (downcase (car a)) (downcase (car b)))))))

(defun my/app-launcher-run ()
  "Pick an installed app and launch it."
  (interactive)
  (let* ((apps (my/app-launcher--apps))
         (completion-extra-properties
          `(:annotation-function
            ,(lambda (name)
               (let ((comment (cddr (assoc name apps))))
                 (when (and comment (not (string-empty-p comment)))
                   (concat (propertize " " 'display '(space :align-to 40))
                           (propertize comment 'face 'completions-annotations)))))))
         (choice (completing-read "Launch: " apps nil t nil 'my/app-launcher-history))
         (id (cadr (assoc choice apps))))
    (when id
      ;; setsid -f: the app keeps running after this frame/Emacs goes away.
      (call-process "setsid" nil 0 nil "-f" "gtk-launch" id))))

(defun my/app-launcher-frame ()
  "Run the launcher in the current frame, then close the frame.
Meant for: emacsclient -c -F '((name . \"emacs-launcher\") ...)' -e '(my/app-launcher-frame)'."
  ;; Run from a timer, not inside the emacsclient request itself, so the
  ;; Emacs server isn't blocked while the picker waits for you.
  (let ((frame (selected-frame)))
    (run-at-time
     0 nil
     (lambda ()
       (with-selected-frame frame
         (select-frame-set-input-focus frame)
         (unwind-protect
             (ignore-errors (my/app-launcher-run))
           (when (bound-and-true-p savehist-mode) (savehist-save))
           (when (frame-live-p frame) (delete-frame frame))))))
    nil))

;;; init.el ends here
