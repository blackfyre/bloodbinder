# Measurements

How long the finished program takes to build a site, and how much memory it needs. All measurements used one machine.

## Repeat it

```sh
tools/release.sh              # makes the program, needs Podman
tools/measure.pl              # docs/site, and 250 to 2,000 made pages in folders of 50
tools/measure.pl --flat       # the same pages, all in one folder
```

`tools/measure.pl` makes the pages in a new folder, runs the program without a container, and removes everything at the end. The pages are the same each
time. Each has about 650 words with its code, 9 headings, 6 links to other pages, and 3 blocks of code, in 3 of 10 languages.

- **First:** there is no output folder and no list of written files.
- **Nothing to do:** the same command again. The program reads and renders all pages, compares them with the output folder, and writes nothing.
- **One page changed:** one line is added to one page, and one file is written.
- **Time** is the time that passed, as the middle of five runs. **Processor** is the time that the processor worked for the program, in the program and in the system. **Memory** is
  the largest amount that was in use.

## Numbers of 31 December 2026

The program was made from commit `27da16c` with Blood 0.0.28. The machine has an AMD Ryzen 7 7800X3D with 8 cores and 16 threads, 62 GiB of memory and a disk with
btrfs, and runs Fedora Linux 44. Other programs were running: the load over one minute was 7.8 at the beginning and 15.8 at the end. The time that passed therefore
varies, and the time of the processor says more.

| Site | Build | Time, middle | Smallest and largest | Processor | Memory |
|---|---|---|---|---|---|
| docs/site | first | 0.091 s | 0.084 to 0.103 s | 0.03 s | 8 MiB |
| docs/site | nothing to do | 0.021 s | 0.020 to 0.021 s | 0.02 s | 8 MiB |
| docs/site | one page changed | 0.076 s | 0.072 to 0.078 s | 0.02 s | 8 MiB |
| 250 made pages | first | 0.592 s | 0.547 to 0.967 s | 0.27 s | 22 MiB |
| 250 made pages | nothing to do | 0.144 s | 0.142 to 0.148 s | 0.14 s | 22 MiB |
| 250 made pages | one page changed | 0.200 s | 0.191 to 0.322 s | 0.15 s | 22 MiB |
| 500 made pages | first | 1.064 s | 1.043 to 1.096 s | 0.50 s | 38 MiB |
| 500 made pages | nothing to do | 0.284 s | 0.277 to 0.292 s | 0.28 s | 38 MiB |
| 500 made pages | one page changed | 0.330 s | 0.328 to 0.356 s | 0.28 s | 38 MiB |
| 1000 made pages | first | 2.104 s | 2.089 to 3.404 s | 1.02 s | 71 MiB |
| 1000 made pages | nothing to do | 0.703 s | 0.609 to 0.784 s | 0.68 s | 71 MiB |
| 1000 made pages | one page changed | 0.744 s | 0.690 to 1.047 s | 0.64 s | 71 MiB |
| 2000 made pages | first | 5.388 s | 4.064 to 6.438 s | 2.06 s | 135 MiB |
| 2000 made pages | nothing to do | 1.190 s | 1.103 to 1.531 s | 1.18 s | 136 MiB |
| 2000 made pages | one page changed | 1.225 s | 1.177 to 1.801 s | 1.16 s | 136 MiB |

The documentation site had 3 files on that day, from which the program makes 4 pages, and is being extended. The output of 1,000 made pages has 1,023 files and 12.6 MiB.

The same pages in one folder, with the program of commit `eceb8ed`, before questions about a list stopped copying it, and of commit `95a149f`, after it. The two programs
took turns, three runs each, at a load between 15 and 36. The numbers are the middle ones:

| Site | Build | Time before | Time after | Processor before | Processor after | Memory, both |
|---|---|---|---|---|---|---|
| 500 made pages in one folder | first | 1.129 s | 0.942 s | 0.51 s | 0.48 s | 35 MiB |
| 500 made pages in one folder | nothing to do | 0.295 s | 0.261 s | 0.29 s | 0.26 s | 35 to 36 MiB |
| 500 made pages in one folder | one page changed | 0.353 s | 0.304 s | 0.29 s | 0.25 s | 35 MiB |
| 1000 made pages in one folder | first | 2.154 s | 1.853 s | 1.08 s | 0.94 s | 64 to 65 MiB |
| 1000 made pages in one folder | nothing to do | 0.671 s | 0.494 s | 0.64 s | 0.49 s | 64 to 65 MiB |
| 1000 made pages in one folder | one page changed | 0.703 s | 0.551 s | 0.61 s | 0.48 s | 64 to 65 MiB |
| 2000 made pages in one folder | first | 4.239 s | 3.393 s | 2.28 s | 1.84 s | 123 to 124 MiB |
| 2000 made pages in one folder | nothing to do | 1.430 s | 0.952 s | 1.42 s | 0.94 s | 123 to 124 MiB |
| 2000 made pages in one folder | one page changed | 1.486 s | 1.000 s | 1.40 s | 0.94 s | 123 to 124 MiB |

A first build takes longer than its work for the processor: it writes each file and waits until it is on the disk.

## What grows faster than the number of pages

Twice as many pages should take about twice the time. For the first build this is so up to 2,000 pages in folders of 50. This grows faster:

- **Many folders.** The navigation on each page names up to 100 folders at the top, so the site itself grows faster: 13 MB for 1,000 pages in 20 folders, 61 MB for 4,000 pages in 80
  folders. A build with nothing to do took 0.70 s and 3.55 s of the processor. Without the navigation it took 0.62 s and 2.22 s. This follows from what the pages show. Of more than 100 folders
  beside each other, the navigation names only the one that holds the page. The template still looks at each folder on each page, so the time keeps growing faster than the site.
- **A template of a site that goes through a long list on each page**, such as a loop over `site.pages`. Each page then takes as many turns as the site has pages.

A question about a list, such as `site.home.pages | length`, was a third case and is repaired. On each page, the built-in template `base.html` asks how many pages the home page has, and
the program copied the whole list to answer. A build with nothing to do, with pages of two lines in one folder, the middle of five runs in which both programs took turns:

| Pages | Processor before | Processor after |
|---|---|---|
| 1,000 | 0.17 s | 0.06 s |
| 2,000 | 0.56 s | 0.13 s |
| 4,000 | 2.45 s | 0.32 s |
| 8,000 | 7.15 s | 0.49 s |

The load was 7 at the beginning and 23 at the end. The last row is from other runs shortly before, three of each program, at a falling load that was 7 at the end.

A template that gives a list of the site a name, or goes through it, was a fourth case: the list was copied on each page. Now the name leads to the list itself. This was measured like the odd pages below,
with pages of two lines in one folder, the middle of three builds with nothing to do, and a `footer.html` of the site's own:

| Footer | Pages | Processor before | Processor after |
|---|---|---|---|
| `{% set all = site.pages %}` and the length of `all` | 1,000, 2,000 and 4,000 | 0.11 s, 0.27 s, 0.83 s | 0.06 s, 0.13 s, 0.27 s |
| a loop over `site.pages` that looks for the present page | 500, 1,000 and 2,000 | 0.09 s, 0.32 s, 1.17 s | 0.08 s, 0.20 s, 0.67 s |

The limit of 100 folders was measured like the odd pages below, with folders of one short page each, and the middle of three builds with nothing to do:

| Folders at the top | Size of the site before | Size after | Processor before | Processor after |
|---|---|---|---|---|
| 500 | 18.2 MB | 0.9 MB | 0.81 s | 0.23 s |
| 1,000 | 71.4 MB | 1.8 MB | 2.79 s | 0.80 s |
| 2,000 | 290.8 MB | 3.7 MB | 11.12 s | 2.98 s |

## Odd pages

A page that somebody wrote badly, or to do harm, can hold one thing thousands of times. In these cases the time grew with the square of their number. Each case is one page that holds nothing else; the
program before is that of commit `634215b`, both were made with Blood 0.0.29 on 1 January 2027, and the cases ran one after the other, each once.
The load was 19 at the beginning and 7 at the end. The numbers are processor time, in the program and in the system:

| One page with | Before | After |
|---|---|---|
| 5,000, 10,000 and 20,000 lines of attributes, each with another name | 0.50 s, 2.25 s, 8.10 s | 0.02 s, 0.02 s, 0.04 s |
| 1,250, 2,500 and 5,000 headings, and as many links to headings that are not there | 0.24 s, 1.09 s, 4.42 s | 0.01 s, 0.02 s, 0.04 s |
| a block of HTML with 1,000, 2,000 and 4,000 times `<a><script>` in one line | 0.70 s, 2.76 s, 11.24 s | 0.01 s, 0.01 s, 0.01 s |
| 10,000, 20,000 and 40,000 times `draft: x,` in its first line | 1.12 s, 3.98 s, 14.81 s | 0.01 s, 0.01 s, 0.02 s |

## Extensions, 1 January 2027

The comparison for [decision 9](../openspec/changes/archive/2027-01-01-extensions/design.md#9-speed) used the release tag `v0.1.2` (`c3f5c32`) and main (`5bfd00d`).
The release pin was Blood 0.0.29 and the pin on main was 0.0.30. A third build used the release source with Blood 0.0.30 and its packages.
All three used `BLOOD_CPU=generic blood build --release --target x86_64-unknown-linux-musl`.

The programs ran outside containers on an AMD Ryzen 7 7800X3D with 8 cores and 16 threads, on Fedora Linux 44 with btrfs.
The sampled one-minute load ranged from 3.13 to 11.84. The processor was 2.5 to 26.1 % busy across all cores during the measured turns.
The shared lock kept other project jobs out of each measurement.

### Sites without extensions

The programs built the same copy of `docs/site` from main, one short page, and the 500 and 1,000 pages from `tools/measure.pl --pages`.
Each pair warmed up, then alternated programs after each build. The other program led the second turn.
Each build case had 70 runs per program for one page, 40 for the documentation, 18 for 500 pages and 14 for 1,000.
The warmed output matched byte for byte in every pair.

Each cell gives processor milliseconds, as median (smallest–largest), followed by the change between medians. Processor time includes user and system time.

| Site | Build | Release → main, each with its pin | Release → main, both on Blood 0.0.30 | Release only, Blood 0.0.29 → 0.0.30 |
|---|---|---:|---:|---:|
| One page | First | 6.49 (5.49–8.09) → 6.99 (6.41–7.84), +7.8 % | 6.35 (5.87–7.59) → 6.96 (6.23–8.21), +9.7 % | 6.71 (6.00–7.44) → 6.71 (6.21–7.51), +0.1 % |
| One page | Nothing to do | 2.76 (2.37–3.23) → 2.92 (2.45–3.39), +5.6 % | 2.71 (2.35–3.16) → 2.81 (2.48–3.30), +3.7 % | 2.74 (2.34–3.02) → 2.78 (2.34–3.28), +1.6 % |
| One page | One page changed | 4.94 (4.41–5.87) → 5.12 (4.57–5.70), +3.6 % | 4.98 (4.47–5.82) → 5.13 (4.69–5.74), +3.0 % | 5.06 (4.50–6.51) → 5.08 (4.46–24.45), +0.5 % |
| `docs/site` | First | 39.17 (36.49–43.10) → 39.18 (37.47–42.46), 0.0 % | 37.86 (35.50–42.27) → 38.08 (35.31–41.57), +0.6 % | 38.14 (36.16–45.73) → 38.06 (35.35–41.98), -0.2 % |
| `docs/site` | Nothing to do | 27.00 (25.64–29.72) → 27.04 (25.83–38.21), +0.2 % | 26.45 (25.43–28.24) → 26.39 (25.37–28.17), -0.2 % | 26.96 (25.81–32.70) → 27.07 (25.50–32.21), +0.4 % |
| `docs/site` | One page changed | 29.81 (28.73–36.34) → 29.41 (28.21–34.39), -1.3 % | 28.97 (27.89–30.75) → 28.92 (27.63–37.63), -0.2 % | 29.45 (27.84–32.32) → 29.42 (27.72–34.92), -0.1 % |
| 500 made pages | First | 509.1 (482.5–553.8) → 516.5 (498.1–567.5), +1.5 % | 482.4 (475.0–552.7) → 500.5 (479.9–557.3), +3.8 % | 490.6 (472.5–518.0) → 488.8 (472.1–532.2), -0.4 % |
| 500 made pages | Nothing to do | 271.5 (263.7–280.1) → 276.0 (267.6–288.4), +1.6 % | 271.2 (262.5–275.4) → 273.7 (265.8–280.2), +0.9 % | 272.4 (263.9–283.7) → 273.2 (266.6–278.7), +0.3 % |
| 500 made pages | One page changed | 274.4 (265.6–279.8) → 278.8 (270.9–297.7), +1.6 % | 272.6 (265.4–295.5) → 275.9 (267.8–294.5), +1.2 % | 276.1 (268.9–282.5) → 274.8 (267.9–293.5), -0.5 % |
| 1,000 made pages | First | 1,008.3 (958.3–1,110.5) → 1,004.9 (956.9–1,069.2), -0.3 % | 967.7 (938.4–1,064.1) → 983.3 (957.1–1,056.2), +1.6 % | 1,015.0 (966.6–1,088.5) → 1,030.3 (920.0–1,075.2), +1.5 % |
| 1,000 made pages | Nothing to do | 538.4 (529.2–548.0) → 549.5 (543.6–562.0), +2.1 % | 539.5 (524.8–552.3) → 548.0 (537.4–562.4), +1.6 % | 528.6 (523.4–539.7) → 527.6 (523.7–534.8), -0.2 % |
| 1,000 made pages | One page changed | 541.2 (531.2–553.1) → 555.5 (535.6–573.7), +2.6 % | 543.8 (530.4–557.8) → 552.6 (545.6–572.6), +1.6 % | 530.8 (523.1–596.0) → 529.0 (521.9–581.3), -0.3 % |

The documentation and both larger sites met the 5 % processor-time limit in both turns, with either comparison against main.
The first build of one page exceeded it in both turns. With the pinned compilers, the median rose from 6.49 ms to 6.99 ms, an increase of 0.51 ms.
With Blood 0.0.30 on both sides, the median rose from 6.35 ms to 6.96 ms, an increase of 0.62 ms.
The unchanged one-page rebuild crossed 5 % in one turn of each comparison.

The maintainer's earlier trial figures were +5.5 % (+0.4 ms) for one page, +2.8 % for `docs/site` and +0.8 % for 500 pages.

### Builds with extensions

An extra Lua call through the template cost a median 4.16 µs of processor time (3.26–6.52 µs).
Both templates called the same function once to start Lua. Next they wrote 1,000 identical text values, either directly or through that same function.
The estimate divides each of 60 paired differences in processor time by 1,000. It includes the template work for the call.

The Lua page calls `reading_minutes` ten times on about 3 KiB of content. The control writes the same results directly.
The content source uses Python 3.14.11 to emit 1,000 Markdown bodies of about 3 KiB and their titles.
The control reads the same pages from disk. Both methods build 1,002 pages with byte-identical output, including the home page and the section.
For the source build, processor time includes the source process.

| Case | Runs | Processor ms, median (smallest–largest) | Elapsed ms, median (smallest–largest) |
|---|---:|---:|---:|
| Page with results written directly | 60 | 7.133 (6.554–8.120) | 71.349 (64.036–94.531) |
| Page with ten Lua calls | 60 | 7.689 (7.085–8.761) | 72.054 (65.686–90.510) |
| 1,000 Markdown files | 18 | 716.3 (638.4–787.2) | 1,426.3 (940.9–2,111.3) |
| 1,000 pages from the Python source | 18 | 761.0 (702.6–821.6) | 1,421.6 (1,177.5–2,550.8) |
| Python source alone, including start | 18 | 19.7 (18.7–22.3) | 21.9 (21.1–24.5) |

These runs did not measure memory, cold file caches, other Lua functions, several sources in one build or a source that reads external data.

## Not measured

Other machines and disks, a machine without other work, the program in its container image, sites with many pictures or other files, other templates of a site's own
and its grammars, and more than 2,000 made pages, or 8,000 pages of two lines.
