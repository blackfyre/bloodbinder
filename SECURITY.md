# Security

## Report a fault

Please report a fault that somebody could misuse privately, not in a public issue: open the page **Security** of this repository on GitHub and choose
**Report a vulnerability**, or go to <https://github.com/blackfyre/bloodbinder/security/advisories/new>. Only the maintainers can read such a report.

It helps to say:

- the commit, and the version that `bloodbinder version` prints,
- the smallest folder, page, template or grammar that shows the fault,
- what happens, what you expected, and what somebody could do with it.

Do not put real passwords, keys or private pages into a report.

We promise no time for an answer or for a correction.

A fault in the Blood compiler or its packages belongs to [Blood's own security
policy](https://github.com/anomalyco/blood/blob/dev/.github/SECURITY.md).
If you do not know which of the two is at fault, report it here.

## Versions that get corrections

Only the newest release, which is 0.1.x at present. A correction goes to the branch `main` and comes out with a new version. Older versions get none.

## What counts

[docs/threats.md](docs/threats.md) says what Bloodbinder trusts, what can go wrong, and which test covers it. It also lists what is still open.
What it names as trusted or accepted is no fault: a template of your own that runs a script, for example.
