# Bloodbinder

Bloodbinder makes a website from a folder of Markdown files. It is one program with one main command:

```sh
bloodbinder build notes
```

The pages have navigation, a light and a dark look, and code in colours. They work without a script in the browser. You need no settings and no
templates, and can add both later. The [quick start](quick-start.md) takes you from nothing to a site in your browser.

> [!WARNING]
> This is an early release. Bloodbinder is written in [Blood](https://github.com/anomalyco/blood), a language in early pre-alpha, so expect faults
> and keep a copy of your files.

Version 0.2.0 adds [experimental extensions](status.md#extensions). You can add a Lua filter, get pages from a program or change how a Markdown element looks.

Builds from source after 0.2.0 can also use [shortcodes](shortcodes.md) and [a template for tables](elements.md#a-table-with-a-caption).
Tags, feeds, several languages in one site and smaller copies of pictures are planned.
A preview that follows your changes comes later.
It runs on Linux with an x86-64 processor only. [What works and what does not](status.md) has the whole list.
