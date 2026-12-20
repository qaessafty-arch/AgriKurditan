---
description: Run the right verification for the current changes and report it honestly
argument-hint: "[filter or area; empty = tests for changed files, then full suite]"
---
Scope: $ARGUMENTS

Follow the `testing-regression` skill (`afterbell/.claude/skills/testing-regression/SKILL.md`).
Check `command -v godot` first. Report each level separately: static inspection,
automated tests, headless/smoke, visual, Android device, Windows PC — with results,
or NOT RUN and why. Never invent or reuse old results.
