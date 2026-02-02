#! /usr/bin/env bash
## install.sh --- Install user-elisp files     -*- lexical-binding: t; -*-

# Copyright (C) 2024-2025 Michael R. Mauger

# Author: Michael R. Mauger <michael@mauger.com>
# Keywords: initialization, literate-programming

# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: Copyright 2024-2025  Michael R. Mauger <michael@mauger.com>

# This file is NOT part of GNU Emacs.
#
# This program is free software; you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or (at
# your option) any later version.
#
# This program is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
# General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <http://www.gnu.org/licenses/>.

## Commentary:

# Install user-elisp/ files

## Code:

set -eu -o pipefail

PROG="$( basename "$0" )"
PDIR="$( cd "$( dirname "$0" )" && pwd )"

DO_FORCE=false
DO_TANGLE=true
DO_WEAVE=false

if type -p emacs &>/dev/null; then
    HAS_EMACS=true
else
    HAS_EMACS=false
fi

while (( $# > 0 )) && [[ $1 == -*  ]] ; do
    case $1 in
        --force | -f)
            DO_RESTART=true
            shift
            ;;
        --tangle | -t)
            DO_TANGLE=true
            shift
            ;;
        --no-tangle | +t)
            DO_TANGLE=false
            shift
            ;;
        --weave | -w)
            DO_WEAVE=true
            shift
            ;;
        --no-weave | +w)
            DO_WEAVE=false
            shift
            ;;
	--help | -h)
	    cat >&2 <<-ENDHELP
		usage: ${PROG} [OPTIONS]
		    Installs init files in this repository
		options:
		    -f or --force:
		        Link installed files to their source regardless of whether they exist
		        or not.
		    -t or --tangle (default)
		        Generate Elisp code from ORG files.
		    +t or --no-tangle
		        Do not generate Elisp code from ORG files.
		    -w or --weave:
		        Generate PDF documentation of ORG files.
		    +w or --no-weave: (default)
		        Do not generate PDF documentation of ORG files.
		ENDHELP
	    exit 2
	    ;;
        *)
            echo >&2 "${PROG}: unrecognized option \"$1\""
            exit 1
            ;;
    esac
done
if (( $# > 0 )); then
    echo >&2 "${PROG}: unrecognized argument(s) \"$@\""
    exit 1
fi

# Batch tangle files the core my-*.org files

tangle-core () { # myorg
    local ORG=$1

    EL="${ORG//.org/.el}"
    echo; echo '===[' "${ORG##*/}" ']==='
    emacs --batch \
          --directory ../user-elisp/ \
          --load org \
          --load ob-lob \
          --eval '(setq org-src-preserve-indentation nil)' \
          --eval '(setq org-confirm-babel-evaluate nil)' \
          --eval '(org-babel-lob-ingest (locate-library "my-library-of-babel.org"))' \
          "${ORG}" \
          --eval "(org-babel-tangle nil \"${EL}\" "'"\\`\\(?:e\\(?:\\(?:macs-\\)?lisp\\)\\)\\'"'\")"
    echo
    emacs --batch \
          "${EL}" \
          --eval "(check-parens)"
    echo
}

weave-core () { # myorg
    local ORG=$1

    PDF="${ORG//.org/.pdf}"
    echo; echo '===[' "${PDF##*/}" ']==='
    emacs --batch \
          --directory ../user-elisp/ \
          --load org \
          --load ob-lob \
          --eval "(defalias 'my-require 'require)" \
          --load my-org-weave \
          --eval '(setq org-src-preserve-indentation nil)' \
          --eval '(setq org-confirm-babel-evaluate nil)' \
          --eval '(org-babel-lob-ingest (locate-library "my-library-of-babel.org"))' \
          "${ORG}" \
          --eval "(my-org-publish-to-pdf \"${ORG}\" \"docs\")"
    echo
}

# Link elisp init files to EMACS_CONFIG folder

function link-file { # path/name [dst-root]
    local PATHFILE=$1
    local DSTROOT=${2:-${HOME}}
    local SRC="${PDIR}/${PATHFILE}"
    local DST="${DSTROOT}/${PATHFILE}"

    echo; echo '===[' "${SRC}" ']==='

    if [[ -e ${SRC} ]]; then
        if [[ -L ${DST} ]]; then
            if [[ -e ${DST} ]]; then
                if ! [[ ${SRC} -ef ${DST} ]]; then
                    echo >&2 "${PROG}: ${DST} is a link but to a different file"
                    ls -lA "${DST}" || true
                    ( diff --ignore-all-space "${SRC}" "${DST}" | diffstat -s ) || true

                    if ${DO_FORCE}; then
                        ln --symbolic --backup --verbose "${SRC}" "${DST}"
                    fi

                else
                    # file is already linked; do nothing unless --force
                    if ${DO_FORCE}; then
                        ln --symbolic --backup --verbose "${SRC}" "${DST}"
                    fi
                fi

            else
                # the file is linked but the file it is linked to doesn't exist
                ln --symbolic --backup --verbose "${SRC}" "${DST}"
            fi

        elif [[ -e ${DST} ]]; then
            echo >&2 "${PROG}: ${DST} is not a link"
            ls -lA "${DST}" || true
            ( diff --ignore-all-space "${SRC}" "${DST}" | diffstat -s ) || true

            if ${DO_FORCE}; then
                ln --symbolic --backup --verbose "${SRC}" "${DST}"
            fi

       else
            ln --symbolic --verbose "${SRC}" "${DST}"
        fi
    fi
}

## ########################################

## Tangle .org files
if ${HAS_EMACS} && ${DO_TANGLE}; then
    echo; echo '###[' 'Tangle' ']###'
    cd "${PDIR}"
    for MYORG in my-*.org; do
        if [[ ${MYORG} != 'my-library-of-babel.org' ]]; then
            tangle-core "${MYORG}"
        fi
    done
fi

## Weave .org files
if ${HAS_EMACS} && ${DO_WEAVE}; then
    echo; echo '###[' 'Weave' ']###'
    cd "${PDIR}"
    for ORG in *.org; do
        weave-core "${ORG}"
    done
fi

## Link init/early-init.el

cd "${PDIR}"
EMACS_CONFIG="${HOME}/.config/emacs"
if ! [[ -d ${EMACS_CONFIG} ]] && [[ -d "${HOME}/.emacs.d" ]]; then
    EMACS_CONFIG="${HOME}/.emacs.d"
    echo >&2 "${PROG}: Emacs home is in ${EMACS_CONFIG}"
fi
mkdir --parents --verbose "${EMACS_CONFIG}"

PKGS=( {,early-}init.el )

for FILE in "${PKGS[@]}"; do
    link-file "${FILE}" "${EMACS_CONFIG}"
done

#
