# mock — Reproducible Clean-Chroot Builds

`mock` builds RPMs inside a throwaway chroot populated only from the
configured repositories, so the build succeeds if and only if the spec's
declared requirements are complete. This is the verification standard used by
Fedora builds; treat a package as releasable only after a passing mock rebuild
of its SRPM.

Context7 ID `/rpm-software-management/mock` — query it for anything not
covered here.

## Prerequisites

```bash
sudo dnf install mock
sudo usermod -aG mock "$USER"   # re-login afterward
```

- Building without root requires membership in the `mock` group.
- mock needs real root (via setuid/podman/nspawn); it does not work in an
  unprivileged container without additional configuration (`--isolation`
  and bind-mount options may be required).

## Configurations

Chroots are named by `/etc/mock/*.cfg` files, referenced without the path
prefix or `.cfg` suffix:

- `fedora-rawhide-x86_64`, `fedora-41-x86_64`, `epel-10-x86_64`, and similar
  per-release, per-arch configs.
- Default config lives in `/etc/mock/default.cfg` (a symlink).
- Site overrides go in `/etc/mock/site-defaults.cfg`; per-user overlay in
  `~/.config/mock/<config>.cfg` (only overriding the keys you need).
- On non-x86 hosts, check which chroot configs are actually installed.

## Core Commands

```bash
mock -r fedora-rawhide-x86_64 --init            # bootstrap a fresh chroot without building
mock -r fedora-rawhide-x86_64 --rebuild pkg-1.0-1.fc42.src.rpm
mock -r fedora-rawhide-x86_64 --resultdir=./results --no-clean --rebuild pkg.src.rpm
mock -r fedora-rawhide-x86_64 --buildsrpm --spec pkg.spec --sources SOURCES/
mock -r fedora-rawhide-x86_64 --chain pkg1.src.rpm pkg2.src.rpm   # dependency-ordered batch
mock -r fedora-rawhide-x86_64 --scrub=all      # delete cached chroot and data
```

- `--rebuild <SRPM>`: the chroot is initialized (or reused), the SRPM
  installed, and binary RPMs produced.
- `--resultdir=DIR`: where RPMs and logs are written; supports Python
  string substitution such as `./results/{{dist}}/{{target_arch}}/`.
  Note `--resultdir` has no effect with `--chain`; use `--localrepo=<dir>`
  there instead.
- `--chain`: builds multiple SRPMs in dependency order into a local repo —
  the right tool when package A requires freshly built package B.
- By default the chroot is cleaned after a successful build
  (`cleanup_on_success`); `--no-clean` and `--no-cleanup-after` override for
  iteration.

## Logs and Artifacts

The resultdir contains, per build:

| File | Meaning |
|------|---------|
| `build.log` | full build output — read this first on failure |
| `root.log` | chroot setup: package installs, repo operations |
| `state.log` | mock's own state transitions |
| `installed_pkgs/*.txt` | exact package manifest of the build root |
| `*.rpm` | the built RPMs |

The `installed_pkgs` manifest is the ground truth for reproducing the
environment later.

## Debugging Workflow

1. Read `build.log`; find the first error, not the cascade after it.
2. Missing dependency in `%build`/`%install` → the failure IS the message:
   add the `BuildRequires` to the spec.
3. Reproduce interactively:

```bash
mock -r fedora-rawhide-x86_64 --shell        # shell inside the retained chroot
mock -r fedora-rawhide-x86_64 --enable-network --shell   # if network access needed
```

4. Inside the shell the SRPM's source tree is under `/builddir/build/BUILD/`;
   rerun the failing step manually.
5. Rebuild incrementally: `--no-clean --no-cleanup-after --rebuild pkg.src.rpm`.
6. When a chroot turns stale or incomprehensible: `--scrub=all`, then a plain
  `--rebuild` from scratch. Escalating to scrub earlier costs a slow chroot
  re-download but removes cached state as a variable.

## Environment Notes

- `--enable-network` is opt-in; default chroots have no network, correctly
  failing builds that fetch things at build time.
- Roots are cached under `/var/lib/mock/<config>/` and package caches under
  `/var/cache/mock/`; both are managed with `--scrub` variants (`--scrub=chroot`,
  `--scrub=cache`, `--scrub=all`).
- Always end an iteration cycle with a **clean** `--rebuild` (no
  `--no-clean`) so the passing result is reproducible.
