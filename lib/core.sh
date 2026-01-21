#!/bin/bash
# lib/core.sh: Core functionality, bootstrap, and dependency management.

# --- Strict Mode ---
# Exit on error, unset variable, or pipe failure.
set -euo pipefail

# --- Version ---
readonly VERSION="3.0.0"

# --- Project Directories and Files ---
# Use the directory of the main script to define paths.
# This makes the script portable.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
readonly PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
readonly LIB_DIR="${PROJECT_ROOT}/lib"
readonly PLUGIN_DIR="${PROJECT_ROOT}/plugins"
readonly USER_PLUGIN_DIR="${HOME}/.git-repo-manager/plugins"

# --- Configuration Files ---
readonly CONFIG_FILE="${PROJECT_ROOT}/repos.conf"
readonly ENV_FILE="${PROJECT_ROOT}/.env"
readonly LOG_FILE="${PROJECT_ROOT}/git_manager.log"
readonly BACKUP_DIR="${PROJECT_ROOT}/backups"

# --- Global Variables ---
REPOS=()
INVALID_REPOS=()
DRY_RUN=false
# Default to dialog, can be overridden by whiptail if dialog is not found.
TUI="dialog"

# --- Dependency Check ---
# Verifies that required command-line tools are installed.
# Globals:
#   TUI - The dialog utility to use.
# Arguments:
#   None
# Outputs:
#   Exits with an error message if a dependency is missing.
check_dependencies() {
  local missing_deps=()
  command -v git &>/dev/null || missing_deps+=("git")

  if command -v dialog &>/dev/null; then
    TUI="dialog"
  elif command -v whiptail &>/dev/null; then
    TUI="whiptail"
  else
    missing_deps+=("dialog or whiptail")
  fi

  if [ ${#missing_deps[@]} -gt 0 ]; then
    echo "Error: Required dependencies are not installed." >&2
    echo "Please install the following packages:" >&2
    for dep in "${missing_deps[@]}"; do
      echo " - ${dep}" >&2
    done
    exit 1
  fi
}

# --- Source Library Files ---
# Loads all .sh files from the library directory.
# Globals:
#   LIB_DIR - The path to the library directory.
# Arguments:
#   None
# Outputs:
#   Sources the library files.
source_libs() {
  for lib_file in "${LIB_DIR}"/*.sh; do
    if [ -f "${lib_file}" ] && [ "${lib_file}" != "${LIB_DIR}/core.sh" ]; then
      # shellcheck source=./lib_file.sh
      source "${lib_file}"
    fi
  done
}

# --- Source Plugins ---
# Discovers and loads plugins from system and user plugin directories.
# Globals:
#   PLUGIN_DIR - System-wide plugin directory.
#   USER_PLUGIN_DIR - User-specific plugin directory.
# Arguments:
#   None
# Outputs:
#   Sources any found .sh plugin files.
source_plugins() {
  # Create user plugin directory if it doesn't exist
  mkdir -p "${USER_PLUGIN_DIR}"

  # Load plugins from project's plugin dir
  if [ -d "${PLUGIN_DIR}" ]; then
    for plugin in "${PLUGIN_DIR}"/*.sh; do
      [ -f "${plugin}" ] && source "${plugin}"
    done
  fi

  # Load plugins from user's home dir
  if [ -d "${USER_PLUGIN_DIR}" ]; then
    for plugin in "${USER_PLUGIN_DIR}"/*.sh; do
      [ -f "${plugin}" ] && source "${plugin}"
    done
  fi
}

# --- Bootstrap ---
# Initializes the application.
# Arguments:
#   None
# Outputs:
#   None
bootstrap() {
  check_dependencies
  mkdir -p "${BACKUP_DIR}"
  source_libs
  source_plugins
  load_env_file
  load_repos_from_config
  log_action "Application bootstrapped successfully."
}
