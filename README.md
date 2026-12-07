# Cursor review skills

Three Cursor skills. Each one is a directory with a `SKILL.md`. Imported review
method text is verbatim from the pins below. The new prose is the `ps-pr-review`
orchestrator, the Cursor preambles, and the implementation-plan defaults.

| Skill | Command | What it does |
|-------|---------|--------------|
| `ps-pr-review` | `/ps-pr-review` | Reviews a pull request or diff with both imported skills. Posts a GitHub review only after an explicit yes. |
| `ps-review-loop` | `/ps-review-loop` | Reviews an implementation plan with fresh read-only Goldfish reviewers, then hands findings to `/ps-resolve`. |
| `ps-resolve` | `/ps-resolve` | Categorizes findings, writes `goldfish_review_report.md`, stops for a choice, and applies only accepted fixes. |

## Pins

**PR review method.** [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) tag `0.6.19`, commit `57d90c8b288b6d87787e6451f24af6e095ef4488`. MIT, Copyright (c) 2025 Addy Osmani. Copies:

- `skills/ps-pr-review/imported/code-review-and-quality/`
- `skills/ps-pr-review/imported/security-and-hardening/`

See [skills/ps-pr-review/UPSTREAM.md](skills/ps-pr-review/UPSTREAM.md). Do not edit those trees in place.

**Implementation-plan review.** [google/elephant-goldfish-model](https://github.com/google/elephant-goldfish-model) commit `d306fb1fe813115d2ee5da11abb3fc949f4962ee` (plugin 0.1.1). Apache-2.0. This pack vendors those two skills as `ps-review-loop` and `ps-resolve` (upstream names `egm-review-loop` and `egm-resolve`), plus the `implementation_readiness` and `codebase_details` personas, the synthesizer reference, and `implementation-readiness-standard`. The other EGM skills are not included.

## Install

```bash
scripts/install-cursor-skills.sh
```

The script copies the three skill directories. It does not symlink. It replaces
only `ps-pr-review`, `ps-review-loop`, and `ps-resolve`.

| Flag | Destination |
|------|-------------|
| *(none)* | `files/skills` inside the user Agent Store, when exactly one `t*-u*` store exists under `~/Library/Application Support/Cursor/AgentStores` |
| *(none, no single store)* | `~/.cursor/skills` |
| `--dest DIR` | `DIR` |
| `--project REPO` | `REPO/.cursor/skills` |

It refuses `~/.cursor/skills-cursor`. After it prints the destination, reload
Cursor and invoke `/ps-pr-review`, `/ps-review-loop`, or `/ps-resolve`.
