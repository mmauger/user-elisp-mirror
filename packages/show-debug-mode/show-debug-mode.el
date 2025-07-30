;;; show-debug-mode.el --- Show debug-on-error/quit settings  -*- lexical-binding: t; -*-

;; Copyright (C) 2025  Michael R. Mauger

;; Author: Michael R. Mauger <michael@mauger.com>
;; Maintainer: Michael R. Mauger <michael@mauger.com>
;; Package-Type: simple
;; Package-Requires: ((emacs "27.1"))
;; Keywords: lisp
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

;; When enabled, this mode displays a lighter on the mode-line that
;; indicates the settings of the `debug-on-error' and `debug-on-quit'
;; flags.  Although this is defined as a minor mode, it does not
;; include its lighter in the minor mode portion of the mode-line; it
;; adds a lighter after the other mode lighters.  It is also defined
;; as a global minor mode, but does not have buffer-local components,
;; so there is only one setting for all windows/buffers.

;;; Code:

(defgroup show-debug-mode nil
  "Customize group for the Debug Mode indicators."
  :tag "Debug Mode"
  :group 'lisp)

;;;###autoload
(define-minor-mode show-debug-mode
  "Display `debug-on-error' and `debug-on-quit'.

This command applies to all frames that exist and frames to be
created in the future.

This is a global minor mode.  If called interactively, cycle the debug
flags."
  :global t
  :init-value nil
  :lighter nil

  (let ((entry '(show-debug-mode (:eval (show-debug-mode-line-lighter)))))
    (if show-debug-mode
        (add-to-list 'mode-line-modes entry 'append)
      (set mode-line-modes (assq-delete-all (car entry) mode-line-modes)))))

(defun show-debug-mode-toggle-debug ()
  "Cycles the `debug-on-error' and `debug-on-quit' flags.

The cycle is as follows:

  `debug-on-error'   nil ⟶  t  ⟶ nil ⟶  t  ⟶ nil
  `debug-on-quit'    nil ⟶  t  ⟶  t  ⟶ nil ⟶ nil"
  (interactive)
  (when show-debug-mode
    (let* ((NONE   '(nil . nil))
           (ERROR  '(t . nil))
           (QUIT   '(nil . t))
           (BOTH   '(t . t))
           (cycle  (list NONE ERROR QUIT BOTH NONE))
           (this   (cons (not (not debug-on-error))
                         (not (not debug-on-quit))))
           (next   (or (cadr (member this cycle))
                       NONE)))
      (setq-default debug-on-error  (car next)
                    debug-on-quit   (cdr next)))))

(defcustom show-debug-mode-hide-disabled nil
  "If non-nil, make the lighter an empty string.
Otherwise, use the theme specified by `show-debug-mode-lighter-theme'."
  :group 'show-debug-mode
  :type 'boolean)

(defcustom show-debug-mode-lighter-theme-alist
  '( (square   "\N{White Square}\N{White Square}"
               "\N{White Square}\N{Black Square}"
               "\N{Black Square}\N{White Square}"
               "\N{Black Square}\N{Black Square}")

     (circle   "\N{White Circle}\N{White Circle}"
               "\N{White Circle}\N{Black Circle}"
               "\N{Black Circle}\N{White Circle}"
               "\N{Black Circle}\N{Black Circle}")

     (flag     "\N{White Flag}\N{White Flag}"
               "\N{White Flag}\N{Black Flag}"
               "\N{Black Flag}\N{White Flag}"
               "\N{Black Flag}\N{Black Flag}")

     (domino-v "\N{Domino Tile Vertical-00-00}"
               "\N{Domino Tile Vertical-00-01}"
               "\N{Domino Tile Vertical-01-00}"
               "\N{Domino Tile Vertical-01-01}")

     (domino-h "\N{Domino Tile Horizontal-00-00}"
               "\N{Domino Tile Horizontal-00-01}"
               "\N{Domino Tile Horizontal-01-00}"
               "\N{Domino Tile Horizontal-01-01}")

     (letter   "\N{Circled Latin Small Letter e}\N{Circled Latin Small Letter q}"
               "\N{Circled Latin Small Letter e}\N{Negative Circled Latin Capital Letter Q}"
               "\N{Negative Circled Latin Capital Letter E}\N{Circled Latin Small Letter q}"
               "\N{Negative Circled Latin Capital Letter E}\N{Negative Circled Latin Capital Letter Q}") )
  "An alist of themes for the debug lighters that appear on the mode line.
The key of each alist entry is a symbol that identifies the theme, and
the value is four strings which represent the lighter strings in the
following order:

    |      |Debug |Debug |
    |      | On   | On   |
    |Index |Error | Quit |
    +------+------+------+
    |  0   | nil  | nil  |
    |  1   | nil  |  t   |
    |  2   |  t   | nil  |
    |  3   |  t   |  t   |"
  :group 'show-debug-mode
  :type '(alist :key-type symbol
                :value-type (list string string string string)))

(defcustom show-debug-mode-lighter-theme (caar show-debug-mode-lighter-theme-alist)
  "The key of the lighter set from `show-debug-mode-lighter-theme-alist'."
  :group 'show-debug-mode
  :type (cons 'choice
              (mapcar
               (lambda (l) `(const :tag ,(format "%s (%s)" (nth 0 l) (nth 2 l)) ,(nth 0 l)))
               show-debug-mode-lighter-theme-alist)))

(defconst show-debug-mode-settings-menu
  (let ((menu (make-sparse-keymap
               (format "%s \N{En Dash} Debug Mode"
                       (nth (if show-debug-mode-hide-disabled 2 1)
                            (assoc show-debug-mode-lighter-theme
                                   show-debug-mode-lighter-theme-alist))))))
    ;; reverse order of menu items
    (define-key menu [toggle-debug-on-quit]
                '( menu-item "Enter Debugger on Quit/C-g" toggle-debug-on-quit
                   :help "Enter the debugger on quit (C-g)."
                   :button (:toggle . (bound-and-true-p debug-on-quit))))
    (define-key menu [toggle-debug-on-error]
                '( menu-item "Enter Debugger on Error" toggle-debug-on-error
                   :help "Enable the debugger on an error."
                   :button (:toggle . (bound-and-true-p debug-on-error))))
    (define-key menu [show-debug-mode]
                '( menu-item "Toggle Show Debug Mode" show-debug-mode
                   :help "Enable display of Debug-on-* state."
                   :button (:toggle . show-debug-mode)))
    menu)
  "Mode line menu to control the `debug-on-*' flags.")

(defconst show-debug-mode-mouse-menu
  (let ((menu (make-sparse-keymap)))
    (define-key menu [down-mouse-3]
                #'show-debug-mode-toggle-debug)
    (define-key menu [mouse-2]
                (lambda () (interactive)
                  (describe-function 'show-debug-mode)))
    (define-key menu [down-mouse-1]
                show-debug-mode-settings-menu)
    menu)
  "Mouse actions for `show-debug-mode' mode line indicators.")

(defconst show-debug-mode-menu
  (let ((menu (make-sparse-keymap)))
    (define-key menu [header-line]  show-debug-mode-mouse-menu)
    (define-key menu [mode-line]    show-debug-mode-mouse-menu)
    menu)
  "Mode line/Header line menus for `show-debug-mode' indicators.")

(defun show-debug-mode-line-lighter ()
  "Generate `show-debug-mode' lighter when debug-on-* flags are enabled.
But only display the lighter in the selected window."
  (when (mode-line-window-selected-p)
    (let* ((index (+ (if debug-on-error 2 0)
                     (if debug-on-quit  1 0)))
           (face  (nth index '(nil warning warning error)))
           (descr (nth index '("No Debug Enabled"
                               "Debug On Quit"
                               "Debug On Error"
                               "Debug On Error or Quit"))))
      (when-let* ((not-hidden (not (and (zerop index)
                                        show-debug-mode-hide-disabled)))
                  (lighters   (cdr (or (assq show-debug-mode-lighter-theme
                                             show-debug-mode-lighter-theme-alist)
                                       (car show-debug-mode-lighter-theme-alist)))))
        (concat
         "\s"
         (propertize (nth index lighters)
                     'face face
                     'help-echo (concat descr "\n"
                                        "\\`mouse-1': Set Debug-on-* flags\n"
                                        "\\`mouse-2': Describe debug mode\n"
                                        "\\`mouse-3': Cycle debug mode.")
                     'mouse-face 'mode-line-highlight
                     'local-map show-debug-mode-menu)
         "\s")))))

(provide 'show-debug-mode)
;;; show-debug-mode.el ends here
