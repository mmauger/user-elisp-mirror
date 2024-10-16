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

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; check acceptable load suffixes
(load-file "~/Projects/emacs/lisp/jka-cmpr-hook.el")
(load-file "~/Projects/emacs/lisp/jka-compr.el")
(load-file "~/Projects/emacs/lisp/url/url-domsuf.el")

(defvar my-auto-compression-mode   nil)
(defvar my-load-file-rep-suffixes  nil)
(defvar my-jka-compr-load-suffixes nil)
(message "📜 init: auto-compression-mode=%S  load-file-rep-suffixes=%S  jka-compr-load-suffixes=%S  🥺"
         (setq my-auto-compression-mode   auto-compression-mode)
         (setq my-load-file-rep-suffixes  (seq-copy load-file-rep-suffixes))
         (setq my-jka-compr-load-suffixes (seq-copy jka-compr-load-suffixes)))

(defun my-check-load-suffixes (fn &optional loc)
  "Verify compression settings after FN (or at LOC) is loaded."
  (if (and (equal my-auto-compression-mode  auto-compression-mode)
           (equal my-load-file-rep-suffixes load-file-rep-suffixes)
           (equal my-jka-compr-load-suffixes jka-compr-load-suffixes))
      ;; nil
      (message "📜 %s: auto-compression-mode=%S  load-file-rep-suffixes=%S  jka-compr-load-suffixes=%S  ✅"
               (if fn (file-name-nondirectory fn) loc) auto-compression-mode load-file-rep-suffixes jka-compr-load-suffixes)
    (message "📜 %s: auto-compression-mode=%S%s  load-file-rep-suffixes=%S%s  jka-compr-load-suffixes=%S%s  ❌"
             (if fn (file-name-nondirectory fn) loc)
             auto-compression-mode    (if (equal my-auto-compression-mode   auto-compression-mode)   "" (format "❗[%S]" my-auto-compression-mode))
             load-file-rep-suffixes   (if (equal my-load-file-rep-suffixes  load-file-rep-suffixes)  "" (format "❗[%S]" my-load-file-rep-suffixes))
             jka-compr-load-suffixes  (if (equal my-jka-compr-load-suffixes jka-compr-load-suffixes) "" (format "❗[%S]" my-jka-compr-load-suffixes)))
    (message "⮱ loading: %s" fn)
    (auto-compression-mode my-auto-compression-mode)))
(add-hook 'after-load-functions #'my-check-load-suffixes)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(require 'org)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; look for org-persist bug
(require 'org-persist)
(defun my--seq-rfind (seq elt)
  "Recursively depth-first search for ELT in SEQ."
  (cond
   ((equal seq elt) t)
   ((not seq) nil)
   ((listp seq)
    (or (my--seq-rfind (car seq) elt)
        (my--seq-rfind (cdr seq) elt)))))

;; org-persist--write-elisp-file (file data &optional no-circular pp)
(defun my-org-check-persist (orig-func file data &rest others)
  "Advice for `org-persist--write-elisp-file'."
  (when (string-match-p "index.eld$" file)
    (message "📜 (org-persist--write-elisp-file %S %S %S)" file "…" others)
    (when (or (my--seq-rfind data '...)
              (my--seq-rfind data '\...))
      (error "❗org-persist in data: %S" data))
    (message "📜 calling %S" (if (symbolp orig-func) orig-func "(org-persist--write-elisp-file)"))
    (apply orig-func file data others)
    (message "📜 returned from %S" (if (symbolp orig-func) orig-func "(org-persist--write-elisp-file)"))
    (if (file-exists-p file)
        (let ((file-data (with-temp-buffer
                           (insert-file-contents file)
                           (goto-char (point-min))
                           (if (search-forward "..." nil t 1)
                               (buffer-substring-no-properties (point-min) (point-max))
                             nil))))
          (when file-data
            (error "❗org-persist in file: %S" file-data)))
      (error "❗org-persist missing file: %S" file))))

(advice-add #'org-persist--write-elisp-file
            :around #'my-org-check-persist)
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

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
(add-to-list 'load-path (expand-file-name my-init-dir-name))

;; make sure our Library Of Babel has been loaded into `org-babel-library-of-babel'
(require 'ob-lob)
(let ((org-confirm-babel-evaluate nil))
  (org-babel-lob-ingest
   (expand-file-name "my-library-of-babel.org" my-init-dir-name)))

;; load one of my init files
(defun my-load-file (load-name &optional load-dir)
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
(defalias 'my-load-init-file #'my-load-file)

(defun my-require (my-feature &optional force)
  "Load MY-FEATURE; generate from .org if necessary.

If FORCE is non-nil, load even if it already has been."
  (let ((file-name my-feature))
    (unless (and (not force)
                 (symbolp my-feature)
                 (memq my-feature features))
      (when (symbolp my-feature)
        (setq file-name (symbol-name my-feature)))
      (if (file-name-extension file-name)
	  (my-load-file file-name)
        (if-let ((org-file (locate-library (concat file-name ".org"))))
            (my-load-file org-file)
          (my-load-file (concat file-name ".el")))))))

(my-require "my-config")
(my-require (concat my-config-env "-config"))

;;; init.el ends here
