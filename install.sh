#! /usr/bin/env bash
set -eu -o pipefail

PROG="$( basename "$0" )"
PDIR="$( cd "$( dirname "$0" )" && pwd )"

#
EMACS_CONFIG="${HOME}/.config/emacs"

mkdir --parents --verbose "${EMACS_CONFIG}"

function link_elisp { # name
    local SRC="${PDIR}/$1"
    if [[ -e "${SRC}" ]]; then
        ln --symbolic --backup --verbose "${SRC}" "${EMACS_CONFIG}/"
    fi
}

link_elisp early-init.el
link_elisp init.el

#
