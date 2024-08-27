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

(defcustom region-size-use-unicode-punctuation t
  "When non-nil, use Unicode characters to decorate indicator in mode-line.")

(defun region-size--punct (fancy alt-str)
  "Return Unicode FANCY character or fallback ALT-STR."
  (if region-size-use-unicode-punctuation
      (if (char-displayable-p (string-to-char fancy))
          fancy)
    alt-str)
  alt-str)

(defface region-size-face '((default :inherit (region mode-line default)
                                        :height 0.8))
  "Face for `region-size-mode'."
  :group 'region-size)

(defun region-size-mode-line ()
  "Format mode line string when a region is selected."
  (when (region-active-p)
    (let*
        ((LBR  (region-size--punct "\N{HALFWIDTH LEFT CORNER BRACKET}"  "["))
         (RBR  (region-size--punct "\N{HALFWIDTH RIGHT CORNER BRACKET}" "]"))
         (LSQ  (region-size--punct "\N{LEFT WHITE SQUARE BRACKET}"      "[["))
         (RSQ  (region-size--punct "\N{RIGHT WHITE SQUARE BRACKET}"     "]]"))
         (DOT  (region-size--punct "\N{VECTOR OR CROSS PRODUCT}"        "x"))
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

         (ml-rect           (concat LSQ "%d" DOT "%d" RSQ))
         (ml-multi-line     (concat LBR "%d  %d" RBR))
         (ml-empty          (concat LBR RBR))
         (ml-1-line         (concat LBR "%d" RBR)))
      (concat SP
              (propertize
               (if rectangle-mark-mode
                   (format ml-rect c l)
                 (cond
                  ((> l 1)
                   (format ml-multi-line s l))
                  ((zerop s)
                   ml-empty)
                  (t
                   (format ml-1-line s))))
               'face 'region-size-face)
              SP))))

(setq-default mode-line-position
              (append
               (assq-delete-all 'region-size-mode
                                (default-value 'mode-line-position))
               '((region-size-mode
                  (:eval (region-size-mode-line))))))

(provide 'region-size-mode)
;;; region-size-mode.el ends here
