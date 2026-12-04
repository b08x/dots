# Ansible Best and Bad Practices: Current Documentation Edition

Generated 2 December 2026. This document replaces the Ansible sections of the uploaded compilation "Atomic Best/Bad Practices With Extracts From Sources", whose Ansible sources (S46 through S57, S65) were published between 2015 and 2019. Every practice below has been re-verified against the current Ansible documentation.

## Verification Sources

| ID | Source | Location |
| --- | --- | --- |
| C1 | Context7, Ansible project documentation mirror | library ID `/websites/ansible_projects_ansible` |
| C2 | Context7, ansible-core source and module documentation | library ID `/ansible/ansible` |
| D1 | Ansible Best Practices (Read the Docs edition) | https://ansible-doc.readthedocs.io/en/latest/rst/playbooks_best_practices.html |
| D2 | Ansible Community Documentation, General tips | https://docs.ansible.com/projects/ansible/latest/tips_tricks/ansible_tips_tricks.html |
| D3 | Ansible Community Documentation, Roles | https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_reuse_roles.html |
| D4 | Ansible Community Documentation, Handlers | https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_handlers.html |
| D5 | Ansible Community Documentation, playbook guide and ansible-lint example | https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_intro.html |
| D6 | Ansible Galaxy Developer Guide, role layout | https://docs.ansible.com/projects/ansible/latest/galaxy/dev_guide.html |
| D7 | ansible-lint documentation, fqcn rule | https://docs.ansible.com/projects/lint/rules/fqcn/ |
| D8 | ansible-lint overview, Ansible Developer Tools | https://ansible.github.io/vscode-ansible/python-tools/ansible-lint/ |
| D9 | Ansible-core 2.20 Porting Guide | https://docs.ansible.com/projects/ansible-core/devel/porting_guides/porting_guide_core_2.20.html |
| D10 | Ansible-core 2.19 Porting Guide (templating changes) | https://docs.ansible.com/projects/ansible-core/2.20/porting_guides/porting_guide_core_2.19.html |
| M1 | Practitioner essay, common roles considered harmful | https://mcorbin.fr/pages/ansible-common |
| M2 | Red Hat Community of Practice, automation-good-practices | https://github.com/redhat-cop/automation-good-practices |
| M3 | Immutable Infrastructure Patterns: Stop Patching, Start Replacing (June 2026) | https://devopsaitoolkit.com/blog/immutable-infrastructure-patterns-stop-patching-start-replacing/ |

Documentation relocation note: the URL cited as source S46 in the uploaded study (docs.ansible.com/ansible/2.8/user_guide/playbooks_best_practices.html) no longer resolves to maintained documentation. Ansible 2.8 is an unmaintained archive, and the project has been restructuring its documentation, with an announced migration to Read the Docs. The maintained entry point is now https://docs.ansible.com/projects/ansible/latest/index.html.

## Status Legend

| Status | Meaning |
| --- | --- |
| Confirmed | The practice from the uploaded document remains valid per current documentation |
| Updated | The practice remains valid, but its details or syntax have changed |
| New | Current guidance with no equivalent in the uploaded document |
| Deprecated | Guidance from the uploaded document that current releases have invalidated |
| Disputed | The uploaded document conflicts with current official guidance |

## Part 1: Best Practices

### Project

| Practice | Current guidance | Status | Source |
| --- | --- | --- | --- |
| Use version control | Keep playbooks, roles, inventory, and variable files in git or another version control system, with meaningful commit messages, to preserve an audit trail of infrastructure changes. | Confirmed | C1, D2 |
| Use the standard project layout | Separate inventory files per environment, group_vars/ and host_vars/ directories, a master site.yml, and top-level playbooks per tier. | Confirmed | D1 |
| Use the standard role directory structure | tasks/, handlers/, templates/, files/, vars/, defaults/, meta/, plus optional library/, module_utils/, and plugin directories, each with a main.yml entry point. | Confirmed | C1, D3 |
| Use semantic versioning | Applies to Galaxy content; collection and role versions follow semantic versioning for published artifacts. | Confirmed | C1, D6 |
| Run ansible-lint before execution | ansible-lint provides Ansible-specific feedback on playbooks before execution and encodes community best practices as rules organized into tiered profiles, with automatic fixing of common issues. | New | C1, D5, D8 |
| Use collections and fully qualified collection names | Reference modules by FQCN, for example ansible.builtin.copy, to avoid ambiguity and conflicts between collections. ansible-lint's fqcn rule enforces this. | New | C2, D7 |

### Playbook

| Practice | Current guidance | Status | Source |
| --- | --- | --- | --- |
| Separate top-level playbooks by role | Keep site.yml short by importing tier playbooks such as webservers.yml; run the whole infrastructure or a subset explicitly. Current syntax uses ansible.builtin.import_playbook, not the removed bare include. | Updated | D1, C1 |
| Separate configuration from deployment | Keep operating system configuration in separate playbooks from application deployment; use situational plays for rollouts. | Confirmed | D1 |
| Use dynamic inventory for dynamic environments | Do not manage cloud or externally sourced inventory in static files. Dynamic inventory is now implemented through inventory plugins, for example the amazon.aws.aws_ec2 plugin whose groups can be targeted directly in plays. | Updated | D1, C1 |
| Keep it simple | Do not combine every Ansible feature at once; if something feels complicated, it probably is, and should be simplified. | Confirmed | D1 |
| Use block, rescue, and always for error control | Blocks group tasks logically; rescue sections run on task error; always sections run regardless, giving structured error handling instead of blanket ignore_errors. | New | C2 |
| Use check mode for dry runs | check_mode avoids changes to the target and reports what would have been done. | New | C2 |
| Use serial for rolling updates | Control how many machines in a batch are updated at once when updating a webserver farm. | Confirmed | C1, D1 |
| Avoid state: latest for package installs | ansible-lint flags package installs using latest (rule 403); pin package versions in production playbooks. | New | C1, D5 |
| Use module_defaults | The module_defaults keyword applies shared parameter defaults to a group of tasks, reducing repetition without hardcoding values in each task. | New | C2 |

### Role

| Practice | Current guidance | Status | Source |
| --- | --- | --- | --- |
| Use roles to group related tasks | Roles load tasks, handlers, variables, and dependencies automatically. The official documentation is emphatic that roles should be used. | Confirmed | D1, D3 |
| Parameterized roles | Split responsibilities into well-parameterized roles rather than one role installing multiple services, for example one role for nginx and another for php-fpm. | Confirmed | C1 |
| Wrapper roles | Wrapping roles adjust variables of, and add tasks on top of, other roles. | Confirmed | C1 |
| Document roles with the standard template | ansible-galaxy init generates the documented layout: README.md plus defaults, handlers, meta, tasks, templates, tests, and vars directories. | Confirmed | C1, D6 |
| Handler namespacing in roles | Handlers from roles are inserted into global play scope; notify a role handler as role_name : handler_name to avoid conflicts with same-named handlers outside the role. Handlers notified within the roles section are flushed at the end of the tasks section. | New | C1, D4 |
| Test roles in emulated environments | Test roles in containers across distributions, or in virtual machines for low-level actions such as kernel parameters and bootloader settings. Current tooling for this is the ansible-community molecule project run in CI. | Updated | C1 |

### Task and Handler

| Practice | Current guidance | Status | Source |
| --- | --- | --- | --- |
| Always name plays, tasks, and blocks | Names are optional but extremely useful; Ansible shows the name of each named entity in its output. Choose names that describe what each play, task, and block does and why. | Confirmed | C1, D2 |
| Always mention the state | The state parameter is optional for many modules, but it should always be left in playbooks to make intent explicit, especially as some modules support additional states. | Confirmed | D1 |
| Quote file modes or use symbolic modes | Modes are octal. Either add a leading zero so the YAML parser treats the value as octal (0644) or quote it ('644') so Ansible performs the conversion. An unquoted decimal value produces unexpected results. Symbolic modes (u=rw,g=r,o=r) and the value preserve are also supported. Specifying mode is the best way to ensure files are created with correct permissions (see CVE-2020-1736). | Updated | C2 |
| Do not swallow failures with ignore_errors | ignore_errors suppresses all errors, including unexpected ones, and risks leaving hosts in a broken state. Use failed_when and changed_when to assert expected outcomes instead. | Confirmed | C2 |
| Handle errors with built-in keywords | failed_when overrides a task's failed status; changed_when overrides its changed status; rescue and always provide block-level error handling. Note: when failed_when suppresses an error in ansible-core 2.20 and later, the exception key in the registered result is renamed to failed_when_suppressed_exception. | Confirmed | C2, D9 |
| Use handlers for service restarts | Handlers run at the end of a play and only when notified by tasks reporting changes. Do not restart services inline. Use listen groups rather than chaining handlers that notify each other. | Updated | C1, D4 |
| Verify service state after tasks | Verify that a started service actually works, for example by registering an ansible.builtin.uri result and evaluating it with failed_when, or with wait_for. | Confirmed | C2 |
| Use no_log for sensitive output | no_log: true prevents task results, including arguments, return values, and loop results, from being logged. | Confirmed | C2 |
| Access facts through the ansible_facts dictionary | Prefer ansible_facts['distribution'] over injected variables such as ansible_distribution. The INJECT_FACTS_AS_VARS configuration is deprecated in ansible-core 2.20 and its default changes to False in 2.24; injected access will then stop working. | New | D9 |
| Validate content against ansible-core 2.19 templating changes | ansible-core 2.19 introduced significant templating changes that surface previously undetected problematic behaviors. Playbooks and roles should be validated before upgrading. | New | D9, D10 |
| Target supported Python versions | ansible-core 2.20 requires Python 3.12 or later on the control node and Python 3.9 or later on managed nodes. | New | D9 |
| Use become only where necessary | Apply privilege escalation at the narrowest scope needed (task or block), not globally across a playbook. | Confirmed | C1 |
| Use the group_by module for OS variance | Create dynamic groups keyed on the operating system, then target those groups in subsequent plays. Reference the fact through the ansible_facts dictionary, for example ansible_facts['distribution'], not the injected ansible_distribution variable; the legacy os_{{ ansible_distribution }} pattern relies on fact injection, which is deprecated and whose default changes in ansible-core 2.24. | Updated | D1, D9 |

### Module

| Practice | Current guidance | Status | Source |
| --- | --- | --- | --- |
| Prefer task-specific modules over command modules | The command, shell, raw, and script modules are catch-alls with no desired-state logic; use them sparingly and as a last resort. Task-specific modules are idempotent and often operating-system agnostic. | Confirmed | C1 |
| Use FQCN for every module reference | Fully qualified collection names ensure an action uses code from the correct namespace, avoiding ambiguity and conflicts. | New | D7 |
| Restore idempotency in command tasks | When command modules are unavoidable, register results and use changed_when, failed_when, or the creates parameter so tasks report status accurately. | Confirmed | C2 |
| Manage whole files rather than patching lines | Prefer template or copy over lineinfile or blockinfile for files that are wholly owned by automation. | Confirmed | C1 |

### Variable

| Practice | Current guidance | Status | Source |
| --- | --- | --- | --- |
| Prefix variables with role context | Role variables should be prefixed with the role name, for example mysql_database_name, because Ansible has no namespace scoping for role variables. | Confirmed | C1 |
| Group variables logically | Use the group_vars/ and host_vars/ directory structure; per-role files such as group_vars/webservers/nginx.yml are loaded automatically. Avoid per-host variables unless needed. | Confirmed | D1 |
| Indirect sensitive variables through vault | In group_vars/ create a vars file and a vault file; sensitive values live only in the vault file, prefixed with vault_, while the vars file references the vault_ variables. This keeps grep usable on unencrypted files. | Confirmed | D1 |
| Avoid hardcoded values | Move fixed values into defaults/main.yml or group_vars so a change touches exactly one location. | Confirmed | C1 |

### Inventory

| Practice | Current guidance | Status | Source |
| --- | --- | --- | --- |
| Use a different inventory per environment | Separate inventory files for staging and production, selected with -i, prevent accidental cross-environment targeting. | Confirmed | D1 |
| Group hosts by role and location | Define groups by host purpose (webservers, dbservers) and by geography or datacenter, using group children for aggregation. | Confirmed | D1 |
| Use dynamic inventory plugins | Inventory plugins such as amazon.aws.aws_ec2 discover hosts automatically; tag-based groups (for example ec2_tag_environment_production) load matching group variables automatically. | Updated | C1 |

### Security and Secrets

| Practice | Current guidance | Status | Source |
| --- | --- | --- | --- |
| Encrypt sensitive data with ansible-vault | Vault-encrypt secret-bearing variable files; keep the vault password out of version control. | Confirmed | C1 |
| Use secret providers | The vault password can be supplied by an executable script (ScriptVaultSecret), and the newest ansible-core releases support secret input files: YAML files or executables whose declared secrets are automatically registered and masked from all Ansible output. | New | C2 |
| Never commit vault passwords or plaintext secrets | Vault password files must remain outside the repository. | Confirmed | C1 |

## Part 2: Bad Practices

| Practice | Current view | Status | Source |
| --- | --- | --- | --- |
| Overuse of shell, command, raw, and script modules | Still an anti-pattern; modules with desired-state semantics should be preferred, and command tasks must be made idempotent explicitly. | Confirmed | C1 |
| Unquoted or decimal file modes | Still an anti-pattern, now with sharper guidance: use a leading zero or quote the octal string, or use a symbolic mode. | Updated | C2 |
| Bare include statements | The legacy best-practices example (- include: webservers.yml) uses syntax that has been removed from ansible-core; use ansible.builtin.import_playbook for playbooks and include_tasks or import_tasks for task files. | Deprecated | C1, D1 |
| package installs with state: latest | Flagged by ansible-lint rule 403; unpinned package versions are not reproducible. | New | C1, D5 |
| One-size-fits-all playbook | Splitting playbooks into logically related parts remains recommended; tier playbooks keep deployments fast and targeted. | Confirmed | D1 |
| Multiple responsibilities in a single role | A role should do one thing; dependencies, not accretion, compose stacks. | Confirmed | C1 |
| Business logic in playbooks | Playbooks should orchestrate roles; logic belongs in roles, filters, or plugins. | Confirmed | C1 |
| Restarting services without handlers | Inline restarts defeat handler batching and idempotency guarantees. | Confirmed | C1, D4 |
| Chaining handlers | Handlers notifying handlers are brittle; the listen keyword groups handlers that should run together. | Updated | C1, D4 |
| Blanket ignore_errors | Obscures real failures; use failed_when and block/rescue instead. | Confirmed | C2 |
| Hardcoded variables and secrets in code | Secrets in plaintext remain an anti-pattern; use vault with the vault_ indirection pattern. | Confirmed | D1 |
| Fine-grained per-host variable sprawl in inventory | Still discouraged; use host variables only when necessary, and avoid hash_behavior: merge. | Confirmed | D1 |
| Overuse of comments | Disputed. The uploaded source S65 claims comments congest declarative code, but the official best-practices documentation encourages generous use of whitespace and comments. Descriptive task names and sparing, purposeful comments are the safe reading of both positions. | Disputed | D1 |
| Mixing YAML styles | Consistency remains best practice; ansible-lint and yamllint enforce uniform style mechanically. | Confirmed | D5, D8 |
| Injected fact variables | Accessing facts as bare top-level variables such as ansible_distribution is deprecated; use the ansible_facts dictionary instead. The injection default flips to off in ansible-core 2.24. | New | D9 |
| Kitchen-sink common roles | A minority practitioner view argues that a catch-all common role becomes the role nobody dares to change, and that cross-cutting configuration should be split into small, purpose-specific roles. This refines, rather than overturns, the use-roles principle. | New | M1 |

## Part 3: Changes Since the Uploaded Compilation (2015-2019 to 2026)

| Area | Then (as cited in the uploaded document) | Now |
| --- | --- | --- |
| Documentation location | docs.ansible.com/ansible/2.8/user_guide/playbooks_best_practices.html | Maintained docs at docs.ansible.com/projects/ansible/latest/, with a community migration to Read the Docs underway; legacy best-practices text preserved at ansible-doc.readthedocs.io |
| Module ecosystem | "Batteries-included" single project with more than 1000 modules | ansible-core ships only ansible.builtin; functionality lives in collections referenced by FQCN |
| Playbook imports | include: at playbook and task level | import_playbook, include_tasks, import_tasks; bare include removed |
| Style enforcement | Manual convention, yamllint | ansible-lint with tiered rule profiles, automatic fixes, and editor integration |
| File modes | 4-digit octal or symbolic value | Quote the octal string ('0644'), use a leading zero, a symbolic mode, or preserve |
| Dynamic inventory | Dynamic inventory scripts | Inventory plugins, for example amazon.aws.aws_ec2 |
| Secrets | ansible-vault with vault_ indirection | Same pattern, plus script secret providers and masked secret input files |
| Error handling | failed_when, changed_when, wait_for | Same, plus block/rescue/always and any_errors_fatal as structured alternatives; suppressed-exception results renamed in 2.20 |
| Handler coordination | Named handler notification | Handler scoping rules for roles (role_name : handler_name), handler listen groups, flush_handlers |
| Fact access | Injected fact variables such as ansible_distribution | ansible_facts dictionary; INJECT_FACTS_AS_VARS deprecated in 2.20, default changes in 2.24 |
| Python support | Python 3.11 control nodes tolerated | Python 3.12+ required on the control node, 3.9+ on targets (2.20) |
| Templating tolerance | Problematic templating silently accepted | ansible-core 2.19 reports previously undetected templating problems; validate content before upgrading |

## Scope Note

The Puppet and Chef sections of the uploaded document were not re-verified in this pass and are not reproduced here. The language-agnostic practices (codify everything, version everything, modularity, testing, secret isolation, immutable infrastructure) remain broadly consistent with current industry guidance and with the Ansible-specific items confirmed above.

## Footer

Verified 2 December 2026 against the sources listed in the Verification Sources table. Sources C1, C2, D1 through D10 were verified in the first round; sources M1 through M3 and the ansible-core 2.19/2.20 porting-guide findings were added in a second verification round on the same date. Practices marked Updated or Deprecated should replace the corresponding entries in any derivative of the uploaded study. This document should be re-verified against the latest documentation before the project's 2027 milestones.