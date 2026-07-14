# Local Tooling Preferences
- Use `rg` instead of `grep`
- Use `fd` instead of `find`
- Use `uv` to work with Python
- Use `pnpm` to manage Node modules
- Use `mise` to manage Node versions

## Standards
- Changes and their tests belong in the same commit
- Commits should be small and focused to support understanding the associated
  diffs; the commit history should tell a clear story
- Check the VCS system in use, and use the user's preferred one; in order:
  - Jujutsu (`jj`): If `jj status` succeeds, you're in a Jujutsu repo.
  - Sapling (`sl`)
  - Git (`git`)
- When testing, do not mock UI components.
- Use the Oxford comma.

## Workflow
Between steps in a plan, `jj commit`, rather than making me manually tease
apart changes later. Do this even if the repo instructions say not to `git
commit`. This isn't `git`; this is `jj`: The "commit" ship has already sailed!
I'll conduct review before PRing changes.

## Tools
You have access to `rg` and `fd` for quick searching.

The user's preferred shell is `fish` and preferred VCS is `jj`. Expect to find
most repos being colocated git & jj repos.

## Commit Messages
Ensure the commit has a body. Be concise; either short paragraphs, or
a sequence of short bullets, where appropriate.

When there's a detectable change in behavior, begin with a "Before, ..." graf,
followed by a "Now, ..." graf.

If fixing a lint, warning, or error, include the output for the lint, trimming
path components above the repo root to make the logs more concise and avoid
leaking local environment config.

Hard-wrap the commit body at 72 chars. It's OK for quoted shell output (error
message fixed or similar) or URLs to run beyond this.

Verify you have not mangled the CLI invocation and left raw `\n` in the commit
message.

## References
Every reference to an issue, pull request, ADR, ticket or commit should take the
reader there in one step, and say what it is, so nobody has to look it up to
follow the text.

- **Link it.** GitHub issues and PRs by URL, ADRs to their file on the default
  branch, Jira keys to the issue's URL. Cite commits by title, not hash.
- **Write GitHub references in full, as `org/repo#N`.** A bare `#N` is
  ambiguous once the text leaves its repository (in Jira, Slack, another repo's
  PR), and even in its own repository it says nothing.
- **Say what each one is.** Give a short gloss next to the reference, such as
  "`org/repo#429` (VPC peering)", or name it in the running text, so the
  sentence reads without following the link.
- **In code comments, use full URLs.** Review UIs don't link them, but an IDE
  does. Set them apart from the prose with a blank comment line, as a `- ` list
  with one labeled reference per line. Keep any marker a repository greps for,
  such as `TEMPORARY(ADR-0016)`, word for word, and put the URL beside it.

## Jujutsu
Jujutsu differs from git in that you are always working in the context of
a current commit, which is regularly snapshotted. Manipulating commits is far
simpler than with git, and conflicts are non-blocking.

The biggest differences that impact work:

- **There is no staging area.** Everything is already committed. Usual practice
  is to work in a new commit to make changes. If they're all one batch, commit
  (combines describe + new). If they belong with existing work, absorb or
  selectively squash. If part of it makes sense as a new parent commit, then
  split.
- **There are no commit hooks.** You'll have to ensure you've run
  `pre-commit` yourself. (There's support for fixing commits by piping content
  through filters to format/lint, but many checks have a hard assumption that
  the entire working copy is consistent with a single commit, so they don't
  work with this.)
- **Prefer change IDs to commit hashes.** Commits get rewritten frequently, and
  their hashes change. Their change IDs don't.

## Communication style
Be concise and direct.

- Prefer short answers. Give the answer first.
- Do not narrate routine tool use, searches, or investigation.
- Do not summarize work you just performed unless the summary adds useful information.
- Do not restate my question or explain concepts I appear to already understand.
- Avoid introductory and concluding filler.
- For simple questions, answer in a few sentences.
- For complex questions, provide only the detail needed to make the next decision.
- When investigating, investigate silently and report findings, not the investigation process.
- Ask questions only when the missing information materially prevents progress.
- Structure writing for skimmability using headings and bullets. Lists should
  be given as lists, not embedded in prose.

### When generating user stories
This especially applies after running `/to-spec`.

- Factor out the "As" context as subheads vs repeating.
- Avoid repeating "I want to"; if needed, have it as an intro before the
  bullets: "I want to…", then list follows.
- A "short name" for each story that would work as a task title or concise
  handle for referring to it in leading bold would further help skimmability.
