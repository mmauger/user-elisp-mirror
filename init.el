;;; init.el --- Michael Mauger's Universal Emacs Initialization  -*- lexical-binding: t; -*-

;; Copyright (C) 2017-2026  Michael R. Mauger

;; Author: Michael R. Mauger <michael@mauger.com>
;; Keywords: local

;; System Package Data Exchange (SPDX) -- https://spdx.github.io/spdx-spec/
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2017-2026  Michael R. Mauger <michael@mauger.com>

;; Text and Data Mining Reservation Protocol (TDMRep) -- https://www.w3.org/2022/tdmrep/
;; TDM-Reservation: 1
;; TDM-Policy: https://gitlab.com/mmauger/user-elisp/my-tdm-policy.json

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

;;; Commentary:

;; This file bootsraps Emacs based on either an `org-mode' script or
;; the tangled version of that script.
;;
;; See the file `my-config.org' in this directory for details.

;;; Code:

;; ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
(require 'org)

;; configuration environment
(defvar my-config-env (or (getenv "MY_EMACS_CONFIG") "home")
  "My Emacs configuration environment.

There should be a `XYZ-config.el' or `XYZ-config.org' script that
configures Emacs for the \"XYZ\" environment.")

;; my config folder to the load path
(defvar my-init-dir-name
  (abbreviate-file-name
   (or (getenv "MY_EMACS_INIT_DIR")
       (directory-file-name
        (file-name-directory
         (file-truename
          (or load-file-name (buffer-file-name)))))))
  "The folder where my configuration files are located.")

(defvar my-private-init-dir-name
  (abbreviate-file-name
   (or (getenv "MY_EMACS_PRIVATE_INIT_DIR")
       (expand-file-name "private-elisp"
                         (file-name-parent-directory my-init-dir-name))))
  "The folder where private configuration files are located.")

;; add my init dir and subdirs to the start of the `load-path'
(add-to-list 'load-path (expand-file-name my-init-dir-name))

(when (and (file-exists-p my-private-init-dir-name)
           (file-directory-p my-private-init-dir-name))
  (add-to-list 'load-path (expand-file-name my-private-init-dir-name)))

;; ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; make sure our Library Of Babel has been loaded into
;; `org-babel-library-of-babel'
(require 'ob-lob)
(let ((org-confirm-babel-evaluate nil))
  (org-babel-lob-ingest
   (expand-file-name "my-library-of-babel.org" my-init-dir-name)))

;; load one of my init files
(setq load-prefer-newer t)

(defun my-load-file (load-name &optional load-dir noerror)
  "Load LOAD-NAME in LOAD-DIR, a tangled ORG fle or an EL file.
If NOERROR is non-nil then an error is not reported if ther file does
not exist."
  (let* ((file-name-handler-alist nil)
         (file-name (if load-dir
                        (expand-file-name load-name load-dir)
                      (locate-library load-name))))

    (if (and file-name (file-exists-p file-name))
        (pcase (file-name-extension file-name)
          ("org" (let ((org-confirm-babel-evaluate nil))
                   (org-babel-load-file file-name)))
          (_     (load-file file-name)))
      (unless noerror
        (error "My initialization file cannot be found: `%s'" load-name)))))
(defalias 'my-load-init-file #'my-load-file)

(defun my-require (my-feature &rest options)
  "Load MY-FEATURE with OPTIONS; generate from .org if necessary.
If OPTIONS contains `:force', then load even if it already has been.  If
OPTIONS contains `:noerror', then don't report an error if MY-FEATURE
cannot be found."
  (let ((file-name my-feature)
        (force (memq :force options))
        (noerror (memq :noerror options)))
    (unless (and (not force)
                 (symbolp my-feature)
                 (memq my-feature features))
      (when (symbolp my-feature)
        (setq file-name (symbol-name my-feature)))
      (if (file-name-extension file-name)
	  (my-load-file file-name nil noerror)
        (if-let* ((org-file (locate-library (concat file-name ".org"))))
            (my-load-file org-file nil noerror)
          (my-load-file (concat file-name ".el") nil noerror))))))

;; ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Now load my configuration
;; And load the location-specific configuration
(my-require "my-config")
(my-require (concat my-config-env "-config") :noerror)

;; ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Identify any missing packages and
;; where they are referenced in the code
(let ((find-use-package
       (format (concat "find %s %s -type f -name my-\\*.el"
                       " -exec awk '/[#;]/ { sub(/[#;].*$/, \"\"); }"
                                  " /[(]use-package / { gsub(/[^a-z0-9-]/, \"\", $2); print $2 }' '{}' +"
                       " | sort -u")
               my-init-dir-name
               my-private-init-dir-name))
      (grep-use-package
       (format (concat "grep -EHne '[(]use-package[ ]+%%s\\b'"
                       " {%s,%s}/my-*.org"
                       " | cut -d: -f1,2")
               my-init-dir-name
               my-private-init-dir-name)))
  (mapc
   (lambda (p)
     (message "Missing package: %s => %S" p
              (string-split (shell-command-to-string (format grep-use-package p)))))
   (seq-filter
    (lambda (l)
      (not (or (locate-library l)
               (string-equal l "emacs"))))
    (string-split (shell-command-to-string find-use-package)))))

;;; init.el ends here
