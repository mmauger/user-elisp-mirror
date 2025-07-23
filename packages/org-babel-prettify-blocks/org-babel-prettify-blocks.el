;;; org-babel-prettify-blocks.el --- Prettify Org BEGIN/END blocks  -*- lexical-binding: t; -*-

;; Copyright (C) 2024  Michael R. Mauger

;; Author: Michael R. Mauger <michael@mauger.com>
;; Maintainer: Michael R. Mauger <michael@mauger.com>
;; Package-Type: simple
;; Package-Requires: ((emacs "27.1"))
;; Keywords: convenience, text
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

;; Based on code found:
;;  - https://github.com/zzamboni/dot-emacs/blob/master/init.org#beautifying-org-mode
;;  - https://pank.eu/blog/pretty-babel-src-blocks.html
;; with some local tweaks

;;; Code:

(require 'org)

(defvar-local rasmus/org-at-src-begin -1
  "Variable that holds whether last position was a BEGIN_SRC.")

(defvar rasmus/ob-header-symbol ?\N{Trigram For Heaven}  ;; ☰
  "Symbol used for babel headers.")

(defun rasmus/org-prettify-src--update ()
  "Format #+BEGIN_SRC lines."
  (let ((case-fold-search t)
        (re "^[ \t]*#\\+begin_src[ \t]+[^ \f\t\n\r\v]+[ \t]*")
        found)
    (save-excursion
      (goto-char (point-min))
      (while (re-search-forward re nil t)
        (goto-char (match-end 0))
        (let ((args (org-trim
                     (buffer-substring-no-properties (point)
                                                     (line-end-position)))))
          (when (org-string-nw-p args)
            (let ((new-cell (cons args rasmus/ob-header-symbol)))
              (cl-pushnew new-cell prettify-symbols-alist :test #'equal)
              (cl-pushnew new-cell found :test #'equal)))))
      (setq prettify-symbols-alist
            (cl-set-difference prettify-symbols-alist
                               (cl-set-difference
                                (cl-remove-if-not
                                 (lambda (elm)
                                   (eq (cdr elm) rasmus/ob-header-symbol))
                                 prettify-symbols-alist)
                                found :test #'equal)))
      ;; Clean up old font-lock-keywords.
      (font-lock-remove-keywords nil prettify-symbols--keywords)
      (setq prettify-symbols--keywords (prettify-symbols--make-keywords))
      (font-lock-add-keywords nil prettify-symbols--keywords)
      (while (re-search-forward re nil t)
        (font-lock-flush (line-beginning-position) (line-end-position))))))

(defun rasmus/org-prettify-src ()
  "Hide src options via `prettify-symbols-mode'.

`prettify-symbols-mode' is used because it has un-collapsing.  It may
not be efficient."
  (let* ((case-fold-search t)
         (at-src-block (save-excursion
                         (beginning-of-line)
                         (looking-at "^[ \t]*#\\+begin_src[ \t]+[^ \f\t\n\r\v]+[ \t]*"))))
    ;; Test if we moved out of a block.
    (when (or (and rasmus/org-at-src-begin
                   (not at-src-block))
              ;; File was just opened.
              (eq rasmus/org-at-src-begin -1))
      (rasmus/org-prettify-src--update))
    ;; Remove composition if at line; doesn't work properly.
    ;; (when at-src-block
    ;;   (with-silent-modifications
    ;;     (remove-text-properties (match-end 0)
    ;;                             (1+ (line-end-position))
    ;;                             '(composition))))
    (setq rasmus/org-at-src-begin at-src-block)))

  ;; This function helps to produce a single glyph out of a
  ;; string. The glyph can then be used in prettify-symbols-alist.
  ;; This function was provided by Ihor in the org-mode mailing list.
  (defun yant/str-to-glyph (str)
    "Transform string into glyph, displayed correctly."
    (let ((composition nil))
      (dolist (char (string-to-list str)
                    (nreverse (cdr composition)))
        (push char composition)
        (push '(Br . Bl) composition))))

(defun rasmus/org-prettify-symbols ()
  "Enable `prettify-symbols-mode' within org buffers'."
  (mapc (apply-partially 'add-to-list 'prettify-symbols-alist)
        (cl-reduce 'append
                   (mapcar (lambda (x) (list x (cons (upcase (car x)) (cdr x))))
                           `(("#+begin_src" . ?\N{Left Parenthesis Upper Hook}) ;; ╱ ⎛ ◤ ⎡ ➤ 🖝 ➟ ➤ ✎
                             ;; multi-character strings can be used with something like this:
                             ;; ("#+begin_src" . ,(yant/str-to-glyph "```"))
                             ("#+end_src"   . ?\N{Left Parenthesis Lower Hook}) ;; ╲ ⎝ ◣ ⎣ □ ⏹
                             ("#+header:" . ,rasmus/ob-header-symbol)
                             ("#+begin_quote" . ?\N{Left-Pointing Double Angle Quotation Mark}) ;; «
                             ("#+end_quote" . ?\N{Right-Pointing Double Angle Quotation Mark}))))) ;; »
  (turn-on-prettify-symbols-mode)
  (add-hook 'post-command-hook #'rasmus/org-prettify-src t t))

;;;###autoload
(define-minor-mode org-babel-prettify-blocks-mode
  "Highlight SRC blocks in org documents."
  :lighter nil
  :init-val nil
  (if org-babel-prettify-blocks-mode
      (if (derived-mode-p 'org-mode)
          (add-hook 'org-mode-hook #'rasmus/org-prettify-symbols)
        (error "`my-org-babel-prettify-blocks' is only useful in `org-mode'"))
    (remove-hook 'org-mode-hook #'rasmus/org-prettify-symbols))
  (font-lock-ensure))

(provide 'org-babel-prettify-blocks)
;;; org-babel-prettify-blocks.el ends here
