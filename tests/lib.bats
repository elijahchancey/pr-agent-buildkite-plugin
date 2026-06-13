#!/usr/bin/env bats

load "$BATS_PLUGIN_PATH/load.bash"

setup() {
  # shellcheck source=lib/plugin.bash
  source "$PWD/lib/plugin.bash"
}

@test "parse_repo_url handles scp-style URLs" {
  run parse_repo_url "git@github.com:acme/widgets.git"
  assert_output "github.com acme/widgets"
}

@test "parse_repo_url handles https URLs" {
  run parse_repo_url "https://github.com/acme/widgets.git"
  assert_output "github.com acme/widgets"
}

@test "parse_repo_url handles ssh:// URLs" {
  run parse_repo_url "ssh://git@bitbucket.org/acme/widgets.git"
  assert_output "bitbucket.org acme/widgets"
}

@test "parse_repo_url handles URLs without .git suffix" {
  run parse_repo_url "https://gitlab.com/acme/widgets"
  assert_output "gitlab.com acme/widgets"
}

@test "parse_repo_url handles nested GitLab groups" {
  run parse_repo_url "git@gitlab.com:acme/team/widgets.git"
  assert_output "gitlab.com acme/team/widgets"
}

@test "pr_url_for_build fails for unknown hosts" {
  run pr_url_for_build "git@git.example.com:acme/widgets.git" 7
  assert_failure
}
