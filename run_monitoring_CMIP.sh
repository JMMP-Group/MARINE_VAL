#!/bin/bash

set -euo pipefail

# -----------------------------------------------------------------------------
# Configure which experiments to run (folder names under EXP/)
# -----------------------------------------------------------------------------
EXPERIMENTS=(
  #"EXP_UKESM1-3_NEMO_timestep"
  #"EXP_UKESM1-3_scenarios"
  #"EXP_UKESM1-3_scen-conc"
  "EXP_UKESM1-3_historical"
  #"EXP_UKESM1-3_historical_cmip6"
  #"EXP_UKESM1-3_hist-conc"
  #"EXP_UKESM1-3_hist-mix"
  "EXP_UKESM1-3_piControl"
  #"EXP_UKESM1-3_4x1pctCO2"
)

# Base folder containing experiment setups.
EXP_BASE_DIR="EXP"

# Fallback monitoring scripts used when an experiment has no run_monitoring*.sh.
DEFAULT_MONITORING_SCRIPTS=(
  "run_monitoring_hist.sh"
)

# Fallback source for run_plot*.bash when an experiment has no local plot scripts.
# Use "." for repository root (current default behavior).
DEFAULT_PLOT_DIR="."


SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"


log() {
  printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"
}

warn() {
  printf '[%s] WARNING: %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >&2
}

die() {
  printf '[%s] ERROR: %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >&2
  exit 1
}


run_experiment() {
  local exp_name="$1"
  (
    set -euo pipefail

    local exp_dir="${EXP_BASE_DIR}/${exp_name}"
    local -a links_created=()
    local -A saved_kind=()
    local -A saved_symlink_target=()
    local -A saved_backup_path=()
    local backup_root

    [[ -d "${exp_dir}" ]] || die "Experiment directory not found: ${exp_dir}"

    backup_root="$(mktemp -d "${SCRIPT_DIR}/.run_experiment_backup_${exp_name}_XXXXXX")"

    cleanup_experiment() {
      local name

      # Remove links created for this experiment.
      for name in "${links_created[@]}"; do
        if [[ -L "${name}" ]]; then
          rm -f -- "${name}"
        fi
      done

      # Restore previous files/symlinks if any were replaced.
      for name in "${!saved_kind[@]}"; do
        case "${saved_kind[${name}]}" in
          symlink)
            ln -s -- "${saved_symlink_target[${name}]}" "${name}"
            ;;
          file)
            mv -- "${saved_backup_path[${name}]}" "${name}"
            ;;
        esac
      done

      rmdir "${backup_root}" 2>/dev/null || true
    }

    trap cleanup_experiment EXIT

    link_one() {
      local src="$1"
      local dst
      dst="$(basename "${src}")"

      if [[ -e "${dst}" || -L "${dst}" ]]; then
        if [[ -L "${dst}" ]]; then
          saved_kind["${dst}"]="symlink"
          saved_symlink_target["${dst}"]="$(readlink "${dst}")"
          rm -f -- "${dst}"
        else
          saved_kind["${dst}"]="file"
          saved_backup_path["${dst}"]="${backup_root}/${dst}"
          mv -- "${dst}" "${backup_root}/${dst}"
        fi
      fi

      ln -s -- "${src}" "${dst}"
      links_created+=("${dst}")
    }

    log "=== Running experiment: ${exp_name} ==="
    log "Linking setup files from ${exp_dir}"

    shopt -s nullglob
    local -a exp_files=("${exp_dir}"/*)
    shopt -u nullglob

    ((${#exp_files[@]} > 0)) || die "No files found in ${exp_dir}"

    local f
    for f in "${exp_files[@]}"; do
      link_one "${f}"
    done

    shopt -s nullglob
    local -a exp_monitoring=("${exp_dir}"/run_monitoring*.sh)
    local -a exp_plot=("${exp_dir}"/run_plot*.bash)
    shopt -u nullglob

    if ((${#exp_plot[@]} > 0)); then
      log "Using experiment-local run_plot scripts from ${exp_dir}"
    else
      log "No experiment-local run_plot scripts found in ${exp_dir}; checking fallback source"
      shopt -s nullglob
      local -a fallback_plot=("${DEFAULT_PLOT_DIR}"/run_plot*.bash)
      shopt -u nullglob

      if ((${#fallback_plot[@]} == 0)); then
        warn "No fallback run_plot scripts found in ${DEFAULT_PLOT_DIR}"
      elif [[ "${DEFAULT_PLOT_DIR}" != "." ]]; then
        for f in "${fallback_plot[@]}"; do
          link_one "${f}"
        done
        log "Linked fallback run_plot scripts from ${DEFAULT_PLOT_DIR}"
      else
        log "Using repository-root default run_plot scripts"
      fi
    fi

    local -a monitoring_to_run=()
    if ((${#exp_monitoring[@]} > 0)); then
      for f in "${exp_monitoring[@]}"; do
        monitoring_to_run+=("$(basename "${f}")")
      done
    else
      warn "No run_monitoring*.sh found in ${exp_dir}; using fallback list"
      local script
      for script in "${DEFAULT_MONITORING_SCRIPTS[@]}"; do
        [[ -f "${script}" ]] || die "Fallback monitoring script not found: ${script}"
        monitoring_to_run+=("${script}")
      done
    fi

    ((${#monitoring_to_run[@]} > 0)) || die "No monitoring script available for ${exp_name}"

    local monitor_script
    for monitor_script in "${monitoring_to_run[@]}"; do
      log "Running ${monitor_script}"
      bash "./${monitor_script}"
    done

    log "Completed experiment: ${exp_name}"
  )
}


main() {
  ((${#EXPERIMENTS[@]} > 0)) || die "EXPERIMENTS list is empty"

  local exp
  for exp in "${EXPERIMENTS[@]}"; do
    run_experiment "${exp}"
  done

  log "All experiments finished"
}

main "$@"


