# Built-in files

Every file here, except this page, becomes part of the program: templates in `templates/`, the style in `style/`. Both are still empty; they come
with task 6.1. The grammars and their notices are built in too, and stay in [`packages/grammars`](../packages/grammars/README.md).

After an edit here or there, run `tools/built-in.pl` and commit what it writes to `src/built_in/`. `tools/check.sh built_in` fails
when that is out of date. In the program, `built_in.look()` in `src/built_in.blood` gives path and text of each file.

A file is text in UTF-8, and its name has small letters, digits, `.`, `_` and `-`. A folder inside `templates` or `style` works too.
