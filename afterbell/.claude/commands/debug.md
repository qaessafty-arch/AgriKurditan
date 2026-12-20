---
description: Investigate a defect to its cause and fix it with a regression test
argument-hint: "<symptom, where and how to reproduce>"
---
Defect: $ARGUMENTS

Follow section **C. Debug** of the `godot-development` skill
(`afterbell/.claude/skills/godot-development/SKILL.md`). Check `afterbell/docs/BUGS.md`
first. Find the cause before changing code; the fix needs a test that fails without it.
If the fix changes gameplay or design, stop and ask the owner.
