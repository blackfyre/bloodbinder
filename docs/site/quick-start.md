---
description: From nothing to a site in your browser, with five commands.
weight: 1
---
# Quick start

You need Linux on an x86-64 processor, `curl` for the download, and Python 3 to look at the result. Open a terminal in any folder.

> [!IMPORTANT]
> The address in step 1 comes with the first release, which is not out yet. Until then,
> [make the program yourself](#until-the-first-release) and go on with step 2.

## 1. Get the program

Download the program and the list of checksums, and compare the two:

```sh
curl -fL --remote-name-all 'https://github.com/blackfyre/bloodbinder/releases/latest/download/{bloodbinder-linux-x86_64,SHA256SUMS}'
sha256sum --ignore-missing -c SHA256SUMS
```

```text
bloodbinder-linux-x86_64: OK
```

## 2. Make it ready to run

This makes a copy with a shorter name that you can start:

```sh
install -m 755 bloodbinder-linux-x86_64 bloodbinder
```

## 3. Write two pages

Make a folder `notes` with a folder `workshop` in it. Write these two files with any editor:

```markdown {file="notes/index.md"}
# Notes

Things that I want to remember, such as [how to sharpen a saw](workshop/saw.md).
```

````markdown {file="notes/workshop/saw.md"}
# Sharpen a saw

Count the strokes, so that every tooth gets the same:

```python
for tooth in range(1, 25):
    print(f"tooth {tooth}: three strokes")
```
````

## 4. Build the site

```sh
./bloodbinder build notes --out site
```

```text
3 pages in /home/ann/site: 5 files written, 0 unchanged, 0 removed
```

The finished site is in the new folder `site`. The third page is the one of the folder `workshop`: it lists what is in it.

Do not leave out `notes`: without the name of a folder, the program takes the present one, and everything in it. The build also makes a folder
`notes/.bloodbinder`, which holds the list of the files that it wrote. Keep it for the next build.

## 5. Look at it

```sh
python3 -m http.server --bind 127.0.0.1 --directory site
```

Open <http://127.0.0.1:8000/> in your browser. To stop the server, press Ctrl+C in the terminal.

Opening `site/index.html` as a file does not work well: the addresses in the pages start at the top of a web server, so the style and the links
would be missing.

After a change, build again with the command of step 4 and reload the page. When something is wrong with a page, the build names the file and the line,
and the old site stays as it was.

## What comes next

- **Use the program from anywhere:** move `bloodbinder` into a folder of your `PATH`, for example with `sudo mv bloodbinder /usr/local/bin/`. The other
  pages write `bloodbinder` without `./` in front.
- **Give the site a name:** write `title = "Workshop notes"` into a file `notes/bloodbinder.toml`. All [settings](settings.md) go there.
- **Write more:** [content](content.md) says how files become pages, and [Markdown](markdown.md) what you can write in them.
- **Show it to others:** [publish](publish.md) the folder `site`.

## Until the first release

Make the program from its source. You need Git and [Podman](https://podman.io), and more than 1.2 GB of space:

```sh
git clone https://github.com/blackfyre/bloodbinder.git
bloodbinder/tools/release.sh
cp bloodbinder/out/release/bloodbinder-linux-x86_64 .
mv bloodbinder bloodbinder-source
```

The last line gives the folder with the source another name, because step 2 makes a file with the name `bloodbinder`.
