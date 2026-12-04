# IaC Definitions, Keywords, and Practices

## Updated against the latest Ansible documentation
Verified December 2, 2026 against the current official Ansible documentation (docs.ansible.com/projects/ansible/latest), retrieved through Context7 libraries `/websites/ansible_projects_ansible` and `/ansible/ansible`.

This document updates three source documents: the IaC keywords extract, the IaC sample definitions, and the best/bad practices taxonomies. The taxonomy in the source documents derives from the systematic gray literature review by Kumara, Garriga, Urbano, Di Nucci, Palomba, Tamburri, and van den Heuvel, "The do's and don'ts of infrastructure code: A systematic gray literature review," Information and Software Technology 137 (2021), 106593. The Ansible-specific atomic practices in that paper cite gray literature from approximately 2020 and earlier; this update aligns each practice with the current official Ansible documentation.

***

## 1. Updated IaC Definitions

| Source | Updated definition | Status against current sources | Reference |
| --- | --- | --- | --- |
| Microsoft Learn (Azure DevOps), was [S01] | "Infrastructure as code (IaC) uses DevOps methodology and versioning with a descriptive model to define and deploy infrastructure, such as networks, virtual machines, load balancers, and connection topologies... an IaC model generates the same environment every time it deploys. IaC is a key DevOps practice and a component of continuous delivery." | Current. Wording drifted slightly from the older "every time it is applied" phrasing, and the "environment drift in release pipelines" motivation is retained. | [Microsoft Learn](https://learn.microsoft.com/en-us/devops/deliver/what-is-infrastructure-as-code) |
| AWS | "Infrastructure as code (IaC) is the ability to provision and support your computing infrastructure using code instead of manual processes and settings... define your infrastructure's desired state without including all the steps to get to that state." | Current. Supports the [S24]-style "programmatically manage and provision an entire technology stack through software or code" wording. | [AWS](https://aws.amazon.com/what-is/iac/) |
| Ansible (official, latest) | "Ansible is an agentless automation tool... You declare the desired state of a local or remote system in your playbook. Ansible ensures that the system remains in that state." Design principles: agentless architecture, simplicity, scalability and flexibility, idempotence and predictability. | Current. This is the authoritative definitional text for the Ansible column of the taxonomy. | [Ansible docs: Introduction](https://docs.ansible.com/projects/ansible/latest/getting_started/introduction.html) |
| Kief Morris, Infrastructure as Code, 2nd ed. (2020), in source doc | "Infrastructure as code is an approach to managing IT infrastructure for the age of cloud, microservices, and continuous delivery." | Accurate but superseded. A third edition, "Infrastructure as Code: Designing and Delivering Dynamic Systems for the Cloud Age" (O'Reilly, 2025), is the current edition and reframes IaC around platform strategy, declarative and procedural languages, and cost and security governance. | [Thoughtworks](https://www.thoughtworks.com/en-us/insights/books/infrastructure-as-code-3rd-ed), [Google Books](https://books.google.com/books/about/Infrastructure_As_Code.html?id=-yji0AEACAAJ) |
| Ansible architecture (official, latest) | "Ansible is a radically simple IT automation engine that automates cloud provisioning, configuration management, application deployment, intra-service orchestration, and many other IT needs... It uses no agents and no additional custom security infrastructure... a very simple language (YAML, in the form of Ansible Playbooks)." | Current. Directly validates the orchestration versus configuration distinction and the "applies a consistent configuration" keyword rows. | [Ansible docs: Architecture](https://docs.ansible.com/projects/ansible/latest/dev_guide/overview_architecture.html) |

***

## 2. Updated Keyword Taxonomy

| Category | Updated keywords (current terminology) |
| --- | --- |
| Operational tasks: infrastructure | Provision, manage, configure, and tear down environments from code; cloud provisioning; zero-downtime rolling updates; continuously deploy complex software |
| Operational tasks: software and platform | Install, configure, and deploy software components; declare desired state in a playbook; the system remains in that state on every run (idempotence and predictability) |
| Operational tasks: applications | Provisioning, deploying, redeploying; application deployment and intra-service orchestration; playbooks as automation blueprints |
| Infrastructure objects | Control node, managed nodes, inventory; virtual machines, networks, load balancers; software-defined and programmable infrastructure; immutable infrastructure; collections (units of distribution containing modules and plugins) |
| Desired outcomes | Repeatability, reproducibility, reliability; version-controlled infrastructure managed with the same versioning as source code; auditability; prevention of environment drift and snowflake infrastructure |
| Means | Playbooks in human-readable YAML; declarative desired-state model; modules referenced by Fully Qualified Collection Name (FQCN, for example ansible.builtin.file); ansible-vault for secrets; ansible-lint for style |
| Methods | Parity of development, staging, and production inventories; roles for reuse; tags to control play execution; check mode for dry runs; CI/CD pipelines |
| Problems solved | Environment drift, configuration drift, snowflake servers (unreproducible manually-tweaked hosts), manual configuration errors |
| Teams and actors | Development and operations teams sharing one set of practices and tools; platform engineering; the DevOps responsibility shift described in the source documents remains current |

***

## 3. Best Practices, Updated for Ansible

### Best Practice 1: Write IaC programs for people, not computers

* Name every task. Current tooling (ansible-lint) flags unnamed tasks, and names support `--start-at-task` and targeted runs.
* Use variables in task names, omit superfluous text, and prefix variables with context. Still current guidance.
* Use native YAML syntax with consistent quoting. Updated: quote octal file modes, for example `mode: '0644'`, or use symbolic modes such as `u=rw,g=r,o=r`. The current shared documentation for the file, copy, and template modules states that a leading zero "works sometimes, but can fail in loops and some other circumstances," so quoting is the documented consistent practice ([mode option docs](https://github.com/ansible/ansible/blob/devel/lib/ansible/plugins/doc_fragments/files.py)).
* Make parameters, types, and defaults explicit: set role defaults in `roles/x/defaults/main.yml` (lowest precedence, overridable by inventory or command line); always specify module state, for example `state: present`; use fully qualified collection names, for example `ansible.builtin.template`.
* Use conditionals properly: prefer `block`/`rescue`/`always` for error handling and `failed_when`/`changed_when` for status overrides instead of complex branching.

### Best Practice 2: Do not repeat yourself (or others)

* Reuse roles and collections from Ansible Galaxy; publish your own. Galaxy remains the distribution point ([Galaxy user guide](https://docs.ansible.com/projects/ansible/latest/galaxy/user_guide.html)).
* Use roles to group related tasks; parameterize roles; use wrapper roles rather than copying.
* Use a separate inventory directory per environment. The documented alternative layout places each environment's hosts and `group_vars`/`host_vars` under `inventories/production/`, `inventories/staging/`, and so on, giving total separation of inventory variables between environments ([sample setup](https://docs.ansible.com/projects/ansible/latest/tips_tricks/sample_setup.html)).
* Prefer task-specific modules over the general `shell`, `command`, `raw`, and `script` modules. The shell module's own documentation states: "Best practices when writing playbooks will follow the trend of using ansible.builtin.command unless the ansible.builtin.shell module is explicitly required" ([shell module](https://github.com/ansible/ansible/blob/devel/lib/ansible/modules/shell.py)).
* Prefer `template` or `copy` over `lineinfile` or `blockinfile` for files you own wholesale; the current practitioner guidance treats this as a default preference rather than a prohibition, since `lineinfile` remains idiomatic for single lines with anchored regexes and `blockinfile` for marked blocks ([GoLinuxCloud](https://www.golinuxcloud.com/ansible-lineinfile-blockinfile-replace-template/), [telekom-mms](https://github.com/telekom-mms/ansible-bad-and-good-practices/blob/master/docs/use_copy_template_instead_of_lineinfile.md)). Use the `ansible_managed` variable in templates to mark ownership.

### Best Practice 3: Let the IaC tools do the work

* Codify everything; avoid manual changes to managed nodes.
* Preserve idempotence: handlers are notified only when a task reports `changed`, and notifications are buffered until handlers are flushed, so an idempotent re-run does not restart services unnecessarily ([strategy engine](https://github.com/ansible/ansible/blob/devel/lib/ansible/plugins/strategy/__init__.py)).
* Preserve file times where change reporting matters: the documented idempotent pattern is `state: touch` with `modification_time: preserve` and `access_time: preserve` ([file module](https://github.com/ansible/ansible/blob/devel/lib/ansible/modules/file.py)).
* Sanitize any variable passed to `shell` with the `quote` filter to prevent injection.

### Best Practice 4: Make incremental changes

* Keep all infrastructure definitions under version control.
* Use semantic versioning. Galaxy imports Git tags matching the Semantic Version format as installable versions, and roles can be pinned at install time, for example `ansible-galaxy role install geerlingguy.apache,3.2.0` ([Galaxy user guide](https://docs.ansible.com/projects/ansible/latest/galaxy/user_guide.html)).

### Best Practice 5: Prevent avoidable mistakes

* Quote octal modes as strings or use symbolic notation (see Best Practice 1).
* Run playbooks in check mode (dry run) before applying; `check_mode` makes a task avoid changes and report what it would have done.
* Use `no_log: true` on tasks whose parameters are sensitive, to control information disclosure.
* Updated terminology: privilege escalation uses `become` and `become_user`, not the legacy `sudo` keyword.

### Best Practice 6: Plan for unavoidable mistakes

* Test roles in an emulated environment; Molecule is the current community-standard test harness for roles and collections.
* Do not ignore failed tasks; use `block`/`rescue`/`always` so failure paths are explicit, and `any_errors_fatal` where a partial rollout must not continue.
* Use tags to control and debug play execution, and tag `pre_tasks`, `post_tasks`, and role dependencies as well, since they are subject to tag filtering ([tags](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_tags.html)).
* Use `failed_when` with registered results for reliable checks; the uri module documentation demonstrates `failed_when: "this is failed or 'AWESOME' not in this.content"`.

### Best Practice 7: Document little but well

* Let code read like documentation; playbook YAML is designed to "read like documentation" per the current introduction.
* Maintain role documentation and metadata: `meta/main.yml` carries role dependencies and optional Galaxy metadata (required for Galaxy upload, not for play use).

### Best Practice 8: Organize repositories well

* Use the standard role directory structure. A role has seven main standard directories, at least one of which must be present: `tasks`, `handlers`, `templates`, `files`, `vars`, `defaults`, `meta`, with optional plugin directories such as `library`, `module_utils`, and `lookup_plugins`; Ansible looks for a `main.yml` in each relevant directory ([role directory structure](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_reuse_roles.html)).
* Use per-environment inventory directories for larger environments.

### Best Practice 9: Separate configuration data from code

* Keep variables in `defaults/main.yml` (overridable, low precedence) versus `vars/main.yml` (high precedence) rather than hard-coding values in tasks.
* Group variables in `group_vars/` and `host_vars/` per environment.
* Use templates (`.j2` files) for configuration files rather than embedded strings.

### Best Practice 10: Write secure code

* Store secrets in ansible-vault; encrypt files, strings, and variables ([ansible-vault](https://github.com/ansible/ansible/blob/devel/lib/ansible/cli/vault.py)).
* Mark sensitive task parameters with `no_log`.
* Escalate privileges only where necessary, via `become`.
* Never interpolate unsanitized variables into `shell` or `command` tasks; use the `quote` filter.

***

## 4. Bad Practices, Updated for Ansible

| Bad practice | Updated statement against current docs |
| --- | --- |
| Using general modules instead of task-specific ones | Overuse of `shell`, `command`, `raw`, and `script` where a specific module exists remains the canonical anti-pattern; the shell module's own notes direct playbook writers to `ansible.builtin.command` unless shell is explicitly required. |
| Restarting services without a handler | Handlers exist precisely to run only on `changed` results; restarting in a task body defeats both idempotence and the buffering design. |
| Non-idempotent roles | Roles that report `changed` on every run make handler notifications fire spuriously and defeat check mode. |
| Hardcoded variables and secrets | Values buried in tasks bypass variable precedence and cannot be overridden per environment; secrets outside ansible-vault are stored in plaintext. |
| Missing `no_log` on sensitive parameters | Task parameters appear in verbose logging output unless `no_log` is set; this is the documented information-disclosure control. |
| Unquoted octal modes | An unquoted `mode: 0644` is parsed as a decimal number in some contexts and fails in loops; the current docs direct users to quote it. |
| One-size-fits-all playbooks and multi-responsibility roles | Still a bad practice; the current role and inventory layout guidance exists to prevent it. |
| Copy-paste version control and private forks of community roles | Superseded by version pinning through Galaxy semantic version tags. |

***

## 5. Corrections Applied to the Source Documents

1. The "Kief Morris" definition was updated from the 2nd edition (2020) to the 3rd edition (2025), which is retitled "Designing and Delivering Dynamic Systems for the Cloud Age."
2. "Use a valid 4-digit octal value or symbol for a File Mode parameter" was refined: the current documentation recommends quoting the octal value as a string (`'0644'`) or using symbolic notation, and warns that a leading zero is unreliable in loops.
3. "Use sudo only where necessary" was updated to the current `become` keyword.
4. "Handle errors with built-ins handlers" was expanded to the current idiom: `block`/`rescue`/`always`, `failed_when`, and `changed_when`.
5. "Use semantic versioning" was grounded in the current Galaxy mechanism: Git tags matching the Semantic Version format are imported as installable versions.
6. "Test roles with an emulated environment" was grounded in Molecule as the current standard harness.
7. The S01 definition wording was aligned with the current Microsoft Learn page ("every time it deploys" rather than "every time it is applied").
8. Module references throughout now use fully qualified collection names (FQCN), the current required style.

***

## 6. References

* Ansible documentation (latest): [Introduction](https://docs.ansible.com/projects/ansible/latest/getting_started/introduction.html), [Architecture](https://docs.ansible.com/projects/ansible/latest/dev_guide/overview_architecture.html), [Roles and role directory structure](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_reuse_roles.html), [Tags](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_tags.html), [Sample setup and alternative layout](https://docs.ansible.com/projects/ansible/latest/tips_tricks/sample_setup.html), [Galaxy user guide](https://docs.ansible.com/projects/ansible/latest/galaxy/user_guide.html)
* Ansible source (devel, via Context7 `/ansible/ansible`): [shell module notes](https://github.com/ansible/ansible/blob/devel/lib/ansible/modules/shell.py), [file module examples](https://github.com/ansible/ansible/blob/devel/lib/ansible/modules/file.py), [mode option documentation](https://github.com/ansible/ansible/blob/devel/lib/ansible/plugins/doc_fragments/files.py), [strategy engine handler notifications](https://github.com/ansible/ansible/blob/devel/lib/ansible/plugins/strategy/__init__.py), [ansible-vault CLI](https://github.com/ansible/ansible/blob/devel/lib/ansible/cli/vault.py), [keyword reference](https://github.com/ansible/ansible/blob/devel/lib/ansible/keyword_desc.yml)
* IaC definitions: [Microsoft Learn](https://learn.microsoft.com/en-us/devops/deliver/what-is-infrastructure-as-code), [AWS](https://aws.amazon.com/what-is/iac/), [Thoughtworks, Infrastructure as Code 3rd edition](https://www.thoughtworks.com/en-us/insights/books/infrastructure-as-code-3rd-ed), [Kief Morris's site](https://infrastructure-as-code.com/)
* Taxonomy provenance: Kumara et al., "The do's and don'ts of infrastructure code: A systematic gray literature review," [Information and Software Technology 137 (2021) 106593](https://www.sciencedirect.com/science/article/pii/S0950584921000720)