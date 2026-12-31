# Bloodbinder

A static site generator written in [Blood](https://github.com/anomalyco/blood), in the tradition of
[Hugo](https://gohugo.io): Markdown, templates and syntax highlighting in one program.

## Status

**Nothing is released yet, but the program builds sites.** `bloodbinder build FOLDER` turns a folder of Markdown into a complete site, and
`bloodbinder help` names all commands. The documentation is in [`docs/site`](docs/site/index.md) and starts with a [quick
start](docs/site/quick-start.md). It is a site that the program builds itself, and goes to
https://blackfyre.github.io/bloodbinder/ with the first release. The highlighting engine in
`packages/highlight` is measured against Chroma's test files, and the built-in look is checked in a browser with an accessibility checker.

To try it on Linux x86-64 with Podman, from a copy of this repository:

```sh
tools/release.sh
out/release/bloodbinder-linux-x86_64 build FOLDER
```

What the first release does, as specified in
[`openspec/changes/folder-to-site`](openspec/changes/folder-to-site/proposal.md):

- turn a folder of Markdown into a complete, good-looking site with one command and no configuration;
- highlight code without a script in the browser, in light and dark, and keep the same line structure for languages it does not know;
- take a new language as a grammar file, and changed pages as template files, without a rebuild.

What it will not do yet: extensions as programs or scripts (they come directly after it), feeds, tags, image processing, several
languages, a preview server. The [roadmap](docs/roadmap.md) has the order.

| Document | Content |
|---|---|
| [docs/roadmap.md](docs/roadmap.md) | Where the project stands, the phases, and what must be true before it is announced |
| [openspec/changes/folder-to-site](openspec/changes/folder-to-site) | Proposal, design, specifications and tasks of the first release |
| [docs/threats.md](docs/threats.md) | What can go wrong, what prevents it, and which test shows that |
| [SECURITY.md](SECURITY.md) | How to report a fault privately |
| [docs/hugo-inventory.md](docs/hugo-inventory.md) | Hugo's features, and which of them we take, change or leave out |
| [docs/existing-work.md](docs/existing-work.md) | Site generators and libraries that already exist in Blood |
| [packages/highlight](packages/highlight/README.md) | The highlighter as a package for other Blood programs, with an example |
| [packages/grammars](packages/grammars/README.md) | Which languages can be highlighted, with the measured table |
| [docs/commonmark.md](docs/commonmark.md) | The CommonMark examples, and each one whose result differs on purpose |
| [docs/blood-releases.md](docs/blood-releases.md) | How a new Blood release is tried, and what follows from the result |
| [docs/measurements.md](docs/measurements.md) | How long a build takes and how much memory it needs, and how to repeat the measurement |
| [docs/releases.md](docs/releases.md) | The files that a release will have, how they are made and what is checked |
| [spikes/README.md](spikes/README.md) | Feasibility trials with their measured results |

Blood is early pre-alpha. Its own README says that it has no backward compatibility before 1.0, that its ownership checker has
known gaps, and that its cryptography must not be used in production. Bloodbinder inherits these limits.

## Build

You need Git and [Podman](https://podman.io) on Linux x86-64, nothing else. `./dev` builds a container image with Clang
and the pinned Blood release, checks the release's SHA-256, and runs a command in it:

```sh
./dev blood test
./dev blood run
./dev blood build -o out/bloodbinder
```

`tools/check.sh` runs all checks that a change has to pass; it also needs Perl, and OpenSpec 2.5.0 with Node.js 22.20 or newer. The same
checks run on GitHub for every pull request and for main. A daily job tries new Blood releases, see [docs/blood-releases.md](docs/blood-releases.md).

The first run of `./dev` downloads packages and builds the image, which takes about 1.2 GB. The compiler cache stays in the Podman
volume `bloodbinder-dev-cache`. To remove both:

```sh
podman volume rm bloodbinder-dev-cache
podman image ls --filter reference=localhost/bloodbinder-dev   # then: podman image rm NAME:TAG
```

With Blood 0.0.28 and Clang 16 or newer installed, the same `blood` commands should work without the container; that is not
tested.

## Licence

[MIT](LICENSE). The grammars in `packages/grammars` come from other projects and keep their licences, see
[origin and licence](packages/grammars/README.md#origin-and-licence).
