# haiku-commit

**Today's commits, as a haiku with an ink painting.**

haiku-commit reads the day's commit messages and writes a 5-7-5 haiku from them. The poem uses your own words, follows the season, and takes its mood from the work: fixing, growing, pruning, reshaping, merging, testing, writing or releasing. Each poem comes with a small sumi-e picture: misty peaks, a moon, and one image for the mood, signed with a red seal. The same day always gives the same poem. It can also keep a journal for you, adding a new entry every evening.

![a haiku for a day of adding things](docs/preview.png)

![one poem for each kind of day: growing, fixing, releasing, pruning, reshaping, merging](docs/moods.png)

## Install

**macOS 13 or later**, Apple Silicon or Intel, in Terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/binaryofbaaj/haiku-commit/main/install.sh | sh
```

**Windows 10 or 11**, in PowerShell or Windows Terminal:

```powershell
irm https://raw.githubusercontent.com/binaryofbaaj/haiku-commit/main/install.ps1 | iex
```

On Windows, `--schedule` makes a Task Scheduler task instead of a launchd job, and git needs to be on your PATH ([Git for Windows](https://git-scm.com/download/win)).

**From source:** `git clone https://github.com/binaryofbaaj/haiku-commit && cd haiku-commit && make install` (on Windows, with [Swift](https://www.swift.org/install/windows/) installed: `.\build.ps1`)

**Uninstall:** `haiku-commit --unschedule; rm ~/.local/bin/haiku-commit` (on Windows: `Remove-Item -Recurse $env:LOCALAPPDATA\Programs\haiku-commit`)

## Use

```sh
haiku-commit                       # this repository, today
haiku-commit --all ~/Projects      # every repository in a folder
haiku-commit --date 2026-12-20     # another day
haiku-commit --everyone            # include other people's commits, not just yours
haiku-commit --journal haiku.md    # also add the poem to a Markdown journal
```

### A journal that writes itself

```sh
haiku-commit --schedule 21:00 --journal ~/haiku.md --all ~/Projects
```

This adds a small launchd job, so every evening at 21:00 the day's poem and picture are appended to `~/haiku.md`. A day with no commits gets a quiet poem of its own. Stop it with `haiku-commit --unschedule`.

## How it works

Everything stays on your Mac. haiku-commit runs `git log`, and nothing is sent anywhere.

- **Words:** the commit subjects are split into words. Common verbs and filler ("fix", "update", "the") are dropped, so the nouns of your day are left: *lantern*, *river*, *parser*.
- **Mood:** each message is read for what kind of change it was, and the most common kind sets the poem's middle line and the picture.
- **Syllables:** lines come from small templates for each season and mood. A line is kept only if it counts out to exactly 5 or 7 syllables with your words in it, so it's always a real 5-7-5.
- **Ink:** the peaks are drawn from a few random summits plus noise. Each stroke fades downward like ink on wet paper, with mist between the ridges. The moon sets behind the mountains rather than showing through them.

## Build

```sh
make            # .build/haiku-commit
make install    # ~/.local/bin/haiku-commit
make dist       # universal release package: dist/haiku-commit-macos.tar.gz
.\build.ps1 -Package   # Windows release package: dist\haiku-commit-windows-x64.zip
```
