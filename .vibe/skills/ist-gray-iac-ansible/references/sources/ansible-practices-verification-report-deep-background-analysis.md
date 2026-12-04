# Ansible Practices Verification Report: Deep Background Analysis

Generated 2 December 2026, may be out of date if significantly later. AI-generated: will likely contain errors; treat this as one input into a human-checked process.

## Object of Analysis

Two uploaded documents: "Source Table.pdf", a bibliography of 67 sources (S1 through S67) on infrastructure-as-code practices, and "Atomic Best/Bad Practices With Extracts From Sources.pdf", an atomic catalogue of best and bad practices for Ansible, Chef, and Puppet with extracts from those sources. This report verifies the Ansible-related content (sources S46 through S57, S65, plus the language-agnostic practices) against the current Ansible documentation, using the Context7 references `/websites/ansible_projects_ansible` and `/ansible/ansible` together with the maintained documentation, ansible-lint documentation, ansible-core porting guides, and practitioner sources.

Overarching claim, moderate form: the compilation is a useful synthesis whose guidance remains broadly sound. Strong form: the compilation can be applied as-is today. The evidence supports the moderate form and rejects the strong form.

## 1. ✅ Verified Facts

| Statement | Status | Clarification and Correction | Confidence (1–5) |
| --- | --- | --- | --- |
| Use roles to group related tasks; use the standard role directory layout | ✅ Correct | Current documentation describes the identical layout (tasks, handlers, templates, files, vars, defaults, meta). | 5 |
| Always name tasks | ✅ Correct | Current guidance extends this to plays and blocks. | 5 |
| Always specify module state | ✅ Correct | Retained as "Always Mention The State" in current best-practices guidance. | 5 |
| Separate inventory per environment; use dynamic inventory for clouds | ✅ Correct | Dynamic inventory is now implemented via inventory plugins such as amazon.aws.aws_ec2; the mechanism changed, the principle did not. | 5 |
| Use version control | ✅ Correct | Retained in the current general tips. | 5 |
| Use ansible-vault with the vault_ indirection pattern | ✅ Correct | The vars/vault two-file pattern is documented unchanged. | 5 |
| Use no_log for sensitive output; handle errors with failed_when and changed_when | ✅ Correct | Confirmed in ansible-core keyword documentation and source. | 5 |
| Avoid shell, command, raw, and script when a specific module exists | ✅ Correct | Consistent with ansible-lint rule profiles. | 4 |
| Verify service state after tasks | ✅ Correct | The documented pattern registers a uri result and evaluates it with failed_when. | 5 |
| Keep it simple; use serial for rolling updates; group hosts by role and location | ✅ Correct | All retained in current guidance. | 5 |

## 2. ⚠️ Errors and Corrections

| Statement | Issue | Correction | Correction Confidence (1–5) |
| --- | --- | --- | --- |
| S46 link (docs.ansible.com/ansible/2.8/...) treated as current | ❌ Incorrect (currency) | Ansible 2.8 is an unmaintained archive; maintained documentation lives under docs.ansible.com/projects/ansible/latest, with a migration to Read the Docs announced. | 5 |
| "mode: 0755 ... no octal number support" (S57 extract) | ❌ Incorrect | Leading-zero values are parsed as octal by YAML, which is intended. Quote the string ('644'), use a leading zero, or use a symbolic mode; unquoted decimals are the hazard (CVE-2020-1736 background). | 5 |
| S46 extract reproduces bare include syntax | ❌ Incorrect (current syntax) | Bare include has been removed from ansible-core; use ansible.builtin.import_playbook, include_tasks, or import_tasks. | 5 |
| "More than 1000 modules" batteries-included claim | ❌ Incorrect (currency) | ansible-core ships only ansible.builtin; functionality lives in collections referenced by FQCN, enforced by ansible-lint. | 5 |
| S51 example installs packages with state: latest | ❌ Incorrect (current guidance) | ansible-lint rule 403 flags this; pin versions in production. | 4 |
| Legacy group_by example uses ansible_distribution | ❌ Incorrect (found in round 2) | Injected fact variables are deprecated; INJECT_FACTS_AS_VARS defaults flip in ansible-core 2.24. Use ansible_facts['distribution'] and the like. | 5 |
| Playbooks checking result.exception after failed_when | ❌ Incorrect (found in round 2) | ansible-core 2.20 renames the key to failed_when_suppressed_exception when failed_when suppresses an error. | 5 |
| "Overuse of comments" listed as a bad practice (S65) | ❓ Unable to substantiate against official docs | Official guidance encourages generous use of whitespace and comments; treat S65 as a stylistic opinion. | 4 |
| S5 link (medium.com/hackemoon) | ❌ Incorrect | Typographical error; the venue is Hacker Noon. | 3 |
| Vault link (docs.ansible.com/ansible/playbooks_vault.html) | ❌ Incorrect (currency) | Retired URL scheme; vault documentation is under the current community tree. | 5 |

## 3. 📌 Corrections Summary:

* **Currency Correction:** The Ansible sources date from 2015 through 2019. The documentation reorganization, the collections and FQCN split, the removal of bare include, ansible-lint maturity, and the ansible-core 2.19/2.20 behavior changes have invalidated recorded details while leaving principles intact.
* **Technical Correction (file modes):** Quoted octal strings or leading-zero octal values are correct; unquoted decimals produce the wrong permissions. Replace the garbled S57 extract.
* **Round-2 Technical Corrections:** Replace injected fact variables with ansible_facts dictionary access, and update any playbook logic that reads result.exception after a failed_when suppression.
* **Operational Constraint:** ansible-core 2.20 requires Python 3.12+ on the control node and 3.9+ on targets; plan the 2027 upgrades accordingly.
* **Editorial Note:** Mark S65's comments claim as opinion; official guidance encourages comments.

## 4. 📌 Potential Leads

| Lead | Plausibility | Path |
| --- | --- | --- |
| ansible-lint tiered profiles can mechanically enforce most of the compilation's Ansible practices | High | ansible-lint documentation |
| Red Hat CoP automation-good-practices provides an enterprise-grade superset covering collections, roles, playbooks, inventories, CI/CD, and pre-commit hooks | High | github.com/redhat-cop/automation-good-practices |
| ansible-core 2.19 templating changes may surface latent playbook problems before the 2027 milestones; run a validation pass on existing content | High | ansible-core 2.19 porting guide |
| The Read the Docs migration will produce further link breakage in the compilation's source table | Medium | Ansible forum migration thread |
| Splitting kitchen-sink common roles into small purpose-specific roles before migration | Medium | practitioner essays on common-role anti-patterns |

## 5. 🛑 Assessment of Source Usefulness:

| Source | Usefulness Assessment | Notes | Rating |
| --- | --- | --- | --- |
| Uploaded compilation | ⚠️ Useful with corrections | Sound in principle, dated in syntax, links, and ecosystem detail | 3 |
| Uploaded Source Table | ⚠️ Useful as a bibliography | Approximately half the links lead to retired or relocated pages | 3 |
| Context7 /websites/ansible_projects_ansible | ✅ Primary reference | Current maintained documentation; authoritative successor to S46 | 5 |
| Context7 /ansible/ansible | ✅ Primary reference | Ground truth for mode handling, no_log, keywords, vault secret providers | 5 |
| ansible-lint documentation | ✅ Enforcement reference | Converts conventions into checkable rules | 4 |
| ansible-core 2.20 and 2.19 porting guides | ✅ Primary reference (round 2) | Authoritative statement of behavior changes and deprecations | 5 |
| Red Hat CoP automation-good-practices | ✅ Majority-view anchor (round 2) | Maintained enterprise practices superset, Red Hat teams | 4 |
| mcorbin.fr common-roles essay | ⚠️ Minority view (round 2) | Practitioner argument against kitchen-sink common roles; refines rather than overturns role guidance | 2 |
| devopsaitoolkit immutable-infrastructure post | ⚠️ Contrarian view (round 2) | Bake, deploy, replace; minimizes runtime configuration management | 3 |
| Content-farm restatements of legacy conventions | ✘ Weak | Uncritically repeat pre-collections syntax; avoid as authorities | 1 |

## 6. Sources Table (Second Round)

| Source | Description of position on issue | Link | Initial Usefulness Rating | Specificity of claims |
| --- | --- | --- | --- | --- |
| Red Hat CoP automation-good-practices | Supports the majority view: recommended practices for all elements of Ansible automation, from collections and roles through playbooks, inventories, plugins, CI/CD promotion, ansible-lint, and pre-commit integration | [github.com/redhat-cop/automation-good-practices](https://github.com/redhat-cop/automation-good-practices) | 5 | Dated (maintained repository), specific references, code examples |
| mcorbin.fr, common roles considered harmful | Conflicts with the blanket roles-organization advice in its detail: the catch-all common role becomes the role nobody dares to change, and should be split into small, purpose-specific roles | [mcorbin.fr/pages/ansible-common](https://mcorbin.fr/pages/ansible-common) | 2 | Undated, specific practice claims, practitioner testimony |
| devopsaitoolkit, Stop Patching, Start Replacing | Completely different answer: infrastructure should be baked into images and replaced, not patched by configuration management at runtime | [devopsaitoolkit.com blog](https://devopsaitoolkit.com/blog/immutable-infrastructure-patterns-stop-patching-start-replacing/) | 3 | Dated (June 2026), specific pattern claims, author named |
| RunBook Academy, immutable infrastructure does not delete configuration management | Counterweight to the strong contrarian claim: immutable infrastructure changes where configuration management is applied, not whether | [runbook.academy lesson](https://runbook.academy/courses/ansible/lessons/ansible-immutable-infrastructure-tradeoffs/) | 3 | Undated, reasoned tradeoff analysis |
| ansible-core 2.20 Porting Guide | Primary source, new in this round: INJECT_FACTS_AS_VARS deprecation, failed_when exception key rename, Python 3.12+ requirement, removed features | [porting guide](https://docs.ansible.com/projects/ansible-core/devel/porting_guides/porting_guide_core_2.20.html) | 5 | Dated, exact technical claims, official documentation |
| ansible-core 2.19 Porting Guide | Primary source, new in this round: significant templating changes requiring validation of playbooks and roles before upgrade | [porting guide](https://docs.ansible.com/projects/ansible-core/2.20/porting_guides/porting_guide_core_2.19.html) | 5 | Dated, exact technical claims, official documentation |
| ansible/ansible issue 69005 | Conflicts with the blanket FQCN guidance: practitioners requested configuration-based collection specification to avoid FQCN verbosity everywhere | [github.com/ansible/ansible/issues/69005](https://github.com/ansible/ansible/issues/69005) | 3 | Dated (2021 issue), specific proposal, practitioner testimony |
| ansible-community community-topics issue 58 | Community vote on whether documentation should use FQCN or short names for builtin modules; records both positions with reasoning | [community-topics issue 58](https://github.com/ansible-community/community-topics/issues/58) | 4 | Dated (vote ended 2022), exact references, official community record |
| RunBook Academy, Which file module, and why | Refines the compilation's template-over-lineinfile rule: six builtin file modules each have a proper use; lineinfile and blockinfile are correct for files not wholly owned by automation | [runbook.academy lesson](https://runbook.academy/courses/ansible/lessons/ansible-choosing-copy-template-file-or-lineinfile/) | 4 | Undated, specific module guidance, reasoned analysis |

Pattern noted: low-quality sources (undated content-farm posts) restate legacy conventions uncritically, including removed syntax, while high-quality sources (official porting guides, Red Hat CoP, official documentation) converge on enforcement tooling, FQCN, and migration requirements.

## 7. 📗 Revised Summary (Corrected and Contextualized):

The uploaded compilation remains structurally sound: its core Ansible best practices (use roles, name tasks, specify state, separate environments, use vault, prefer specific modules, version everything) are confirmed by the current documentation. The second round found a high-quality enterprise anchor for that consensus in the Red Hat Community of Practice repository, and a minority refinement warning against kitchen-sink common roles, which strengthens rather than weakens the compilation's role guidance.

Its technical details, however, require correction before use in 2026 or 2027. The second round added material findings: the documentation reorganization is accompanied by ansible-core behavior changes that reach into the compilation's own examples. The legacy group_by pattern using ansible_distribution relies on fact injection that is now deprecated with a default change in 2.24; playbooks reading result.exception after failed_when suppression must read failed_when_suppressed_exception instead; ansible-core 2.19 introduced templating changes that surface previously undetected problems, so existing content should be validated before upgrading; and ansible-core 2.20 requires Python 3.12+ on control nodes. A contrarian school advocating immutable infrastructure over runtime configuration management remains active in 2026, but even its more careful treatments concede that configuration management changes position rather than disappearing, which matches the compilation's own inclusion of immutable infrastructure as a complementary practice.

## 8. 🧭 Notes on the Information Environment:

The guidance environment is stable in principle and volatile in address and syntax, which produces a characteristic failure mode in secondary sources: pre-2019 blog wisdom reads as authoritative but silently encodes removed syntax and dead references. The second round strengthened the earlier picture with an enforcement layer: the Red Hat CoP repository and ansible-lint profiles convert the old conventions into checkable, fixable gates.

A person entering this space should treat three things as settled: use roles (with the minority caveat against catch-all common roles), name everything, and keep secrets in vault. Two things remain debated at the margins: how aggressively to comment declarative code, and how far immutable infrastructure should displace runtime configuration management; the stronger anti-configuration-management claim is the weaker position, since even its sympathetic treatments concede a continuing role for tools like Ansible in baking images. What has genuinely changed is that authoritative sources now publish migration requirements (porting guides) that practice documents older than the ansible-core 2.19 templating changes do not anticipate.

## 9. Post-Round Update

The second round discovered new information rather than merely reinforcing the first. First, the ansible-core 2.20 porting guide produced two corrections the first round missed: the deprecation of injected fact variables (affecting the compilation's own group_by example) and the failed_when suppressed-exception key rename, plus two operational constraints (Python version requirements and the 2.19 templating validation requirement). Second, the majority view gained a stronger anchor (Red Hat CoP), and the minority role-design critique and the immutable-infrastructure contrarian school were located and assessed. The net effect: the compilation's verdict shifts slightly further from "apply as-is" toward "apply after correction", and the 2027 planning horizon now has concrete migration gates to hit.

## 10. 💡 Tip Suggestion:

Please schedule a pre-upgrade validation pass against the ansible-core 2.19 templating changes and a fact-variable audit (injected names to ansible_facts dictionary) before the 2027 milestones, and wire ansible-lint plus the Red Hat CoP pre-commit hooks into the repository so the corrections remain enforced.

## Companion Artifacts

This report accompanies the canvas "Ansible Best and Bad Practices: Current Documentation Edition", which contains the updated practice catalogue (statuses: Confirmed, Updated, New, Deprecated, Disputed) with all corrections from both verification rounds applied. Core commands for further rounds: another round, context report, sources table, read the room.