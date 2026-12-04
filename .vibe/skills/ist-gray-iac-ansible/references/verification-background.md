# Verification Background — Current Documentation Edition

Condensed record of the December 2026 verification pass behind this skill's practice catalogue. Full verbatim reports are in `sources/`. Treat this as context for *why* the current guidance reads as it does; the *what* lives in `ansible-practices.md`.

## How the edition was verified

Two to three verification rounds against: the current official documentation (`docs.ansible.com/projects/ansible/latest`, retrieved through Context7 mirrors `/websites/ansible_projects_ansible` and `/ansible/ansible`), the ansible-lint documentation, the ansible-core 2.19 and 2.20 porting guides, maintained practitioner engineering repositories (Red Hat CoP, telekom-mms), and version-pinned practitioner analyses (RunBook Academy). Every practice in the catalogue carries a status: Confirmed, Updated, New, Deprecated, or Disputed.

The legacy edition of this skill's guidance derived from grey literature published 2015–2019 (catalogued in a 2021 systematic grey-literature review, Kumara et al., *Information and Software Technology* 137, 106593). Its principles verified as broadly sound; its syntax, links, and ecosystem detail did not. The corrections below are corrections of currency, not of substance.

## Corrections applied in this edition

1. **Documentation location** — legacy `docs.ansible.com/ansible/2.8/...` URLs are unmaintained archives; the maintained entry point is `docs.ansible.com/projects/ansible/latest/`, with a Read the Docs migration underway.
2. **Module ecosystem** — ansible-core ships only `ansible.builtin`; all other functionality lives in collections referenced by FQCN (enforced by ansible-lint). "Batteries-included, 1000+ modules" claims no longer apply.
3. **Playbook imports** — bare `include:` is removed; use `ansible.builtin.import_playbook`, `include_tasks`, or `import_tasks`.
4. **File modes** — quote the octal string (`mode: '0644'`) or use symbolic notation; unquoted decimals produce wrong permissions, and a leading zero is documented as unreliable in loops (CVE-2020-1736 background).
5. **Privilege escalation** — the `sudo` keyword is superseded by `become`/`become_user`, applied at the narrowest needed scope.
6. **Error handling** — current idiom is `block`/`rescue`/`always` plus `failed_when` and `changed_when`, with `any_errors_fatal` where partial rollouts must stop. When `failed_when` suppresses an error in ansible-core 2.20+, the registered result's `exception` key is renamed `failed_when_suppressed_exception`.
7. **Fact access** — injected fact variables (`ansible_distribution`) are deprecated (`INJECT_FACTS_AS_VARS`, ansible-core 2.20); the default flips to `False` in 2.24. Use `ansible_facts['distribution']`.
8. **Package pinning** — `state: latest` is flagged by ansible-lint rule 403; pin versions in production.
9. **Dynamic inventory** — legacy inventory scripts are superseded by inventory plugins such as `amazon.aws.aws_ec2`.
10. **Testing** — Molecule is the current community-standard harness for roles and collections.
11. **Semantic versioning** — grounded in the Galaxy mechanism: Git tags matching the SemVer format import as installable versions; pin at install time.
12. **Definitions currency** — the Kief Morris definition reflects the 2025 third edition, *Designing and Delivering Dynamic Systems for the Cloud Age*, superseding the 2020 second edition.

## Qualified and disputed positions

- **lineinfile/blockinfile** — the "prefer template/copy" rule is a default preference for files you own wholesale, not a prohibition; `lineinfile` remains idiomatic for single lines with anchored regexes, `blockinfile` for marked blocks. Use `ansible_managed` to mark ownership.
- **Comments** — the claim that comments congest declarative code is a stylistic opinion; official guidance encourages whitespace and comments. Descriptive task names plus sparing, purposeful comments satisfy both.
- **Kitchen-sink common roles** — a minority practitioner view (mcorbin.fr) argues the catch-all `common` role becomes the role nobody dares to change; split cross-cutting configuration into small, purpose-specific roles. This refines, rather than overturns, the use-roles principle.
- **Immutable infrastructure** — a contrarian school advocates bake-and-replace over runtime configuration management. Careful treatments concede configuration management changes position rather than disappearing: Ansible remains a good provisioner (image baking) even where it is the wrong deployer; Terraform provisions (Day 0), Ansible configures and operates (Days 1–2). Push-based convergence bounds drift by whatever schedule you build; pull-based reconciliation corrects it on a timer — the choice is an enforcement model you are prepared to own.
- **FQCN verbosity** — some practitioners requested configuration-based collection specification to avoid FQCN everywhere (ansible/ansible issue 69005; community-topics issue 58 records both positions). FQCN remains the documented and ansible-lint-enforced style.
- **Agentic IaC** — Kief Morris (2026) argues infrastructure code is the necessary guardrail for AI agents that would otherwise change infrastructure directly: write IaC programs for agents, with humans on the loop.

## Information-environment heuristic

Absolutist claims in this space correlate with commercial motivation (vendors selling the replacement); qualified claims correlate with documentation-backed sources. Pre-2019 blog wisdom reads authoritative but silently encodes removed syntax and dead references. When a practice source and current tool documentation disagree, check the source's revenue model before its rhetoric, and re-verify against `docs.ansible.com/projects/ansible/latest/`.

## Operational recommendations

1. Schedule a pre-upgrade validation pass against the ansible-core 2.19 templating changes before the 2027 milestones.
2. Run a fact-variable audit (injected names → `ansible_facts` dictionary) before the ansible-core 2.24 default flip.
3. Wire ansible-lint plus pre-commit hooks (Red Hat CoP `automation-good-practices`) into the repository so the corrections stay enforced.
4. Pin collection and role versions (Galaxy SemVer tags) for reproducibility.
