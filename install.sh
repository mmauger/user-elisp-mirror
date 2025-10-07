#! /usr/bin/env bash
set -eu -o pipefail

PROG="$( basename "$0" )"
PDIR="$( cd "$( dirname "$0" )" && pwd )"

DO_FORCE=false
if (( $# > 0 )) && [[ $1 == --help || $1 == -h ]]; then
    cat >&2 <<-ENDHELP
	usage: ${PROG} [-f | --force]
	    Installs init files in this repository
	options:
	    -f or --force:
	        Link installed files to their source regardless of whether they exist
	        or not.
	ENDHELP
    exit 2
elif (( $# == 1 )); then
    if [[ $1 == --force || $1 == -f ]]; then
        DO_FORCE=true
    else
        echo >&2 "${PROG}: Unrecognized option -- $*"
        exit 1
    fi
elif (( $# > 1 )); then
    echo >&2 "${PROG}: Only one option can be specified -- $*"
    exit 1
fi

# Batch tangle files the core my-*.org files

tangle-core () { # myorg
    local ORG=$1

    EL="${ORG//.org/.el}"
    echo; echo '===[' "${ORG##*/}" ']==='
    emacs --batch \
          --load org \
          --load ob-lob \
          --eval '(setq org-src-preserve-indentation nil)' \
          --eval '(setq org-confirm-babel-evaluate nil)' \
          --eval '(org-babel-lob-ingest "../user-elisp/my-library-of-babel.org")' \
          "${ORG}" \
          --eval "(org-babel-tangle nil \"${EL}\" "'"\\`\\(?:e\\(?:\\(?:macs-\\)?lisp\\)\\)\\'"'\")"
    echo
}

# Batch compile our personal packages

compile-package () { # pkg
    local P=$1
    local PKGEL="${P}/${P}.el"

    echo; echo '===[' "${P}" ']==='

    # Remove previous artifacts
    [[ -e ${P}/${P}-autoloads.el ]] && rm -f "${P}/${P}-autoloads.el" || :
    [[ -e ${P}/${P}-pkg.el ]]       && rm -f "${P}/${P}-pkg.el" || :
    [[ -e ${P}/${P}.elc ]]          && rm -f "${P}/${P}.elc" || :

    # Byte Compile the package
    emacs --batch \
          --eval "(setq package-directory-list (list \"${PKGEL}\") \
                        package-activated-list nil \
                        load-prefer-newer t \
                        package-user-dir \"${PWD}\")" \
          --directory "${P}/" \
          --funcall batch-byte-compile \
          "${PKGEL}"

    # Generate autoloads
    emacs --batch \
          --load admin.el \
          --funcall batch-generate-autoloads \
          "${PKGEL}"

    # Generate package declaration
    emacs --batch \
          --load admin.el \
          --funcall batch-generate-description-file \
          "${PKGEL}"

    ls -laF "${P}"
}

# Link elisp init files to EMACS_CONFIG folder

function link_elisp { # name
    local SRC="${PDIR}/$1"
    local DST="${EMACS_CONFIG}/$1"

    echo; echo '===[' "${SRC}" ']==='
    if [[ -e "${SRC}" ]]; then
        if [[ -L "${DST}" ]]; then
            if [[ -e "${DST}" ]]; then
                if ! [[ "${SRC}" -ef "${DST}" ]]; then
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

        elif [[ -f "${DST}" ]]; then
            echo >&2 "${PROG}: ${DST} is not a link"
            ls -lA "${DST}" || true
            ( diff --ignore-all-space "${SRC}" "${DST}" | diffstat -s ) || true

            if ${DO_FORCE}; then
                ln --symbolic --backup --verbose "${SRC}" "${DST}"
            fi

       else
            ln --symbolic --backup --verbose "${SRC}" "${DST}"
        fi
    fi
}

## ########################################

## Tangle .org files
if type -p emacs &>/dev/null; then
    cd "${PDIR}"
    for MYORG in my-*.org; do
        tangle-core "${MYORG}"
    done
fi

## Personal Packages

if type -p emacs &>/dev/null; then
    cd "${PDIR}/packages"
    declare -a PKGS
    mapfile -t PKGS < <( find . -maxdepth 1 -type d -exec basename '{}' ';' \
                             | sed -e '/^[.]$/d' \
                             | grep -e XXXX \
                             | sort )
    for P in "${PKGS[@]}"; do
        compile-package "${P}"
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

link_elisp early-init.el
link_elisp init.el

#
