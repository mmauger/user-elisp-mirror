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
    local MYORG=$1

    MYEL="${MYORG%.org}.el"
    echo; echo '===[' "${MYORG##*/}" ']==='
    emacs --batch \
          --load org \
          --load ob-lob \
          --eval '(setq org-src-preserve-indentation t)' \
          --eval '(setq org-confirm-babel-evaluate nil)' \
          --eval '(org-babel-lob-ingest "my-library-of-babel.org")' \
          "${MYORG}" \
          --eval "(org-babel-tangle nil \"${MYEL}\" "'"\\`\\(?:e\\(?:\\(?:macs-\\)?lisp\\)\\)\\'"'\")"
}

# Batch compile out personal packages
compile-package () { # pkg
    local P=$1

    PKG="${P}/${P}.el"

    echo; echo '===[' "${P}" ']==='

    # Remove previous artifacts
    [[ -e ${P}/${P}-autoloads.el ]] && rm -f "${P}/${P}-autoloads.el" || :
    [[ -e ${P}/${P}-pkg.el ]]       && rm -f "${P}/${P}-pkg.el" || :
    [[ -e ${P}/${P}.elc ]]          && rm -f "${P}/${P}.elc" || :

    # Byte Compile the package
    emacs --batch \
	  --eval "(setq package-directory-list (list \"${PKG}\") \
			load-prefer-newer t \
	                package-user-dir \"${PWD}\")" \
	  --funcall package-activate-all \
	  --directory "${P}/" \
          --funcall batch-byte-compile \
          "${PKG}"

    # Generate autoloads
    emacs --batch \
          --load admin.el \
          --funcall batch-generate-autoloads \
          "${PKG}"

    # Generate package declaration
    emacs --batch \
          --load admin.el \
	  --funcall batch-generate-description-file \
          "${PKG}"

    ls -laF "${P}"
}

# Link to `init.el' and `early-init.el'
function link_elisp { # name
    local SRC="$1"
    local DST="${EMACS_CONFIG}/$1"

    echo; echo '===[' "${SRC}" ']==='
    if [[ -e "${SRC}" ]]; then
        if [[ -L "${DST}" ]]; then
            if [[ -e "${DST}" ]]; then
                if ! [[ "${SRC}" -ef "${DST}" ]]; then
                    echo >&2 "${PROG}: ${DST} is a link but to a different file"
                    ls -lA "${DST}" || true
                    diff --ignore-all-space "${SRC}" "${DST}" | diffstat -s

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
                # file is a link to non-existing file
                ln --symbolic --backup --verbose "${SRC}" "${DST}"
            fi

        elif [[ -f "${DST}" ]]; then
            echo >&2 "${PROG}: ${DST} is not a link"
            ls -lA "${DST}" || true
            diff --ignore-all-space "${SRC}" "${DST}" | diffstat -s

            if ${DO_FORCE}; then
                ln --symbolic --backup --verbose "${SRC}" "${DST}"
            fi

       else
            ln --symbolic --backup --verbose "${SRC}" "${DST}"
        fi
    fi
}

## ########################################
## Tangle my .org files
cd "${PDIR}"
for MYORG in my-*.org; do
    tangle-core "${MYORG}"
done

## Packages
cd "${PDIR}/packages"
declare -a PKGS
mapfile -t PKGS < <( find . -maxdepth 1 -type d \
                         | sed -e '/^[.]$/d ; s#^[.]/##g' )
for P in "${PKGS[@]}"; do
    compile-package "${P}"
done

## Link init/early-init.el
cd "${PDIR}"
EMACS_CONFIG="${HOME}/.config/emacs"
if [[ -d "${HOME}/.emacs.d" ]]; then
    EMACS_CONFIG="${HOME}/.emacs.d"
fi
mkdir --parents --verbose "${EMACS_CONFIG}"

link_elisp early-init.el
link_elisp init.el

#
