# Built-in files

Every file here, except this page, becomes part of the program: templates in `templates/`, the style in `style/`. The grammars and their notices are built in too, and stay in [`packages/grammars`](../packages/grammars/README.md).

After an edit here or there, run `tools/built-in.pl` and commit what it writes to `src/built_in/`. `tools/check.sh built_in` fails
when that is out of date. In the program, `built_in.look()` in `src/built_in.blood` gives path and text of each file.

- **`templates/`:** a site replaces these one by one, so each is short and works with the others as they are. `section.html` is also the built-in
  `home.html`, which has no file of its own.
- **`style/style.css`:** lengths are in rem, so that everything grows with the size of text that a reader has set, and the layout changes with it.
- **`style/theme.txt`:** the colours of code when a site brings no theme.
- **Each byte reaches the pages.** Some templates have no line break at their end, because it would show up in the page.
- **Words** that a reader sees or hears come from `site.params.words`, with an English word in place of a missing one.

A file is text in UTF-8, and its name has small letters, digits, `.`, `_` and `-`. A folder inside `templates` or `style` works too.
