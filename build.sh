#!/bin/bash

repoPath="$(dirname $(realpath ${BASH_SOURCE[0]}))"
targetsPath="$repoPath/targets"

# Script arguments handle
__bitbake_cmd=()
__only_shell=
__extra_conf_files=
__features_yml_path="${repoPath}/targets/features"
__debug_conf_file="${__features_yml_path}/debug.yml"
__cve_conf_file="${__features_yml_path}/cve.yml"
__audit_conf_file="${__features_yml_path}/audit.yml"
__parallel_limit=":${targetsPath}/include/parallel.yml"
__log_level="info"
__cores=
__conf_name=qemu

while (( $# )); do
    case ${1,,} in
        -b|--bitbake)
            shift
            __bitbake_cmd+=("${@}")
            echo Custom bitbake command: "${__bitbake_cmd[@]}"
            ;;
        --shell)
            __only_shell=1
            echo "Only shell mode"
            ;;
        -m|--machine)
            __conf_name="$2"
            shift
            ;;
        -d|--debug)
            __extra_conf_files="${__extra_conf_files}:${__debug_conf_file}"
            ;;
        -cve|--cve)
            __extra_conf_files="${__extra_conf_files}:${__cve_conf_file}"
            ;;
        -audit|--audit)
            __extra_conf_files="${__extra_conf_files}:${__audit_conf_file}"
            ;;
        -j)
           __extra_conf_files="${__extra_conf_files}:${__parallel_limit}"
            __cores="$2"
            shift
            ;;
        --level)
            shift
            __log_level="$1"
            ;;
    esac
    shift
done

# Check kas target argument
if [ -z "${__conf_name}" ]
then
    echo "-m|--machine argument mandatory. Please specify a machine name."
    exit 2
fi

# Start configuration
export CONF_FILE="${targetsPath}/${__conf_name}.yml"
export KAS_BUILD_DIR="${repoPath}/build_${__conf_name}"
export DL_DIR="${repoPath}/dl"
export SSTATE_DIR="${repoPath}/sstate"
export SHELL="/bin/bash"
rm -rf "${KAS_BUILD_DIR}"/conf/*

# Check if config file exists
if [ ! -f "${CONF_FILE}" ]
then
    echo "Machine ${__conf_name} unknown"
    echo "Config file doesn't exist: ${CONF_FILE}"
    exit 2
fi

# Check if sources were downloaded
if [ ! -d "${repoPath}/sources" ]
then
    kas checkout "${CONF_FILE}"
fi

# Start environment in shell mode
if [ -n "${__only_shell}" ]
then
    kas shell -E "${CONF_FILE}${__extra_conf_files}"
    exit 0
fi

if [ -z "${__bitbake_cmd[*]}" ]
then
    time kas -l "${__log_level}" build "${CONF_FILE}${__extra_conf_files}"
else
    echo "Executing command: ${__bitbake_cmd[*]}"
    time kas -l "${__log_level}" shell "${CONF_FILE}${__extra_conf_files}" -c "${__bitbake_cmd[*]}"
fi
