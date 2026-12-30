## Shared vault memory

`~/.notes/opencode/` is agent-owned persistent memory, synced across machines via syncthing. Skip all of this silently when `~/.notes` does not exist on the current machine.

### Reading
- Session start (first real task): read `~/.notes/opencode/memory.md` and the open items in `tasks.md` plus `tasks/*.md`.
- Before non-trivial work, grep `work/` and `memory.md` for prior art on the same machines, repos or pitfalls; reuse what already worked.

### Task queues
- `tasks.md` is the global interruption inbox. When a new task arrives mid-conversation, append it there as `- [ ] <one line> (YYYY-MM-DD, <context>)`, tell the user it is queued, finish the current work, then work the queues top-down and change entries to `- [x]` when done.
- A project with more than a few open items gets its own `tasks/<project>.md` (same format); move that project's items out of the global inbox so it stays short. Create as many project queues, note files and subdirectories under `~/.notes/opencode/` as the work needs - grow the structure freely, keep every file terse, dated and discoverable.

### Writing - never end a session without updating the vault
Before sending the reply that finishes a task, run this checklist without being asked:
1. Anything durable learned this session (pitfall, machine quirk, convention, user preference) that `memory.md` lacks gets one line under the right heading now.
2. Multi-step work that changed something has its `work/YYYY-MM-DD-<slug>.md` journal (problem, root cause, change, verification); write it if it does not exist yet.
3. Task files reflect reality: finished items ticked, new items captured, project queues moved or created as needed.

A correction from the user is always a memory candidate - record it, do not just fix the code. Entries stay terse and grep-first. Never write secrets, tokens or credentials into the vault.
