---
name: egm-review-loop
license: Apache-2.0
disable-model-invocation: true
description: >-
  Reviews an implementation plan with the Elephant-Goldfish review loop.
  Spawns fresh read-only reviewers against the readiness standard, then hands
  findings to egm-resolve and applies approved fixes. Use when reviewing an
  implementation plan, a tech design, or when the user runs /egm-review-loop.
---

# Goldfish Review: Loop (Orchestration Driver)

You are in Cursor. Resolve `agents/` and `standards/` next to this `SKILL.md`.
Spawn a fresh general-purpose subagent per reviewer and tell it to read its
persona file first. Pass only the target, the resolved line range, the
standard path (if any), `Mode: REVIEW`, and the explicit Goldfish context.
Do not pass parent deliberation or history. Each reviewer is read-only.

If no subagent tool is available, stop and tell the user: a review in the same
context is not a Goldfish review.

Do not spawn `agents/synthesizer.md`. Cursor cannot nest that swarm. Read the
file for how to deduplicate and group findings, then consolidate in this
conversation. Ignore its `resources/document_standards/` path; standards in
this pack live in `standards/`.

Write reports in the working directory. Never write them into this skill
directory.

Upstream: `google/elephant-goldfish-model` `egm-review-loop` at
`d306fb1fe813115d2ee5da11abb3fc949f4962ee`. This pack vendors
`implementation_readiness`, `codebase_details`, `synthesizer`, and
`implementation-readiness-standard` only.

## Overview

This skill acts as the central orchestration engine driving the multi-agent
review loop. It coordinates two distinct agent memory models:

*   **The Goldfish (Adversarial Auditors)**: Subagents spawned in isolated,
    fresh context windows to catch unstated assumptions without historical bias.
*   **The Elephant (Persistent Resolver)**: The primary agent context holding
    institutional knowledge to evaluate findings and apply approved repairs.

The driver manages argument intake, resolves paths for reviewers and standards,
unconditionally re-parses target line ranges before every iteration, spawns
concurrent specialized Goldfish auditors based on configuration, and coordinates
with the Elephant context to resolve findings.

## Delegation

A Goldfish runs in a fresh context with no conversation history. In Cursor,
spawn a general-purpose subagent for each reviewer. Tell it to read
`agents/<file>.md` first, then pass the prompt and wait for the report. Use
direct dispatch. Do not spawn the synthesizer.

## Inputs

The caller or user provides exactly these parameters:

*   **`TargetFile`**: Absolute or relative path to target document.
*   **`SemanticTarget`**: Descriptive targeting string (e.g., *"Target the H4
    block with SS-ID 'S1.12'"*), or `full file`.
*   **`Reviewers`**: List of reviewer names (shortnames or paths).
*   **`Standards`**: Mapping of reviewer names to standard names (shortnames or
    paths).
*   **`GoldfishContext`**: A reading list (source files, directories, or
    documentation URLs) fed to reviewers to establish their baseline. An empty
    list from the caller counts as provided; do not ask for it again. Some
    reviewers cannot open URLs, so before the first round save the raw page of
    each URL as a new file in the working directory (or your harness's artifact
    directory) and pass its absolute path instead. If a page cannot be saved,
    ask the user for a local copy and end your turn; if no one can answer,
    as in a headless run, leave it out, tell the user, and keep going.

## Implementation-plan defaults

This skill reviews implementation plans. Fill any omitted input except
`TargetFile` before asking another question:

*   **`SemanticTarget`**: `full file`.
*   **`Reviewers`**: `implementation_readiness` and `codebase_details`.
*   **`Standards`**: `implementation_readiness` maps to
    `standards/implementation-readiness-standard.md`. `codebase_details` has
    no document standard; it reads the repository through `GoldfishContext`.
*   **`GoldfishContext`**: an empty list, which counts as provided.

Ask only for what is still missing after these defaults. `TargetFile` is the
usual missing input. If a default was applied, show the target, reviewers, and
standards and ask the user to confirm before the first swarm. If the user
already supplied every input, start the loop.

## Path & Standard Resolution Logic

When resolving names in `Reviewers` and `Standards`, paths are next to this
`SKILL.md`:

*   **Reviewer Shortnames in this pack**: `implementation_readiness` →
    `agents/implementation_readiness.md`. `codebase_details` →
    `agents/codebase_details.md`. The persona file defines the reviewer's
    core mandates, audit vectors, and output format.
*   **Standard Shortnames in this pack**: `implementation-readiness-standard`
    → `standards/implementation-readiness-standard.md`.
*   **Not vendored**: `design_critic`, `structural`, `style`, `comprehension`,
    `zoom_out`, and the other document standards are not in this pack. If the
    user names one, ask for a file path.
*   **Custom Paths**: If the name contains a slash (`/`), treat it as an
    absolute or workspace-relative path and read it directly.

## Execution Workflow

### Step 1: Intake & Configuration UX

Evaluate the provided inputs (`TargetFile`, `SemanticTarget`, `Reviewers`,
`Standards`, `GoldfishContext`) after applying the implementation-plan
defaults.

1.  **Identify Missing Inputs**: Determine which of the required parameters are
    still missing. `TargetFile` cannot be defaulted.
2.  **Interactive Onboarding**:
    *   If **all** inputs are present, proceed to Step 2.
    *   If something required is still missing, prompt the user **only for the
        missing inputs**, one at a time via chat messages.
3.  **Confirm Configuration**: When a default filled a gap, display the
    consolidated plan (Target, Reviewers, and mapped Standards) and ask the
    user to confirm before proceeding.

### Step 2: The Sharpening Loop (Iterative Cycle)

Execute the following sequence in a continuous loop:

#### 2.1 Unconditional Target Resolution

Before every iteration, unconditionally re-scan `TargetFile` by reading it
and using the stable `SemanticTarget` string (e.g., locating the target header) to
dynamically determine the updated absolute start and end line numbers. This
ensures absolute accuracy even if the file was edited in prior rounds. (If `full
file` mode is specified, confirm full-file line bounds).

#### 2.2 Review Swarm Execution

1.  **Launch Subagent Swarm** by direct dispatch. Spawn each requested
    reviewer as its own general-purpose subagent. Instruct each subagent to
    first read its persona definition in `agents/{name}.md`, then audit
    `TargetFile` at the resolved line range against its designated standard
    in `standards/` when it has one, supplying `GoldfishContext` and
    `Mode: REVIEW`.
    *   Each reviewer produces findings with severity (🔴 Blocker, 🟡 Major, 🟢
        Nit), line numbers, discrepancy descriptions, and rationales.
2.  **Consolidate Findings**: Read `agents/synthesizer.md` for deduplication
    and severity grouping. Do not spawn it. Collect all findings across
    reviewers into a single flat `FindingsList`. Give each finding a stable id
    (`<reviewer>-<round>-<n>`) and record its reviewer, severity, and affected
    scope.
3.  **Failed Reviewers**: A reviewer that times out, fails, or returns no report
    did not review. Retry it once. If it fails again, record it as **not run**
    in the report. Never count it as a reviewer with zero findings.

#### 2.3 Aggregated Resolution Hand-off

1.  Pass `TargetFile`, the active line range, and the aggregated `FindingsList`
    to the **`egm-resolve`** workflow. Follow that skill in this conversation.
    Do not spawn a subagent for resolve.
2.  Execute the resolution workflow in the primary Elephant context:
    *   Categorize findings into `CONTEST`, `ESCALATE`, `PROPOSE FIX`, or
        `DECLINE` as `egm-resolve` specifies.
    *   Save `goldfish_review_report.md` with your file-writing tool.
    *   Present the interactive decision gate (Auto accept, Continue, Interactive
        breakdown).
    *   Apply approved text repairs to `TargetFile` using your file-editing tool.

#### 2.4 Iteration Check & Turn Boundary

Fresh reviewers sample differently each round, so a round with zero findings
is rare even when the document improves. Use these rules instead:

*   **Settled findings**: A finding is settled when it is contested or
    recorded without a fix (accepted risk). Keep the settled list across
    rounds. If a new reviewer raises a settled finding again (same affected
    scope, same issue), do not re-open it.
*   **Fixed findings**: An applied fix does not settle a finding. If a later
    reviewer raises the same issue at the same scope, the fix failed or a
    later edit reintroduced the issue. Re-open the finding.
*   **Clean round**: A round is clean when no reviewer raises a Blocker or
    Major finding that is not settled. Nits do not block. A reviewer recorded
    as not run makes the round not clean. Decide this from the review results,
    before you apply the fixes of that round.
*   **Converged**: Two consecutive clean rounds. One clean round is not enough,
    because the next fresh reviewer can find a different gap in the same text.
*   **Cap**: 5 rounds.
*   **Churn**: A new finding is at the scope of an applied fix, and reverting
    that fix would resolve it.

On converged, go to Step 3. On cap or churn, write a short list of the open
findings by severity, then ask the user one question: accept and proceed,
continue past the cap, or return the document to drafting.

**Crucial Turn-Taking Requirement**: After the resolution phase finishes for a
given round, the loop driver **MUST respect the turn-taking checkpoint in
`egm-resolve`**. The driver must remain idle across human turns,
only looping back to Step 2.1 when the user explicitly confirms they wish to run
another round of review.

### Step 3: Output Boundary & Final Checkpoint

Upon completion (converged, cap or churn accepted by the user, or manual
halt):

*   **Programmatic Callers**: If running as a subflow of `egm-review`, exit
    cleanly to hand execution back to the parent workflow.
*   **Manual Invocations**: Output a summary of completion in chat: *"The review
    loop has completed after [N] rounds ([converged | accepted at cap | halted]).
Open findings are in the report. Would you like to proceed to
    the next stage, or do you have any final questions?"*
