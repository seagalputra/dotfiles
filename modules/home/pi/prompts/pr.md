---
description: Push the current branch and open a pull request
argument-hint: "[instructions]"
---
Open a pull request for the current branch.

1. Inspect the repository: run `git status`, `git branch --show-current`, `git log --oneline` against the base branch, and `git diff <base>...HEAD`. Find the base branch from the remote's default branch or the branch this one tracks.
2. Make sure the branch is ready: commit any work you are asked to include, and push with `git push -u origin <branch>`. If you are on the default branch, create a descriptively named branch first instead of pushing to the default branch.
3. Check for an existing pull request with `gh pr list --head <branch> --state open`; if one exists, update it or report it rather than creating a duplicate.
4. Write the title in the repository's commit style and a body with a short summary of what changed and why, plus how it was tested, wrapped at about 72 columns. Follow any pull request template in the repository. Do not add any attribution: no `Co-Authored-By`, `Signed-off-by`, "Generated with ..." or similar lines, footers, or comments.
5. Create the pull request with `gh pr create --base <base> --head <branch>` (never force-push or skip hooks), then report the URL.

Extra instructions: ${@:-none}
