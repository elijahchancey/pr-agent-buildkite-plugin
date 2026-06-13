#!/bin/bash

PLUGIN_PREFIX="PR_AGENT"

# Reads a plugin config value: plugin_read_config KEY [DEFAULT]
function plugin_read_config() {
  local var="BUILDKITE_PLUGIN_${PLUGIN_PREFIX}_${1}"
  local default="${2:-}"
  echo "${!var:-$default}"
}

# Reads a plugin config list into the given array name: plugin_read_list_into_result KEY
# Handles both single values (KEY) and arrays (KEY_0, KEY_1, ...)
function plugin_read_list_into_result() {
  local prefix="BUILDKITE_PLUGIN_${PLUGIN_PREFIX}_${1}"
  result=()

  if [[ -n "${!prefix:-}" ]]; then
    result+=("${!prefix}")
  fi

  local i=0
  local var="${prefix}_${i}"
  while [[ -n "${!var:-}" ]]; do
    result+=("${!var}")
    i=$((i + 1))
    var="${prefix}_${i}"
  done
}

# Extracts "host" and "org/repo" from a git remote URL.
# Supports: git@host:org/repo.git, ssh://git@host/org/repo.git,
#           https://host/org/repo.git, git://host/org/repo
function parse_repo_url() {
  local url="$1"
  local stripped host slug

  stripped="${url%.git}"
  stripped="${stripped#ssh://}"
  stripped="${stripped#git://}"
  stripped="${stripped#https://}"
  stripped="${stripped#http://}"
  stripped="${stripped#git@}"

  if [[ "$stripped" == *:* && "$stripped" != */*:* ]]; then
    # scp-style: host:org/repo
    host="${stripped%%:*}"
    slug="${stripped#*:}"
  else
    host="${stripped%%/*}"
    slug="${stripped#*/}"
  fi

  echo "$host" "$slug"
}

# Builds the pull request URL for the build, based on the git host.
function pr_url_for_build() {
  local repo_url="$1"
  local pr_number="$2"
  local host slug

  read -r host slug <<<"$(parse_repo_url "$repo_url")"

  case "$host" in
    github.com)
      echo "https://github.com/${slug}/pull/${pr_number}"
      ;;
    bitbucket.org)
      echo "https://bitbucket.org/${slug}/pull-requests/${pr_number}"
      ;;
    gitlab.com)
      echo "https://gitlab.com/${slug}/-/merge_requests/${pr_number}"
      ;;
    *)
      return 1
      ;;
  esac
}

# Maps the git host to a pr-agent git_provider value.
function git_provider_for_host() {
  local host="$1"
  case "$host" in
    github.com) echo "github" ;;
    bitbucket.org) echo "bitbucket" ;;
    gitlab.com) echo "gitlab" ;;
    *) return 1 ;;
  esac
}
