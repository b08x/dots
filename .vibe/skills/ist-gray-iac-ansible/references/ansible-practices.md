# Ansible Practices — Current Documentation Edition

Verified 2 December 2026 against the current official Ansible documentation (`docs.ansible.com/projects/ansible/latest`, via Context7 libraries `/websites/ansible_projects_ansible` and `/ansible/ansible`), the ansible-lint documentation, the ansible-core 2.19 and 2.20 porting guides, and current practitioner and engineering sources. This is the skill's canonical practice catalogue. Verification history and rationale live in `verification-background.md`; the verbatim verification documents live in `sources/`.

## Status Legend

| Status | Meaning |
| --- | --- |
| Confirmed | Validated by the current documentation |
| Updated | Still valid, but details or syntax changed |
| New | Current guidance with no legacy equivalent |
| Deprecated | Legacy guidance invalidated by current releases |
| Disputed | Conflicts with official guidance; treat as opinion |

## 1. Project and Layout

| Practice | Current guidance | Status |
| --- | --- | --- |
| Version control | Keep playbooks, roles, inventory, and variable files in git or another VCS, with meaningful commit messages, to preserve an audit trail of infrastructure changes. | Confirmed |
| Standard project layout | Separate inventory per environment, `group_vars/` and `host_vars/` directories, a master `site.yml`, and top-level playbooks per tier. Alternative layout for larger environments: `inventories/production/`, `inventories/staging/`, each holding that environment's hosts and `group_vars`/`host_vars` for total separation of inventory variables. | Confirmed |
| Standard role structure | `tasks/`, `handlers/`, `templates/`, `files/`, `vars/`, `defaults/`, `meta/` (at least one required, each with a `main.yml` entry point), plus optional `library/`, `module_utils/`, and plugin directories. `ansible-galaxy init` generates the documented layout including `README.md` and `tests/`. | Confirmed |
| Semantic versioning | Applies to Galaxy content; Git tags matching the Semantic Version format import as installable versions. Pin at install time, for example `ansible-galaxy role install geerlingguy.apache,3.2.0`. | Confirmed |
| Run ansible-lint before execution | ansible-lint encodes community best practices as tiered rule profiles with automatic fixes and editor integration; wire it into CI and pre-commit (Red Hat CoP `automation-good-practices` ships hooks). | New |
| Use collections and FQCN | Reference every module by fully qualified collection name, for example `ansible.builtin.copy`, to avoid ambiguity and conflicts; ansible-lint's `fqcn` rule enforces it. ansible-core ships only `ansible.builtin` — everything else lives in collections. | New |

## 2. Playbook

| Practice | Current guidance | Status |
| --- | --- | --- |
| Separate top-level playbooks by tier | Keep `site.yml` short by importing tier playbooks (`webservers.yml`) with `ansible.builtin.import_playbook`; run the whole infrastructure or a subset explicitly. Bare `include:` has been removed. | Updated |
| Separate configuration from deployment | Keep OS configuration in separate playbooks from application deployment; use situational plays for rollouts. Playbooks orchestrate roles; business logic belongs in roles, filters, or plugins. | Confirmed |
| Use block, rescue, and always | Blocks group tasks logically; `rescue` runs on task error; `always` runs regardless — structured error handling instead of blanket `ignore_errors`. Use `any_errors_fatal` where a partial rollout must not continue. | New |
| Use check mode for dry runs | `check_mode` avoids changes on the target and reports what would have been done; run playbooks in check mode before applying. | New |
| Use serial for rolling updates | Control how many machines in a batch are updated at once when updating a webserver farm. | Confirmed |
| Avoid `state: latest` | ansible-lint rule 403 flags package installs with `latest`; pin package versions in production playbooks. | New |
| Use module_defaults | Apply shared parameter defaults to a group of tasks, reducing repetition without hardcoding values in each task. | New |
| Use tags for execution control | Tags control and debug play execution; tag `pre_tasks`, `post_tasks`, and role dependencies too, since they are subject to tag filtering. Do not use tags for control flow or conditional logic. | Confirmed |
| Keep it simple | Do not combine every Ansible feature at once; if something feels complicated, it probably is — simplify it. | Confirmed |

## 3. Role

| Practice | Current guidance | Status |
| --- | --- | --- |
| Use roles to group related tasks | Roles load tasks, handlers, variables, and dependencies automatically; the official documentation is emphatic that roles should be used. Split responsibilities into well-parameterized roles rather than one role installing multiple services (one role for nginx, another for php-fpm). Wrapper roles adjust variables of, and add tasks on top of, other roles. | Confirmed |
| Handler namespacing in roles | Role handlers are inserted into global play scope; notify a role handler as `role_name : handler_name` to avoid conflicts. Handlers notified within the roles section are flushed at the end of the tasks section. | New |
| One responsibility per role | Dependencies, not accretion, compose stacks. Avoid kitchen-sink "common" roles: the catch-all common role becomes the role nobody dares to change; split cross-cutting configuration into small, purpose-specific roles (minority practitioner view that refines, rather than overturns, the use-roles principle). | New |
| Test roles in emulated environments | Molecule is the current community-standard harness for roles and collections, run in CI. Use containers across distributions; use VMs for low-level actions such as kernel parameters and bootloader settings. | Updated |
| Maintain role metadata | `meta/main.yml` carries role dependencies and optional Galaxy metadata (required for Galaxy upload, not for play use); keep a `README.md` per role explaining purpose, variables, dependencies, and example usage. | Confirmed |

## 4. Task and Handler

| Practice | Current guidance | Status |
| --- | --- | --- |
| Always name plays, tasks, and blocks | Names are optional but extremely useful; Ansible shows the name of each named entity in output, and names support `--start-at-task` and targeted runs. Use variables in task names for context; omit superfluous text (the module name is already shown). | Confirmed |
| Always mention the state | The `state` parameter is optional for many modules but should always be present (`state: present`) to make intent explicit. | Confirmed |
| Quote file modes or use symbolic modes | Modes are octal: quote the string (`mode: '0644'`) or use a symbolic mode (`u=rw,g=r,o=r`); `preserve` is also supported. An unquoted decimal value produces wrong permissions (CVE-2020-1736 background), and a leading zero is documented as unreliable in loops and some other circumstances. Specifying `mode` is the best way to ensure correct permissions on created files. | Updated |
| Do not swallow failures with ignore_errors | `ignore_errors` suppresses all errors, including unexpected ones, and risks leaving hosts broken. Assert expected outcomes with `failed_when` and `changed_when` instead. | Confirmed |
| Handle errors with built-in keywords | `failed_when` overrides a task's failed status; `changed_when` overrides its changed status; `block`/`rescue`/`always` provide structured error handling. When `failed_when` suppresses an error in ansible-core 2.20 and later, the registered result's `exception` key is renamed `failed_when_suppressed_exception`. | Updated |
| Use handlers for service restarts | Handlers run at the end of a play and only when notified by tasks reporting `changed`; notifications are buffered until flushed, so idempotent re-runs do not restart services. Do not restart services inline. Use `listen` groups rather than chaining handlers that notify each other; `flush_handlers` forces immediate execution. | Updated |
| Verify service state after tasks | Verify that a started service actually works, for example by registering an `ansible.builtin.uri` result and evaluating it with `failed_when`, or with `wait_for`. | Confirmed |
| Use no_log for sensitive output | `no_log: true` prevents task results — arguments, return values, and loop results — from being logged. | Confirmed |
| Access facts through the ansible_facts dictionary | Prefer `ansible_facts['distribution']` over injected variables such as `ansible_distribution`. `INJECT_FACTS_AS_VARS` is deprecated in ansible-core 2.20 and its default changes to `False` in 2.24, at which point injected access stops working. | New |
| Use become only where necessary | Apply privilege escalation at the narrowest scope needed (task or block), not globally. The legacy `sudo`/`sudo_user` keywords are superseded by `become`/`become_user`. | Updated |
| Use group_by for OS variance | Create dynamic groups keyed on the operating system, then target those groups in subsequent plays. Reference the fact through `ansible_facts['distribution']`, not an injected variable. | Updated |

## 5. Module

| Practice | Current guidance | Status |
| --- | --- | --- |
| Prefer task-specific modules over command modules | `command`, `shell`, `raw`, and `script` are catch-alls with no desired-state logic; use them sparingly and as a last resort. The shell module's own documentation directs writers to `ansible.builtin.command` unless shell is explicitly required. Task-specific modules are idempotent and often OS-agnostic. | Confirmed |
| Use FQCN for every module reference | Fully qualified collection names ensure an action uses code from the correct namespace, avoiding ambiguity and conflicts. | New |
| Restore idempotency in command tasks | When command modules are unavoidable, register results and use `changed_when`, `failed_when`, or the `creates` parameter so tasks report status accurately. Non-idempotent roles that report `changed` on every run make handler notifications fire spuriously and defeat check mode. | Confirmed |
| Manage whole files rather than patching lines | Prefer `template` or `copy` over `lineinfile` or `blockinfile` for files wholly owned by automation; use the `ansible_managed` variable in templates to mark ownership. Default preference, not a prohibition: `lineinfile` remains idiomatic for single lines with anchored regexes, and `blockinfile` for marked blocks. | Confirmed |
| Preserve file times where change reporting matters | The documented idempotent pattern is `state: touch` with `modification_time: preserve` and `access_time: preserve`. | New |
| Never interpolate unsanitized variables into shell or command | Sanitize any variable passed to `shell` with the `quote` filter to prevent injection. | Confirmed |

## 6. Variable

| Practice | Current guidance | Status |
| --- | --- | --- |
| Prefix variables with role context | Role variables should be prefixed with the role name (for example `mysql_database_name`) because Ansible has no namespace scoping for role variables. Name variables consistently across roles and playbooks. | Confirmed |
| Group variables logically | Use `group_vars/` and `host_vars/` per environment; per-role files such as `group_vars/webservers/nginx.yml` load automatically. Avoid per-host variables unless needed; avoid `hash_behavior: merge`. | Confirmed |
| Use the defaults/vars precedence split | Keep overridable, low-precedence values in `roles/x/defaults/main.yml` (overridable by inventory or command line) and fixed, high-precedence values in `roles/x/vars/main.yml`, rather than hardcoding values in tasks — a change then touches exactly one location. | Confirmed |
| Indirect sensitive variables through vault | In `group_vars/`, create a vars file and a vault file; sensitive values live only in the vault file, prefixed `vault_`, while the vars file references the `vault_` variables. This keeps grep usable on unencrypted files. | Confirmed |
| Use templates for configuration files | Use `.j2` templates rather than embedded strings; use consistent YAML quoting (remember `dest: "{{ var }}"` must be quoted). | Confirmed |

## 7. Inventory

| Practice | Current guidance | Status |
| --- | --- | --- |
| Use a different inventory per environment | Separate inventory files for staging and production, selected with `-i`, prevent accidental cross-environment targeting. | Confirmed |
| Group hosts by role and location | Define groups by host purpose (webservers, dbservers) and by geography or datacenter, using group children for aggregation. | Confirmed |
| Use dynamic inventory plugins | Inventory plugins such as `amazon.aws.aws_ec2` discover hosts automatically; tag-based groups load matching group variables automatically. Do not manage cloud inventory in static files or legacy dynamic inventory scripts. | Updated |

## 8. Security and Secrets

| Practice | Current guidance | Status |
| --- | --- | --- |
| Encrypt sensitive data with ansible-vault | Vault-encrypt secret-bearing variable files, strings, and variables; keep the vault password out of version control. | Confirmed |
| Use secret providers | The vault password can be supplied by an executable script (`ScriptVaultSecret`); the newest ansible-core releases also support secret input files — YAML files or executables whose declared secrets are automatically registered and masked from all Ansible output. | New |
| Never commit vault passwords or plaintext secrets | Vault password files must remain outside the repository. | Confirmed |

## 9. Testing and Validation

| Practice | Current guidance | Status |
| --- | --- | --- |
| Test roles with Molecule | The community-standard test harness for roles and collections, run in CI across distributions (containers) and for low-level actions (VMs). | Updated |
| Validate content against ansible-core 2.19 templating changes | ansible-core 2.19 introduced significant templating changes that surface previously undetected problematic behaviors; validate playbooks and roles before upgrading. | New |
| Run ansible-lint and yamllint | Mechanical style enforcement with tiered profiles and automatic fixes; wire into CI and pre-commit hooks. | New |
| Target supported Python versions | ansible-core 2.20 requires Python 3.12+ on the control node and Python 3.9+ on managed nodes. | New |

## 10. Bad Practices (current view)

| Bad practice | Current view | Status |
| --- | --- | --- |
| Overuse of shell, command, raw, and script | Still the canonical anti-pattern; prefer modules with desired-state semantics and make command tasks explicitly idempotent. | Confirmed |
| Unquoted or decimal file modes | Quote the octal string, use a leading-zero octal value, or use a symbolic mode; unquoted decimals are the hazard. | Updated |
| Bare include statements | Removed syntax; use `ansible.builtin.import_playbook`, `include_tasks`, or `import_tasks`. | Deprecated |
| Package installs with `state: latest` | Flagged by ansible-lint rule 403; unpinned package versions are not reproducible. | New |
| One-size-fits-all playbook | Split playbooks into logically related parts; tier playbooks keep deployments fast and targeted. | Confirmed |
| Multiple responsibilities in a single role | A role should do one thing; dependencies, not accretion, compose stacks. | Confirmed |
| Kitchen-sink common roles | The catch-all common role becomes the role nobody dares to change; split cross-cutting configuration into small, purpose-specific roles. | New |
| Business logic in playbooks | Playbooks should orchestrate roles; logic belongs in roles, filters, or plugins. | Confirmed |
| Restarting services without handlers | Inline restarts defeat handler batching and idempotency guarantees. | Confirmed |
| Chaining handlers | Handlers notifying handlers are brittle; the `listen` keyword groups handlers that should run together. | Updated |
| Blanket ignore_errors | Obscures real failures; use `failed_when` and `block`/`rescue` instead. | Confirmed |
| Hardcoded variables and secrets in code | Values buried in tasks bypass variable precedence and cannot be overridden per environment; secrets outside ansible-vault are stored in plaintext. Use the vault_ indirection pattern. | Confirmed |
| Missing no_log on sensitive parameters | Task parameters appear in verbose logging output unless `no_log` is set — the documented information-disclosure control. | Confirmed |
| Non-idempotent roles | Roles reporting `changed` on every run make handler notifications fire spuriously and defeat check mode. | Confirmed |
| Fine-grained per-host variable sprawl | Use host variables only when necessary; avoid `hash_behavior: merge`. | Confirmed |
| Injected fact variables | Accessing facts as bare top-level variables such as `ansible_distribution` is deprecated; use the `ansible_facts` dictionary. The injection default flips to off in ansible-core 2.24. | New |
| Mixing YAML styles | Consistency remains best practice; ansible-lint and yamllint enforce uniform style mechanically. | Confirmed |
| Using tags for control flow | Tags are for execution speed and debugging, not conditional logic. | Confirmed |
| Overuse of comments | Disputed. Official guidance encourages generous use of whitespace and comments; descriptive task names and sparing, purposeful comments are the safe reading of both positions. | Disputed |

## 11. Migration and Compatibility Gates

- **ansible-core 2.19** — significant templating changes surface previously undetected problems. Run a validation pass on existing playbooks and roles before upgrading.
- **ansible-core 2.20** — requires Python 3.12+ on the control node and 3.9+ on managed nodes; `INJECT_FACTS_AS_VARS` deprecated; `failed_when`-suppressed exceptions are recorded under `failed_when_suppressed_exception` instead of `exception`.
- **ansible-core 2.24** — `INJECT_FACTS_AS_VARS` default changes to `False`; injected fact-variable access stops working. Audit for `ansible_distribution`-style access beforehand.
- **Documentation relocation** — maintained entry point: `docs.ansible.com/projects/ansible/latest/`, with a community migration to Read the Docs underway; legacy `docs.ansible.com/ansible/2.8/...` URLs are unmaintained archives. Legacy best-practices text is preserved at `ansible-doc.readthedocs.io`.
- **Module ecosystem** — ansible-core ships only `ansible.builtin`; all other functionality lives in collections referenced by FQCN. Pre-collections "batteries-included" claims no longer apply.

## 12. Verified Current Sources

| ID | Source |
| --- | --- |
| C1 | Context7 mirror of current Ansible project documentation (`/websites/ansible_projects_ansible`) |
| C2 | Context7 mirror of ansible-core source and module docs (`/ansible/ansible`) |
| D1 | Ansible Best Practices (Read the Docs edition) — `ansible-doc.readthedocs.io/en/latest/rst/playbooks_best_practices.html` |
| D2 | Ansible Community Documentation, General tips — `docs.ansible.com/projects/ansible/latest/tips_tricks/ansible_tips_tricks.html` |
| D3 | Ansible Community Documentation, Roles — `docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_reuse_roles.html` |
| D4 | Ansible Community Documentation, Handlers — `docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_handlers.html` |
| D5 | Ansible Community Documentation, playbook guide — `docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html` |
| D6 | Ansible Galaxy Developer Guide — `docs.ansible.com/projects/ansible/latest/galaxy/dev_guide.html` |
| D7 | ansible-lint fqcn rule — `docs.ansible.com/projects/lint/rules/fqcn/` |
| D8 | ansible-lint overview — `ansible.github.io/vscode-ansible/python-tools/ansible-lint/` |
| D9 | ansible-core 2.20 Porting Guide — `docs.ansible.com/projects/ansible-core/devel/porting_guides/porting_guide_core_2.20.html` |
| D10 | ansible-core 2.19 Porting Guide — `docs.ansible.com/projects/ansible-core/2.20/porting_guides/porting_guide_core_2.19.html` |
| M1 | Practitioner essay, common roles considered harmful — `mcorbin.fr/pages/ansible-common` |
| M2 | Red Hat CoP automation-good-practices — `github.com/redhat-cop/automation-good-practices` |
| M3 | telekom-mms/ansible-bad-and-good-practices — `github.com/telekom-mms/ansible-bad-and-good-practices` |

Re-verify this catalogue against the latest documentation before the 2027 milestones.
