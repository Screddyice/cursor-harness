# cursor-harness

The Cursor side of the personal agent harness, next to
[claude-code-harness](https://github.com/Screddyice/claude-code-harness),
[codex-harness](https://github.com/Screddyice/codex-harness) and
[devin-harness](https://github.com/Screddyice/devin-harness). It gives every Cursor cloud agent
the same harness a Claude or Codex session gets: the global rules, `/consult`,
`/plg-consult`, PLG skills, Implegence `cmem-push` checkout review with Devin only,
smart-agents and token tracking.

## Cursor cloud environments

Add this line to the install step of each Cursor cloud environment (Cloud Agents → the
environment → Configuration → Install script). If the environment already has an install
script, put it on a new line after the existing commands:

```bash
curl -fsSL https://raw.githubusercontent.com/Screddyice/cursor-harness/main/scripts/cloud-bootstrap.sh | bash || echo "cursor harness not installed"
```

`scripts/cloud-bootstrap.sh` does this on each build:

| Piece | Where it lands |
|---|---|
| Harness rule: `examples/rule-header.mdc` followed by claude-code-harness's global instructions, always applied | `~/.cursor/rules/harness-global.mdc`, and `.cursor/rules/harness-global.mdc` in each checkout |
| `/consult`, `/plg-consult`, PLG skills, and smart-agents' `operational-lessons` | `~/.cursor/skills` (plus the Claude and Codex skill folders), linked into `.cursor/skills` in each checkout |
| Implegence `cmem-push` checkout review (Devin only) | `~/.local/share/cmem-push`, installed by claude-code-harness's `scripts/cloud-components.sh` |
| Token tracking for the Claude and Codex CLIs on the box | Token Monitor's pinned cloud collector, through claude-code-harness's `scripts/cloud-components.sh cursor` |

Cursor cloud agents read rules and skills from the repository's `.cursor` folder, so the
bootstrap writes there as well as under `~/.cursor`. Each path it adds goes in that checkout's
`.git/info/exclude`, so it never shows in `git status` and `git add -A` skips it. A rule or skill
folder the repository already has under the same name is left alone. Checkouts are the git
repository holding the current directory plus every checkout in `/agent/repos`; set
`CURSOR_HARNESS_CHECKOUTS` to list them yourself.

Two pieces need no step here:

- **smart-agents** (`corpus_search`): install the `smart-agents` Cursor plugin at account scope from
  `Screddyice/smart-agents` and set its two variables in Plugins → Configure. Hosted cloud agents load
  account plugins when they start.
- **Cursor's own usage**: Token Monitor reads it from Cursor's billing on the desktop.

Review hooks, the `consult_peer` server and logins for the Claude and Codex CLIs come from
llm-jury's Cursor cloud install. No secret is written by this repo. The harness follows `main` on
every build; set `CURSOR_HARNESS_REF` and `CLOUD_SKILLS_REF` to a tag or branch to pin it. The
`|| echo` keeps a GitHub outage from failing the build, so read the build log for
`cloud-bootstrap: Cursor harness <commit> installed`.

## Cursor on a workstation

On the Mac, `python3 scripts/sync-cursor.py apply` in claude-code-harness copies the Claude rules
and MCP servers into `~/.cursor`, and `scripts/skills-sync.py apply` links the skills into
`~/.cursor/skills`. This repo does not repeat either.

## Checks

```bash
bash scripts/verify.sh
shellcheck -S warning scripts/*.sh
```

GitHub Actions runs both on pull requests and on pushes to `main`.

## License

MIT
