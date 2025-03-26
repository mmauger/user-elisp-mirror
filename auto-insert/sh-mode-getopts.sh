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

# ========================================
# Handle command line options
function opt_option { # OPT ARG
    local OPT=$1
    local ARG=$2

    case ${OPT} in
        (-a|--alpha)    A_VAL=true ;;
        (-b|--beta)     B_VAL=${ARG} ;;
        (-d|--delta)    D_VAL=${ARG:-'1'} ;;

        (*)
            echo >&2 "${PROG}: unrecognized option -- \"-${OPT}\""
            exit 1
            ;;
    esac
}

OPT_SHORT=$( IFS='';  : "${SHORT_OPTIONS[*]}"; : "${_//\?/:}"; echo ":-:${_}h" )

SHORT_LINES=$( IFS=$'\n'; : "${SHORT_OPTIONS[*]}"; printf '%s%s' "${_}" "${_:+$'\n'}h" )
LONG_LINES=$( IFS=$'\n';  : "${LONG_OPTIONS[*]}";  printf '%s%s' "${_}" "${_:+$'\n'}help" )
OPTION=
while getopts -- "${OPT_SHORT}" OPTION; do
    # printf "${PROG}: Arg [%s] [%s] $%s=[%s]\n" "${OPTION}" "${OPTARG:-}" "${OPTIND:-}" "${!OPTIND:-}"
    case "${OPTION}" in
        (\?)
            if grep --extended-regexp --regexp "^${OPTARG}:$" <<< "${SHORT_LINES}"; then
                echo >&2 "${PROG}: missing required option -- \"-${OPTARG}\""
            else
                echo >&2 "${PROG}: unrecognized option -- \"-${OPTARG}\""
            fi
            exit 1
            ;;
        (:)
            if grep --extended-regexp --regexp "^${OPTARG}[?]$" <<< "${SHORT_LINES}"; then
                opt_option "-${OPTARG}" ''
            else
                echo >&2 "${PROG}: missing required option -- \"-${OPTARG}\""
                exit 1
            fi
            ;;
        (h)
            opt_usage
            ;;
        (-)
            OPTION=${OPTARG%=*}
            NXTARG=$( [[ ${!OPTIND} =~ ^- ]] && echo true || echo false )
            if [[ ${OPTARG/=/} != "${OPTARG}" ]]; then
                OPTARG=${OPTARG#*=}
                NXTARG=false
            fi
            OPTDEF=$( grep --extended-regexp --regexp "^${OPTION}[:?]?$" <<< "${LONG_LINES}" || true )
            if [[ ${OPTION} == help ]]; then
                opt_usage
            elif [[ -z ${OPTDEF} ]]; then
                echo >&2 "${PROG}: unrecognized option -- \"--${OPTION}\""
                exit 1
            else
                OPTDEF=${OPTDEF#"${OPTION}"}
                if [[ -z ${OPTDEF} ]]; then
                    opt_option "--${OPTION}" ''
                elif [[ ${OPTDEF} == ':' ]]; then
                    if [[ -z ${OPTARG} ]]; then
                        if ${NXTARG}; then
                            op_option "--${OPTION}" "${!OPTIND:-}"
                            (( ++ OPTIND ))
                        else
                            echo >&2 "${PROG}: missing required argument -- \"--${OPTION}\""
                            exit 1
                        fi
                    else
                        opt_option "--${OPTION}" "${OPTARG}"
                    fi
                elif [[ ${OPTDEF} == '?' ]]; then
                    if [[ -z ${OPTARG} ]]; then
                        opt_option "--${OPTION}" ''
                    else
                        opt_option "--${OPTION}" "${OPTARG}"
                    fi
                else
                    echo >&2 "${PROG}: improperly defined option -- \"--${OPTION}\""
                    exit 1
                fi
            fi
            ;;
        (*)
            OPTDEF=$( grep --extended-regexp --regexp "^${OPTION}[:?]?$" <<< "${SHORT_LINES}" || true )
            OPTDEF=${OPTDEF#"${OPTION}"}
            if [[ -z ${OPTDEF} ]]; then
                opt_option "-${OPTION}" ''
            elif [[ ${OPTDEF} == ':' ]]; then
                opt_option "-${OPTION}" "${OPTARG}"
            elif [[ ${OPTDEF} == '?' ]]; then
                if [[ ${!OPTIND} == -${OPTION}${OPTARG} ]]; then
                    :
                else
                    OPTARG=
                    (( -- OPTIND ))
                fi
                opt_option "-${OPTION}" "${OPTARG:-}"
            else
                echo >&2 "${PROG}: improperly defined option -- \"-${OPTION}\""
                exit 1
            fi
            ;;
    esac
done

shift $(( OPTIND - 1 ))

# ========================================
# Parse the command line parameters
printf 'A=%s B=%s D=%s\n' "${A_VAL}" "${B_VAL}" "${D_VAL}"
printf "FILE=%s\n" "$@"

#
