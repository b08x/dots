---
name: ist-gray-iac-ansible
description: Current, documentation-verified Ansible IaC practices (verified December 2026 against docs.ansible.com/projects/ansible/latest, ansible-lint, and the ansible-core 2.19/2.20 porting guides) for authoring, reviewing, refactoring, and upgrading Ansible playbooks and roles.
user-invocable: true
metadata:
  version: "2.0.0"
  edition: "current documentation edition, verified 2026-12-02"
---

# Ansible IaC Practices — Current Documentation Edition

Use this skill to write, review, and refactor Ansible content against practices verified **2 December 2026** against the current official documentation (`docs.ansible.com/projects/ansible/latest`), ansible-lint, and the ansible-core 2.19/2.20 porting guides. All guidance in this skill is the current edition; legacy 2015–2019 blog-era syntax has been removed or corrected.

## When to Use

- **Authoring**: write playbooks and roles in current idioms (FQCN, `become`, `block/rescue/always`, `ansible_facts`).
- **Code review**: flag bad practices with current rationale and cite current documentation.
- **Refactoring legacy content**: replace removed syntax (bare `include:`, `sudo:`, injected fact variables, unquoted modes).
- **Upgrades**: check migration gates before moving to ansible-core 2.19+.

## Core Current Practices

- **FQCN everywhere** — `ansible.builtin.copy`, not `copy`; ansible-lint's `fqcn` rule enforces this.
- **Run ansible-lint** (tiered profiles, auto-fix) before execution; wire into CI and pre-commit.
- **Name every play, task, and block**; describe what and why; always mention `state`.
- **Quote file modes** — `mode: '0644'` or symbolic `u=rw,g=r,o=r`; never unquoted decimals; leading zeros are unreliable in loops.
- **Access facts through `ansible_facts`** — `ansible_facts['distribution']`, not injected `ansible_distribution` (injection default flips off in ansible-core 2.24).
- **Handle errors structurally** — `block`/`rescue`/`always`, `failed_when`, `changed_when`, `any_errors_fatal`; never blanket `ignore_errors`.
- **Use handlers for restarts** — notify on change; group with `listen`, never chain handlers; `flush_handlers` when needed.
- **Pin packages** — `state: latest` is flagged by ansible-lint rule 403.
- **Prefer task-specific modules** over `shell`/`command`/`raw`/`script`; when unavoidable, restore idempotency with `creates`, `changed_when`, or `failed_when`.
- **Escalate with `become` at the narrowest scope** — task or block, never playbook-global.
- **Keep secrets in ansible-vault** with the `vault_` indirection pattern; `no_log: true` on sensitive tasks; vault passwords outside the repository.
- **Separate inventory per environment**; group by role and location; use inventory plugins for dynamic sources.
- **Test with Molecule** in CI; use check mode for dry runs; `serial` for rolling updates; `module_defaults` to reduce repetition.
- **One responsibility per role** — avoid kitchen-sink `common` roles; parameterize and compose with dependencies.

## Bad Practices to Flag in Review

Overused command modules · unquoted/decimal modes · bare `include:` · `state: latest` · one-size-fits-all playbooks · multi-responsibility roles · inline service restarts · chained handlers · blanket `ignore_errors` · hardcoded values and secrets · missing `no_log` · non-idempotent roles · injected fact variables · per-host variable sprawl and `hash_behavior: merge` · tags as control flow · mixed YAML styles.

## Migration Gates

- **ansible-core 2.19**: templating changes surface previously undetected problems — validate playbooks and roles before upgrading.
- **ansible-core 2.20**: Python 3.12+ control node / 3.9+ managed nodes; `INJECT_FACTS_AS_VARS` deprecated; `failed_when`-suppressed exceptions now recorded as `failed_when_suppressed_exception`.
- **ansible-core 2.24**: `INJECT_FACTS_AS_VARS` default becomes `False` — audit for injected fact access first.
- **Docs**: maintained entry point is `docs.ansible.com/projects/ansible/latest/`; legacy 2.8-era URLs are unmaintained archives.

## Procedure: Review or Author Ansible Content

1. **Identify the pattern** in the code (e.g., unnamed tasks, hardcoded secrets, removed syntax).
2. **Match it** against Core Current Practices and Bad Practices above.
3. **Load the full catalogue** — `references/ansible-practices.md` — for the complete practice tables, statuses (Confirmed/Updated/New/Deprecated/Disputed), and migration gates.
4. **Load the rationale** — `references/verification-background.md` — for why a practice changed, qualified/disputed positions, and the verification method.
5. **Cite current documentation**, never legacy blog posts; pre-2019 sources silently encode removed syntax.

## Legacy Syntax Traps (replace on sight)

| Legacy | Replace with |
| --- | --- |
| `- include: webservers.yml` | `ansible.builtin.import_playbook` / `import_tasks` / `include_tasks` |
| `sudo:` / `sudo_user:` | `become:` / `become_user:` |
| `ansible_distribution` (injected) | `ansible_facts['distribution']` |
| `mode: 0644` unquoted | `mode: '0644'` or symbolic mode |
| `state: latest` | pinned package versions |
| inline service restarts | handlers with `listen` groups |
| blanket `ignore_errors: yes` | `failed_when` / `changed_when`, `block`/`rescue`/`always` |
| short module names (`copy:`) | FQCN (`ansible.builtin.copy`) |
| dynamic inventory scripts | inventory plugins (`amazon.aws.aws_ec2`) |
| Vagrant/Test Kitchen for role tests | Molecule in CI |

## Pitfalls

- **Documentation volatility** — the guidance environment is stable in principle but volatile in address and syntax; re-verify against the latest documentation before the 2027 milestones.
- **Absolutist secondary sources** — sources selling a migration take absolutist positions; documentation-backed sources take qualified ones. Check the revenue model before the rhetoric.
- **lineinfile is not forbidden** — prefer `template`/`copy` for files you own wholesale, but `lineinfile` remains correct for single lines with anchored regexes.
- **Comments are not an anti-pattern** — official guidance encourages whitespace and comments; use descriptive task names and sparing, purposeful comments.

## Reference Files

- `references/ansible-practices.md` — full current practice catalogue by area (Project, Playbook, Role, Task/Handler, Module, Variable, Inventory, Security, Testing), bad-practice table, migration gates, verified source list.
- `references/verification-background.md` — condensed verification record: corrections applied, disputed positions, information-environment heuristics, operational recommendations.
- `references/sources/` — the four verbatim December 2026 verification and edition documents, preserved for deep dives.
