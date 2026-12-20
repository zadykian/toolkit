# An integration branch

An umbrella issue's sub-issues land on one branch, `feat/NAME`, and that branch lands on `main` by
one PR of its own. So each sub-issue is checked and merged alone, several are reviewed side by
side, and `main` takes the feature whole. Only an umbrella takes one: a lone issue's PR or stack
rests on `main`.

## Start it

- Cut `feat/NAME` from `origin/main`, NAME being the umbrella's subject, and push it.
- Take the sub-issues in the order they wait for each other. Plan the one at hand alone: the next
  one's plan follows its last commit.
- A sub-issue's PR has `feat/NAME` as its base, and so has the bottom of its stack. One that waits
  for a sub-issue yet to land rests on that one's head branch instead.

## A chain

Up to 5 PRs stand open on the branch at once, so that each is reviewed apart, side by side. Each
rests on the head branch of the PR it waits for, and the bottom one on `feat/NAME`. The check
counts each PR of the chain, those of a stack too, toward a stack's cap.

- Open the next sub-issue at the chain's top once one below it lands.
- A fix that a review finds folds into its commit, from the chain's top branch, as a lower PR of a
  stack takes one: `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash --update-refs origin/feat/NAME`.
- The branch may break between two of its merges, as `main` takes it whole. So a review of a
  design or a chain that lands on it judges the end state alone. A state between two merges is no
  finding, and a reviewer's brief asks for none.

## Land a sub-issue

Once its checks pass, and the reviews the repository asks for are done, merge it yourself, by a
merge commit, where your own build cut the branch. On a branch that the maintainer cut and shares,
the maintainer merges, and a request to retarget onto it asks for a base change alone, as
[restack.md](restack.md) says.

```sh
gh pr merge <number> --merge          # one PR
gh stack merge <top> --merge --yes    # a stack, all of it under one merge
```

- Never squash or rebase-merge it: its commits land as its checks read them.
- Merge into the integration branch alone, and only the chain you were given. Landing on `main`
  is the maintainer's, as `land` does it.
- A chain lands bottom first. As the repository deletes a merged head branch, GitHub retargets the
  PR above it onto `feat/NAME`. Where it does not, retarget that PR before its merge:
  `gh api -X PATCH repos/OWNER/REPO/pulls/N -f base=feat/NAME`.
- Cut the next sub-issue's branch from the chain's top branch, or from the new head where no PR is
  open: `git fetch origin && git switch -c <branch> origin/feat/NAME`.
- A fix to a merged PR is a new PR on the branch, with a `fix` commit. Rewrite the branch only as
  [Rewrite it](#rewrite-it) says.

## Its own PR

- After the first merge, open the branch's PR into `main`, as a draft. Its title is the umbrella's.
- Its description closes the umbrella and each sub-issue, as `Closes #12, closes #13`. GitHub
  closes an issue from a PR into the default branch alone.
- Its merges, and the commits they brought in, take no finding and count toward no size, as each
  sub-issue's own PR was checked.
- It stays a draft while a sub-issue is open, so CI's long jobs wait. Once the last one merges,
  mark it ready: `gh pr ready <number>`. Where the repository has post-merge jobs in
  place of long ones, as `ci` sorts them, the ready PR runs the short jobs alone. What its checks
  or its review then find goes in a new PR on the branch.
- Once the branch's PR is ready, a ready PR onto the branch trips the `pr-stack-base` rule of the
  `pull-requests` action. Open such a PR as a draft, wait for its checks, then mark it ready and
  merge it at once.

## Catch up with main

A rebase would rewrite the merges that GitHub signed, which the check reads by their SHAs. So
merge `main` in, on the branch itself, and sign the merge:

```sh
git fetch origin && git switch feat/NAME && git merge --ff-only origin/feat/NAME
git merge origin/main && git push origin feat/NAME
```

That merge takes no finding in the branch's own PR. Then bring the open chain onto the branch,
from its top: `git rebase --update-refs origin/feat/NAME`.

## Rewrite it

The branch's history may be rewritten once the maintainer approves a plan of it: the groups of
commits it keeps, and each one's message. Keep the trees that CI checked:

1. Note the old tip, `OLD_TIP=$(git rev-parse origin/feat/NAME)`, and start the branch again at
   its base: `git switch -C feat/NAME BASE`.
2. For each group, in order, commit the tree of its last commit:
   `git read-tree -u --reset LAST_OF_GROUP && git commit -F MSG`.
3. Fold each review fix into the commit its text came from: `git commit --fixup=SHA`, then
   `GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash BASE`.
4. Check that `git diff OLD_TIP HEAD` shows the review fixes alone, then push with the old tip as
   the lease: `git push origin --force-with-lease=feat/NAME:OLD_TIP feat/NAME`.
