# Files of a release

This page describes the files of a release, how they are made and checked, and the steps to publish them.

```sh
tools/release.sh           # makes the files in out/release
tools/check-release.sh     # checks these files, and builds none of them
tools/release.sh --again   # builds the program two more times without a cache and compares
```

`tools/check.sh release` runs the first two. They need Podman.

| File | Content |
|---|---|
| `bloodbinder-linux-x86_64` | The program, linked statically with musl for generic x86-64 |
| `bloodbinder-linux-x86_64-image.tar` | A container image that holds this program and nothing else, for `podman load` or `docker load`. It is in no registry |
| `bloodbinder-linux-x86_64.spdx.json` | The list of all parts of the program, as SPDX 2.3 |
| `SHA256SUMS` | The checksums of the three files above |

The program is built once. The list, the image and the checks take that file, so what is released is what was tested.

## What is checked

- The checksums, and that the image holds the same program and no other file.
- That the program names the version in `package.blood`.
- The program in images of Debian 13 and Alpine to which nothing was added, and in its own image, all without a network and with a read-only
  system: `version`, `licences`, and `explain` and `build` on an example site, with files that belong to the user who started it. If Docker is there, the image is tried with Docker too.
- That the program has none of the instructions that came after the first x86-64 processors, from SSE3 to AVX-512, by a list of their names in
  `tools/check-processor.pl`, which can lack a rare one. Blood's default for x86-64 needs AVX2. One function is an exception: Blood's SHA-256 has a
  form for processors with instructions for it, and the program uses it only after it has asked the processor. The check looks for that question.
  The program was not run on a processor without these instructions.
- The list of parts, see below.

A command that the program's help names and the check does not try is an error. Nobody has tried the image on macOS or Windows.

## Running the image

```sh
podman load -i bloodbinder-linux-x86_64-image.tar
podman run --rm -v "$PWD:/site" localhost/bloodbinder:VERSION build
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/site" localhost/bloodbinder:VERSION build
```

With Docker, load the file with `docker load -i`. The site is in `/site`. Podman without root maps root in the container to the user who started it, so the image names no other user. Docker
does not do that by default and needs `--user`. On a system with SELinux, add `:Z` to the folder, or `--security-opt label=disable`.

## The list of parts

`tools/parts.pl` makes it from `package.blood`, `package.lock`, `packages/grammars/origins.tsv`, and the files of Blood and Debian in the build
container. It has our packages, Blood's packages with their versions, Blood's library and runtime, musl, the start files of GCC, and each grammar with
its licence and origin.

- **A part is `CONTAINS`** when the program shows it. Blood keeps the names of source files in a program, and a grammar is there as text.
- **A package is `DEPENDS_ON`** when the program is built from it, but none of its code was found in the program.
- **A grammar that is not in the program is not on the list.** At present the program has all 241.

The check looks into the program and compares it with the list in both directions. Then it makes the list again and expects the same text, so a changed
version or licence is noticed too. The commit is taken as the list names it; the check cannot know it. A package of which the program shows no source file stays `DEPENDS_ON`, even if some of its code is there.

Blood's own licence is MIT, and some of its files follow work of others. The licence of a package names the licences of all such work in its
folder, and a comment names the work, both from Blood's `THIRD-PARTY-NOTICES.md` and without its test files. So the list can name a licence whose
work is not in the program, but it does not leave one out that Blood names.

`bloodbinder licences` prints the texts: our licence, those in the folder `licences`, and the notices of the grammars. `licences/list.tsv` names the file of Blood or
Debian from which each text is a copy, and the check `licences` compares them. After a new version of Blood or Debian, run `./dev sh tools/licences.sh` and
`tools/built-in.pl`. For the start files of GCC the command names the licence and its exception, and prints no text.

## Is the build repeatable?

So far, yes, but we do not promise it. On 31 December 2026 three builds with Blood 0.0.28 on one machine, two of them with empty caches, gave the same
program byte for byte. For one commit, GitHub's machine gave the same program, image and list as that machine. Both used the same container
file, and the source was at the same path in the container. Other paths and other versions of the tools were not compared. If `--again` finds a
difference, it fails.

## Publishing a release

The workflows `release` and `pages` passed in their first runs, for version 0.1.0. [What can fail](#what-can-fail) names what to look for. The
commands need `gh`, logged in as an administrator of the repository. GitHub can ask for the right to edit workflows when a release belongs to a commit whose workflows are not those of `main`, so
the first command adds it. The others set names that the steps use:

```sh
gh auth refresh -h github.com -s workflow
export GH_REPO=blackfyre/bloodbinder
version=0.3.0
```

### Only before the first release: done

The maintainer has set all of this. It was read with the commands of step 3 on 1 January 2027 and is as expected. The steps stay here in case the settings are lost.

1. Let GitHub Pages take the site from a workflow (in the settings: "Pages", source "GitHub Actions"):

   ```sh
   gh api -X POST "repos/$GH_REPO/pages" -f build_type=workflow
   ```

2. Let `main` and tags such as `v0.1.0` publish the documentation (in the settings: "Environments", `github-pages`). A release starts the workflow on its tag,
   and GitHub's default rule allows only the main branch:

   ```sh
   environment="repos/$GH_REPO/environments/github-pages"
   gh api -X PUT "$environment" --input - <<< '{"deployment_branch_policy": {"protected_branches": false, "custom_branch_policies": true}}'
   gh api -X POST "$environment/deployment-branch-policies" -f name=main -f type=branch
   gh api -X POST "$environment/deployment-branch-policies" -f name='v*' -f type=tag
   ```

3. Look at the result. Expected are the word `workflow`, and the two lines `branch main` and `tag v*`:

   ```sh
   gh api "repos/$GH_REPO/pages" --jq .build_type
   gh api "$environment/deployment-branch-policies" --jq '.branch_policies[] | "\(.type) \(.name)"'
   ```

   GitHub may have made the rule for `main` itself. Then the command that adds it can end with an error, and this list decides.

### For each release

1. Merge everything. `package.blood`, `src/main.blood` and `src/main_tests.blood` have the version. `README.md`, `SECURITY.md`, `docs/roadmap.md`, `docs/threats.md` and,
   in `docs/site`, `index.md` and `status.md` describe the release, and `docs/threats.md` has a date: no check finds a sentence that is out of date.
2. Look whether there is a newer Blood release than the pinned one, and move the pin first, or say in the notes why not, see [blood-releases.md](blood-releases.md):

   ```sh
   gh release view -R anomalyco/blood --json tagName --jq .tagName
   ```

3. Wait until `check` has passed for the last commit of `main`:

   ```sh
   gh run list -w check.yml -b main -L 1
   ```

4. Start the workflow `release`. It runs all checks, builds the program again to compare, and makes a draft that only maintainers see. Merge nothing until the draft
   is there. The second command shows the number of the run, which has to be a new one:

   ```sh
   gh workflow run release.yml --ref main
   gh run list -w release.yml -L 1
   gh run watch NUMBER --exit-status
   ```

5. Look at the draft and try its files, in an empty folder:

   ```sh
   gh release view "v$version" --json isDraft,targetCommitish,assets --jq '.isDraft, .targetCommitish, .assets[].name'
   gh release download "v$version"
   sha256sum --strict -c SHA256SUMS
   chmod +x bloodbinder-linux-x86_64 && ./bloodbinder-linux-x86_64 version
   ```

   Expected are `true`, the commit that was checked, the four files of the table above, three times `OK`, and the version.
6. Replace the text of the draft with the notes, and read it on the page that the command prints:

   ```sh
   gh release edit "v$version" --notes-file NOTES.md
   ```

7. Publish. This sets the tag `v$version` on the commit that was checked and starts the workflow `pages`.

   ```sh
   gh release edit "v$version" --draft=false --latest
   ```

8. Wait for the documentation. Repeat the first command until it shows a run, whose number the second one needs. The last one can still get the old page for about
   ten minutes, because GitHub's servers keep pages for that time:

   ```sh
   gh run list -w pages.yml -b "v$version" -L 1
   gh run watch NUMBER --exit-status
   curl -fsS https://blackfyre.github.io/bloodbinder/status/ | grep -F "$version"
   ```

9. Follow the [quick start](https://blackfyre.github.io/bloodbinder/quick-start/) from the web in an empty folder. The check of the quick start has no network and takes
   the files of step 1 from the build, so this is the only trial of the real address.

### A pre-release, and a correction of an older version

- **A pre-release** is published with `gh release edit "v$version" --draft=false --prerelease` in step 7. It does not start `pages`, and the address in the quick start stays with the
  last release. `gh release edit "v$version" --prerelease=false --latest` makes it a release, and then `pages` starts.
- **A correction of an older version** is published with `--latest=false`, so that the address in the quick start stays with the newest one. It replaces the documentation with its
  own, so start the workflow `pages` by hand afterwards. It publishes the pages as they are on `main`, which can be ahead of the newest release:

  ```sh
  gh workflow run pages.yml --ref main
  ```

- **A correction while `main` holds more than corrections** is made on a branch from the tag of the last release, as version 0.1.2 was on `release-0.1`. GitHub runs the workflow `release` as it
  stands on that branch, and there its condition has to name the branch beside `main`. On `main` it names only `main`. Differences from the steps above:
  - **Step 3** does not apply, because the workflow `check` runs only for `main`. The workflow `release` runs the same checks before it makes the draft, except `tools/test-tools.sh`: run this one by hand.
  - **Step 4** has `--ref release-0.1` in place of `--ref main`. Commit nothing to either branch until the draft is there.
  - **The commit has other workflows than `main`**, so the step "Make the draft" can fail with 403 or 404. For version 0.1.2 it worked. If it fails, the checked files are still there for seven days:
    `gh run download NUMBER -n release` gets them, and an administrator makes the draft with the last command of that step and the commit of the run.
  - **The newest version** is published as in step 7. The workflow `pages` then publishes the documentation from its tag.
  - **The same correction** goes to `main` in a pull request, with the new version number.

## What can fail

| What fails | How to notice it | What to do |
|---|---|---|
| The workflow `release` was started on a branch that its condition does not name, or `pages` by hand on a tag or on another branch than `main` | The run ends at once, and its jobs are skipped | Start it with `--ref main`, or name the branch in the workflow on that branch |
| The version is 0.0.0, or has a tag already | The step "Read the version" fails and says so | Set the version in a pull request |
| A check fails, or the build is not repeatable | The step "Run the checks" or "Build it again and compare" fails. No draft is there | Correct it on `main` and start again. After a fault of the network, `gh run rerun NUMBER` is enough |
| There is a draft or a release of this version | The step "Make the draft" fails and says so | Remove the draft, see below |
| A workflow was changed on `main` while `release` ran | The step "Make the draft" fails with 403 or 404: the token of a workflow may not make a release for such a commit | Start a new run on `main`. Repeating the old one does not help |
| An upload to the draft ends early | The step "Make the draft" fails, and the draft may be there with fewer files | Remove the draft and start again |
| `gh release edit` answers 404 or 403 for a release that is there | The commit of the release has other workflows than `main`, and `gh` may not edit workflows | `gh auth refresh -h github.com -s workflow` |
| The text was not replaced | The release says that its text is missing | Step 6 also works after the release is published |
| The release is published as a pre-release, or not as the newest | `pages` does not start, or the address in the quick start gives 404 or an older version | `gh release edit "v$version" --prerelease=false --latest` |
| Pages is no longer switched on | The job `publish` fails. The release is there and complete | Set it, then `gh run rerun NUMBER --failed` |
| The environment no longer allows the tag | The job `publish` is refused before its first step, with a message about the protection rules of `github-pages` | Add the rule for `v*`, then `gh run rerun NUMBER --failed` |
| The documentation does not build on GitHub | The job `build` of `pages` fails. The old documentation stays | Correct it on `main` and start `pages` there by hand |

The site is kept for the job `publish` for one day. After that, run the whole workflow again with `gh run rerun NUMBER`.

## Going back

- **Before step 7**, remove the draft and start again at step 1. Only people who can write to the repository see a draft, and it has no tag:

  ```sh
  gh release delete "v$version" --yes
  ```

- **A fault in the notes:** step 6 again. This changes nothing else.
- **A fault in the program:** correct it and publish the next version. Do not replace the files of a version that is published: people would have two programs with one name, and
  the checksum of one of them.
- **The program does harm:** take it away until there is a new one. When there is an older release, make it the newest one again:

  ```sh
  gh release edit vOLDER --latest
  gh release edit "v$version" --prerelease
  ```

  The documentation stays that of the newer one. `gh run rerun NUMBER` for the run of `pages` that belongs to the older release brings its pages back. GitHub allows
  this for 30 days after the run.

  When there is none, remove the release with its tag. The address in the quick start then gives 404. Do not use the number again:

  ```sh
  gh release delete "v$version" --cleanup-tag --yes
  ```

- **A fault in the documentation:** correct it on `main` and start `pages` there by hand. To take the documentation off the web:

  ```sh
  gh api -X DELETE "repos/$GH_REPO/pages"
  ```

## How the two workflows are separated

In both, the job that runs code of the project can only read. The job that writes the draft runs only `sha256sum`, `grep` and `gh`, and the one that publishes the documentation runs
only GitHub's action for Pages. No workflow sets a tag, publishes a release or sends the container image to a registry. A person publishes the draft, and GitHub sets the tag then.
