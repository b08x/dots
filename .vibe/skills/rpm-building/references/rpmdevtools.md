# rpmdevtools — Spec Authoring and Local Builds

`rpmdevtools` provides the scaffolding and build drivers for local RPM work.
Install with `sudo dnf install rpmdevtools rpmlint`. Everything here assumes a
Fedora/RHEL-family host.

## Build Tree Layout

```bash
rpmdev-setuptree
```

Creates `~/rpmbuild/` with the standard directories:

| Directory | Written by | Contents |
|-----------|-----------|----------|
| `BUILD/` | rpmbuild | unpacked sources during `%prep` |
| `BUILDROOT/` | rpmbuild | staged install tree during `%install` |
| `RPMS/<arch>/` | rpmbuild | finished binary RPMs |
| `SOURCES/` | you / `spectool` | tarballs, patches, extra sources |
| `SPECS/` | you | spec files |
| `SRPMS/` | rpmbuild | source RPMs |

It also creates `~/.rpmmacros` (`%_topdir` and friends). Inspect effective
macros with `rpmbuild -E '<macro>'`, e.g. `rpmbuild -E '%dist'`.

## Scaffolding Commands

- `rpmdev-newspec <name>` — generate a starter spec (`-t` selects a language
  template where available).
- `rpmdev-bumpspec [-c comment] pkg.spec` — bump `Release` and prepend a
  changelog entry in one step (preferred over hand-editing).
- `rpmdev-packager` — print the configured packager identity.
- `rpmdev-wipchangelog` — extract upstream changes between versions for the
  changelog.

## Fetching and Verifying Sources

```bash
spectool -g ~/rpmbuild/SPECS/pkg.spec
```

- Downloads every `SourceN:` URL into `SOURCES/` and prints sizes and
  checksums.
- Verify the printed checksum against upstream's release signature before
  building.
- Never vendor a repacked tarball: `Source0` must be the exact upstream
  release artifact.

## rpmbuild Invocations

| Command | Produces |
|---------|----------|
| `rpmbuild -bs pkg.spec` | SRPM only (`SRPMS/`) |
| `rpmbuild -bb pkg.spec` | binary RPMs only |
| `rpmbuild -ba pkg.spec` | SRPM + binary RPMs |
| `rpmbuild -bp/-bc/-bi/-bl` | stop after prep / build / install / list check |
| `rpmbuild -bl pkg.spec` | verify `%files` coverage before a full build |

Workflow for a new package:

1. `rpmbuild -bp` until `%prep` applies patches cleanly.
2. `rpmbuild -bc` until the compile succeeds.
3. `rpmbuild -bi` until files land in `BUILDROOT` and `%files` matches
   (`-bl` reports orphaned and missing files).
4. `rpmbuild -ba` for the finished artifacts.

A successful `rpmbuild` run proves nothing about declared dependencies — they
must be re-verified in a clean chroot (see [mock.md](mock.md)).

## rpmlint

```bash
rpmlint ~/rpmbuild/SPECS/pkg.spec          # lint the spec itself
rpmlint ~/rpmbuild/SRPMS/*.src.rpm         # lint the SRPM
rpmlint ~/rpmbuild/RPMS/*/*.rpm            # lint built binaries
```

- `rpmlint -i` appends explanations to every message.
- Errors must be fixed or explicitly justified; warnings should be
  investigated. `no-documentation`, `invalid-license`, and unowned
  directories are the classics that always matter.
- Repository-specific warnings may warrant a per-package configuration file
  (`rpmlint -r`), but never silence errors wholesale.

## Relation to the Other Tools

- rpmbuild output (specifically the SRPM from `-bs`) is the **only** input
  mock and COPR consume. Always produce the SRPM before Step 6 of the
  workflow.
- rpmlint findings that you cannot resolve locally become mock chroot
  failures or broken installs downstream — fix them at the source.
