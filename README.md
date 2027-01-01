# Bloodbinder

A static site generator written in [Blood](https://github.com/anomalyco/blood), in the tradition of
[Hugo](https://gohugo.io): Markdown, templates and syntax highlighting in one program.

## Status

Versions 0.1.0 and 0.1.1 have a [security fault](https://github.com/blackfyre/bloodbinder/security/advisories/GHSA-w28f-mhj4-85h2), so update if you use either version.

**Version 0.3.0 adds [shortcodes](docs/site/shortcodes.md) and [a template for tables](docs/site/elements.md#a-table-with-a-caption).**
Extensions remain experimental. The documentation explains [what changed for existing sites](docs/site/status.md#changed-since-version-020).
`bloodbinder build FOLDER` turns a folder of Markdown into a complete site, and `bloodbinder help` names all
commands. The program is one file for Linux on x86-64. The [quick start](https://blackfyre.github.io/bloodbinder/quick-start/) goes from the download to a
site in the browser with five commands. The [documentation](https://blackfyre.github.io/bloodbinder/) is a site that the program builds itself, from
[`docs/site`](docs/site/index.md).

What it does, as specified in [`openspec/specs`](openspec/specs):

- turns a folder of Markdown into a complete site with one command, without settings or templates;
- gives it navigation and a light and a dark look, for narrow and wide screens and for the keyboard, without a script in the browser;
- reads CommonMark with tables, footnotes, alerts and attributes, and stops when a link between pages leads nowhere;
- highlights code in 241 languages, and keeps the same line structure for languages that it does not know;
- takes a new language as a grammar file, other colours as a theme file, and changed pages as template files, without a rebuild;
- uses Lua functions as template filters, takes pages from programs you agree to run, and lets templates write images, links, headings and quotes;
- changes only its own files in the output folder, and leaves the old site as it was when a page has an error;
- names the file and the line of a mistake in a page, and says what it expected.

Feeds, tags, image processing, several languages in one site and a preview server are planned. It does not run on ARM processors, and nobody has tried it on macOS or Windows. The documentation has [the whole
list](https://blackfyre.github.io/bloodbinder/status/), and the [roadmap](docs/roadmap.md) the order.

AI agents write the code and the documentation of Bloodbinder; the maintainer decides what is built. Every change goes through a pull request
with automatic checks.

| Document | Content |
|---|---|
| [docs/roadmap.md](docs/roadmap.md) | Where the project stands, the phases, and which points for its announcement are still open |
| [openspec/specs](openspec/specs) | The specifications: what Bloodbinder has to do |
| [openspec/changes/archive/2027-01-01-folder-to-site](openspec/changes/archive/2027-01-01-folder-to-site) | Proposal, design and tasks of the first release |
| [Archived extensions change](openspec/changes/archive/2027-01-01-extensions/proposal.md) | Proposal and design for extensions in version 0.2.0 |
| [Archived shortcodes change](openspec/changes/archive/2027-01-01-shortcodes/proposal.md) | Proposal and design for shortcodes and table templates in version 0.3.0 |
| [docs/threats.md](docs/threats.md) | What can go wrong, what prevents it, and which test shows that |
| [SECURITY.md](SECURITY.md) | How to report a fault privately |
| [docs/hugo-inventory.md](docs/hugo-inventory.md) | Hugo's features, and which of them we take, change or leave out |
| [docs/existing-work.md](docs/existing-work.md) | Site generators and libraries that already exist in Blood |
| [packages/highlight](packages/highlight/README.md) | The highlighter as a package for other Blood programs, with an example |
| [packages/grammars](packages/grammars/README.md) | Which languages can be highlighted, with the measured table |
| [docs/commonmark.md](docs/commonmark.md) | The CommonMark examples, and each one whose result differs on purpose |
| [docs/blood-releases.md](docs/blood-releases.md) | How a new Blood release is tried, and what follows from the result |
| [docs/measurements.md](docs/measurements.md) | How long a build takes and how much memory it needs, and how to repeat the measurement |
| [docs/releases.md](docs/releases.md) | The files of a release, what is checked, and the steps to publish one |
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

On Linux x86-64, the same `blood` commands should work outside the container with Blood 0.0.30 and Clang 16 or newer.
This has not been tested.

## Licence

[MIT](LICENSE). The grammars in `packages/grammars` come from other projects and keep their licences, see
[origin and licence](packages/grammars/README.md#origin-and-licence).
