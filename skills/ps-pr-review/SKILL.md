---
name: ps-pr-review
description: >-
  Review a pull request or diff with the imported code-review-and-quality and
  security-and-hardening skills (addyosmani/agent-skills 0.6.19). Use when
  asked to review a PR, a diff, or to comment on a pull request. Posts a
  GitHub review only after an explicit yes. Does not merge.
disable-model-invocation: true
---

# PR review

Review the change with both imported skills. Chat holds the draft. The shared
record, after the user says yes, is one GitHub pull-request review.

Method (read these; do not review from memory):

- [code-review-and-quality](imported/code-review-and-quality/SKILL.md) —
  five axes, severity labels, structural remedies, checklist
- [security-and-hardening](imported/security-and-hardening/SKILL.md) —
  trust boundaries, red flags, checklist for surfaces the diff touches

Those files are verbatim from addyosmani/agent-skills `0.6.19`. See
[UPSTREAM.md](UPSTREAM.md). Open a referenced checklist only when that axis is
in play
([security](imported/security-and-hardening/references/shared/security-checklist.md),
[performance](imported/code-review-and-quality/references/shared/performance-checklist.md),
[hardening patterns](imported/security-and-hardening/references/hardening-patterns.md)).
`performance-optimization` and `constraint-driven-development` are named by the
upstream skill and are not in this pack. Use the vendored performance checklist
and the mutation check written in code-review-and-quality. Do not invent the
missing skills.

## Non-negotiable

1. Review the PR head SHA, not unrelated uncommitted edits. If the local
   `HEAD` does not match that SHA, review `gh pr diff` for that SHA and do
   not treat the working tree as evidence.
2. Apply both imported skills. Security comments come from
   security-and-hardening, not from a skim of the security axis.
3. Every finding is tied to this diff, labeled with the upstream severity
   (`**Critical:**`, required with no prefix, `**Nit:**`, `**Optional:**` /
   `**Consider:**`, `**FYI:**`), and includes a remedy. Drop a finding when
   callers, guards, or tests already rule it out. Separate pre-existing
   defects from regressions. Zero findings is a valid result.
4. Do not merge, push, close, or edit the PR body.
5. Post only after **explicit authorization**. Show the draft first.
   Authorization to post is not authorization to `APPROVE` unless the user
   says to approve and there are no Critical or Required findings.
6. Post **one** pull-request review: inline comments on diff lines, summary in
   the review body.
7. If the PR head moves after the draft, stop and re-review. Do not post
   comments against the old SHA.

## Inputs

1. **Pull request or diff** — URL, `{owner}/{repo}#{N}`, the open PR for the
   current branch (`gh pr view`), or a pasted diff.
2. **Spec or task** — optional. When present, a mismatch with an approved
   requirement is a Required finding (Critical when the diff contradicts it).
   Do not invent product behavior the spec does not state.
3. **Project conventions** — when the checkout contains `AGENTS.md` or
   `.cursor/rules/`, read them before style comments. A project style guide
   outranks preference.

## Process

### Gather

- For a PR, resolve owner, repo, number, URL, base ref, and **head SHA** with
  `gh pr view --json`. Fetch the patch with `gh pr diff`.
- Read the PR body and commit subjects for intent.
- Note whether local `HEAD` equals the head SHA. Name that fact in the review.
- If the diff is about 1000 changed lines and is not a deletion or a
  mechanical rewrite, the summary must say to split it (Required), per the
  imported sizing guidance.

### Review

Follow the imported review process: context, tests, implementation across the
five axes, severity, verification story.

For each changed file, read enough surrounding code to confirm or drop a
finding. When the diff touches auth, input, queries, secrets, uploads,
outbound URLs, or LLM output, walk the matching security-and-hardening
section and its checklist. When it touches queries, loops, rendering, or
unbounded fetches, walk the performance checklist.

Before running tests, confirm the checkout is clean and `HEAD` is the reviewed
SHA. Name that SHA next to the result.

### Draft

Write `ps-pr-review-{owner}-{repo}-{N}.md` in the working directory (for a pasted
diff, `ps-pr-review-diff.md`). Use this shape:

```markdown
# PR review — {owner}/{repo}#{N}

Advisory review of `{head_sha}` using code-review-and-quality and
security-and-hardening (addyosmani/agent-skills 0.6.19).

## Context

- Intent:
- Spec checked:
- Checkout: HEAD matches this SHA | reviewed from gh pr diff only
- Size:

## Axes walked

Correctness, readability, architecture, security, performance, verification.
Mark each clean or findings.

## Findings

### F-01 — {title}

- Severity: Critical | Required | Nit | Optional | FYI
- Axis:
- Location: `{path}:{line}` side RIGHT|LEFT | summary-only
- Introduced by this diff: yes | pre-existing
- Finding:
- Remedy:
```

Show the draft in chat. Do not post yet.

### Authorize and post

Ask whether to post this review on the PR.

On yes, confirm the head SHA is unchanged. Event:

- Any Critical or Required finding → `REQUEST_CHANGES`
- Only Nit, Optional, Consider, or FYI → `COMMENT`
- No findings, and the user explicitly says to approve → `APPROVE`

"Post" alone is never `APPROVE`. If the API rejects `REQUEST_CHANGES`, repost
once as `COMMENT` and say so.

Write `ps-pr-review-{owner}-{repo}-{N}.review.json`:

```json
{
  "commit_id": "{head_sha}",
  "event": "COMMENT",
  "body": "{summary, including findings that are not on a diff line}",
  "comments": [
    {
      "path": "src/example.py",
      "line": 42,
      "side": "RIGHT",
      "body": "**Critical:** {defect}\n\n**Remedy:** {move}"
    }
  ]
}
```

`line` must appear in that commit's pull diff. `side` is `RIGHT` for the new
file and `LEFT` for a deleted line. Move any other finding into `body`.

```bash
gh api --method POST "repos/{owner}/{repo}/pulls/{N}/reviews" \
  --input ps-pr-review-{owner}-{repo}-{N}.review.json
```

If GitHub says a comment line is not part of the diff, move that comment into
the summary body and submit once more. Do not pick a nearby line.

If a review for this head SHA already exists, show its URL and wait for a
second explicit yes before posting another.

If `gh` is missing or unauthenticated, print the draft path and the command.
Do not claim the review was posted.

On no, leave the draft in the working directory and stop.

Do not commit the draft or the JSON unless the user asks.
