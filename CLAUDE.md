# AgriKurditan: pointer for Claude Code

The game, NULL-METHOLOGY, lives in `afterbell/`; its instructions are there
and load from here:

@afterbell/CLAUDE.md

`.claude/agents`, `.claude/commands` and `.claude/skills` at the repository
root are links to `afterbell/.claude/`, so the game's agents, commands
(`/audit`, `/plan`, `/implement`, `/debug`, `/optimize`, `/test`,
`/release`) and skills load when Claude Code starts here. Edit them in
`afterbell/.claude/`, never through the links. This file and the links are
the owner's one approved exception to keeping all setup inside `afterbell/`
(2026-12-21).

`afterbell/.claude/settings.json` (its deny rules) and the rules in
`afterbell/.claude/rules/` are not linked: the deny rules' paths are written
from `afterbell/`. The safety rules in `afterbell/CLAUDE.md` apply either way.
