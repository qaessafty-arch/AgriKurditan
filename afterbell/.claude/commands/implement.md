---
description: Implement one owner-approved task on a feature branch, with tests
argument-hint: "<approved task or plan reference>"
disable-model-invocation: true
---
Task: $ARGUMENTS

1. Confirm the task was approved by the owner in this conversation or in a linked plan.
   If not, stop and run `/plan` instead.
2. Follow section **B. Implement** of the `godot-development` skill
   (`afterbell/.claude/skills/godot-development/SKILL.md`), and the rules in
   `afterbell/.claude/rules/`.
3. Use the specialist agent for the area (gameplay, world, combat, AI, multiplayer,
   technical art, Android) and the qa-engineer to verify.
4. Branch, small commits, push, draft PR. Never merge, force-push or touch files outside `afterbell/`.

Report: files changed, tests and results (TESTED / NOT RUN with reason), what is not done.
