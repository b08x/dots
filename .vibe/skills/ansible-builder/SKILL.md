---
name: ansible-builder
description: "Use when working with Ansible execution environments (EE): authoring or fixing execution-environment.yml (version 3 definition), managing galaxy/python/system dependencies (requirements.yml, requirements.txt, bindep.txt), running ansible-builder create/build to produce Containerfiles, build contexts and EE container images with podman or docker, and verifying the built image runs Ansible. Upstream reference: Context7 library /ansible/ansible-builder."
user-invocable: true
allowed-tools: bash read_file write_file edit grep
license: MIT
compatibility: "Mistral Vibe 3.0+"
metadata:
  author: b08x
  category: ansible
  version: "1.0.0"
---

# Ansible Builder — Execution Environment Reference

Build portable, consistent Ansible control nodes packaged as containers —
**execution environments (EE)** — with **ansible-builder**. EEs run on AWX /
Ansible Controller, with Ansible Navigator, in CI pipelines, and anywhere else
automation runs. Upstream documentation is referenced through the Context7
library **`/ansible/ansible-builder`** (`docs/usage.rst`, `docs/definition.rst`,
`docs/porting_guides/porting_guide_v3.0.rst`); this skill condenses it.

## When to Load

| User Intent | Action |
|-------------|--------|
| "Containerize our Ansible control node" | Author `execution-environment.yml`, then build |
| "Build/fix the EE image" | `ansible-builder create` to inspect, `ansible-builder build` to build |
| "Add a collection / python package / system package to the EE" | Edit dependency files, rebuild |
| "Review the generated Containerfile" | `ansible-builder create` only (no image build) |
| "Verify the EE image" | Run `ansible --version` inside the image |
| "Port an old EE definition" | Apply the v3 porting guide (`additional_build_steps`) |

## The Two-Step Model

ansible-builder runs two separate steps:

1. **create** — reads the EE definition and outputs a build instruction file
   (`Containerfile` for Podman, `Dockerfile` for Docker) plus a build context
   (`context/`). No image is built.
2. **build** — runs create, then invokes the container runtime (podman or
   docker) to build the image. You get the instruction file, the context, and
   a fully built image.

By default both commands read `execution-environment.yml` (or `.yaml`) in the
current directory.

## CLI Reference

```
ansible-builder create [-f FILE] [-c CONTEXT_DIR] [--container-runtime podman|docker] [-v...]
ansible-builder build  [-f FILE] [-t IMAGE:TAG] [-c CONTEXT_DIR]
                       [--container-runtime podman|docker] [--no-cache]
                       [--build-arg KEY=VAL] [--prune-images] [-v...]
```

| Flag | Meaning |
|------|---------|
| `-f`, `--file` | Non-default EE definition file |
| `-t`, `--tag` | Image name:tag for the built EE |
| `-c`, `--context` | Custom build-context output directory |
| `--container-runtime` | `podman` (default) or `docker` |
| `--no-cache` | Do not use the container runtime cache |
| `--build-arg` | Build argument passed to the runtime |
| `--prune-images` | Remove dangling images after the build (all of them, not just this build's) |
| `-v` / `--verbosity` | Stackable verbosity (`-vvv` = level 3) |

## EE Definition (version 3)

```yaml
---
version: 3
build_arg_defaults:
  ANSIBLE_GALAXY_CLI_COLLECTION_OPTS: '--pre'
images:
  base_image:
    name: registry.fedoraproject.org/fedora:39
    # package_manager_path: /usr/bin/microdnf   # custom path on RHEL-based images
dependencies:
  ansible_core:
    package_pip: ansible-core==2.16.*
  ansible_runner:
    package_pip: ansible-runner
  galaxy: requirements.yml     # Ansible collections
  python: requirements.txt     # or an inline list
  system: bindep.txt           # system packages, resolved via bindep
  exclude:                     # never install/pin these
    python: [docker]
    system: [python3-Cython]
additional_build_files:
  - src: files/ansible.cfg
    dest: configs
additional_build_steps:
  prepend_base:    [ ... ]
  append_base:     [ ... ]
  prepend_galaxy:  [ ... ]
  append_galaxy:   [ ... ]
  prepend_builder: [ ... ]
  append_builder:  [ ... ]
  prepend_final:   [ ... ]
  append_final:    [ ... ]
```

### Rules

- **RPM-based base images only** — ubi9, rockylinux, centos:stream,
  fedora, AAP `ee-minimal-rhel*`. Debian/Ubuntu/Alpine are not supported.
- Use `$PKGMGR` in build steps (`RUN $PKGMGR install -y ...`) so one
  definition works across base images.
- Build steps are raw container-runtime instructions inserted into the
  Containerfile at the named phase; `prepend_*` runs before the phase's
  default steps, `append_*` after.
- Keep the definition minimal: prefer `requirements.yml` / `requirements.txt` /
  `bindep.txt` files over long inline lists.

## Dependency Files

| File | Contents |
|------|----------|
| `requirements.yml` | Galaxy collections (`collections:` with `name`/`version`) |
| `requirements.txt` | Python packages pip-installed into the EE |
| `bindep.txt` | System packages, resolved by bindep against the base image |

## Verification

```
podman run --rm <image:tag> ansible --version
podman run --rm <image:tag> ansible-navigator --version
podman run --rm -v "$PWD:$PWD" -w "$PWD" <image:tag> ansible-playbook site.yml --check
ansible-navigator run site.yml --ee true --mode stdout   # uses the EE automatically
```

## Pitfalls

- Non-RPM base image → build fails at the system-dependency stage; switch to an
  RPM-based image.
- Legacy v1/v2 definitions use `prepend`/`append`; port them to
  `additional_build_steps` (see the v3 porting guide).
- `context/Containerfile` is regenerated on every create/build — never edit it
  by hand; change the definition instead.
- Secrets must go through `--build-arg` / build args, never into the
  definition or build steps.
