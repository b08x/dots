---
name: root-cause-tracing
description: "Use when an RPM build fails deep in the pipeline — mock chroot failures, %prep/%build/%install/%check errors, %files or missing-artifact surprises, rpmlint/rpminspect findings, or chroot-to-chroot differences with no obvious cause — and the failing stage sits far from the original trigger. Systematically traces build failures backward through the packaging pipeline (build log, failing stage, spec section, plan file, upstream facts), adding instrumentation when needed, to find and fix the original trigger instead of the symptom."
user-invocable: true
---

# Root Cause Tracing — RPM Builds

## Overview

Build failures usually manifest far from their cause. A mock chroot
dies in `%install` three stages after the real trigger: an upstream
tarball that changed layout, a plan file that recorded the wrong build
system, a `Source` URL that fetched the wrong tarball. The instinct is
to fix where the error appears — that is treating a symptom, and the
same failure returns on the next chroot, the next release, or the next
builder.

**Core principle:** trace backward through the pipeline until you find
the original trigger, then fix at the source — and add
defense-in-depth so the failure cannot recur silently.

## When to Use

**Use when:**

- The failure appears deep in the pipeline (a mock `build.log` error)
  rather than at intake (a plan or syntax problem caught up front)
- The stage chain is long: sources → spec workspace → build → publish,
  with the per-RPM plan file (`roles/packages/defaults/<name>.yml`)
  feeding every stage
- It is unclear where the bad input originated: wrong tarball, bad
  macro expansion, missing `BuildRequires`, stale chroot cache
- A build that passed for one version or one chroot fails for another
  with no obvious change

**Do not use when:** the failure is at the entry point (unknown flag,
missing tool, typo) — fix it directly.

## The Tracing Process

### 1. Observe the Symptom

Read the actual log, not the summary. Mock writes distinct logs with
distinct meanings:

- `build.log` — the chroot build itself: `%prep`, `%build`,
  `%install`, `%check`. Scriptlet and spec-section failures live here.
- `root.log` — chroot setup: package installs, `dnf` transactions,
  `builddep` resolution. Missing `BuildRequires` and repo problems
  live here.
- `state.log` — mock's stage markers, useful to bound where the
  failure sits.

```
ERROR: Command failed: make install
make: *** No rule to make target 'install'.  Stop.
```

### 2. Find the Immediate Cause

What ran, in which directory, with which values?

```
%install
%make_install        # ran in BUILD/foo-2.1.0
```

The unpacked `BUILD/foo-2.1.0` has no `Makefile` at all — upstream
switched to meson. That is the immediate cause, not the root.

### 3. Ask: What Produced This?

Walk the inputs of the failing stage — which spec section, which
macro, which plan variable, which source artifact fed it:

```
%install directive          ← spec <package>.spec
spec authored from facts    ← plan file roles/packages/defaults/<name>.yml
tarball in the chroot       ← sources stage (spectool download)
upstream facts              ← intake: reference clone of the git tag
```

### 4. Keep Tracing Up

**What value was passed?** `%make_install` expanded `make install`
because the spec's `build_system` handling assumed make. The spec
assumed make because the plan file recorded `build system: make` —
copied from the **previous** release's plan.

### 5. Find the Original Trigger

**Where did the stale fact come from?** Intake recorded the build
system from the reference clone — of the old tag. The new tag migrated
to meson; nobody re-read `meson.build`. The `%install` failure three
stages later in a mock chroot is the symptom; the stale upstream fact
at intake is the trigger.

Fix it there: correct the plan file's upstream facts, regenerate the
spec's build/install sections for meson — not `cd meson_install_target
&& make ...` in `%install`.

## Adding Instrumentation

When the logs do not show enough, instrument **before** the failing
operation, not after it fails:

- `rpmbuild -bp <spec>` (prep only) — inspect what `%setup` actually
  unpacked: directory name, layout, build system files present
- `rpmbuild -bc/--short-circuit` / `--bi --short-circuit` — stop after
  `%build`/`%install` and inspect the `BUILD`/`BUILDROOT` trees
- `mock --no-clean --shell <cfg>` — post-mortem shell into the failed
  chroot: inspect the unpacked sources, installed `BuildRequires`,
  environment as the build saw it
- `rpmspec -P <spec>` / `rpmspec --query --qf ...` — see the macro
  expansion exactly as rpmbuild resolves it
- Temporary `echo`/`ls -la` lines in the failing spec section — dump
  the directory layout and the variable values **before** the failing
  command runs; remove them once the trace is complete
- `spectool <spec>` — verify each `Source`/`Patch` URL resolves to the
  artifact the trace expects (name, version, content)

**Analyze what you capture:** which stage produced the bad value, which
stage consumed it, and where the two disagree.

## rpm-Specific Failure Patterns

- **Fails in mock, passes in local `rpmbuild`** → environment leakage:
  the workstation has a package the clean chroot lacks. Declare it as
  `BuildRequires`; do not patch the spec to paper over it.
- **Passes in one chroot, fails in another** → distro difference
  (Python version, compiler, library soname). Trace it to the
  dependency map and the chroot matrix in the plan file — not to
  `%build`.
- **`%files` "file not found"** → almost never a `%files` problem.
  Trace where the file was supposed to be produced: `%install` target
  paths, `DESTDIR` handling, `%build` output layout.
- **Wrong directory in `%setup`** → upstream tarball top-level
  directory changed for the new tag (`foo-2.1.0` vs `foo-2.1`).
  `%setup -n` and the version macro must match the tarball, and the
  plan file must record the actual layout.
- **Chroot init failures (`root.log`)** → missing `BuildRequires`,
  unreachable repos, stale mock cache — fix the spec's dependencies
  or the chroot config; never rerun until-green on a dirty cache
  without knowing what was stale.

**Never defeat the failure:** `rm -rf`, `|| true`, a commented-out
`%check`, or a deleted `%files` entry may turn the build green while
shipping the bug. Every one of those fixes the symptom and hides the
trigger.

## Key Principle

```dot
digraph principle {
    "Found immediate cause" [shape=ellipse];
    "Can trace one level up?" [shape=diamond];
    "Trace backwards" [shape=box];
    "Is this the original trigger?" [shape=diamond];
    "Fix at source" [shape=box];
    "Add validation at each layer" [shape=box];
    "Failure impossible" [shape=doublecircle];
    "NEVER fix just the symptom" [shape=octagon, style=filled, fillcolor=red, fontcolor=white];

    "Found immediate cause" -> "Can trace one level up?";
    "Can trace one level up?" -> "Trace backwards" [label="yes"];
    "Can trace one level up?" -> "NEVER fix just the symptom" [label="no"];
    "Trace backwards" -> "Is this the original trigger?";
    "Is this the original trigger?" -> "Trace backwards" [label="no - keeps going"];
    "Is this the original trigger?" -> "Fix at source" [label="yes"];
    "Fix at source" -> "Add validation at each layer";
    "Add validation at each layer" -> "Failure impossible";
}
```

**NEVER fix just where the error appears.** Trace back to the original
trigger, fix it there, and add defense-in-depth at each layer on the
way down: assert the tarball layout in `%prep`, record the build system
in the plan file and re-derive the spec from it, gate `artifacts.yml`
per chroot so a missing build product cannot pass as built.
