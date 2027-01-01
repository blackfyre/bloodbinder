# Working on Bloodbinder

Bloodbinder is a static site generator in Blood. Read `README.md` for its status and `docs/roadmap.md` for the order of work and the
next step. Behaviour is specified in `openspec/`; the specification is authoritative, and a change to behaviour starts there.

## Commands

`./dev` provides the pinned Blood toolchain in a container. OpenSpec (2.5.0 was used, with Node.js 22.20 or newer) runs outside it:

```sh
./dev blood check       # types and ownership
./dev blood test
./dev blood lint
openspec validate --all --strict
tools/built-in.pl       # after an edit in built-in/, licences/ or packages/grammars: makes src/built_in/, which is committed
tools/check.sh          # all of these, and the tests with address checks, pins, imports, grammars, built-in files, licences, the example, the finished program, the look, the link check, the files of a release, extensions, schemas, the documentation and spikes; PART... for some
./dev sh tools/chroma.sh  # the table of languages; with a language, the first difference in each of its files
./dev sh tools/chroma.sh --random  # random text in all shipped languages; with a seed, the same texts again
./dev sh tools/commonmark.sh  # the CommonMark examples; with numbers, the difference in each
tools/look.sh           # the example site and the documentation in a browser, with an accessibility checker; --pictures FOLDER for pictures
tools/links.sh          # checks the links of the example site and the documentation in a browser without a network
tools/release.sh        # makes the files of a release in out/release; tools/check-release.sh checks them, see docs/releases.md
tools/docs.sh           # after tools/release.sh: builds docs/site with that program, and runs the commands of its quick start; the site is in out/docs/bloodbinder
tools/test-tools.sh     # shows that the checks can fail; run it after an edit in tools/; GROUP... for some
tools/measure.pl        # time and memory of the program that tools/release.sh made; docs/measurements.md has the numbers
tools/try-blood.sh      # tries the newest Blood release on a copy
```

Blood 0.0.30 has no formatter (`blood fmt` answers "formatting is not implemented yet"), so match the surrounding code.
Run `tools/check.sh` before a commit.

## Rules

- **Blood is not in your training data.** Do not guess its syntax or library. `./dev blood guide` lists the guides, and
  the source of each package is at the release's tag in `anomalyco/blood`.
- **The Blood version is pinned in two places** that change together: `toolchain` in `workspace.blood`, and `BLOOD_VERSION`
  with `BLOOD_SHA256` in `container/Containerfile`. `package.lock` follows with `./dev blood pkg update`. The
  `spikes/*/package.blood` files move with them, because the checks build the spikes; `spikes/README.md` names the version that was
  measured. How the pin moves is in `docs/blood-releases.md`.
- **Blood stays behind our own interfaces.** Only the modules that the design names may use a Blood package, so that a
  breaking Blood release touches few files. The list is in `tools/check-imports.pl`.
- **Text is never lost.** For any input, a code block's output with its tags removed equals its source. The trial
  `spikes/run.sh` checks samples, and `tools/check.sh random` checks random text in all shipped languages. Do not weaken them.
- **A new way in or out needs its threats.** A change that reads or writes something new, or takes input from a new place, updates `docs/threats.md`.
- **The pages in `docs/site` are run by tests.** After an edit there, run `./dev blood test` and `tools/check.sh docs`. A page states
  nothing that no test or trial showed.
- **Errors name the file and line** and what was expected. Never write an empty or partial page in place of an error.
- **No grammar without its origin.** `packages/grammars/origins.tsv` names origin, licence and notices of each file. Chroma's files stay unchanged.
- **No code from Hugo or its documentation.** Hugo is Apache-2.0. Take ideas and behaviour, not text.
- **This repository is public.** No names of private repositories, no content from them, no local paths. The first user
  is "a multilingual personal site".
- **No invented numbers.** A measurement in a document says what was measured and where. Mark what was not tested.
- **Public documents say what Bloodbinder does and does not do yet.** They do not speak about market position, and they describe other
  projects factually.
- **Publishing, releasing and announcing need the maintainer's word.** So does moving a site to Bloodbinder.
- British English in documents, messages and comments.
