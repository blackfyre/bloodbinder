# Working on Bloodbinder

Bloodbinder is a static site generator in Blood. Read `README.md` for its status and `docs/roadmap.md` for the order of work and the
next step. Behaviour is specified in `openspec/`; the specification is authoritative, and a change to behaviour starts there.

## Commands

`./dev` provides the pinned Blood toolchain in a container. OpenSpec (2.4.1 was used) runs outside it:

```sh
./dev blood check       # types and ownership
./dev blood test
./dev blood lint
openspec validate --all --strict
```

Blood 0.0.28 has no formatter (`blood fmt` answers "formatting is not implemented yet"), so match the surrounding code.
Run `check`, `test`, `lint` and the OpenSpec validation before a commit.

## Rules

- **Blood is not in your training data.** Do not guess its syntax or library. `./dev blood guide` lists the guides, and
  the source of each package is at the release's tag in `anomalyco/blood`.
- **The Blood version is pinned in two places** that change together: `toolchain` in `package.blood`, and `BLOOD_VERSION`
  with `BLOOD_SHA256` in `container/Containerfile`. Each `spikes/*/package.blood` keeps the version it was measured with.
- **Blood stays behind our own interfaces.** Only the modules that the design names may import a Blood package, so that a
  breaking Blood release touches few files.
- **Text is never lost.** For any input, a code block's output with its tags removed equals its source. The trial
  `spikes/run.sh` checks samples; tests for any input come with task 2.5. Do not weaken them.
- **Errors name the file and line** and what was expected. Never write an empty or partial page in place of an error.
- **No code from Hugo or its documentation.** Hugo is Apache-2.0. Take ideas and behaviour, not text.
- **This repository is public.** No names of private repositories, no content from them, no local paths. The first user
  is "a multilingual personal site".
- **No invented numbers.** A measurement in a document says what was measured and where. Mark what was not tested.
- **Public documents say what Bloodbinder does and does not do yet.** They do not speak about market position, and they describe other
  projects factually.
- **Publishing, releasing and announcing need the maintainer's word.** So does moving a site to Bloodbinder.
- British English in documents, messages and comments.
