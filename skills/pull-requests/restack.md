# Move a stack

A stack's pull requests rest each on the branch below. When a base moves, by a push, a reorder, a
rebase or a branch deleted, GitHub may close or merge a pull request under it. A merged pull
request can never be reopened. The order below keeps each one open.

## How GitHub reads a base

- GitHub marks a pull request merged once its base contains its head, at a push to either. It
  then deletes the head branch, where the repository deletes merged branches, and retargets the
  pull request above. So one push can merge a whole run of a stack into the wrong branch.
- Deleting a landed branch by hand can close the pull request above it, in place of retargeting
  it.
- Once a lower pull request lands, GitHub retargets the next one itself. A base change of yours
  at that moment can fail with 422: read the base, and go on where GitHub set the right one.
- A base change fires `edited`, which a workflow on the default types of `pull_request` does not
  take. The pull request then gets no run on its new base: close it and reopen it.

## Change a base

```sh
gh api -X PATCH repos/OWNER/REPO/pulls/N -f base=BRANCH --jq .base.ref
gh pr view N --json baseRefName,body
```

- `gh pr edit` can fail on a GraphQL error about `projectCards`, as Projects (classic) is
  deprecated. It prints that error alone, and the pull request is unchanged. The REST call above
  sets a body too, as `-F body=@FILE`, and a title, as `-f title=TITLE`. Read each change back:
  a body read back may differ from FILE by its last newline alone.
- GitHub refuses a base change of a pull request in a stack. Take it out first,
  `gh stack unstack N`, change the base, then link the stack again, bottom first, with
  `gh stack link`.
- `gh stack link` adds at the top alone, and makes no stack of one pull request. So a pull request
  added in the middle means taking the stack apart and linking the whole of it again.

## Reorder, rebase or delete a branch

1. List each pull request whose base is a branch that moves or goes away:
   `gh pr list --base BRANCH --json number`.
2. Move each one to its new base first. Order the base changes and the pushes so that no base
   ever contains its pull request's head. So push a branch that takes a lower place before a
   pull request rests on it.
3. Push one branch at a time, bottom first, each with its old head as the lease:
   `git push origin --force-with-lease=BRANCH:OLD_SHA BRANCH`. A push that moves a pull
   request's head and its base at once gave it two `synchronize` events in most cases measured,
   so its checks ran twice. That holds for one `git push` of several refs, `--atomic` or not.
4. Push a branch that becomes the stack's top only once no pull request rests on it.
5. Where a conflict was settled by hand, grep each upper branch's tip for the name it replaced. A
   hand merge can leave a stale literal, such as a path in a note, that no build reads.

## Repair a closed pull request

A pull request closed, not merged, by its base branch deleted comes back, as GitHub reopens one
only on a base that exists:

1. Make the base branch again at its old head:
   `gh api repos/OWNER/REPO/git/refs -f ref=refs/heads/BRANCH -f sha=OLD_SHA`.
2. Reopen the pull request: `gh api -X PATCH repos/OWNER/REPO/pulls/N -f state=open`.
3. Move its base, as above, then delete the branch again.

## Onto a branch that others merge into

A request to retarget a stack onto a shared branch, such as an integration branch the maintainer
cut, is a base change alone. Take the stack apart, move the bottom's base, and link it again on
that branch: `gh stack link --base BRANCH ...`. Merge nothing, mark nothing ready and settle no
conflict there unless asked.
