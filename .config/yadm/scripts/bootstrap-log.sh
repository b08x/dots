#!/usr/bin/env bash
set -uo pipefail
# Never replay terminal controls from captured programs in the log pane.
tail -n +1 -f "$BOOT_HISTORY/bootstrap.log" |
  LC_ALL=C sed -u -E $'s/\033\\[[0-?]*[ -/]*[@-~]//g; s/[[:cntrl:]]//g; /^$/d'
