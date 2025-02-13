;;; home-config.el --- my Emacs initialization for HOME  -*- lexical-binding: t -*-

;; Copyright (C) 2017-2024 Free Software Foundation, Inc.

;; Author: Michael R. Mauger <michael@mauger.com>
;; Keywords: local

;; This file is NOT part of GNU Emacs.

;; GNU Emacs is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; GNU Emacs is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with GNU Emacs.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; My Emacs initialization for

;;   ##\   ##\
;;   ## |  ## |
;;   ## |  ## | ######\  ######\####\   ######\
;;   ######## |##  __##\ ##  _##  _##\ ##  __##\
;;   ##  __## |## /  ## |## / ## / ## |######## |
;;   ## |  ## |## |  ## |## | ## | ## |##   ____|
;;   ## |  ## |\######  |## | ## | ## |\#######\
;;   \__|  \__| \______/ \__| \__| \__| \_______|

;; figlet -f my-config/my-config.flf Home

;;          /   /
;;     __  __  __/
;;        /   /
;;   __  __  __/
;;    __/ __/

;;; Code:

(my-get-location)
(setq my-default-domain "")

(setq-default sql-input-ring-file-name
	      (locate-user-emacs-file "sql-history"))

(defun my-mode-hierarchy (mode)
  "List modes in the hierarchy from MODE."
  (let (mode-list)
    (while mode
      (push mode mode-list)
      (setq mode (plist-get (symbol-plist mode) 'derived-mode-parent)))
    (nreverse mode-list)))

;;{{ Load up my edits

;;; ShElisp
(push "~/Projects/elpa/packages/shelisp/"  load-path)
(load-file "~/Projects/elpa/packages/shelisp/shelisp.el")
(mapc
 (lambda (h) (add-hook h #'shelisp-mode))
 '(shell-mode-hook
   term-mode-hook
   vterm-mode-hook))
(with-eval-after-load 'diminish
  (diminish 'shelisp-mode " ⟬☯⟭"))

;;; GreenBar
(push "~/Projects/elpa/packages/greenbar/" load-path)
(load-file "~/Projects/elpa/packages/greenbar/greenbar.el")
(mapc
 (lambda (h) (add-hook h #'greenbar-mode))
 '(comint-mode-hook))

;;}}

(my-require 'my-email)

(sql-add-postgres-connections)

(provide 'home-config)
;;; home-config.el ends here
