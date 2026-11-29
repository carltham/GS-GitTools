# What is quizgate good for?

AI coding agents, such as Claude Code, Cursor or terminal-based LLMs, run with the developer's
own terminal permissions. They never sleep, and they occasionally hallucinate. A hallucinating
or compromised agent can run a destructive Git action, and it can skip local guardrails, hooks,
linters and formatters by adding --no-verify.

quizgate intercepts Git itself, not its hooks, on every developer machine where it is installed.
It filters out automated, destructive actions while preserving developer velocity:

- Read-only actions, and an editor's background checkpoints, pass straight through.
- Destructive actions, such as commit, push, rebase or reset, meet a friction gate: a quick
  challenge on the desktop. A human developer solves it in seconds. An autonomous agent cannot
  answer a desktop window, so it times out and the action is not run.
- Support installs it once per machine, for every user on it. Developers and their agents
  cannot change it or its challenges.
- Every call is recorded centrally, with who ran it, where, and which process started it, so
  you know exactly which agent triggered it.
- The installation can be verified at any time, by support or by the developer.

quizgate is a local safety loop. It complements server-side checks rather than replacing them,
and it keeps repository history safe and within human control before anything reaches the server.

## Scope

- Linux developer workstations with a desktop, one installation per machine.
- Covers every git call on the machine, by any user, editor or agent, and keeps working
  across git updates.

## What it does not do

- It stops careless and hallucinated actions, not an agent that deliberately goes around it.
  Anything running with the developer's shell can reach the real Git directly.
- It does not replace server-side protection, such as protected branches and required reviews.
- Anyone with administrator rights can change or remove it.
