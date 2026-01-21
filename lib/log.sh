#!/bin/bash
# lib/log.sh: Logging utilities.

# --- Log an action to the log file ---
# Appends a timestamped message to the configured log file.
# Globals:
#   LOG_FILE - Path to the log file.
# Arguments:
#   $1 - The message to log.
# Outputs:
#   None
log_action() {
  local message="$1"
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] ${message}" >> "${LOG_FILE}"
}
