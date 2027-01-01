---
description: From the finished folder to an address on the web.
weight: 9
---
# Publish

The output folder is the whole site. It holds plain files, so any host that serves files can show it. Nothing of Bloodbinder runs there.

## Build it for its address

```sh
bloodbinder build notes --out site --strict --base-url https://example.org/
```

- **`--strict`** writes nothing when there is a warning, so that no page goes out with a fault that you overlooked.
- **`--base-url`** is the address at which readers will find the site. Search engines and previews of links need it. You can write it into the
  [settings](settings.md) as `base_url` instead.
- **Drafts** are left out, and the last line says how many.

Then copy everything in the folder `site` to your host, in the way that your host asks for.

If the site has to go straight into a folder outside the source folder, such as the one that your web server shows, name that folder with `--out`. The setting `output` [cannot do
that](settings.md#which-folder-a-site-can-choose).

## Below a folder of a host

When the site is not at the top of its host, the base address has to say so:

```sh
bloodbinder build notes --out site --strict --base-url https://example.org/docs/
```

All links, pictures and style sheets then begin with `/docs/`. The files themselves are not in a folder `docs`: your host has to show the
folder `site` at that address.

## Look at it first

Links and styles of a site for `/docs/` do not work on the small server of the [quick start](quick-start.md#5-look-at-it), which shows it at `/`. Build it once
more for that server, into another folder:

```sh
bloodbinder build notes --out preview --base-url http://127.0.0.1:8000/
```

Then start the server with `--directory preview`.

## What the host has to do

- **Show `index.html`** for an address that ends with a slash. Most hosts do this without a setting.
- **Show `404.html`** for an address that does not exist. Many hosts look for a file with this name. Otherwise it is a setting of the host.

## Files that the host asks for

A host can ask for a file with a fixed name, such as `CNAME` with the name of your domain, `robots.txt` or `.nojekyll`. **Put it into the source folder,** beside
`bloodbinder.toml`. The build copies it to the top of the site. Other names that start with a dot are not published, except [the folder `.well-known`](content.md#files-and-folders).

Do not put it into the output folder. Bloodbinder calls every file there that it did not write foreign: it leaves the file alone, warns about it in each
build, and with `--strict` it stops.

## Into a branch of Git

Some hosts show what is in one branch of a Git repository. Keep that branch in a folder of its own beside your source folder, and build into it. In this
example the source folder is a repository already, with the host's repository as `origin`. The branch and the folder beside the source folder both have the
name `pages`, and neither is there yet. Do this once, in the source folder:

```sh
git worktree add --orphan -b pages ../pages
```

Then, for each new version of the site:

```sh
bloodbinder build . --out ../pages --strict
git -C ../pages add --all
git -C ../pages commit -m "Build the site"
git -C ../pages push origin pages
```

- **`--orphan`** needs Git 2.42 or newer.
- **`.bloodbinder/` needs no entry in your `.gitignore`.** The build writes a file into that folder which makes Git leave it out.

### On another computer

The [list of the written files](settings.md#the-output-folder) stays on the computer that built the site. On another one, the program calls the files in the
branch foreign and does not replace them. So empty the folder once, in a copy of the source folder that you got with `git clone`:

```sh
git worktree add ../pages pages
git -C ../pages rm -r --quiet .
```

Then build as above. When you go back to the first computer, the files in the branch are no longer those that it wrote. So do this before you build there:

```sh
git -C ../pages pull origin pages
git -C ../pages rm -r --quiet .
```

This was tried with a repository on the same computer, not with a host.
