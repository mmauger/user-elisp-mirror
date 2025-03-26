;;; default-config.el --- Example of location-specific Emacs initialization  -*- lexical-binding: t -*-

;; Copyright (C) 2017-2025 Free Software Foundation, Inc.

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

;;       ##\            ######\                     ##\   ##\
;;       ## |          ##  __##\                    ## |  ## |
;;  ####### | ######\  ## /  \__|######\  ##\   ##\ ## |######\
;; ##  __## |##  __##\ ####\     \____##\ ## |  ## |## |\_##  _|
;; ## /  ## |######## |##  _|    ####### |## |  ## |## |  ## |
;; ## |  ## |##   ____|## |     ##  __## |## |  ## |## |  ## |##\
;; \####### |\#######\ ## |     \####### |\######  |## |  \####  |
;;  \_______| \_______|\__|      \_______| \______/ \__|   \____/

;; figlet -f ../private-elisp/figlet-banner.flf default

;;; Code:

(my-get-location)
(setq my-default-domain "")

(provide 'default-config)
;;; default-config.el ends here
