;;; early-init.el --- Michael Mauger's Emacs early init  -*- lexical-binding: t; -*-

;; Copyright (C) 2025  Michael R. Mauger

;; Author: Michael R. Mauger <michael@mauger.com>
;; Keywords: local

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; This file bootsraps Emacs based on either an `org-mode' script or
;; the tangled version of that script.
;;
;; See the file `my-config.org' in this directory for details.

;;; Code:

;; Enable debugging during boot if requested
(unless (string= (or (getenv "MY_EMACS_DEBUG_INIT") "") "")
  (setq debug-on-error t
        debug-on-quit t)
  (message "📜 Debugging enabled"))

;; Make sure we don't loose any messages
(setq messages-buffer-max-lines t)

;; ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Do this if we want dark mode
;; Load theme
(load-theme 'modus-vivendi-tinted)

;; Setup display to have no decoration
(tool-bar-mode -1)
(tab-bar-mode -1)
(menu-bar-mode -1)
(scroll-bar-mode -1)

;; Set the initial and default frame parameters to reflect the theme
;; we loaded up front.
(when-let* ((theme (car custom-enabled-themes))
            (props (get theme 'theme-properties))
            (bg-mode (plist-get props :background-mode))
            (default-face (cadr (assq theme (plist-get (symbol-plist 'default) 'theme-face))))
            (face-props (cdar default-face))
            (bg (or (plist-get face-props :background) "#00000000"))
            (fg (or (plist-get face-props :foreground) "#FFFFFFFF")))
  (mapc
   (lambda (fp)
     ; (push fp initial-frame-alist)
     (push fp default-frame-alist))
   `((background-mode . ,bg-mode)
     (foreground-color . ,fg)
     (background-color . ,bg))))

;; Hide frames until they are setup
(push '(visibility . nil) default-frame-alist)
(add-hook 'after-make-frame-functions #'make-frame-visible)

;; ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Initialize package system

;; Assume nothing was previously installed so that our init will
;; explicitly install each of them

(require 'package)

;; Add MELPA archives to the package search. Treat the `melpa-stable' as
;; the preferred archive and the latest `melpa' archive as the "dev"
;; resource. Favor ELPA over both and MELPA (stable) over the dev
;; archive.
(mapc
 (lambda (package-entry)
   (add-to-list 'package-archives package-entry t))
 '(("melpa-dev" . "https://melpa.org/packages/") ; usually melpa
   ("melpa"     . "https://stable.melpa.org/packages/"))) ; usually melpa-stable

(setq package-archive-priorities '(("gnu" . 100)
                                   ("nongnu" . 80)
                                   ("melpa" . 20)
                                   ("melpa-dev" . 10)))

;; Do not restore existing packages--start fresh
(setopt package-enable-at-startup nil
        package-selected-packages nil
        package-load-list '(all))

(provide 'early-init)
;;; early-init.el ends here
