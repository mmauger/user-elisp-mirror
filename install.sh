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

# Batch compile files

cd "${PDIR}"
for MYORG in my-*.org; do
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
done

# Link to `init.el' and `early-init.el'

EMACS_CONFIG="${HOME}/.config/emacs"
if [[ -d "${HOME}/.emacs.d" ]]; then
    EMACS_CONFIG="${HOME}/.emacs.d"
fi
mkdir --parents --verbose "${EMACS_CONFIG}"

function link_elisp { # name
    local SRC="${PDIR}/$1"
    local DST="${EMACS_CONFIG}/$1"

    if [[ -e "${SRC}" ]]; then
        if [[ -L "${DST}" ]]; then
            if ! [[ "${SRC}" -ef "${DST}" ]]; then
                echo >&2 "${PROG}: $1 is a link but to a different file"
                ls -l "${DST}"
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
 
        elif [[ -f "${DST}" ]]; then
            echo >&2 "${PROG}: $1 is not a link"
            ls -l "${DST}"
            diff --ignore-all-space "${SRC}" "${DST}" | diffstat -s
 
            if ${DO_FORCE}; then
                ln --symbolic --backup --verbose "${SRC}" "${DST}"
            fi

       else
            ln --symbolic --backup --verbose "${SRC}" "${DST}"
        fi
    fi
}

link_elisp early-init.el
link_elisp init.el

#
