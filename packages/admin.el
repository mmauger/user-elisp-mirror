;;; admin.el --- Package construction                -*- lexical-binding: t; -*-

;; Copyright (C) 2025  Michael R. Mauger

;; Author: Michael R. Mauger <michael@mauger.com>
;; Keywords: lisp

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

;; Based on "elpa-admin.el" in ELPA repository

;;; Code:

(require 'package)

(defun spec-get (pkg-spec prop &optional default)
  (or (plist-get (cdr pkg-spec) prop) default))

(defun spec-member (pkg-spec prop)
  (plist-member (cdr pkg-spec) prop))

(defun main-file (pkg-spec)
  (or (spec-get pkg-spec :main-file)
      (let ((ldir (spec-get pkg-spec :lisp-dir)))
        (format "%s%s.el"
                (if ldir (file-name-as-directory ldir) "")
                (car pkg-spec)))))

(defun default-url (pkg) (format "%s%s.html" "https://gitlab.com/mmauger/user-elisp/packages/" pkg))
(defun default-url-re () (default-url ".*"))

(defvar temp-files)

(defun temp-file (f)
  (when (boundp 'temp-files)
    (push (if (stringp f) (expand-file-name f) f) temp-files)))

(defun alist-to-plist-args (alist)
  (mapcar (lambda (x)
            (if (and (not (consp x))
                     (or (keywordp x)
                         (not (symbolp x))
                         (memq x '(nil t))))
                x `',x))
          (apply #'nconc
                 (mapcar (lambda (pair) (list (car pair) (cdr pair))) alist))))

(defun plist-args-to-alist (plist)
  (let (alist)
    (while plist
      (let ((value (cadr plist)))
        (when value
          (cl-assert (keywordp (car plist)))
          (push (cons (car plist)
                      (if (eq 'quote (car-safe value)) (cadr value) value))
                alist)))
      (setq plist (cddr plist)))
    alist))

(defun override-version (pkg-spec orig-fun header)
  (let ((str (funcall orig-fun header)))
    (or (if (or (equal header "version")
                (and str (equal header "package-version")))
            (let ((version-map (plist-get (cdr pkg-spec) :version-map))
                  (dont-release (plist-get (cdr pkg-spec) :dont-release)))
              (or (cadr (assoc str version-map))
                  (and str dont-release
                       (string-match dont-release str)
                       (replace-match "snapshot" t t str)))))
        str)))

(defun lm-maintainers (orig-fun header &rest args)
  (if (not (equal header "maintainer"))
      (apply orig-fun header args)
    (or (apply orig-fun "package-maintainer" args)
        (apply orig-fun header args))))

(defun metadata (dir pkg-spec)
  "Return a list (SIMPLE VERSION DESCRIPTION REQ EXTRAS).
SIMPLE is non-nil if the package is simple;
VERSION is the version string of the simple package;
DESCRIPTION is the brief description of the package;
REQ is a list of requirements;
EXTRAS is an alist with additional metadata.

PKG is the name of the package and DIR is the directory where it is."
  (let* ((pkg (car pkg-spec))
         (mainfile (expand-file-name (main-file pkg-spec) dir))
         (files (directory-files dir nil "\\`dir\\'\\|\\.el\\'")))
    (setq files (delete (format "%s-pkg.el" pkg) files))
    (setq files (delete (format "%s-autoloads.el" pkg) files))
    (cond
     ((file-exists-p mainfile)
      (with-temp-buffer
	(insert-file-contents mainfile)
	(goto-char (point-min))
        (let* ((lmheader-advice
                (when (or (plist-get (cdr pkg-spec) :version-map)
                          (plist-get (cdr pkg-spec) :dont-release))
                  (apply-partially
                   #'override-version
                   pkg-spec)))
               (pkg-desc
                (unwind-protect
                    (progn
                      ;; (when lmheader-advice
                      ;;   (advice-add 'lm-header :around lmheader-advice))
                      ;; (advice-add 'lm-header-multiline
                      ;;             :around #'lm-maintainers)
                      (package-buffer-info))
                  ;; (advice-remove 'lm-header-multiline #'lm-maintainers)
                  ;; (advice-remove 'lm-header lmheader-advice)))
                  ))
               (extras (package-desc-extras pkg-desc))
               (version (package-desc-version pkg-desc))
               (keywords (lm-keywords-list))
               ;; (_ (elpaa--version-to-list version)) ; Sanity check!
               (pt (lm-header "package-type"))
               (simple (if pt (equal pt "simple") (= (length files) 1)))
               (found-url (alist-get :url extras))
               (found-keywords (alist-get :keywords extras)))

          (when (and keywords (not found-keywords))
            ;; Using an old package-buffer-info which doesn't include
            ;; keywords.  Fix it by hand.
            (push (cons :keywords keywords) extras))
          (unless found-url
            ;; Provide a good default URL.
            (push (cons :url (default-url pkg)) extras))
          (list simple
		(package-version-join version)
		(package-desc-summary pkg-desc)
                (package-desc-reqs pkg-desc)
                extras))))
     (t
      (error "Can't find main file %s file in %s" mainfile dir)))))

(defun write-pkg-file (pkg-dir name metadata &optional revision)
  (setf (alist-get :commit (nth 4 metadata))
        (or revision
            ;; FIXME: Emacs-26's `vc-git-working-revision' ignores its
            ;; arg and uses the `default-directory' to get the revision.
            ;; Similar to the kludge in `elpaa--select-revision'.
            (let ((default-directory pkg-dir))
              (vc-working-revision pkg-dir))))
  ;; FIXME: Use package-generate-description-file!
  (let ((pkg-file (expand-file-name (format "%s-pkg.el" name) pkg-dir))
	(print-level nil)
        (print-quoted t)
	(print-length nil))
    (temp-file pkg-file)
    (write-region
     (concat (format ";; Generated package description from %s.el  -*- no-byte-compile: t -*-\n"
		     name)
	     (prin1-to-string
              (pcase-let ((`(,version ,desc ,requires ,extras)
                           (cdr metadata)))
                (nconc
                 (list 'define-package
                       (format "%s" name) ;It's been a string, historically :-(
                       version
                       desc
                       (list 'quote
                             ;; Turn version lists into string form.
                             (mapcar
                              (lambda (elt)
                                (list (car elt)
                                      (package-version-join (cadr elt))))
                              requires)))
                 (alist-to-plist-args extras))))
	     "\n")
     nil
     pkg-file)))

(defun batch-generate-autoloads (&rest _)
  "Generate the <PKG>-autoloads.el for each package on the command line."
  (while command-line-args-left
    (let* ((alf (pop command-line-args-left))
           (dir (file-name-directory alf))
           (pkgname (file-name-nondirectory (directory-file-name dir))))
      (package-generate-autoloads pkgname dir))))

(defun batch-generate-description-file (&rest _)
  "(Re)build the <PKG>-pkg.el file for each package on the command line."
  (while command-line-args-left
    (let* ((file (pop command-line-args-left))
           (dir (file-name-directory file))
           (pkg (file-name-nondirectory (directory-file-name dir)))
           (pkg-spec (list pkg)))
      (write-pkg-file dir pkg (metadata dir pkg-spec)))))

(provide 'admin)
;;; admin.el ends here
