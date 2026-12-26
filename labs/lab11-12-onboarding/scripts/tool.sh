#!/usr/bin/env bash
set -euo pipefail
trap 'echo "tool.sh: error on line $LINENO" >&2' ERR

usage() {
  printf '%s\n' 'Usage: ./scripts/tool.sh [menu|disk|users|check <user>|newuser <user>|-h]'
}

bad_input() {
  printf 'tool.sh: %s. %s\n' "$1" "$(usage)" >&2
  exit 2
}

show_disk() {
  df -h
}

show_users() {
  who
}

check_user() {
  local user="${1:-}"
  if [ -z "$user" ]; then
    bad_input "check requires a username"
  fi
  if ! [[ "$user" =~ ^[a-z][a-z0-9]{2,15}$ ]]; then
    bad_input "user name must match ^[a-z][a-z0-9]{2,15}$, got '$user'"
  fi
  if id "$user" >/dev/null 2>&1; then
    id "$user"
  else
    printf '%s: user %s not found\n' "$0" "$user" >&2
    exit 1
  fi
}

new_user() {
  local user="${1:-}"
  if [ -z "$user" ]; then
    bad_input "newuser requires a username"
  fi
  if ! [[ "$user" =~ ^[a-z][a-z0-9]{2,15}$ ]]; then
    bad_input "user name must match ^[a-z][a-z0-9]{2,15}$, got '$user'"
  fi
  if id "$user" >/dev/null 2>&1; then
    printf "%s: account '%s' already exists - nothing changed\n" "$0" "$user" >&2
    exit 3
  fi
  if [ "$(id -u)" -ne 0 ]; then
    bad_input "newuser requires root (run with sudo)"
  fi
  if ! getent group staff >/dev/null 2>&1; then
    groupadd staff
  fi
  useradd -m -U -s /bin/bash -G staff "$user"
  chmod 750 "/home/$user"
  passwd "$user"
  chage -d 0 "$user"
  printf "tool.sh: onboarded '%s' (home /home/%s, mode 750, password change required)\n" "$user" "$user"
}

show_menu() {
  local choice u
  printf "1) Disk\n2) Users\n3) Check\n4) NewUser\nChoose entry [1-4 or name]: "
  read -r choice || bad_input "no menu selection"
  case "$choice" in
    1|disk) show_disk ;;
    2|users) show_users ;;
    3|check)
      printf "Username: "
      read -r u || bad_input "no username entered"
      check_user "$u"
      ;;
    4|newuser)
      printf "Username: "
      read -r u || bad_input "no username entered"
      new_user "$u"
      ;;
    *)
      bad_input "invalid menu selection '$choice'"
      ;;
  esac
}

case "${1:-menu}" in
  -h|--help)
    if [ "$#" -gt 1 ]; then
      bad_input "help does not take extra arguments"
    fi
    usage
    exit 0
    ;;
  menu)
    if [ "$#" -gt 1 ]; then
      bad_input "menu does not take extra arguments"
    fi
    show_menu
    ;;
  disk)
    if [ "$#" -gt 1 ]; then
      bad_input "disk does not take extra arguments"
    fi
    show_disk
    ;;
  users)
    if [ "$#" -gt 1 ]; then
      bad_input "users does not take extra arguments"
    fi
    show_users
    ;;
  check)
    if [ "$#" -gt 2 ]; then
      bad_input "check takes at most one argument"
    fi
    check_user "${2:-}"
    ;;
  newuser)
    if [ "$#" -gt 2 ]; then
      bad_input "newuser takes at most one argument"
    fi
    new_user "${2:-}"
    ;;
  *)
    bad_input "unknown command '$1'"
    ;;
esac
