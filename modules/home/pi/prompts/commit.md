---
description: Stage changes and create a commit with a generated message
argument-hint: "[instructions]"
---
Commit the current changes.

1. Inspect the worktree: run `git status`, `git diff` (unstaged), `git diff --cached` (staged), and `git log -8 --oneline` to learn the repository's commit style.
2. Stage the files that belong together for this change using explicit paths. Do not blindly `git add -A`; leave unrelated edits, build output, and anything that looks like a secret uncommitted.
3. Write a commit message that matches the repository's existing style: a concise imperative subject line (e.g. `feat: ...` or `refactor: ...` when that is the convention), plus a body wrapped at about 72 columns when the change needs explanation. Do not add any attribution: no `Co-Authored-By`, `Signed-off-by`, "Generated with ..." or similar trailers, footers, or comments.
4. Commit with `git commit`. Do not use `--no-verify` and do not amend an existing commit unless asked.
5. Report the short hash and subject. If changes remain uncommitted, say which and why.

Extra instructions: ${@:-none}
