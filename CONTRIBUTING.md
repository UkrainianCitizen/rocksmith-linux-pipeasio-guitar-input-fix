# Contributing

It's just me here, and reading a PR takes longer than generating one. Keep it
short and run it before you send it.

## Before you open a PR

- Search the issues and PRs, closed ones too. Somebody already on it? Try theirs
  and say what happened. That beats a second PR for the same thing.
- Bug fix? Send it. New feature, README section or docs page? Open an issue
  first. Hearing "no" is a lot cheaper before you've written the thing.
- Driver itself is broken? That's [PipeASIO](https://github.com/M0n7y5/pipeasio),
  I just install it.

No fix, just "ran it on Arch and it exploded"? Open an issue. Say your distro,
your Proton build, and what the script printed.

## What goes in the PR

- One problem. Found another one on the way? Second PR. Leave the cleanup and
  the reformatting out of both.
- The template, filled in, on one screen. If I have to scroll, cut it.
- What broke and how you know it's fixed. The diff already tells me what changed.
- Real output from before and after, a few lines of it. "Tests pass" is not
  proof, nothing in `tests/` has ever held a guitar.
- What you didn't test. "Never launched the game" is a fine answer. Me finding
  out later is not.
- Paths the script finds on its own. Your game folder isn't my game folder.

Logs love printing your username. Scrub it before you paste.

## AI

Go ahead, this repo was built with it. Name the model in the PR. You still run
the code, read your own diff, and answer my questions yourself. If I wanted to
talk to the chatbot, I have one at home.

## What gets closed

Five problems in one PR, an empty template, code you never ran, or a wall of
generated text. I'll say which one it was. Fix it, comment, and I'll reopen.

A PR can follow every rule here and still be a no.

If it goes in, your commits go in with your name on them. I don't squash.

## Tests

No CI. You're the CI.

- `tests/check-rules.sh`: run it every time. Checks that the script and README
  still follow this repo's own rules, like the required build flags and the
  table of contents. No network.
- `tests/proton-pick.sh`: run it if you touched how the script finds Steam or
  picks a Proton. Builds fake Steam folders and checks it picks the right one and
  warns when it should. New rule, new case, and break the script once to see that
  case fail. About a second, no network.
- `tests/install-layout.sh`: run it if you touched the PipeASIO build or the file
  list. Builds the latest PipeASIO release with the script's own cmake flags and
  checks the files land where the script says. Needs network and the build tools.

None of them tests the game.
