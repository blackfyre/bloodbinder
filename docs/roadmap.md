# Roadmap

Bloodbinder is delivered in phases. Each ends with something that anybody can observe. There are no dates; the size says how much
work a phase is compared with the others. What each phase contains in detail is in [hugo-inventory.md](hugo-inventory.md); each phase
gets its own OpenSpec change when it begins.

## Where the project stands

| | |
|---|---|
| Done | Phase 1 with version 0.1.0: a program that makes a site from a folder of Markdown, a container image as a file, and the [documentation](https://blackfyre.github.io/bloodbinder/) on the web. Versions 0.1.1 and 0.1.2 correct faults and add nothing of a later phase. [What works and what does not yet](site/status.md) has the details |
| In progress | Phase 2, [extensions](#2-extensions). Version 0.2.0 has experimental Lua filters, content sources and templates for images, links, headings and quotes. Builds from source add site-defined shortcodes and a template for tables |
| Not yet there | Points 2 and 3 of the [condition for announcing the project](#when-people-can-try-it): a trial of the image on macOS and Windows, and a person new to the project who follows the quick start without help. The maintainer decided to announce the project with both open |
| Automatic | The workflow `check` for every pull request and for main. The workflow `blood-newest` for a daily trial of Blood releases. Its first run, started by hand on 31 December 2026, passed with Blood 0.0.28 |

Somebody who takes over reads `README.md`, this page, the [specifications](../openspec/specs), then `proposal.md` and `design.md` of the
[archived change of phase 1](../openspec/changes/archive/2027-01-01-folder-to-site). The maintainer has confirmed
three choices in the design: a template language of our own, Lua and separate programs for extensions, and the way Blood's releases are
followed (one pinned version, a daily trial of the newest, an update only by a reviewed commit). One recommendation is still open: an
outside encoder for lossy WebP. It does not affect phase 1.

## Order

1. **Small but complete first.** The first release does one thing fully: a folder of Markdown becomes a good-looking site. Breadth follows.
2. **Highlighting and extensions come before breadth.**
3. **Our own documentation site is built with Bloodbinder** from the first release on, and every check builds it.
4. **Parts that are useful alone are packages.** The highlighter is the first.
5. **It is announced when people can try it.** Two of the six points set for this are still open, and the maintainer decided not to wait for them, see [below](#when-people-can-try-it).
6. **Every new Blood release is tried**: once a day by a workflow, and by hand with one command, see [blood-releases.md](blood-releases.md).

The trials support this order. The highlighting trial kept text and lines in 71 of 71 blocks of real content, in light and dark, without a
script. Reading Chroma's grammars was the open risk. The engine now does it: 234 languages give the same tokens as Chroma in all of its test files,
and all 25 minimum languages have a grammar and pass their test files, see
[packages/grammars](../packages/grammars/README.md). Highlighting can therefore lead the first release.

```mermaid
flowchart LR
  p1[1 First release, done]:::done --> p2[2 Extensions, in progress]:::focus
  p1 --> p3[3 Blog]
  p2 --> p3
  p2 --> p4[4 Assets and images]
  p3 --> p5[5 Languages]
  p1 --> p6[6 Authoring]
  p4 --> p7[7 First user moves]
  p5 --> p7
  p6 --> p7
  classDef done fill:#d1f5d8,stroke:#1a7f37,color:#0a2e14
  classDef focus fill:#ffe8a3,stroke:#9a6700,color:#1a1a1a,stroke-width:3px
```

An arrow means "is needed by". Phase 1 is needed by 2, 3 and 6; 2 by 3 and 4; 3 by 5; and 4, 5 and 6 by 7. Phases without an arrow between them can change
places. Phase 6 can move forward if people ask for a preview server first.

## Phases

### 1. First release

- **Result:** a person downloads one file, runs `bloodbinder build notes`, and opens a site with navigation, light and dark look and
  highlighted code. The documentation site is made this way.
- **State:** done with version 0.1.0
- **Depends on:** nothing
- **Size:** large
- **Change:** [`folder-to-site`](../openspec/changes/archive/2027-01-01-folder-to-site), archived; its specifications are in [`openspec/specs`](../openspec/specs)

### 2. Extensions

- **Result:** a site adds a template function in Lua and a content source in another language, and both work with the released program.
  A template file changes how one Markdown element looks. An example of each is in the documentation.
- **State:** the first part is in version 0.2.0. Builds from source support [site-defined shortcodes](site/shortcodes.md) and [a template for tables](site/elements.md#a-table-with-a-caption).
- **Contains, in this order:**
  1. the interface and its schemas, the agreement of the person who builds, functions in Lua, content sources as programs, and templates for images,
     links, headings and quotes
  2. shortcodes defined by the site and a template for tables. Template tests select a second shortcode form for feeds. Phase 3 will build the feeds.
- **Waits for a real need:** checks and build steps as extensions
- **Rules for the interface:**
  - one small interface for each kind of extension, and none that covers everything
  - one shared set of tests for each kind, which every extension of that kind must pass
  - a name that is unknown or used twice stops the build
  - messages have a schema. A check compares changes with the schemas in the last release when that release has them
  - a failure has a category and not only a text
- **Threats** that the design must answer are listed in [threats.md](threats.md#extensions-phase-2)
- **Depends on:** phase 1, because the interface publishes its data model
- **Main risk:** an interface that is fixed too early. It stays marked as experimental until phase 4 uses it for a real task
- **Size:** medium
- **Change:** [`extensions`](../openspec/changes/archive/2027-01-01-extensions/proposal.md) for the first part. Its [design](../openspec/changes/archive/2027-01-01-extensions/design.md) has the decisions and their reasons. The second part has its own OpenSpec change, [`shortcodes`](../openspec/changes/shortcodes/proposal.md).

Extensions were not in the first release for the same reason: the shape of pages and code blocks should have survived one real site first.
Grammar files and templates already load without a rebuild in phase 1.

### 3. Blog

- **Result:** a blog with tags, pages of posts, a full-text feed, a sitemap and related posts passes a feed validator and a link check.
- **Contains:** taxonomies, pagination, feeds, further output formats, data files, menus, summaries, aliases, address patterns, publication dates,
  structured data for articles
- **Feeds:** an entry keeps its identifier when the address of its page changes
- **Sitemap:** it takes the date from `updated` and lists only official addresses
- **Plain Markdown:** a page can also be published as plain Markdown, when a site asks for it
- **Depends on:** phase 1, and phase 2 for shortcodes in feeds and for output formats made by extensions
- **Main risk:** many small rules that existing sites rely on, such as addresses and feed identifiers
- **Size:** large

### 4. Assets and images

- **Result:** a page with large photographs is published with smaller copies in several widths, and style sheets have hashes in their names.
- **Contains:** hashes, joining and minifying, resizing and cropping, WebP, a cache, calls to outside bundlers, preview pictures for links with
  their alternative text
- **A preview picture for links (Open Graph) for every page**, without work by the author
- **Sharper versions of pictures**, for screens with up to three pixels per point, once the way to write lossy WebP is decided
- **Cache:** it says what each entry is made from and when an entry is out of date, and it can always be deleted
- **Depends on:** phase 2 for outside programs
- **Main risk:** Blood writes no lossy WebP. In the trial, lossless files were 9.0 times as large. An outside encoder is needed, or JPEG
- **Size:** large

### 5. Languages

- **Result:** one site in three languages, with links between translations, translated texts of the look and a feed for each language.
- **Names and links:** each language is listed under its own name. The links between translations include the page itself and a default
- **Depends on:** phase 3
- **Main risk:** dates and numbers for each language. Whether Blood has the data was not checked
- **Size:** medium

### 6. Authoring

- **Result:** `bloodbinder serve` shows a saved change in the browser without a manual step, and shows errors with file and line in the page.
- **Contains:** preview server, templates for new pages, lists of drafts, a report of build times
- **Depends on:** phase 1
- **Main risk:** following file changes reliably on different systems. Blood's `watch` package was not tried
- **Size:** medium

### 7. The first user moves

- **Result:** a multilingual personal site that is now built with Hugo is built with Bloodbinder, and a comparison of both outputs passes.
- **The comparison**, with the present Hugo output as the reference: the same addresses, including files and redirects; the same feeds, entry by entry
  with the same identifiers; the same languages and links between them; the same visible text, headings, links, images and code on each
  page; pictures of both versions side by side for the page types. Every accepted difference is listed with its reason.
- **Depends on:** phases 2 to 6
- **Main risk:** many templates have to be ported once, and small differences only show on real pages
- **Size:** large
- **The site stays on Hugo until the comparison passes**, and going back stays possible afterwards.

### Not scheduled

Themes as packages with a lock file, client-side search, mathematics, mermaid diagrams at build time, AVIF, more input formats, programs for
macOS and ARM. The inventory marks these as *later*. Extensions may make some of them unnecessary here.

## When people can try it

These six points were set as the condition for announcing the project. On 1 January 2027 the maintainer decided to announce it with points 2
and 3 open. Both stay open work:

1. **Install:** one program file for Linux x86-64 and a container image, both with checksums, on the repository's release page. *True with version 0.1.0.* The image
   is a file there and in no registry. That the program builds a site in bare Debian 13 and Alpine images is tested.
2. **Platforms are stated honestly:** Linux x86-64 at first. macOS and Windows users can use the container; this must be tried on both before
   we say so. Building from source needs Podman. *Open: nobody has tried the image on macOS or Windows, and the documentation says so.*
3. **Quick start from nothing:** no more than five commands from an empty system to a site in the browser. A check runs exactly these
   commands in a bare image, and one person who does not know the project has followed them without help. *Open: the check runs; no such person has followed them.*
4. **Documentation site online**, built from the commit of the release by its own program, with a page on what does not work yet. *True with version 0.1.0.*
5. **Blood's state is named:** pre-alpha, no promise of compatibility, known gaps in its ownership checker. *True.*
6. **The daily trial of Blood releases has run** in the published repository at least once with success. *True.*

Publishing, hosting and announcing need the maintainer's word.
