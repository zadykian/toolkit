# shellcheck shell=bash
# The cases of atomic-commits/check.sh on the stack of pull request #1, and the chain below it.
# Backticks quote the report's Markdown here, never a command.
# shellcheck disable=SC2016

# one answers the one commit of pull request #1, which changes no file.
one() {
    answer repos/o/r/pulls/1/commits '[{"sha": "1111111", "parents": [{}],
        "commit": {"message": "feat: add y"}}]'
    answer repos/o/r/commits/1111111 '{"files": []}'
}

# atomic runs the check.
atomic() {
    check atomic-commits
}

# A stack holds as many pull requests as GitHub links in it.
setup warns-on-a-stack-over-the-cap
one
answer repos/o/r/pulls/1 "$(pull '{"stack": {"size": 5}}')"
atomic
warnings 0
answer repos/o/r/pulls/1 "$(pull '{"stack": {"size": 6}}')"
atomic
warns 'title=atomic-commits%3A The stack holds over 5 pull requests::'
warns '#1 stands in a stack of 6 pull requests.'
warnings 1

# One stack is open at a time, a draft or not: none rests on the head branch of a pull request
# that is yet to land off the default branch. Outside a stack, the pull request's own base stands
# for the stack's.
setup warns-on-a-pull-request-on-a-stack-yet-to-land
one
answer repos/o/r/pulls/1 "$(pull '{"base": {"ref": "feat/x-1"},
    "stack": {"size": 2, "position": 2, "base": {"ref": "main"}}}')"
atomic
warnings 0
answer repos/o/r/pulls/1 "$(pull '{"draft": true,
    "stack": {"size": 2, "position": 1, "base": {"ref": "feat/x-5"}}}')"
answer 'repos/o/r/pulls?state=open&head=o:feat/x-5' '[{"number": 5, "base": {"ref": "feat/x-4"}}]'
atomic
warns 'title=atomic-commits%3A A pull request on a stack yet to land::'
warns '#1 rests on `feat/x-5`, the head branch of #5, which is yet to land on `feat/x-4`.'
warnings 1
summarizes 'gh pr edit 1 --base <branch>'
summarizes '/skills/atomic-commits/integration-branch.md'
answer repos/o/r/pulls/1 "$(pull '{"base": {"ref": "feat/x-1"}}')"
answer 'repos/o/r/pulls?state=open&head=o:feat/x-1' '[{"number": 4, "base": {"ref": "feat/x-0"}}]'
atomic
warns '#1 rests on `feat/x-1`, the head branch of #4, which is yet to land on `feat/x-0`.'
warnings 1
# An integration branch heads no pull request, or its own into the default branch.
answer repos/o/r/pulls/1 "$(pull '{"base": {"ref": "feature/x"},
    "stack": {"size": 2, "position": 1, "base": {"ref": "feature/x"}}}')"
answer 'repos/o/r/pulls?state=open&head=o:feature/x' '[]'
atomic
warnings 0
answer 'repos/o/r/pulls?state=open&head=o:feature/x' '[{"number": 3, "base": {"ref": "main"}}]'
atomic
warnings 0
answer repos/o/r/pulls/1 "$(pull '{"base": {"ref": "dev", "repo": {"default_branch": "dev"}}}')"
atomic
warnings 0
