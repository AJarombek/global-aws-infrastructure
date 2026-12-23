# Agent Instructions

## Merging into `main`

Every change lands through a pull request against `main`; never push to `main` directly. Squash and merge each pull
request (`gh pr merge <number> --squash --delete-branch`), so it's one commit on `main`. Don't create merge commits or
rebase-merge. To undo a pull request, revert its squashed commit (`git revert <commit>`) in a new pull request.
