---
description: Release-readiness check for Android and Windows (never publishes)
argument-hint: "[version or commit]"
disable-model-invocation: true
---
Release candidate: $ARGUMENTS (current HEAD if empty)

Follow the `release-preparation` skill (`afterbell/.claude/skills/release-preparation/SKILL.md`).
Use the security-auditor and qa-engineer agents. Do not build for publication,
sign, tag, upload or publish. Output the readiness table and the owner decisions needed.
