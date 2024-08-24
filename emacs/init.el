;;; init.el --- Michael Mauger's Universal Emacs Initialization  -*- lexical-binding: t; -*-

;; Copyright (C) 2017-2024  Michael R. Mauger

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
;; along with this program.  If not, see <http://www.gnu.org/licenses/>.

;;; Commentary:

;; This file bootsraps Emacs based on either an `org-mode' script or
;; the tangled version of that script.
;;
;; See the file `my-config.org' in this directory for details.

;;; Code:

(require 'org)

;; BUG FIX? From "Ihor Radchenko" <yantar92@posteo.net>
(require 'org-persist)
(defun org-persist-write:index (container _)
  "Write index CONTAINER."
  (org-persist--get-collection container)
  (unless (file-exists-p org-persist-directory)
    (condition-case nil
        (make-directory org-persist-directory 'parent)
      (t
       (warn "Failed to create org-persist storage in %s."
             org-persist-directory)
       (org-persist--check-write-access org-persist-directory))))
  (when (file-exists-p org-persist-directory)
    (let ((index-file
           (org-file-name-concat org-persist-directory org-persist-index-file)))
      (org-persist--merge-index-with-disk)
      ;; CHANGED: disable pretty-printing
      (org-persist--write-elisp-file index-file org-persist--index t nil)
      (setq org-persist--index-age
            (file-attribute-modification-time (file-attributes index-file)))
      index-file)))

;; configuration environment
(defvar my-config-env (or (getenv "MY_EMACS_CONFIG") "home")
  "My Emacs configuration environment.

There should be a `XYZ-config.el' or `XYZ-config.org' script that
configures Emacs for the \"XYZ\" enviironment.")

;; my config folder to the load path
(defvar my-init-dir-name
  (abbreviate-file-name
   (directory-file-name
   (file-name-directory
    (file-truename
     (or load-file-name (buffer-file-name))))))
  "Directory where my configuration files are located.")

;; add my init dir and subdirs to the start of the `load-path'
(setq load-path
      (let* ((save-load-path    load-path)
             (load-path         nil)
             (default-directory my-init-dir-name)
             (normal-top-level-add-subdirs-inode-list nil))

        (normal-top-level-add-subdirs-to-load-path)
        (add-to-list 'load-path my-init-dir-name)
        (mapc
         (lambda (p)
           (add-to-list 'load-path p t))
         save-load-path)
        load-path))

;; make sure our Library Of Babel has been loaded into `org-babel-library-of-babel'
(let ((org-confirm-babel-evaluate nil))
  (org-babel-lob-ingest
   (expand-file-name "my-library-of-babel.org" my-init-dir-name)))

;; load one of my init files
(defun my-load-init-file (load-name &optional load-dir)
  "Load LOAD-NAME in LOAD-DIR, a tangled ORG fle or an EL file."
  (let* ((file-name-handler-alist nil)
         (file-name (if load-dir
                        (expand-file-name load-name load-dir)
                      (locate-library load-name))))

    (unless (and file-name (file-exists-p file-name))
      (error "My initialization file cannot be found: `%s'" load-name))

    (pcase (file-name-extension file-name)
      ("org" (let ((org-confirm-babel-evaluate nil))
               (org-babel-load-file file-name)))
      (_     (load-file file-name)))))

(my-load-init-file "my-config.org")
(my-load-init-file (concat my-config-env "-config"))

;;; init.el ends here
