# Existing site generators and libraries in Blood

Looked at on 31 December 2026, at the commits named below. "Checks" means that `blood check` and `blood test` were run with
Blood 0.0.28 in our container. Reading was limited to README files, licences and parts of the source.

| Project | Commit | Licence | Checks with 0.0.28 | Decision |
|---|---|---|---|---|
| [anomalyco/blood-web](https://github.com/anomalyco/blood-web) | `d911f71` | MIT | its `web.build` package: pass, 35 tests | learn from |
| [abdulmanan69/folio](https://github.com/abdulmanan69/folio) | `04384c2` | MIT | pass, 118 tests; builds its sample site of 7 pages | learn from |
| [ideasasylum/bloodletter](https://github.com/ideasasylum/bloodletter) | `5b7be4d` | MIT, with notices for Rouge and kramdown | **refused** (written for 0.0.25) | learn from |
| [nbellocam/blood-blog-template](https://github.com/nbellocam/blood-blog-template) | `8e85ecc` | MIT | pass, 48 tests, after `blood pkg update` (written for 0.0.19) | learn from |
| [0xZKnw/blood-markdown](https://github.com/0xZKnw/blood-markdown) | `475cde8` | MIT | pass, 37 tests | not needed |
| [hunzhiwange/blood-tree-sitter](https://github.com/hunzhiwange/blood-tree-sitter) | `4f6b450` | MIT | not run | not needed |
| [thehumanworks/blood-syntax-highlighter](https://github.com/thehumanworks/blood-syntax-highlighter) | none | none | nothing to run | cannot be used |

Bloodbinder is not built on any of them: its goals (extension at run time, a template per element, highlighting from grammar files,
several languages) reach into the core of a generator. Where the licence is MIT, code may be reused with its notice; we plan none today.

## blood-web and `web.build.Site`

A framework for web applications, described by its authors as experimental and very early. `web.build.Site` writes a set of routes and assets with hashed
file names, a sitemap, `robots.txt`, a `_headers` file and a manifest, and refuses header lines with injected line breaks. It
has no content model, no Markdown and no templates that are read at run time.

**Learn:** hashed assets with a manifest, and the tests for header output.

## folio

The nearest to our goal, with about 6,800 lines with Markdown through Blood's `md`, templates with inheritance and filters read at
run time, taxonomies, pagination, feeds, a sitemap, a search index, a development server and a link checker. It highlights with
Blood's `syntax` package, so it has that package's fixed languages, and it adjusts finished HTML as text. We
saw no support for several languages, hooks per element or image processing. The repository had one commit.

**Learn:** the template language's scope, the link checker, writing only files that changed.

## bloodletter

A blog generator taken from one author's Jekyll site: templates in the manner of Jinja, collections, feeds, a server. Any
Markdown that it does not know, such as a table, stops the build with a message. Its highlighter reads grammars written as text,
ported from Rouge, for seven languages, but the grammars are compiled in.

With Blood 0.0.28 it does not build: `workspace.blood: 5:9: Grant needs a field 'source'`. `blood rewrite --to 0.0.28` stops at
the same message, so Blood's own migration tool did not help here. The versions are three days apart. We did not try to repair
it by hand or build it with 0.0.25.

**Learn:** errors that name the place and stop the build; grammars as text; and how much a Blood release can change.

## blood-blog-template

A complete blog of about 9,800 lines with posts in several languages, feeds, resized images in several widths, Mermaid diagrams
and search. It is meant to be copied and edited; ours reads any folder.

**Learn:** the model for translated posts, and images in several widths.

## blood-markdown, blood-tree-sitter, blood-syntax-highlighter

`blood-markdown` has its own dialect and gives a document tree; we need CommonMark and HTML, which Blood's `md` offers. `blood-tree-sitter` is a Tree-sitter grammar
*for* the Blood language. It may become useful for highlighting Blood code. `blood-syntax-highlighter` is an empty repository without a
licence.

## Not Blood: Chroma's grammars

[Chroma](https://github.com/alecthomas/chroma) (MIT) is the highlighter in Hugo. Version 3.1.1 describes 320 languages in XML
files: states, regular expressions, token types. That is data, not Go code, and it comes with 707 test files of expected
tokens (22 more hold scores for guessing a language). We gave every pattern to Blood's `regex` package: **10,177 of 10,219 compile**, and the 42 refused ones are in 19 of the
320 languages, mostly for look-behind without a limited width. The count covers rules with a `pattern`; rules made from a word
list were not counted. Our engine has since run the test files: 673 of the 707 give the same tokens, see
[packages/grammars](../packages/grammars/README.md).
