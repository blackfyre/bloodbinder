# New Blood releases

Bloodbinder is built with one pinned Blood version. Blood is pre-alpha and may break our source with any release, so each new release is
tried on a copy of the project, and the pin moves only by a reviewed commit.

## The trial

```sh
tools/try-blood.sh          # the newest release, if it is newer than the pin
tools/try-blood.sh 0.0.30   # a given one, not older than the pin
```

It needs what `tools/check.sh` needs, and the network. It copies the working tree, builds the container with that release, migrates the
copy with `blood pkg update` and `blood rewrite --to`, and runs each part of `tools/check.sh` until one fails. It leaves out the part
`schemas`, which does not depend on Blood, and says so. When all pass, it builds the documentation site with both versions from the same pages and compares all files, byte by byte. Your working tree stays as it is.

The migration sets `BLOOD_TOOLCHAIN=local` so the trial compiler can run before the checkout pin changes.

| Exit code | Meaning |
|---|---|
| 0 | All steps passed, or no release is newer than the pin |
| 1 | The release does not work for us. The output names the step and the first error. A step that takes longer than ten minutes, and a release without our archive or its checksum, count as this |
| 2 | The trial could not be made, for example because the network or the download failed, or because the pinned version does not build the documentation site. This says nothing about the release |
| 3 | All checks passed, but the documentation site is not the same as with the pin. The output names the files |

Everything is kept in `~/.cache/bloodbinder/try-VERSION/` until the next trial of the same version: `result`, a log for each step,
`migration.patch` with the new pins and what Blood's tool changed, and the copy in `b/`. The sites are in `a/out/site/site`
for the pin and in `b/out/site/site` for the release, and `differences` names each file that differs.

The checksum comes from the release itself. A trial therefore shows that a release works for us, not that nobody replaced it. The copy's
own scripts are not run outside the container.

The workflow `blood-newest` runs the trial once a day for a release that has no issue yet, and by hand for any version:

```sh
gh workflow run blood-newest.yml                      # the newest release
gh workflow run blood-newest.yml -f version=0.0.30    # a given one, also if it was tried before
```

Each version has one issue with the label `blood-release`. A repeated trial updates it, and opens it again if it was closed. Do not remove the label: the workflow finds the
issue by label and title. If the workflow itself fails, nothing was learnt about the release, and the next day tries again. GitHub stops
scheduled workflows in a repository without activity for 60 days; they have to be switched on again on the page "Actions".

## When a trial fails

The issue is called `Blood VERSION: the trial failed at "STEP"`. Main uses the pin and is not affected.

1. Make sure that the release is the cause. Run `tools/check.sh` on main: if it fails too, repair main first.
2. Run `tools/try-blood.sh VERSION`. If it passes, the cause was temporary, such as a package that could not be fetched. Start the workflow by hand
   for this version, which updates the issue.
3. Read the log of the step in `~/.cache/bloodbinder/try-VERSION/STEP.log`, and the release's `UPGRADE.md`.
4. Whoever directs the project decides, and writes the decision in the issue:
   - **Migrate:** follow the next section and repair by hand what the patch does not cover.
   - **Wait** for the next release, when the cause looks like an error that Blood will correct. Close the issue when a later version is ready.
   - **Report it** at [anomalyco/blood](https://github.com/anomalyco/blood/issues), with an example that does not need our source. Blood accepts issues and
     no pull requests from outside.

## When the site differs

The issue is called `Blood VERSION: the documentation site differs` and names the files. All checks passed.

1. Run `tools/try-blood.sh VERSION`, then `diff -r a/out/site/site b/out/site/site | cat -v` in `~/.cache/bloodbinder/try-VERSION/`. `cat -v` keeps
   commands to the terminal from working, and shows letters with accents as codes. The files in `b` come from a program that nobody
   here has reviewed: read them as text, and do not open them in a browser that you are signed in with.
2. Find out which change of Blood is the reason, in its `UPGRADE.md` or in `migration.patch`.
3. Whoever directs the project decides, and writes the decision in the issue. When the new site is right, the pin moves as after a success. When it is wrong,
   go on as after a failure.

## When a trial succeeds

The issue is called `Blood VERSION: ready` and holds the version and its checksum. The pin moves at the latest before our next release.

1. Run `tools/try-blood.sh VERSION` on a new branch without uncommitted changes.
2. Run `git apply ~/.cache/bloodbinder/try-VERSION/migration.patch`.
3. Compare the checksum in `container/Containerfile` with the one in the issue. If they differ, the release was replaced: stop and find out why.
4. Read the whole difference. It was made by a program that nobody here has reviewed. If it changes `src/built_in/`, change `tools/built-in.pl` in the same way and run it.
5. Run `tools/check.sh`.
6. Commit everything as one change, with `Closes #ISSUE` in the pull request. Close the issues of versions that were skipped.
