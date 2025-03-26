#! /usr/bin/env bash
set -eu -o pipefail

PROG="$( basename "$0" )"
# shellcheck disable=SC2034 # PDIR not used (remove if actually used)
PDIR="$( cd "$( dirname "$0" )" && pwd )"

# ========================================
# Set the defaults for options
A_VAL=false
B_VAL=0
D_VAL=0

# ========================================
# Array. OPT, OPT: (reqd arg), OPT? (opt arg)
SHORT_OPTIONS=( a b: d? )
LONG_OPTIONS=( alpha beta: delta? )

# ========================================
# Usage help text
function opt_usage {
    cat >&2 << TAC
usage: ${PROG} OPTIONS FILE...
Options:
 * -a  --alpha
      Alpha
 * -b B-ARG  --beta=B-ARG
      Beta
 * -d[D-VAL]  --delta[=D-VAL]
      Delta
 * -h  --help
      Display this usage text
Parameters:
 * FILE...
      List of files to process
TAC
    exit 2
}

OPT_SHORT=$( IFS='';  : "${SHORT_OPTIONS[*]}"; : "${_//\?/::}"; : "${_}h";           echo "${_}" )
OPT_LONG=$(  IFS=','; : "${LONG_OPTIONS[*]}";  : "${_//\?/::}"; : "${_}${_:+,}help"; echo "${_}" )

OPTIONS=$( getopt --alternative \
                  --name "${PROG}" \
                  --options "${OPT_SHORT}" \
                  --longoptions "${OPT_LONG}" \
                  -- "$@" )
eval set -- "${OPTIONS}"

# ========================================
# Handle command line options
while true; do
    case ${1} in
        (-a|--alpha)    A_VAL=true ;;
        (-b|--beta)     B_VAL=${2}; shift ;;
        (-d|--delta)    D_VAL=${2:-'1'}; shift ;;

        (-h | --help)   opt_usage ;;
        (--)            shift; break ;;
        (*)
            echo >&2 "${PROG}: unrecognized option -- \"-${OPT}\""
            exit 1
            ;;
    esac
    shift
done

# ========================================
# Parse the command line parameters
printf 'A=%s B=%s D=%s\n' "${A_VAL}" "${B_VAL}" "${D_VAL}"
printf "FILE=%s\n" "$@"

#
