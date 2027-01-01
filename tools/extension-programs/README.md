# Programs for the tests of `src/programs.blood`

Each does one thing that a program of an extension can do wrong, or shows what it got. They are harmless: they write only into the folder in which they start, and each ends by itself after
30 seconds, also when a test leaves it running. The tests copy one into a folder of their own and run it there, in the build container.

Each writes the numbers of its processes into the file `pids`, by which a test finds out whether one of them still runs.

`terminal.pl` is another helper: it runs a command in a terminal of its own and types what a person would.
