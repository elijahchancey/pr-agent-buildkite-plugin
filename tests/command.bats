#!/usr/bin/env bats

load "$BATS_PLUGIN_PATH/load.bash"

setup() {
  mkdir -p "$BATS_TEST_TMPDIR/bin"
  cat > "$BATS_TEST_TMPDIR/bin/docker" <<'SHIM'
#!/bin/bash
echo "docker $*" >> "${DOCKER_CALL_LOG}"
SHIM
  chmod +x "$BATS_TEST_TMPDIR/bin/docker"
  export PATH="$BATS_TEST_TMPDIR/bin:$PATH"
  export DOCKER_CALL_LOG="$BATS_TEST_TMPDIR/docker-calls.log"
  : > "$DOCKER_CALL_LOG"

  export BUILDKITE_REPO="git@github.com:acme/widgets.git"
  export BUILDKITE_PULL_REQUEST="42"
  export GITHUB_TOKEN="gh-token"
}

@test "Skips when not a pull request build" {
  export BUILDKITE_PULL_REQUEST="false"

  run "$PWD/hooks/command"

  assert_success
  assert_output --partial "not a pull request build"
  [ ! -s "$DOCKER_CALL_LOG" ]
}

@test "Runs describe, review and improve against the derived GitHub PR URL" {
  run "$PWD/hooks/command"

  assert_success
  run cat "$DOCKER_CALL_LOG"
  assert_line --index 0 --partial "pragent/pr-agent:latest --pr_url=https://github.com/acme/widgets/pull/42 describe"
  assert_line --index 1 --partial "pragent/pr-agent:latest --pr_url=https://github.com/acme/widgets/pull/42 review"
  assert_line --index 2 --partial "pragent/pr-agent:latest --pr_url=https://github.com/acme/widgets/pull/42 improve"
}

@test "Forwards dynaconf-style variables by name" {
  export ANTHROPIC__KEY="sk-test"

  run "$PWD/hooks/command"

  assert_success
  run cat "$DOCKER_CALL_LOG"
  assert_line --index 0 --partial "-e ANTHROPIC__KEY"
  assert_line --index 0 --partial "-e GITHUB__USER_TOKEN"
  assert_line --index 0 --partial "-e CONFIG__GIT_PROVIDER"
  refute_output --partial "sk-test"
  refute_output --partial "gh-token"
}

@test "Maps OPENAI_API_KEY and ANTHROPIC_API_KEY to pr-agent variables" {
  export OPENAI_API_KEY="sk-openai"
  export ANTHROPIC_API_KEY="sk-anthropic"

  run "$PWD/hooks/command"

  assert_success
  run cat "$DOCKER_CALL_LOG"
  assert_line --index 0 --partial "-e OPENAI__KEY"
  assert_line --index 0 --partial "-e ANTHROPIC__KEY"
}

@test "Honors image, version and model options" {
  export BUILDKITE_PLUGIN_PR_AGENT_IMAGE="myregistry/pr-agent"
  export BUILDKITE_PLUGIN_PR_AGENT_VERSION="0.36.0"
  export BUILDKITE_PLUGIN_PR_AGENT_MODEL="anthropic/claude-sonnet-4-6"

  run "$PWD/hooks/command"

  assert_success
  run cat "$DOCKER_CALL_LOG"
  assert_line --index 0 --partial "myregistry/pr-agent:0.36.0"
  assert_line --index 0 --partial "-e CONFIG__MODEL"
}

@test "Runs only the enabled tools" {
  export BUILDKITE_PLUGIN_PR_AGENT_DESCRIBE="false"
  export BUILDKITE_PLUGIN_PR_AGENT_IMPROVE="false"

  run "$PWD/hooks/command"

  assert_success
  run cat "$DOCKER_CALL_LOG"
  assert_line --index 0 --partial " review"
  [ "$(wc -l < "$DOCKER_CALL_LOG")" -eq 1 ]
}

@test "Exits cleanly when all tools are disabled" {
  export BUILDKITE_PLUGIN_PR_AGENT_DESCRIBE="false"
  export BUILDKITE_PLUGIN_PR_AGENT_REVIEW="false"
  export BUILDKITE_PLUGIN_PR_AGENT_IMPROVE="false"

  run "$PWD/hooks/command"

  assert_success
  assert_output --partial "nothing to do"
  [ ! -s "$DOCKER_CALL_LOG" ]
}

@test "Derives Bitbucket pull request URLs" {
  export BUILDKITE_REPO="https://bitbucket.org/acme/widgets.git"

  run "$PWD/hooks/command"

  assert_success
  run cat "$DOCKER_CALL_LOG"
  assert_line --index 0 --partial "--pr_url=https://bitbucket.org/acme/widgets/pull-requests/42"
}

@test "Derives GitLab merge request URLs" {
  export BUILDKITE_REPO="git@gitlab.com:acme/widgets.git"

  run "$PWD/hooks/command"

  assert_success
  run cat "$DOCKER_CALL_LOG"
  assert_line --index 0 --partial "--pr_url=https://gitlab.com/acme/widgets/-/merge_requests/42"
}

@test "Uses the pr_url option verbatim when provided" {
  export BUILDKITE_PLUGIN_PR_AGENT_PR_URL="https://github.example.com/acme/widgets/pull/7"

  run "$PWD/hooks/command"

  assert_success
  run cat "$DOCKER_CALL_LOG"
  assert_line --index 0 --partial "--pr_url=https://github.example.com/acme/widgets/pull/7"
}

@test "Fails with guidance for unknown git hosts" {
  export BUILDKITE_REPO="git@git.example.com:acme/widgets.git"

  run "$PWD/hooks/command"

  assert_failure
  assert_output --partial "Set the 'pr_url' plugin option"
  [ ! -s "$DOCKER_CALL_LOG" ]
}

@test "Forwards extra variables from the env option" {
  export BUILDKITE_PLUGIN_PR_AGENT_ENV_0="MY_PROXY"
  export BUILDKITE_PLUGIN_PR_AGENT_ENV_1="OTHER_VAR"
  export MY_PROXY="http://proxy"
  export OTHER_VAR="x"

  run "$PWD/hooks/command"

  assert_success
  run cat "$DOCKER_CALL_LOG"
  assert_line --index 0 --partial "-e MY_PROXY"
  assert_line --index 0 --partial "-e OTHER_VAR"
}
