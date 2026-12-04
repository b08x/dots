---
name: rpm-building
description: "Use when building RPM packages: authoring or sanitizing spec files with rpmdevtools, building packages or SRPMs, verifying packaging against Fedora guidelines, producing reproducible clean-chroot builds with mock, or publishing builds and repositories to Fedora COPR with copr-cli."
user-invocable: true
allowed-tools: bash read_file write_file web_search
license: MIT
compatibility: "Mistral Vibe 3.0+"
metadata:
  author: b08x
  category: packaging
  version: "1.0.0"
---

# RPM Building Reference

Author, build, verify, and publish RPM packages using **rpmdevtools** (spec
authoring and local builds), **mock** (reproducible clean-chroot builds), and
**copr** (Fedora's build service for personal repositories).

## When to Load

| User Intent | Action |
|-------------|--------|
| "Package this as an RPM" | Spec authoring → local build → mock verification |
| "Write/fix a spec file" | Spec authoring without building |
| "Build this SRPM" | rpmdevtools SRPM build, then mock rebuild |
| "Reproducible/verified build" | mock chroot build with logs |
| "Build failure inside mock" | mock shell debugging |
| "Publish to COPR / build in the cloud" | copr project + build workflow |
| "Review an existing RPM" | rpmlint + packaging guideline checklist |

## Workflow Overview

1. **Environment** — confirm tooling; bootstrap the build tree
2. **Spec** — author or review the spec file
3. **Sources** — fetch and verify upstream sources
4. **Local build** — rpmbuild binary + SRPM
5. **Lint** — rpmlint until clean
6. **Chroot build** — mock rebuild of the SRPM
7. **Debug** — mock shell on failures
8. **Publish** — copr-cli project, build, monitor, enable

## Step 1 — Environment

Requires Fedora/RHEL-family host (or a container of one). Check first:

```bash
rpm -q rpmdevtools mock copr-cli rpmlint
rpmdev-setuptree        # creates ~/rpmbuild/{BUILD,RPMS,SOURCES,SPECS,SRPMS} + ~/.rpmmacros
groups | grep -w mock   # mock group membership required for non-root chroot builds
```

If packages are missing: `sudo dnf install rpmdevtools mock copr-cli rpmlint`,
then `sudo usermod -aG mock "$USER"` (re-login for group change to take effect).

## Step 2 — Spec Authoring

Scaffold with `rpmdev-newspec <name>`. Follow
[references/packaging-guidelines.md](references/packaging-guidelines.md) for
the rules that reviews and mock builds enforce. For annotated section-by-section
guidance, see [references/rpmdevtools.md](references/rpmdevtools.md) and the
template in [assets/example.spec](assets/example.spec).

## Step 3 — Sources

```bash
spectool -g ~/rpmbuild/SPECS/pkg.spec   # downloads Source0..N into ~/rpmbuild/SOURCES, prints checksums
```

- `Source0` must be the upstream release URL; never repack upstream tarballs.
- Record/verify checksums when the guidelines require it.
- Patches are named `Source`-independent: `Patch0:` + stored in SOURCES;
  apply with `%autosetup -p1`.

## Step 4 — Local Build

```bash
rpmbuild -bs ~/rpmbuild/SPECS/pkg.spec   # SRPM into ~/rpmbuild/SRPMS/
rpmbuild -ba ~/rpmbuild/SPECS/pkg.spec   # SRPM + binary RPMs
rpmbuild -bb ~/rpmbuild/SPECS/pkg.spec   # binary RPMs only
rpmbuild -E '%dist'                       # inspect macro expansion
```

Iterate locally: edit spec, rebuild `-bb`, inspect
`~/rpmbuild/RPMS/<arch>/` output. Do not trust `~/.rpmmacros` pollution for
%dist — verify with `rpmbuild -E '%dist'` before releasing anything.

## Step 5 — Lint

```bash
rpmlint [rpmlint configuration] ~/rpmbuild/SPECS/pkg.spec
rpmlint ~/rpmbuild/RPMS/x86_64/*.rpm
```

Read `rpmlint -i` explanations; fix or justify every error. Errors that
survive to COPR will surface again during any official review.

## Step 6 — Chroot Build with mock

A local rpmbuild can succeed on undeclared dependencies and host pollution;
mock cannot. **Every release candidate must be mock-built** from the SRPM:

```bash
mock -r fedora-rawhide-x86_64 --rebuild ~/rpmbuild/SRPMS/pkg-1.0-1.*.src.rpm
mock -r fedora-41-x86_64 --resultdir=./results --rebuild pkg-1.0-1.*.src.rpm
```

- `-r <config>` names `/etc/mock/<config>.cfg` without path or `.cfg`.
- Output RPMs plus `build.log`, `root.log`, `state.log`, and the installed
  package manifest land in the resultdir (default
  `/var/lib/mock/<config>/result`).
- Missing `BuildRequires` appear here and nowhere else — add them to the spec,
  never to the chroot.

Full command reference and debugging workflow:
[references/mock.md](references/mock.md).

## Step 7 — Debugging Failed Chroot Builds

```bash
mock -r fedora-rawhide-x86_64 --shell    # interactive shell inside the last chroot
mock -r fedora-rawhide-x86_64 --no-clean --rebuild pkg.src.rpm
mock -r fedora-rawhide-x86_64 --scrub=all   # full reset when the chroot goes stale
```

Read `build.log` first, then `root.log`; reproduce manually inside
`--shell` before changing the spec.

## Step 8 — Publish to COPR

```bash
copr-cli create my-project --chroot fedora-rawhide-x86_64 --chroot epel-10-x86_64
copr-cli build my-project ~/rpmbuild/SRPMS/pkg-1.0-1.*.src.rpm --nowait
copr-cli status <build-id>                  # or copr-cli monitor user/my-project
copr-cli modify my-project --chroot fedora-41-x86_64   # add chroots later
```

Consumers enable the repo with `dnf copr enable user/my-project`. Full
workflow, SCM/URL/Git builds, credentials, and cleanup:
[references/copr.md](references/copr.md).

## Verifying Upstream Documentation with Context7

Before answering tool-specific questions from memory, query Context7. Use
`resolve_library_id` first unless the ID is already known; use `query_docs`
with one concept per call:

| Topic | Context7 library ID |
|-------|---------------------|
| mock (clean-chroot builds) | `/rpm-software-management/mock` |
| copr (COPR build service, copr-cli, APIv3) | `/fedora-copr/copr` |
| Fedora packaging guidelines (spec rules) | `/git_forge_fedoraproject_org/packaging_guidelines` |

Prefer these sources over Fedora wiki pages when they conflict.
rpmdevtools has no Context7 entry — rely on
[references/rpmdevtools.md](references/rpmdevtools.md) and tool `--help`
output.

## File Reference

- [references/packaging-guidelines.md](references/packaging-guidelines.md) — spec-file rules enforced by review and mock
- [references/rpmdevtools.md](references/rpmdevtools.md) — spec authoring, spectool, rpmbuild, rpmlint
- [references/mock.md](references/mock.md) — chroot builds, logs, debugging
- [references/copr.md](references/copr.md) — COPR projects, builds, monitoring, cleanup
- [assets/example.spec](assets/example.spec) — annotated minimal spec template
