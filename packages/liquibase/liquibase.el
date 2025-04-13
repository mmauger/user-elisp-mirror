;;; liquibase.el --- Liquibase SQL formatted files   -*- lexical-binding: t; -*-

;; Copyright (C) 2023-2025  Michael R. Mauger

;; Author: Michael R. Mauger <michael@mauger.com>
;; Maintainer: Michael R. Mauger <michael@mauger.com>
;; Package-Type: simple
;; Package-Requires: ((emacs "27.1"))
;; Keywords: languages, tools
;; Version: 1.0

;; SPDX-License-Identifier: GPL-3.0-or-later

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

;; In a SQL buffer highlight Liquibase changesets

;;; Code:

(require 'sql)

(defgroup liquibase nil
  "Liquibase SQL formatted file."
  :group 'languages
  :group 'tools
  :group 'SQL
  :prefix "liquibase-")

(defun liquibase-buffer-p (&optional buf)
  "Is BUF a Liquibase SQL formatted file?"
  (with-current-buffer (or buf (current-buffer))
    (and
     (derived-mode-p 'sql-mode)
     (save-excursion
       (save-restriction
         (widen)
         (goto-char (point-min))
         (looking-at (rx bol (0+ blank) "--"
                         (0+ blank) "liquibase"
                         (1+ blank) "formatted"
                         (1+ blank) "sql"
                         eow)))))))

;; Font lock matching for iquibase changesets

(defface liquibase-changelog
  '((((background light))
     :overline "gray10" :background "DarkSlateGray4" :weight bold :extend t :inherit variable-pitch)
    (((background dark))
     :overline "gray90" :background "DarkSlateGray1" :weight bold :extend t :inherit variable-pitch))
  "Liquibase ChangeLog magic string."
  :group 'liquibase)

(defface liquibase-changeset
  '((((background light))
     :overline "gray10" :background "DarkSlateGray1" :extend t :inherit variable-pitch)
    (((background dark))
     :overline "gray90" :background "DarkSlateGray4" :extend t :inherit variable-pitch))
  "Liquibase ChangeSet header."
  :group 'liquibase)

(defface liquibase-changeset-name
  '((t (:weight bold :inverse-video t :inherit liquibase-changeset)))
  "Liquibase ChangeSet name."
  :group 'liquibase)

(defface liquibase-changeset-always
  '((t (:weight bold :foreground "dark red" :inherit liquibase-changeset)))
  "Liquibase ChangeSet runAlways."
  :group 'liquibase)

(defface liquibase-changeset-on-change
  '((t (:foreground "dark blue" :inherit liquibase-changeset)))
  "Liquibase ChangeSet runOnChange."
  :group 'liquibase)

(defun liquibase-add-font-lock-keywords ()
  "Add Liquibase changeset highlighting."
  (sql-add-product-keywords
   sql-product
   (list
    (list
     (rx bol (0+ blank) "--"
         (0+ blank) "liquibase"
         (1+ blank) "formatted"
         (1+ blank) "sql"
         (0+ any)
         eol)
     'liquibase-changelog)
    (list
     (rx-let ((colon (seq (0+ blank) ?: (0+ blank)))
              (name  (seq symbol-start (1+ (or (syntax word) (syntax symbol))) symbol-end))
              (value (or (seq ?\" (* (not ?\")) ?\")
                         (+? (not ?\s)))))
       (rx
        bol (0+ blank) "--" (0+ blank) "changeset" (1+ blank)
        (group (? name colon) value)       ; changeset name
        (0+
         (seq (1+ blank)               ; sequence of name:value pairs but
              symbol-start             ;    call out runAlways and runOnChange
              (or
               (group (seq "runAlways" colon value))
               (group (seq "runOnChange" colon value))
               (seq name colon value))))
        (opt (seq blank (0+ nonl)))    ; optional garbage
        eol))
     '(0 liquibase-changeset) t)
     '(1 liquibase-changeset-name t)
     '(2 liquibase-changeset-always t t)
     '(3 liquibase-changeset-on-change t t))))

;; Imenu entries for Liquibase changesets

(defun liquibase-add-imenu-generic-expression ()
  "Add entries to the `imenu-generic-expression' for Liquibase navigation."
  (add-to-list 'imenu-generic-expression
               `("Liquibase ChangeSet"
                 ,(rx bol (0+ blank) "--" (0+ blank) "changeset" (1+ blank)
                      (group (? (1+ (not blank)) (0+ blank) ":")
                             (0+ blank) (1+ (not blank))))
                 1)
               t))

;; Liquibase auto-insert rules

(defcustom liquibase-file-template '("--liquibase formatted sql")
  "File header to identify a Liquibase SQL formatted file."
  :type 'sexp
  :group 'liquibase)

(defcustom liquibase-changeset-line-template
  '("--changeset "
    user-login-name ":"
    (file-name-sans-extension (file-name-nondirectory (buffer-file-name))))
  "Liquibase changeset `skeleton-insert' SKELETON template line.
This defines only the changeset header line.  The default merely formats
the line and prompts for the identification tokens."
  :type 'sexp
  :group 'liquibase)

(defcustom liquibase-changeset-body-template '(_)
  "Liquibase changeset body `skeleton-insert' SKELETON template."
  :type 'sexp
  :group 'liquibase)

(define-auto-insert
  'sql-mode
  `(nil  ;; Liquibase SQL formatted file
    liquibase-file-template ?\n
    ,@liquibase-changeset-line-template ?\n
    ,@liquibase-changeset-body-template ?\n))

(defun liquibase-insert-changeset ()
  "Insert a Liquibase changeset for a SQL formatted file."
  (interactive)
  (skeleton-insert
   (append '(nil)
           liquibase-changeset-line-template '(?\n)
           liquibase-changeset-body-template '(?\n))))

;; Liquibase changeset object detection

(defun liquibase-bounds-of-changeset-at-point ()
  "Return the start and end points of a Liquibase ChangeSet at the current point."
  (when (liquibase-buffer-p)
    (save-excursion
      (let* ((re (rx bol "--" (0+ blank) "changeset" blank))
             (st (re-search-backward re nil t)))
        (if st
            (cons st
                  (or (progn
                        (goto-char st)
                        (forward-line)
                        (when (re-search-forward re nil t)
                          (1- (match-beginning 0))))
                      (point-max)))
          nil)))))

(put 'changeset 'bounds-of-thing-at-point
     #'liquibase-bounds-of-changeset-at-point)

;;;###autoload
(defun liquibase-mark-changeset ()
  "Position poind at start of, and mark at end of a changeset."
  (interactive)
  (when-let* ((bnd (bounds-of-thing-at-point 'changeset)))
    (push-mark (cdr bnd) t t)
    (goto-char (car bnd))))

;;;###autoload
(defun liquibase-narrow-to-changeset ()
  "Narrow to the current changeset."
  (interactive)
  (when-let* ((bnd (bounds-of-thing-at-point 'changeset)))
    (narrow-to-region (car bnd) (cdr bnd))))

;; Allow editing of Liquibase files

(defun liquibase-setup-buffer ()
  "Configure buffer if it is a Liquibase SQL script."
  (when (liquibase-buffer-p)
    (liquibase-add-font-lock-keywords)
    (liquibase-add-imenu-generic-expression)
    (define-key sql-mode-map [?\C-c ?i ?C] #'liquibase-insert-changeset)
    (define-key narrow-map [?C] #'liquibase-narrow-to-changeset)))

;;;###autoload
(define-minor-mode liquibase-mode
  "Highlight and generate Liquibase SQL formatted file."
  :lighter " Lq"
  :init-value nil
  :group 'liquibase
  (if liquibase-mode
      (if (derived-mode-p 'sql-mode)
          (add-hook 'sql-mode-hook #'liquibase-setup-buffer)
        (error "`liquibase-mode' can only be used in `sql-mode'"))
    (remove-hook 'sql-mode-hook #'liquibase-setup-buffer)))

(provide 'liquibase)
;;; liquibase.el ends here
