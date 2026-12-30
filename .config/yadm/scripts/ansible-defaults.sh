#!/usr/bin/env bash
# shellcheck disable=SC2034
# Defaults for the git clone + ansible-playbook convergence (10-ansible.sh).
# SYNCOPATED_ANSIBLE_PULL_* are deprecated aliases of the SYNCOPATED_ANSIBLE_*
# names and are still honored. Unset-only (-) semantics keep an explicitly
# empty override (e.g. SYNCOPATED_ANSIBLE_URL="") meaningful to the runner.
PLAYBOOK_URL=${SYNCOPATED_ANSIBLE_URL-${SYNCOPATED_ANSIBLE_PULL_URL-https://gitlab.com/syncopatedX/workstation.git}}
PLAYBOOK=${SYNCOPATED_ANSIBLE_PLAYBOOK-${SYNCOPATED_ANSIBLE_PULL_PLAYBOOK-playbooks/workstation.yml}}
CHECKOUT=${SYNCOPATED_ANSIBLE_CHECKOUT-${SYNCOPATED_ANSIBLE_PULL_CHECKOUT-${XDG_CACHE_HOME:-$HOME/.cache}/syncopated/ansible}}
BRANCH=${SYNCOPATED_ANSIBLE_BRANCH-${SYNCOPATED_ANSIBLE_PULL_BRANCH-development}}
