#!/usr/bin/env bash
# shellcheck disable=SC2034
DNF=dnf
if command -v dnf5 >/dev/null 2>&1; then
  DNF=dnf5
fi
GUM_PACKAGE=gum
TEMPLATE_PACKAGE=jinjanator
POLKIT_PACKAGE=polkit
