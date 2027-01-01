# Hugo's features and what we do with them

This inventory covers **Hugo v0.173.2** (27 December 2026), the current release when it was written on 31 December 2026.
Sources are Hugo's documentation (`gohugoio/hugoDocs`, `content/en`) and its source at the tag `v0.173.2`. The descriptions
are our own words. Hugo is Apache-2.0: we take ideas and behaviour, not code or text.

**Decision:** *take* means the same purpose and nearly the same behaviour; *change* means the same purpose in another way;
*leave out* means we do not plan it. **Phase** is the phase in [roadmap.md](roadmap.md) that delivers it: 1 first release,
2 extensions, 3 blog, 4 assets and images, 5 languages, 6 authoring, 7 moving the first user. *Later* means wanted but not
scheduled. An extension point from phase 2 is often the reason for *later* or *leave out*: somebody who needs the feature can
add it without us.

[What was read and what was not](#what-was-read) is at the end.

## 1. Command line

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| `hugo build` | Builds the site into `public` | take | The core command | 1 |
| Drafts, future and expired content | Left out unless a flag includes them; four date fields | take | The first release knows `draft`; the dates follow | 1 (drafts), 3 |
| `--environment`, `--config`, `--source`, `--destination`, `--baseURL` | Choose settings and places per run | take | Source, output and base address first | 1, 3 |
| `--clock` | Pretends another time | take | Makes builds repeatable in tests | 1 |
| `--panicOnWarning`, `--printPathWarnings`, `--printUnusedTemplates` | Turn silent problems into messages or failures | change | Two pages at one address is always an error; `--strict` makes every warning an error | 1 |
| `--templateMetrics`, `--printMemoryUsage`, `--pprof`, `--trace` | Show where time and memory go | change | One `--timings` report | 6 |
| `--cleanDestinationDir`, `--gc` | Remove stale output and cache entries | change | Output that this program wrote earlier and no longer writes is removed; other files are kept | 1, cache in 4 |
| `--renderSegments` | Renders only named parts of the site | leave out | Our answer to slow builds is caching; reconsider with a site that needs it | – |
| `hugo server` | Local server that rebuilds and reloads the browser, shows errors in the page, can use TLS, has its own headers and redirects | take | Expected of any generator; TLS left out | 6 |
| `hugo new content`, archetypes | Creates a page from a template | take | Small and useful | 6 |
| `hugo new project`, `new theme` | Creates a skeleton | take (project), later (theme) | The first release needs no skeleton: a folder of Markdown is a site | 6, later |
| `hugo list` | Lists drafts, future, expired, published pages | take | Scripts use it | 6 |
| `hugo config`, `config mounts`, `env`, `version` | Prints the effective settings and the environment | take | Needed for support questions | 1 (`version`), 6 |
| `hugo convert` | Rewrites front matter between JSON, TOML and YAML | leave out | A one-off job for a script | – |
| `hugo deploy` | Uploads to S3, Azure or Google Cloud Storage, invalidates a CDN | leave out | Hosting tools do it; it brings credentials into the generator | – |
| `hugo gen` | Writes highlighter CSS, man pages, Markdown documentation of the commands | change | Theme CSS is part of a build; the others later | 1 (CSS), later |
| `hugo import jekyll` | Imports a Jekyll site | leave out | Needs its own upkeep; an extension or script can do it | – |
| `hugo mod …` | Manages modules through the Go tool | change | See section 13 | later |
| `hugo server trust` | Installs a local certificate authority | leave out | Goes with server TLS | – |
| `hugo completion` | Shell completion | take | Generated from the command definitions | later |

## 2. Configuration

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| One file in TOML, YAML or JSON | Site settings | change | TOML only: one way to write a setting | 1 |
| Configuration directory per environment | Merges `_default` with `production`, `staging` … | change | One optional file per environment that overrides the base file | 3 |
| Environment variables (`HUGO_…`) | Override any setting | take | Containers and CI use it | 3 |
| `timeZone` | How dates without an offset are read | change | UTC first, so that every machine builds the same; then a setting | 1 (UTC), 3 |
| `ignoreFiles` | Patterns of files to leave out | take | Names with a leading dot are left out from the start | 3 |
| `disablePathToLower`, `removePathAccents` | Capitals and accents in addresses | take | Moving a site must keep its addresses | 3 |
| `disableKinds`, `mainSections`, `titleCaseStyle`, `capitalizeListTitles` | Which kinds of page are built; which sections count as main; titles of lists | take the first two, leave out the others | Titles stay as the author wrote them | 3 |
| Unknown keys | Some are ignored silently (the documentation says so for `frontmatter`) | change | An unknown key is an error with its line | 1 |
| Merge from modules and themes (`_merge`) | Decides how module settings combine | later | Goes with themes | later |
| `params` | Free settings for templates | take | | 1 |
| `permalinks` | Address patterns by section, kind or page matcher | take | Moving a site must keep its addresses | 3 |
| `uglyURLs`, `canonifyURLs`, `relativeURLs` | `page.html` addresses; rewriting links to absolute or relative | change | Ugly addresses as a setting; no rewriting of finished HTML, which guesses | 3 |
| `cascade` with page matchers | Gives front matter to a subtree or a selection | take | Avoids repetition | 3 |
| `build` options per page | Whether to list, render, publish resources | take | Draft-like and headless pages need it | 3 |
| `frontmatter` date sources | Which fields, file name or Git date set each date | change | Fixed order, plus file name and Git as options | 3 |
| `related` | Weights and thresholds for related pages | take | | 3 |
| `minify`, `markup`, `imaging`, `caches`, `HTTPCache` | Settings of those parts | change | Fewer settings; see each section | 1–4 |
| `security` | Allowlists for programs, environment variables, remote addresses, content formats | change | Everything outside the project folder is denied until the site's own configuration grants it | 2 |
| `privacy`, `services` | Settings of the embedded third-party templates | leave out | We embed no third-party services | – |
| `segments`, `deployment`, `server` | See section 1 | | | |

## 3. Content organisation

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| Content tree gives addresses | The file's place is its address | take | The heart of the concept | 1 |
| Sections, nested sections, section pages (`_index.md`) | Lists with their own content | take | | 1 |
| Page bundles (`index.md` plus files) | A page owns the files beside it | take | | 1 |
| Metadata for the files of a page (`resources`: `src`, `name`, `title`, `params`) | Names and data for pictures and downloads | take | Galleries need titles | 4 |
| Page kinds: home, page, section, taxonomy, term | Decide the template | take | | 1, 3 |
| Content types and `layout` | Choose a template from front matter | take | | 1 |
| Front matter in YAML, TOML, JSON or Org | Page settings before the text | change | YAML and TOML | 1 |
| `slug`, `url`, `aliases` | Change an address; redirect pages for old ones | take | | 1 (`slug`, `url`), 3 |
| Page collections, sort, group, first, where | Lists for templates | take | | 1 (basic), 3 |
| Previous and next page | By weight or date | take | | 3 |
| Summary (manual, front matter, automatic) | Short text for lists | take | Automatic summaries must cut at a block, never inside markup | 3 |
| Word count, reading time | Numbers for templates | take | | 3 |
| Table of contents, heading fragments | Nested list of headings | take | | 1 |
| Git information, code owners | Commit data per page | later | Dates from Git in phase 3; the rest on demand | later |
| Data files (`data/`) in JSON, TOML, YAML, XML | Structured data for templates | take | JSON, YAML, TOML first | 3 |
| Data from a CSV or other resource, or a remote address | Reads any file or web address as data | change | Local files in phase 3; remote data through a content source extension | 3, 2 |
| Content adapters (`_content.gotmpl`) | A template that creates pages and resources from data | change | A *content source* extension point, with a built-in source that makes pages from a data file | 2 |
| Module mounts of folders | Maps any folder into the site's tree | take | | 4 |
| Archetypes | See `hugo new content` | | | 6 |
| Menus (configuration, front matter, automatic) | Navigation trees with active state | take | The first release builds the navigation from the folder tree; then one form in configuration and one in front matter | 1 (automatic), 3 |
| Taxonomies and term pages, weights, term metadata | Tags and categories | take | | 3 |
| Related content index | Ranks pages by shared terms, dates, headings | take | Terms and dates; headings later | 3 |

## 4. Markup

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| Markdown: CommonMark and GitHub's extensions | Main content format (Goldmark) | take | Blood's `md` package parses it | 1 |
| Footnotes, attributes on blocks | Extensions | take | Blood's `md` has neither; we write them | 1 |
| Raw HTML (`unsafe`) | Off by default, with a comment left in its place | change | A setting too, but omitted HTML gives a warning with file and line | 1 |
| Definition lists, typographic quotes and dashes, alerts, East Asian line breaks | Extensions | take | Each is a small addition; our own documentation needs alerts | 1 (alerts), 3 |
| Insert, mark, subscript, superscript ("extras") | Extensions | later | Rare | later |
| Automatic heading identifiers, three styles | Anchor names | take | GitHub style as default, so that links survive a move | 1 |
| Stand-alone image without a paragraph | Lets an image become a figure | take | | 1 |
| Render hooks: heading, link, image, code block, block quote, table, passthrough | A template per element kind | take | Works in the Markdown trial. A template file per element is the simplest extension without a rebuild | 2 |
| Hooks per code language and output format | `render-codeblock-mermaid.html`, `….rss.xml` | take | Diagrams and feeds need it | 2, 3 |
| Shortcodes: named and positional arguments, nesting, inner content, two notations | Templates called from content | change | Separate Markdown paragraphs, named text arguments and Markdown bodies. The site provides every template | 2 |
| Inline shortcodes | A template written inside content | leave out | Content must not run code | – |
| Embedded shortcodes: `details`, `figure` | Ready-made | change | A site can supply a disclosure shortcode. Image templates can add captions | 2 |
| Embedded shortcodes: `highlight`, `param`, `ref`, `relref` | Ready-made | change | Use fenced code, template parameters and checked Markdown links | 1, 2 |
| Embedded shortcode: `qr` | Ready-made QR images | later | No built-in shortcode | later |
| Embedded shortcodes for `instagram`, `vimeo`, `x`, `youtube` | Third-party embeds | leave out | They follow other companies' interfaces; a site writes its own | – |
| Mathematics (`transform.ToMath`, passthrough) | LaTeX to HTML and MathML at build time | later | Blood has a `math` package with a TeX part; not tried | later |
| Diagrams: GoAT to SVG; Mermaid through a hook and a browser script | ASCII art drawing | later | Blood has a `mermaid` package; not tried by us. An extension can render diagrams | 2, later |
| Emoji short names | `:smile:` | later | | later |
| HTML as content | A page written in HTML; denied by default through `security.allowContent` | later | | later |
| AsciiDoc, reStructuredText, Pandoc | Through external programs, off by default | leave out | A markup extension can do it | 2 (point) |
| Org mode | Built-in parser; denied by default through `security.allowContent` | leave out | As above | 2 (point) |
| Table-of-contents settings | Levels, ordered or not | take | The first release gives templates all headings | 3 |

## 5. Syntax highlighting

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| Chroma with its compiled-in lexers | Colours at build time | change | Grammars are files. The plan is to read Chroma's own grammar format, so that we start with its languages | 1 |
| A language without a lexer | Plain `<pre><code>` without the line elements that other languages get, no message; confirmed by running v0.173.2 | change | Same structure for every block, and a warning with file and line | 1 |
| Own lexers | Not possible: a lexer is looked up in Chroma's registry only, and the request for overrides ([#11496](https://github.com/gohugoio/hugo/issues/11496)) is closed | change | A grammar file in the site is enough | 1 |
| Guessing the language | Optional | leave out | A wrong guess is worse than plain text | – |
| Line numbers (inline or table), first number, highlighted lines, anchors | Options per block | take | Line numbers from CSS, so that copying the code does not copy them | 1 (highlighted lines), 3 |
| Classes or inline styles | How colours are written | take | Classes for pages; inline styles for feeds, where no style sheet applies | 1, 3 (inline) |
| Dozens of colour styles, `hugo gen chromastyles`, `css.ChromaStyles` | Style sheet for a style | change | One theme file with a light and a dark scheme; contrast is checked | 1 |
| `transform.Highlight`, `HighlightCodeBlock`, `CanHighlight` | From a template: HTML as text | change | Templates get lines and tokens as data, so nobody has to cut up HTML | 1 |
| Inline highlighting | Code inside a sentence | later | | later |

## 6. Templates

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| Go templates (`html/template`, `text/template`) | Template language | change | A language of our own; see the design for why existing templates do not run unchanged | 1 |
| Escaping by context: HTML, attribute, address, script, style | Go decides from the place in the page | change | HTML escaping by default, and explicit filters for addresses, script and style data; less protection than Go gives, listed as a risk | 1 |
| Base templates and blocks, partials | Reuse | take | | 1 |
| Partials that return a value | Functions written as templates | change | Macros with arguments; heavier logic goes to an extension | 3 |
| Cached partials | Reuse the result by key | take | | 3 |
| Partial decorators (`templates.Inner`) | A partial that wraps a block | take | Macro with a body | 3 |
| `templates.Defer` | Runs a part after all pages are rendered | later | Our asset step knows what pages use; decide with a case | later |
| `try` | Catches an error in a template | change | Reading optional things returns "nothing"; other errors stop the build | 1 |
| Template lookup by kind, layout, type, section, language, output format | Finds the most specific file | change | Shorter documented order, and `bloodbinder explain PAGE` prints it | 1 |
| View templates (`_views`) | A page rendered with a named view | change | A partial does the same | 1 |
| Embedded templates: Open Graph, schema, X cards, pagination | Ready-made partials | take | Open Graph, structured data for articles and pagination; preview pictures come with the images; others later | 3, 4 |
| Embedded Disqus and Google Analytics | Third-party | leave out | | – |
| Build hooks (`_build/search-meta`) | Template that adds data during a build | change | *Build step* extension point | 2 |

### Template functions and methods

The documentation has one page for each of 284 functions in 30 groups and for 256 methods in 12 groups.

| Group (functions) | Decision | Phase |
|---|---|---|
| `go-template` (17): conditions, loops, variables, blocks | take, as syntax of our language; `urlquery` as a filter | 1 |
| `compare` (8), `cast` (3) | take, as operators and conversions | 1 |
| `collections` (27): build, filter, sort, group, slice, merge, sets | take most; `D` (random sampling) and `Querify` later | 1, 3 |
| `strings` (32) | take most; `Diff`, `SliceString` and other duplicates out | 1, 3 |
| `partials` (2), `templates` (4) | see above | 1, 3 |
| `fmt` (7): print, warn, fail the build | take `error` and `warn` with a message identifier | 3 |
| `safe` (6), `transform` (14) | change: one `raw` filter; `markdownify`, `plainify`, `jsonify`, reading data formats. `PortableText` and `HTMLtoMarkdown` left out (extension) | 1, 3 |
| `urls` (12), `path` (7) | take; `ref` and `relref` fail when the page is missing | 1, 3 |
| `time` (6) and time methods (26), duration methods (9) | take formats with names and patterns, comparison, adding | 1, 3 |
| `math` (30) | arithmetic as operators; rounding, minimum, maximum; trigonometry left out | 1, 3 |
| `encoding` (5), `hash` (2), `crypto` (5) | take JSON, Base64, SHA-256; others later. `MD5` and `SHA1` left out | 3, 4 |
| `resources` (13), `images` (26), `css` (7), `js` (3) | see sections 8 and 9 | 4 |
| `lang` (7) | see section 10 | 5 |
| `inflect` (3) | leave out: English only | – |
| `os` (5), `hugo` (18), `global` (2) | reading files inside the project; version, environment, production flag, site and page. `hugo.Store` later | 1, 3 |
| `reflect` (8), `debug` (3) | one `inspect` filter; type tests as needed | 6 |
| `diagrams` (1), `openapi3` (1) | leave out: extension | – |
| Methods of page (89), site (28), pages (24), pager (15), menu (4) and menu entry (15), taxonomy (5) | take as plain fields and filters; the list is specified with each phase | 1, 3 |
| Methods of resource (22), shortcode (14), output format (5) | as their sections | 3, 4 |

## 7. Output

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| Several output formats per page kind or page | HTML, RSS, JSON, CSV, calendar and others from one page | take | | 3 |
| Own output formats and media types | New file kinds with their own templates | take | Set in configuration, with *output format* as an extension point too | 3, 2 |
| RSS | Built-in feed template, item limit | take | | 3 |
| Sitemap and sitemap index | Built-in templates, priority per page | take | Without priority and change frequency | 3 |
| `robots.txt`, 404 page | Templates | take | | 1 (404), 3 |
| Redirect pages for aliases | HTML with a refresh | take | A redirect list for hosts is an output format | 3 |
| Pagination, any list, own path | Splits lists | take | | 3 |
| Minified output for HTML, CSS, JavaScript, JSON, SVG, XML; two minifiers | Smaller files | change | HTML and CSS by our own code; JavaScript through an external program | 4 |
| Client-side search (experimental) | Index in parts, a browser client, facets, build hook for metadata | later | A JSON output format covers small sites; the search itself later | later |
| Static files | Copied as they are | take | | 1 |

## 8. Assets

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| Resources: page, global (`assets/`), remote | Files that templates can process | take (page, global), change (remote) | Remote files through an extension that must be granted the network | 4, 2 |
| Fingerprint and integrity | File name with a hash | take | | 4 |
| Join files, make a file from text or a template, copy to a path | Simple pipeline | take | | 4 |
| Minify an asset | | change | See section 7 | 4 |
| `js.Build`, `js.Batch` | Bundles JavaScript, TypeScript and JSX with esbuild | change | Blood has no bundler; the external program esbuild, called by a build step | 4 |
| `css.Build` | Bundles and transforms CSS with esbuild | change | Same | 4 |
| Sass, PostCSS, Tailwind CSS, Babel | External programs, Node with limited permissions | leave out | A build step extension can call them | 2 (point) |
| `ExecuteAsTemplate` | An asset that is a template | take | | 4 |
| `PostProcess` | Changes an asset after the build | leave out | The documentation points to `Defer` instead | – |
| Build statistics (`hugo_stats.json`) | Classes, identifiers and tags in use | later | For tools that remove unused CSS | later |
| npm packages from modules | Collects `package.json` parts | leave out | | – |

## 9. Images

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| Resize, fit, fill, crop, anchors, rotate | Scaled and turned copies | take | Trial: resizing works in Blood | 4 |
| "Smart" crop | Finds the interesting part | later | | later |
| Decode and encode JPEG, PNG, GIF, WebP, AVIF, BMP, TIFF; size and metadata only for HEIC and HEIF | Conversion and quality | change | JPEG, PNG and WebP. **Blood writes lossless WebP only, and no AVIF**: an external encoder is needed | 4 |
| Animated images | All frames or the first | later | The first frame only; animations are copied unchanged, never flattened silently | later |
| Filters (brightness, blur, dither, mask, overlay, text, QR code and more) | Effects | change | Overlay and text first; the rest through the image extension point | 4, 2 |
| Automatic orientation, EXIF, IPTC, XMP data | Uses camera data | later | Blood's `image` package does not rotate; needed for camera photographs | 4 (orientation), later |
| Dominant colours | For placeholders | later | | later |
| Processed image cache | Keeps results between builds | take | | 4 |

## 10. Languages and other dimensions

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| Several languages, translation by file name or folder | One site per language | take | | 5 |
| Links between translations, language in the address or not | | take | | 5 |
| Translation tables (`i18n/`) with plural forms | Texts of templates | take | A missing text is an error in strict mode | 5 |
| Dates, numbers, currencies by locale | Local formats | change | Dates and numbers; whether Blood has locale data was not checked | 5 |
| Settings, menus, taxonomies per language | | take | | 5 |
| A host per language (multihost) | | later | | later |
| Filling missing translations (`lang.Merge`) | Shows the other language's page | take | As an explicit setting | 5 |
| Versions and roles (dimensions, sites matrix) | Builds one site per language, version and role | leave out | A lot of model for documentation portals; build twice instead | – |

## 11. Speed and caches

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| Parallel rendering | Pages in parallel | take | Blood has structured tasks; not measured | 3 |
| File caches with ages, cleaning | Images, remote files, modules | change | One content-addressed cache with a size limit | 4 |
| Partial rebuilds in the server | Rebuilds what changed | change | Full rebuild first, partial when measurements ask for it | 6 |
| Cache busters | Rules for what a changed file affects | leave out | Dependencies are recorded instead | – |

## 12. Checks and errors

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| Error with file and line, error page in the browser | | take | | 1, 6 |
| Warnings that can be silenced by identifier | | take | | 3 |
| Broken `ref` links fail | Only for the shortcode and function | change | Every internal link, anchor and image is checked | 1 |
| Missing translations, unused templates, address collisions | Flags | change | On by default | 1 (collisions), 5, 6 |

## 13. Themes, modules and extension

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| Theme folder, several layers, project wins | Templates, assets and data from a theme | change | One good look is built in, which Hugo does not have, and a site's own template replaces any part of it; theme folders follow | 1, later |
| Modules over Go modules, vendoring, workspaces | Versions and downloads through Git and Go | change | A folder plus a lock file with checksums; needs neither Go nor Node | later |
| Template functions, output steps or content sources written by the user | Not possible without changing Hugo; see the design | change | Our extension points | 2 |

## 14. Hosting and installation

| Feature | What it does | Decision | Reason | Phase |
|---|---|---|---|---|
| Single program for Linux, macOS, Windows, BSD | | change | Linux x86-64 first. Blood calls Windows experimental and lists no BSD | 1, later |
| Container image | Official image | take | | 1 |
| Guides for fourteen hosts and transfer methods | Documentation | change | One page: the output is a folder of files | 1 |

## What was read

The documentation has 1,039 Markdown files. "Partly" means the beginning of the page (up to about 30 lines of prose), which
gives the purpose and the first settings, not every option.

- **Read in full or nearly:** features, the security model, render hook introduction, output formats, module and security
  settings, segments, data sources, the default configuration of syntax highlighting; in the source,
  `markup/highlight/highlight.go`, `markup/highlight/chromalexers`, the default security policy and the list of embedded
  templates.
- **Partly:** about 40 further pages: configuration (build, caches, cascade, deployment, front matter, HTTP cache, imaging,
  minify, permalinks, privacy, related content, roles, search, server, services, versions), content management (archetypes,
  build options, dimensions, diagrams, formats, mathematics, menus, multilingual, organisation, page resources, related
  content, shortcodes, summaries, taxonomies, URLs), content adapters, templates (lookup order, types, decorators,
  shortcodes), modules (introduction, theme components), build hooks, `hugo build` and `hugo server` options.
- **Only title, description or headings:** all function and method pages (except those named above), the remaining
  configuration pages, the remaining commands, troubleshooting, Node dependencies of modules, embedded templates.
- **Not read:** the glossary (its files make up much of the count), the news pages, installation, the hosting guides,
  contribution pages, quick start, emoji and style lists, and the option lists of the embedded shortcodes.
- **Only one thing was run:** highlighting of eight languages, known and unknown, with v0.173.2. Every other statement about
  Hugo's behaviour comes from its documentation or source.
