# Measurements

How long the finished program takes to build a site, and how much memory it needs. The numbers are from one machine and one day. They are no promise, and
no other program was measured.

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

The same pages in one folder, at a load of 15:

| Site | Build | Time, middle | Smallest and largest | Processor | Memory |
|---|---|---|---|---|---|
| 500 made pages in one folder | first | 1.052 s | 0.898 to 1.079 s | 0.48 s | 35 MiB |
| 500 made pages in one folder | nothing to do | 0.265 s | 0.259 to 0.297 s | 0.26 s | 36 MiB |
| 500 made pages in one folder | one page changed | 0.329 s | 0.314 to 0.336 s | 0.28 s | 36 MiB |
| 1000 made pages in one folder | first | 2.131 s | 1.938 to 2.791 s | 1.02 s | 65 MiB |
| 1000 made pages in one folder | nothing to do | 0.628 s | 0.568 to 0.744 s | 0.62 s | 65 MiB |
| 1000 made pages in one folder | one page changed | 0.673 s | 0.633 to 0.958 s | 0.61 s | 65 MiB |
| 2000 made pages in one folder | first | 4.314 s | 3.832 to 5.576 s | 2.29 s | 124 MiB |
| 2000 made pages in one folder | nothing to do | 1.502 s | 1.482 to 1.677 s | 1.49 s | 124 MiB |
| 2000 made pages in one folder | one page changed | 1.552 s | 1.480 to 1.685 s | 1.49 s | 124 MiB |

A first build takes longer than its work for the processor: it writes each file and waits until it is on the disk.

## What grows faster than the number of pages

Twice as many pages should take about twice the time. For the first build this is so up to 2,000 pages in folders of 50. Two things grow faster:

- **More than 100 pages directly in the home page's folder.** On each page, the built-in template `base.html` asks how many pages the home page has. The program copies the
  whole list to answer. A build with nothing to do, with pages of two lines in one folder:

  | Pages | Processor | The same without this question in the template |
  |---|---|---|
  | 1,000 | 0.23 s | 0.08 s |
  | 2,000 | 0.73 s | 0.15 s |
  | 4,000 | 2.48 s | 0.29 s |

  This is a fault in the program and is not repaired yet. A template of a site that asks for a long list on each page has the same effect.
- **Many folders.** The navigation on each page names all folders at the top, so the site itself grows faster: 13 MB for 1,000 pages in 20 folders, 61 MB for 4,000 pages in 80
  folders. A build with nothing to do took 0.70 s and 3.55 s of the processor. Without the navigation it took 0.62 s and 2.22 s. This follows from what the pages show.

## Not measured

Other machines and disks, a machine without other work, the program in its container image, sites with many pictures or other files, templates and grammars of a
site's own, and more than 4,000 pages, except that 8,000 pages of two lines in one folder took between 8.2 and 8.5 s of the processor.
