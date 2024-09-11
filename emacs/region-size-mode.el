;;; region-size-mode.el --- Display region size in mode line  -*- lexical-binding: t; -*-

;; Copyright (C) 2014, 2015  Michael R. Mauger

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

;; Add lighter to mode line to display region size

;;; Code:

(require 'rect)

(define-minor-mode region-size-mode
  "Toggle Region Size Mode With arg, turn Region Size mode on iff
arg is positive.  When Region Size mode is enabled, the size of
the selected region is displayed on the mode line."
  :init-value t
  :group 'region-size)

;; (defcustom region-size-use-unicode-punctuation t
;;   "When non-nil, use Unicode characters to decorate indicator in mode-line."
;;   :type 'boolean
;;   :group 'region-size)

;; (defun region-size--punct (fancy alt-str)
;;   "Return Unicode FANCY character or fallback ALT-STR."
;;   (if region-size-use-unicode-punctuation
;;       (if (eval (append '(and) (mapcar (lambda (ch) (char-displayable-p ch)) fancy)))
;;           fancy)
;;     alt-str)
;;   alt-str)

(defcustom region-size-enclose-selection
  ;; (list (region-size--punct "\N{HALFWIDTH LEFT CORNER BRACKET}"  "[")
  ;;       (region-size--punct "  "  " /")
  ;;       (region-size--punct "\N{HALFWIDTH RIGHT CORNER BRACKET}" "]"))
  (list "\N{HALFWIDTH LEFT CORNER BRACKET}"
        " /"
        "\N{HALFWIDTH RIGHT CORNER BRACKET}")
  "List of displayed selection open, separator, and close tokens."
  :type '(list string string string)
  :group 'region-size)

(defcustom region-size-enclose-rectangle-selection
  ;; (list (region-size--punct "\N{LEFT WHITE SQUARE BRACKET}"      "[[")
  ;;       (region-size--punct " \N{VECTOR OR CROSS PRODUCT} "      " x ")
  ;;       (region-size--punct "\N{RIGHT WHITE SQUARE BRACKET}"     "]]"))
  (list "\N{LEFT WHITE SQUARE BRACKET}"
        " \N{VECTOR OR CROSS PRODUCT} "
        "\N{RIGHT WHITE SQUARE BRACKET}")
  "List of displayed rectangular selection open, separator, and close tokens."
  :type '(list string string string)
  :group 'region-size)

(defface region-size-face '(( default
                              :inherit (region mode-line default)
                              :height 0.8))
  "Face for `region-size-mode'."
  :group 'region-size)

(defun region-size-mode-line ()
  "Format mode line string when a region is selected."
  (when (region-active-p)
    (let*
        ((LSE  (nth 0 region-size-enclose-selection))
         (SSE  (nth 1 region-size-enclose-selection))
         (RSE  (nth 2 region-size-enclose-selection))
         (LRT  (nth 0 region-size-enclose-rectangle-selection))
         (SRT  (nth 1 region-size-enclose-rectangle-selection))
         (RRT  (nth 2 region-size-enclose-rectangle-selection))
         (SP   "\s")

         (b    (region-beginning))
         (e    (region-end))
         (s    (- e b))
         (l    (count-lines b e))
         (c    (when rectangle-mark-mode
                 (let (bcol ecol)
                   (if (fboundp 'rectangle--pos-cols)
                       (let ((cols (rectangle--pos-cols b e)))
                         (setq bcol (car cols)
                               ecol (cdr cols)))
                     (save-excursion
                       (goto-char b)
                       (setq bcol (current-column))
                       (beginning-of-line)
                       (goto-char e)
                       (setq ecol (current-column))))
                   (abs (- bcol ecol)))))

         (ml-rect           (concat LRT "%d" SRT "%d" RRT))
         (he-rect           "Rectangle of %d line%s and %d column%s selected.")
         (ml-multi-line     (concat LSE "%d" SSE "%d" RSE))
         (he-multi-line     "%d character%s across %d line%s selected.")
         (ml-empty          (concat LSE RSE))
         (he-empty          "Active selection; nothing selected.")
         (ml-1-line         (concat LSE "%d" RSE))
         (he-1-line         "%d character%s selected.")
         ml he)

      (cl-flet ((plural (n) (if (= n 1) "" "s")))
        (cond
         (rectangle-mark-mode
          (setq ml (format ml-rect c l)
                he (format he-rect l (plural l) c (plural c))))
         ((> l 1)
          (setq ml (format ml-multi-line s l)
                he (format he-multi-line s (plural s) l (plural l))))
         ((zerop s)
          (setq ml ml-empty
                he he-empty))
         (t
          (setq ml (format ml-1-line s)
                he (format he-1-line s (plural s))))))

      (concat SP (propertize ml 'face 'region-size-face 'help-echo he) SP))))

(setq-default mode-line-position
              (append
               (assq-delete-all 'region-size-mode
                                (default-value 'mode-line-position))
               '((region-size-mode
                  (:eval (region-size-mode-line))))))

(provide 'region-size-mode)
;;; region-size-mode.el ends here
