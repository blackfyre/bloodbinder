# release-package Specification

## Purpose

Let people try Bloodbinder in minutes without a compiler, and show with its own documentation site that it works.

## Requirements

### Requirement: One file to download
A release SHALL offer one program file for Linux x86-64 that needs no other file, library or tool, together with its SHA-256 checksum.

#### Scenario: Bare system
- **WHEN** the file is started in a Debian 13 image and in an Alpine image to which nothing was added
- **THEN** it builds the quick start's site in both, with the built-in look and highlighted code

#### Scenario: Older processor
- **WHEN** the program is built for release
- **THEN** it is built for generic x86-64 and not for the processor of the build machine

### Requirement: Container image
A release SHALL offer a container image that builds a mounted folder.

#### Scenario: Mounted folder
- **WHEN** the image runs with a site folder mounted
- **THEN** the output appears in that folder, owned by the user who started the container

### Requirement: Tested quick start
The quick start's commands SHALL be run by a check from the text of the documentation, in an image with nothing but the tools that the quick start names.

#### Scenario: Changed option
- **WHEN** an option used in the quick start is renamed in the program but not in the text
- **THEN** the check fails

### Requirement: Documentation built with itself
The project's documentation site SHALL be built by the program from the same commit, in strict mode.

#### Scenario: Broken documentation
- **WHEN** a documentation page has a broken link
- **THEN** the project's checks fail

#### Scenario: Published with a release
- **WHEN** a release is published
- **THEN** the documentation of the same commit is published at the `base_url` in its settings, and nothing is published for a commit without a release unless the maintainer starts it

#### Scenario: Pre-release
- **WHEN** a pre-release is published
- **THEN** the published documentation stays as it is, until the pre-release becomes a release

### Requirement: Honest status
The documentation SHALL list what the present version does and does not do, and SHALL state that it depends on a pre-alpha language.

#### Scenario: Reader looks for a missing feature
- **WHEN** a reader looks for feeds or image processing
- **THEN** the status page says that they are not available and names the planned phase

### Requirement: Licence notices
The program SHALL print the licences of all code and data it contains with `bloodbinder licences`.

#### Scenario: Grammars from Chroma
- **WHEN** the user runs `bloodbinder licences`
- **THEN** the output contains the complete notices for Chroma, Pygments and Blood
