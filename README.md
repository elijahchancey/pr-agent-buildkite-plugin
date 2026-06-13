# PR Agent Buildkite Plugin

A [Buildkite plugin](https://buildkite.com/docs/pipelines/integrations/plugins) that runs
[PR-Agent](https://github.com/the-pr-agent/pr-agent) — the open-source AI-powered pull
request reviewer — on pull request builds.

On every PR build it runs (by default) PR-Agent's `describe`, `review` and `improve`
tools against the pull request, posting the results as PR comments. Non-PR builds are
skipped automatically.

## Example

```yaml
steps:
  - label: ":robot_face: PR Agent"
    if: build.pull_request.id != null
    plugins:
      - elijahchancey/pr-agent#v1.0.0: ~
```

Pin the PR-Agent release and pick a model:

```yaml
steps:
  - label: ":robot_face: PR Agent"
    if: build.pull_request.id != null
    plugins:
      - elijahchancey/pr-agent#v1.0.0:
          version: "0.36.0"
          model: "anthropic/claude-sonnet-4-6"
          describe: false
```

## Credentials

The plugin needs two kinds of credentials, supplied as environment variables (use the
[secrets plugin](https://github.com/buildkite-plugins/secrets-buildkite-plugin), an
[agent `environment` hook](https://buildkite.com/docs/agent/v3/hooks), or your cluster's
secret storage — never `env` in `pipeline.yml`):

1. **A git-host token**, used to read the PR and post comments:
   - GitHub: `GITHUB_TOKEN` (or `GITHUB__USER_TOKEN`) — a PAT or GitHub App installation
     token with read/write access to pull requests on the repository.
   - Other hosts: the matching PR-Agent variable, e.g. `BITBUCKET__BEARER_TOKEN`,
     `GITLAB__PERSONAL_ACCESS_TOKEN`.
2. **An LLM API key** for the model you configure, e.g. `OPENAI_API_KEY` (or
   `OPENAI__KEY`), `ANTHROPIC_API_KEY` (or `ANTHROPIC__KEY`).

Any environment variable in PR-Agent's dynaconf form (`SECTION__KEY`, e.g.
`CONFIG__MODEL`, `OPENAI__KEY`, `GITHUB__BASE_URL`) is automatically forwarded into the
PR-Agent container **by name** (values never appear in process listings or build logs),
so every [PR-Agent configuration option](https://qodo-merge-docs.qodo.ai/usage-guide/configuration_options/)
is available without plugin support.

## Configuration

### `image` (optional, string)

Docker image to run. Defaults to `pragent/pr-agent` (the official PR-Agent CLI image).

### `version` (optional, string)

Image tag. Defaults to `latest`. Pin this in production pipelines.

### `describe` / `review` / `improve` (optional, boolean)

Which PR-Agent tools to run, in that order. All default to `true`.

### `model` (optional, string)

Sets `CONFIG__MODEL` for the run, e.g. `anthropic/claude-sonnet-4-6` or `gpt-5.5-2026-04-23`.
See [supported models](https://qodo-merge-docs.qodo.ai/usage-guide/changing_a_model/).

### `pr_url` (optional, string)

Explicit pull request URL. Normally the plugin derives it from `BUILDKITE_REPO` +
`BUILDKITE_PULL_REQUEST` (github.com, bitbucket.org and gitlab.com are recognized).
Required for self-hosted git servers (e.g. GitHub Enterprise — also set
`GITHUB__BASE_URL` and `GITHUB__APP_URL` as needed).

### `env` (optional, array of strings)

Names of extra environment variables to forward into the container (in addition to the
automatic `SECTION__KEY` forwarding), e.g. proxy settings.

## Requirements

- Docker available on the agent.
- **Build Pull Requests** enabled in the pipeline's git provider settings — otherwise
  `BUILDKITE_PULL_REQUEST` is empty even when the branch has an open PR, and the plugin
  skips.

## Limitations

- Comment-triggered commands (`/ask`, `/improve` written in a PR comment) cannot work
  from CI — they need webhook events. Use the
  [PR-Agent GitHub App or polling server](https://qodo-merge-docs.qodo.ai/installation/github/)
  alongside this plugin if you want interactive commands.

## Developing

Run the linter and tests with Docker:

```shell
docker run --rm -v "$PWD:/plugin:ro" buildkite/plugin-linter --id elijahchancey/pr-agent
docker run --rm -v "$PWD:/plugin:ro" buildkite/plugin-tester
```

## License

Apache-2.0 (same as PR-Agent).
