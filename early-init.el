;;; early-init.el --- Michael Mauger's Emacs early init  -*- lexical-binding: t; -*-

;; Copyright (C) 2025-2026  Michael R. Mauger

;; Author: Michael R. Mauger <michael@mauger.com>
;; Keywords: local

;; System Package Data Exchange (SPDX) -- https://spdx.github.io/spdx-spec/
;; SPDX-License-Identifier: GPL-3.0-or-later
;; SPDX-FileCopyrightText: Copyright 2025-2026  Michael R. Mauger <michael@mauger.com>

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
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; This file bootsraps Emacs based on either an `org-mode' script or
;; the tangled version of that script.
;;
;; See the file `my-config.org' in this directory for details.

;;; Code:

;; ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Enable initialization profiling
(defvar my-emacs-timestamp-messages (not (not
                                          (member-ignore-case
                                           (or (getenv "MY_EMACS_TIMESTAMP_MESSAGES") "")
                                           '( "t" "true" "y" "yes" "1" ))))
  "Should we mark lines in *Messages* with a timestamp?")

(when my-emacs-timestamp-messages
  ;; Based on https://emacs.stackexchange.com/questions/32150/how-to-add-a-timestamp-to-each-entry-in-emacs-messages-buffer
  ;; and https://emacs.stackexchange.com/questions/19233/how-to-manipulate-argument-list-in-nadvice-el
  ;; but rewritten to use :filter-args to reduce recalculation and follow Stefan's recommendation
  (defvar my-last-message-string ""
    "The last message text.")

  (defvar my-last-message-timestamp ""
    "The last message timestamp.")

  (defun my-message-add-timestamp (orig-message &optional format-string &rest args)
    "Prepend timestamp to each message in message buffer.

FORMAT-STRING and ARGS are used to generate the message text.  If this
is a new message, prepend the timestamp."
    (if (or (not format-string)
            (string-empty-p format-string))
        (apply orig-message format-string args)
      (let ((curr-message-string (apply #'format format-string args)))
        (unless (string-equal curr-message-string my-last-message-string)
          (setq my-last-message-string      curr-message-string
                ;; my-last-message-timestamp   (format-time-string "[%b%d %-I:%M:%S.%3N%#p] ")
                my-last-message-timestamp   (format-time-string "[%F %T.%3N] ")
                ))
        (funcall orig-message "%s%s" my-last-message-timestamp my-last-message-string))))
  (advice-add 'message :around 'my-message-add-timestamp)

  (message "\N{Clock Face Ten Oclock} Timestamp Messages")
  ;; (advice-remove 'message 'my-message-add-timestamp)
  )

;; ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Enable debugging during boot if requested
(when-let* ((my-emacs-debug-init (getenv "MY_EMACS_DEBUG_INIT"))
            ( (member-ignore-case my-emacs-debug-init
                                  '("t" "true" "y" "yes" "1")) ))
  (setq-default debug-on-error t
                debug-on-quit t
                backtrace-on-redisplay-error t
                use-package-verbose t
                use-package-expand-minimally nil
                use-package-compute-statistics t)
  (message "\N{Eyes} Debug-Init Enabled"))

;; Make sure we don't loose any messages
(setopt messages-buffer-max-lines t
        native-comp-async-report-warnings-errors 'silent)

;; ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Watch configuration changes of variable

(when-let* ((my-emacs-watch (getenv "MY_EMACS_WATCH"))
            (watch-var      (intern-soft my-emacs-watch)))
  (unless (and watch-var
               (boundp watch-var))
    (let ((source-file (symbol-file watch-var 'defvar)))
      (if source-file
          (load-file source-file)
        (message "\N{Eyeglasses} Watch cannot find `%s'" my-emacs-watch)))
    (setq watch-var (intern-soft my-emacs-watch)))
  (when watch-var
    (require 'backtrace)
    (message "\N{Eyeglasses} Watching %s" watch-var)
    (add-variable-watcher watch-var
                          (lambda (symbol newval operation where)
                            (message "\N{Eyeglasses} %S %S %S %S" symbol newval operation where)
                            (mapc
                             (apply-partially #'message "\N{Eyeglasses} > %s")
                             (cddr
                              (cddr
                               (string-lines (backtrace-to-string)))))))))

;; ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Hide frames until they are setup
(push '(visibility . nil) default-frame-alist)
(add-hook 'after-make-frame-functions #'make-frame-visible)

;; ;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Initialize package system

;; Assume nothing was previously installed so that our init will
;; explicitly install each of them

(require 'package)
(require 'url-http)

;; Add MELPA archives to the package search. Treat the `melpa-stable' as
;; the preferred archive and the latest `melpa' archive as the "dev"
;; resource.  And make sure all archive exist and are available.
(defconst my-package-archive-available-timeout-seconds 5
  "Number of seconds to wait for an HTTP response from a package archive.
If it responds quicker, then either it is available, or the site
generated an HTTP error.")

(defun my-package-archive-available-p (archive)
  "Is package ARCHIVE available?
Limit the request to `my-package-archive-available-timeout-seconds'
seconds before giving up.  If the URL in the archive specification is
incorrect or unavailable, print a clear message in the `*Messages*'
buffer and exclude it from the package archive list."
  (let* ((name (car archive))
         (url  (cdr archive)))
    (condition-case err
        (with-timeout
            (my-package-archive-available-timeout-seconds
             (error "Exceeded fetch timeout"))
          (let ((url-show-status nil))
            (url-http-file-exists-p url)))
      (error
       (message "\N{Heavy Exclamation Mark Symbol} Package Archive `%s' (%s) is unavailable -- %s."
                name url err)
       nil))))

(setopt package-archives
        (delete-dups
         (seq-filter #'my-package-archive-available-p
                     (append package-archives
                             '(("melpa-dev" . "https://melpa.org/packages/")              ; usually melpa
                               ("melpa"     . "https://stable.melpa.org/packages/"))))))  ; usually melpa-stable

;; Favor ELPA (gnu and nongnu) over both and MELPA (stable) and (dev)
;; archive.  Include the archive in the list only if it is available
;; in `package-archives'.
(setopt package-archive-priorities
        (seq-filter
         (lambda (priority)
           (alist-get (car priority) package-archives
                      nil nil #'string-equal))
         '(("gnu"        . 100)
           ("nongnu"     .  80)
           ("melpa"      .  20)
           ("melpa-dev"  .  10))))

;; Do not restore existing packages--start fresh
(setopt package-enable-at-startup nil
        package-selected-packages nil
        package-vc-selected-packages nil)

(provide 'early-init)
;;; early-init.el ends here
