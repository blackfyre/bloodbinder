# Files of a release

Nothing has been released yet. This page describes the files that a release will have and how they are made and checked.

```sh
tools/release.sh           # makes the files in out/release
tools/check-release.sh     # checks these files, and builds none of them
tools/release.sh --again   # builds the program two more times without a cache and compares
```

`tools/check.sh release` runs the first two. They need Podman.

| File | Content |
|---|---|
| `bloodbinder-linux-x86_64` | The program, linked statically with musl for generic x86-64 |
| `bloodbinder-linux-x86_64-image.tar` | A container image that holds this program and nothing else, for `podman load` or `docker load` |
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
podman run --rm -v "$PWD:/site" localhost/bloodbinder:VERSION build
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/site" localhost/bloodbinder:VERSION build
```

The site is in `/site`. Podman without root maps root in the container to the user who started it, so the image names no other user. Docker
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

## Before the first release

- `package.blood` and `src/main.blood` need the version.
- `README.md` and, in `docs/site`, `index.md`, `quick-start.md` and `status.md` say that the first release is not out yet. Change them in the commit that is
  released: the workflow `pages` publishes the pages of that commit. No check finds these sentences.

## The documentation on the web

The workflow `pages` publishes `docs/site` at https://blackfyre.github.io/bloodbinder/. It has never run. It starts when a release is published, and by hand on
`main`. The first job builds the program from that commit, runs `tools/docs.sh` and can only read. The second one runs only GitHub's action for Pages.

Before the first time, the maintainer sets two things in the settings of the repository:

1. Under "Pages", the source "GitHub Actions".
2. Under "Environments", for `github-pages`, a rule that allows tags such as `v*` beside `main`. A release starts the workflow on its tag, and GitHub's default rule
   allows only the main branch.

## Making a release

The workflow `release` is a draft that has never run. It starts only by hand and on `main`, runs all checks, and makes a draft release that only
maintainers see. It sets no tag and pushes no image. Its job that runs code can only read; the job that writes the draft runs only `sha256sum` and
`gh`. Publishing the draft, which also sets the tag, is done by the maintainer.
