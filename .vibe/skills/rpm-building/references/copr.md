# copr — Fedora Build Service and Personal Repositories

COPR (Community Projects) is Fedora's build service: it rebuilds your SRPMs
(or builds straight from git) on Fedora infrastructure and hosts the resulting
yum repositories. Context7 ID `/fedora-copr/copr` — query it for anything not
covered here.

## One-Time Setup

```bash
sudo dnf install copr-cli
```

Obtain an API token from the COPR web UI
(https://copr.fedorainfracloud.org/ — "API token" under the user menu) and
save the generated `~/.config/copr` file verbatim. `copr-cli` refuses to
operate without it. Never commit or paste `~/.config/copr`; it carries the
login and token secrets.

## Project Lifecycle

```bash
copr-cli create my-project \
  --chroot fedora-rawhide-x86_64 \
  --chroot fedora-41-x86_64 \
  --chroot epel-10-x86_64 \
  --description "Personal builds of my-project"

copr-cli list                        # your projects
copr-cli get my-project
copr-cli modify my-project --chroot fedora-40-x86_64   # add a chroot
copr-cli delete my-project           # removes builds, packages, and the repo
```

The set of `--chroot` values defines which repositories get built for every
package; add all targets up front or use `modify`.

## Building

```bash
# From a locally built SRPM (the primary path; mock-verified SRPMs only)
copr-cli build my-project ~/rpmbuild/SRPMS/pkg-1.0-1.*.src.rpm --nowait

# From a source RPM URL or spec URL
copr-cli build my-project https://example.com/pkg-1.0-1.src.rpm --nowait

# From a git repository (SCM build; every push can trigger a rebuild)
copr-cli buildscm my-project --git-url https://example.com/pkg.git \
  --spec pkg.spec --nowait
```

- Only upload an SRPM you have already rebuilt successfully in mock
  (see [mock.md](mock.md)); COPR builds in clean chroots too, so undeclared
  requirements fail the same way — just slower and in public.
- `--nowait` returns immediately with a build URL/id; omit it to stream the
  build log.
- Old SRPMs count against your COPR storage quota — delete superseded builds
  (`copr-cli delete-build <build-id>`) when iterating.

## Monitoring

```bash
copr-cli status <build-id>                            # single build state
copr-cli monitor user/my-project --fields "name, chroot, state, url_build_log"
copr-cli build-status my-project <project-name>...    # per-package listing
```

States to expect: pending → running → succeeded | failed | skipped. On
failure, read the remote `builder_live.log` / `build.log` via the printed URL
— they mirror what mock logs locally.

## Consuming the Repository

```bash
dnf copr enable user/my-project           # or: dnf copr enable user/my-project epel-10
dnf install pkg
dnf copr list user/my-project
```

For CI or image builds, enable the repo directly with the generated
`.repo` URL: `dnf config-manager addrepo --from-repofile=...` or drop the
`https://copr.fedorainfracloud.org/coprs/user/my-project/repo/...` file into
`/etc/yum.repos.d/`.

## Cleanup and Hygiene

```bash
copr-cli cancel <build-id>       # stop a queued/running build
copr-cli delete-build <build-id>
copr-cli delete <project-name>    # after confirmation, removes everything
```

- Do not `--force` past failing builds into a repo consumers rely on; fix the
  spec and resubmit.
- Chroot deprecations happen as Fedora releases go EOL: `copr-cli modify
  --chroot` your project forward before that, or builds start failing on
  targets that no longer exist.

## Relation to the Other Tools

- COPR accepts SRPMs produced by `rpmbuild -bs` (see
  `references/rpmdevtools.md`) and effectively runs mock-equivalent chroot
  builds (see `references/mock.md`); nothing local can substitute for mock
  verification first.
