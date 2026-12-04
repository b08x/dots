# Fedora Packaging Guidelines — Spec Essentials

The rules below are the subset of the Fedora packaging guidelines that mock
builds and package reviews enforce most often. Context7 ID
`/git_forge_fedoraproject_org/packaging_guidelines` — query it (one concept
per call) for language-specific rules (Python, Go, Rust, ...), bundling
policy, and anything not covered here. Where this file and the guidelines
disagree, the guidelines win.

## Preamble

- `Name:` lowercase, matching upstream; `Version:` exactly upstream's
  version, never rewritten.
- `Release: 1%{?dist}` — increments on every spec change; `%{?dist}` appears
  ONLY in `Release` (never in `Name`, `Version`, or `%changelog`).
- `License:` a valid SPDX license expression matching the upstream LICENSE
  file and what `%files` marks with `%license`.
- `URL:` project homepage; `Source0:` direct URL to the exact upstream
  release archive (never a repacked tarball; never a branch tip).
- `BuildRequires:` must be complete — a mock chroot contains only what the
  spec declares. Language ecosystems often generate these
  (`%generate_buildrequires` with the language macros).

## Patches

- Named `Patch0:`, `Patch1:`, ...; stored in `SOURCES/`.
- Apply with `%autosetup -p1` in `%prep` (one macro replaces
  `%setup` plus every `%patchN`).
- Every patch needs a comment or bug reference upstream; for Fedora proper,
  patches are supposed to be submitted upstream first.

## Sections

| Section | Contract |
|---------|----------|
| `%prep` | unpack sources, apply patches — nothing built here |
| `%build` | compile; use `%make_build` / build-system macros; no network |
| `%install` | install ONLY into `%{buildroot}`; never touch the live system |
| `%check` | run the test suite; required when upstream ships one |
| `%files` | every installed file owned exactly once; no orphan directories |

## %files Requirements

- `%license` for license texts, `%doc` for docs not needed at runtime.
- Directories must be owned — own the directory or rely on an owning package;
  rpmlint flags unowned directories.
- No file may be owned by two packages without an intentional, documented
  rationale.

## Dependencies

- Runtime: `Requires: foo%{?_isa}` for arch-specific packages.
- Subpackages that need the base: `Requires: %{name}%{?_isa} =
  %{version}-%{release}` (fully versioned, arch-specific) — the guideline
  pattern for any non-noarch subpackage.
- Never bundle libraries provided by the platform; depend on the system
  packages instead.

## Changelog

```
* Tue Nov 04 2026 Packager Name <user@example.com> - 1.0.0-1
- Initial package
```

- Format: `* <dow> <Mon> <dd> <yyyy> Name <email> - version-release`.
- One entry per Release bump; use `rpmdev-bumpspec -c "<entry>"` to do it
  correctly.
- No dist tag inside changelog entries; entries describe spec changes, not
  upstream changes (though mirroring notable upstream changes is fine).

## Review Checklist (run before every submission)

1. `spectool -g` checksums verified against upstream release.
2. `rpmbuild -ba` clean; `rpmlint` clean or explicitly justified.
3. mock rebuild passes for every target chroot.
4. `%files` ownership verified (`rpmbuild -bl`, rpmlint findings resolved).
5. `Release` bumped, changelog entry present, `%{?dist}` in `Release` only.
6. Sources resolve to permanent upstream locations.
