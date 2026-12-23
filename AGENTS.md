# AGENTS.md

`cursor-harness` is the Cursor side of the personal agent harness. It owns Cursor-only pieces:
the harness rule, how it reaches a Cursor cloud checkout, and Cursor cloud setup.

- Claude Code hooks, skills, global instructions and the shared cloud components
  (`scripts/cloud-components.sh`, `config/cloud-pins.env`) live in
  [claude-code-harness](https://github.com/Screddyice/claude-code-harness).
- Codex configuration lives in [codex-harness](https://github.com/Screddyice/codex-harness).
- Review hooks, the `consult_peer` server and JEV live in [llm-jury](https://github.com/Screddyice/llm-jury).

Don't copy instruction text into this repo: the rule is built from claude-code-harness's
`examples/CLAUDE.md.global.example` at install time, so there is one copy to edit.

## Checks

```bash
bash scripts/verify.sh            # every script parses, then the tests run
shellcheck -S warning scripts/*.sh
```

Never commit secrets, tokens, account identifiers, client names or `/Users/<name>/...` paths.
Every change goes through a pull request; CI is GitHub Actions (`.github/workflows/ci.yml`).
