# Verification Report: IaC Definitions and Practices Documents

Generated December 2, 2026. AI-generated: will likely contain errors; treat this as one input into a human-checked process. This report covers two verification rounds performed on three uploaded documents: the IaC keywords extract, the IaC sample definitions, and the best/bad practices taxonomies. Ansible-specific claims were checked against the latest official documentation (docs.ansible.com/projects/ansible/latest) retrieved through Context7 libraries `/websites/ansible_projects_ansible` and `/ansible/ansible`.

***

## ✅ Verified Facts

| Statement | Status | Clarification | Confidence (1–5) |
| --- | --- | --- | --- |
| The best/bad practices tables derive from Kumara et al., "The do's and don'ts of infrastructure code," Information and Software Technology 137 (2021), 106593 | ✅ Correct | Ten best practice categories and four bad practice categories, exactly as in the uploaded tables ([ScienceDirect](https://www.sciencedirect.com/science/article/pii/S0950584921000720)) | 5 |
| Definition [S01] matches the Microsoft Learn IaC page | ✅ Correct | Carries the descriptive-model definition and the environment drift motivation ([Microsoft Learn](https://learn.microsoft.com/en-us/devops/deliver/what-is-infrastructure-as-code)) | 5 |
| Kief Morris definition reflects the 2020 second edition | ✅ Correct | Third edition (2025) is current ([Thoughtworks](https://www.thoughtworks.com/en-us/insights/books/infrastructure-as-code-3rd-ed)) | 4 |
| Standard role directory structure, per-environment inventories, roles to group tasks | ✅ Correct | Documented currently ([Ansible roles](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_reuse_roles.html), [sample setup](https://docs.ansible.com/projects/ansible/latest/tips_tricks/sample_setup.html)) | 5 |
| General modules (shell, command, raw, script) instead of task-specific modules is a bad practice | ✅ Correct | The shell module documentation itself directs writers to ansible.builtin.command unless shell is explicitly required ([shell module](https://github.com/ansible/ansible/blob/devel/lib/ansible/modules/shell.py)) | 5 |
| Restarting services without a handler is a bad practice | ✅ Correct | Handlers fire only on changed results; notifications are buffered until flushed ([strategy engine](https://github.com/ansible/ansible/blob/devel/lib/ansible/plugins/strategy/__init__.py)) | 5 |
| Vault for secrets [S55, S53, S51] | ✅ Correct | ansible-vault remains the documented mechanism ([ansible-vault](https://github.com/ansible/ansible/blob/devel/lib/ansible/cli/vault.py)) | 5 |
| Semantic versioning [S46] | ✅ Correct | Galaxy imports Git tags matching Semantic Version format as installable versions ([Galaxy user guide](https://docs.ansible.com/projects/ansible/latest/galaxy/user_guide.html)) | 5 |
| "What solved: environment drift, configuration drift, snowflake infrastructure" | ✅ Correct | Settled terminology; snowflake servers originate with Martin Fowler ([MinimumCD](https://beyond.minimumcd.org/docs/anti-patterns/pipeline/snowflake-environments/)) | 4 |
| Round 2: "Use template or copy instead of lineinfile or blockinfile" [S49, S48, S55] | ✅ Correct as a default | Deutsche Telekom's engineering practice repository documents the identical practice ([telekom-mms](https://github.com/telekom-mms/ansible-bad-and-good-practices/blob/master/docs/use_copy_template_instead_of_lineinfile.md)); current practitioner guidance treats lineinfile and blockinfile as valid for single lines and marked blocks with anchored regexes ([GoLinuxCloud](https://www.golinuxcloud.com/ansible-lineinfile-blockinfile-replace-template/)) | 4 |

## ⚠️ Errors and Corrections

| Statement | Issue | Correction | Correction Confidence (1–5) |
| --- | --- | --- | --- |
| Kief Morris definition presented as current | ❌ Outdated | Third edition (2025), "Designing and Delivering Dynamic Systems for the Cloud Age," is current ([Google Books](https://books.google.com/books/about/Infrastructure_As_Code.html?id=-yji0AEACAAJ)) | 5 |
| "Use a valid 4-digit octal value or symbol for a File Mode parameter" [S46] | ❌ Imprecise | Current docs: quote octal modes as strings ('0644') or use symbolic notation; leading zeros can fail in loops ([mode option docs](https://github.com/ansible/ansible/blob/devel/lib/ansible/plugins/doc_fragments/files.py)) | 5 |
| "Use sudo only where necessary" [S57] | ❌ Dated terminology | The sudo keyword was replaced by become | 4 |
| "Handle errors with Built-ins handlers" [S57] | ❓ Incomplete | Current idiom: block/rescue/always plus failed_when and changed_when ([keyword reference](https://github.com/ansible/ansible/blob/devel/lib/ansible/keyword_desc.yml)) | 4 |
| "Don't skipping tasks" [S57] | 💭 Typographical | Intended practice (avoid masking failures) remains valid | 3 |
| Round 2: any absolute reading of "never use lineinfile" | ❌ Overcorrection | lineinfile and blockinfile are documented, current modules; the practice is a default preference for files you own wholesale, not a prohibition ([GoLinuxCloud](https://www.golinuxcloud.com/ansible-lineinfile-blockinfile-replace-template/), [ORCHORDS](https://github.com/ORCHORDS/docs/blob/main/docs/knowledge/operations/deploy/ansible-idempotency-patterns.md)) | 4 |

### 📌 Corrections Summary:

* **Definition Currency**: The Kief Morris definition reflects the 2020 second edition; the 2025 third edition is current and retitled.
* **File Mode Guidance**: Quote octal modes as strings; leading zeros fail in loops.
* **Privilege Escalation**: The sudo keyword has been superseded by become.
* **Error Handling**: Current practice uses block/rescue/always and failed_when.
* **lineinfile Practice**: Verified as a default preference rather than a prohibition; lineinfile remains idiomatic for single lines with anchored regexes.
* **Provenance**: The taxonomy was identified as Kumara et al. (2021), reproduced faithfully.

### 📌 Potential Leads:

| Lead | Plausibility | Path |
| --- | --- | --- |
| Sources S01 through S67 map to the gray literature reference list of the Kumara et al. paper | High | [ScienceDirect](https://www.sciencedirect.com/science/article/pii/S0950584921000720) |
| The bad practices section could be extended with the "Gang of Eight" IaC defect taxonomy (2025 replication) | Medium | [arXiv 2505.01568](https://arxiv.org/pdf/2505.01568v1) |
| The "Write secure code" section could be extended with the 2025 security smells update (62 categories, seven tools) | Medium | [arXiv 2509.18761](https://arxiv.org/pdf/2509.18761v1) |
| Round 2: Kief Morris's 2026 agentic workflow writing may extend the taxonomy's "write IaC programs for people" premise to agent-generated code | Medium | [Kief Morris](https://infrastructure-as-code.com/posts/why-i-use-infra-code-with-agents.html) |

### 🛑 Assessment of Source Usefulness:

| Source | Usefulness Assessment | Notes | Rating |
| --- | --- | --- | --- |
| **The three uploaded documents** | ✅ Faithful extracts | Reproduce the Kumara et al. 2021 taxonomy accurately; limitations are of currency, not accuracy | 4 |
| **Kumara et al. 2021** | ✅ Primary scholarly source | Peer-reviewed origin of the taxonomy | 5 |
| **Ansible official documentation (latest)** | ✅ Authoritative for Ansible claims | Checked via docs.ansible.com and the ansible/ansible source | 5 |
| **telekom-mms/ansible-bad-and-good-practices** | ✅ Practitioner corroboration | Engineering repository of good and bad Ansible examples, maintained and current | 4 |
| **GoLinuxCloud module comparison (July 2026)** | ⚠️ Useful nuance | Blog-grade provenance but tested against Rocky Linux and current in its claims | 3 |
| **JobXHire "Ansible Isn't IaC" (October 2026)** | ⚠️ Commercially motivated | Sells Terraform migration audits; the strong anti-Ansible position should be discounted accordingly | 2 |
| **Kief Morris (infrastructure-as-code.com, 2026)** | ✅ Expert analysis | Author of the field's defining book; agentic-era continuation of the IaC argument | 4 |

***

## Sources Table (Round 2)

| Source | Description of position on issue | Link | Initial Usefulness Rating | Specificity of claims |
| --- | --- | --- | --- | --- |
| **Conflicts with the majority view** | | | | |
| JobXHire (October 2026) | Ansible is not IaC but "a scripting tax"; a configuration management tool whose idempotency is illusory; teams should migrate to Terraform | [JobXHire](http://www.jobxhire.com/blog/ansible-isnt-infrastructure-as-code-its-a-scripting-tax-2026) | 2 | Dated (2026) and referenced, but vendor testimony with a financial interest in migration |
| AutomateNetOps | Ansible's network modules only approximate idempotency; abstractions leak onto SSH screen-scraping; agents and newer protocols supersede it | [AutomateNetOps](https://automatenetops.ai/network%20automation/ansible/ansible-is-14-years-old-heres-whats-broken/) | 2 | Specific dated examples (2020 Pepelnjak Nexus OS bug), opinion-heavy analysis |
| DZone (March 2026) | IaC was designed to create systems, not operate them continuously; static definitions struggle in living systems | [DZone](https://dzone.com/articles/infrastructure-as-code-is-not-enough) | 3 | Dated, argued from production incident patterns; no primary data |
| InfoQ (August 2022) | IaC reduces drift but drift management is not enough; versions intertwine with application versions; automated detection is required | [InfoQ](https://www.infoq.com/articles/iac-configuration-drift/) | 3 | Dated, references tools and processes; expert testimony from a platform CTO |
| **Supports the majority view** | | | | |
| telekom-mms engineering repository | Use copy or template instead of lineinfile; use ansible_managed to mark ownership; regex use compounds problems | [telekom-mms](https://github.com/telekom-mms/ansible-bad-and-good-practices/blob/master/docs/use_copy_template_instead_of_lineinfile.md) | 4 | Dated, concrete code examples, directly supports practices S48/S49/S55 |
| GoLinuxCloud (July 2026) | lineinfile, blockinfile, replace, and template each have a valid use; the rule of thumb is template when you own the file or need more than two or three line edits | [GoLinuxCloud](https://www.golinuxcloud.com/ansible-lineinfile-blockinfile-replace-template/) | 3 | Dated, tested on Rocky Linux 10.2; qualified rather than absolute position |
| SkillVeris study notes | Push-based Ansible needs external scheduling for drift correction; pull-based Puppet and Chef auto-reconcile; Terraform and Ansible are complementary, not competitors | [SkillVeris](https://www.skillveris.com/study-notes/ansible/ansible-vs-other-config-management-tools) | 3 | Undated notes; supports the orchestration-versus-configuration distinction in the keywords document |
| **Completely different answer** | | | | |
| Kief Morris (April 2026) | The interesting question is no longer human best practices but whether AI agents should write infrastructure code rather than manipulate infrastructure directly; code remains essential for consistency, confidence, and composability in agentic delivery | [Kief Morris](https://infrastructure-as-code.com/posts/why-i-use-infra-code-with-agents.html) | 4 | Dated (2026), first-person account of active experimentation with named tools |
| RunBook Academy (verified against ansible-core 2.21.x, August 2026) | Ansible is a good provisioner even where it is the wrong deployer; the capability limits of push-based convergence define where the hand-off to image pipelines and orchestrators belongs | [RunBook Academy](https://runbook.academy/courses/ansible/lessons/ansible-zero-downtime-deploy-limits/) | 4 | Dated and version-pinned claims; structured against current ansible-core |

### Post-Round Update

The round surfaced three genuinely new findings. First, the lineinfile practice was verified rather than merely accepted: the Deutsche Telekom engineering repository documents the same preference, while current practitioner guidance qualifies it as a default rather than a prohibition, so the uploaded document's practice stands with a nuance that was absent from the 2021 sources. Second, a commercially motivated minority position (Ansible is not IaC at all, and teams should migrate to Terraform) conflicts with the framing of all three uploaded documents; its weakness is that the highest-quality sources, including Ansible's own documentation and the RunBook Academy's version-pinned analysis, treat configuration management as a proper subset of IaC and the two concerns as complementary. Third, the field has moved since 2021 in a direction the taxonomy does not anticipate: Kief Morris, whose definition appears in the uploaded documents, now argues that infrastructure code is the necessary guardrail for AI agents that would otherwise change infrastructure directly, which reframes "write IaC programs for people, not computers" as "write IaC programs for agents, with humans on the loop." The pattern across rounds is consistent: low-quality sources take absolutist positions, and high-quality sources take qualified ones.

***

### 📗 Revised Summary (Corrected & Contextualized):

The uploaded documents verify as faithful extracts of standard IaC definitions and the Kumara et al. (2021) systematic gray literature review, and the Ansible-specific practices align with the current official documentation ([ScienceDirect](https://www.sciencedirect.com/science/article/pii/S0950584921000720), [Ansible docs](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_reuse_roles.html)). The corrections required are corrections of currency, not of substance: the Kief Morris second-edition framing, the unquoted octal mode guidance, the sudo keyword, and the pre-block/rescue error handling idiom.

The round-two sources add the qualification that IaC is necessary but not sufficient: drift persists despite it ([InfoQ](https://www.infoq.com/articles/iac-configuration-drift/)), and static definitions do not operate living systems ([DZone](https://dzone.com/articles/infrastructure-as-code-is-not-enough)). None of the conflicting sources undermines the taxonomy itself; they dispute scope, not content. The updated document canvas incorporates the lineinfile nuance discovered this round.

### 🧭 Notes on the Information Environment:

The structure of expert opinion around these documents is a majority/minority arrangement. The majority, comprising the peer-reviewed taxonomy, the official documentation, and current practitioner engineering repositories, holds that configuration management tools are legitimate IaC and that the ten best practices apply to Ansible. A minority, predominantly vendor and consulting sources, holds that push-based configuration management is not real IaC and that provisioning tools should supersede it. The minority position is not fringe, but its strongest advocacy is correlated with commercial migration services, which is a pattern worth noting: across both rounds, absolutist claims came from low-usefulness sources and qualified claims from high-usefulness ones.

What is settled is the taxonomy's content and its Ansible-specific atomic practices as corrected in this report. What is debated is scope, particularly drift management beyond apply-time and the role of pull-based reconciliation. What is emerging, and entirely absent from the 2021 sources, is the agentic question. The strongest case remains the majority one, and the RunBook Academy's version-pinned "good provisioner, wrong deployer" formulation is the most defensible boundary currently available.

### 💡 Tip Suggestion:

When a practice source and a current tool's documentation disagree, check the vendor's revenue model before the argument's rhetoric; in both rounds, the sources taking absolutist positions were also the sources selling the replacement.

***

# Context Report (Round 3)

## Core Context

* The uploaded documents are commonly presented as self-contained reference material on IaC, when in fact they are extracts of two identifiable bodies of work: standard vendor definitions and the Kumara et al. (2021) systematic gray literature review ([ScienceDirect](https://www.sciencedirect.com/science/article/pii/S0950584921000720)).
* The taxonomy is not original research by whoever assembled the PDFs: the ten best practices and four bad practices, and most of the Ansible-specific atomic practices, reproduce the published paper almost row for row.
* The Ansible-specific rows date from gray literature of approximately 2020 or earlier, so several are lexically obsolete against current documentation (unquoted octal modes, the sudo keyword, pre-block/rescue error handling) while remaining conceptually sound ([Ansible docs](https://docs.ansible.com/projects/ansible/latest/playbook_guide/playbooks_reuse_roles.html)).
* The definitions verify verbatim against their originators: Microsoft Learn, AWS, and the second edition of Kief Morris's book, now superseded by a 2025 third edition ([Microsoft Learn](https://learn.microsoft.com/en-us/devops/deliver/what-is-infrastructure-as-code), [Thoughtworks](https://www.thoughtworks.com/en-us/insights/books/infrastructure-as-code-3rd-ed)).
* The factual reality is that these are faithful extracts requiring a currency pass rather than corrections of substance, and the accompanying updated document canvas performs that pass with links to the current documentation.

## Expanded Context

**What does this appear to be/how is it described online?**

The taxonomy has been presented as the definitive catalog of IaC practices, summarized by practitioners as a complete checklist for Ansible, Chef, and Puppet code ([Chuniversiteit](https://chuniversiteit.nl/blog/science/infrastructure-as-code-best-practices)), and the definitions circulate in endlessly copied form, with the Microsoft Learn text republished across Microsoft's own accelerator documentation and developer blog ([Azure ML-Ops](https://microsoft.github.io/azureml-ops-accelerator/1-MLOpsFoundation/0-DevOpsOverview/9-IaaC.html), [Azure DevOps Blog](https://devblogs.microsoft.com/devops/what-is-infrastructure-as-code/)). The Ansible-specific practices are commonly repeated in engineering repositories such as the telekom-mms good-and-bad-practices collection ([telekom-mms](https://github.com/telekom-mms/ansible-bad-and-good-practices/blob/master/docs/use_copy_template_instead_of_lineinfile.md)).

**What does this mean to its primary audience/audiences online?**

For practitioners, the documents function as review checklists: each atomic practice is small enough to gate a pull request. For researchers, the taxonomy functions as a baseline that subsequent defect and smell studies extend or replicate ([arXiv 2505.01568](https://arxiv.org/pdf/2505.01568v1), [arXiv 2509.18761](https://arxiv.org/pdf/2509.18761v1)). Both audiences inherit the 2021 snapshot silently, which is the documents' principal latent weakness.

**What is the actual story or deeper background?**

The taxonomy originates in a systematic gray literature review whose own conclusion was that the field of IaC development and maintenance "is in its infancy and deserves further attention" ([ScienceDirect](https://www.sciencedirect.com/science/article/pii/S0950584921000720)). The conceptual lineage is older and traceable: Martin Fowler named the snowflake server in July 2012 and observed that drift "is the name of a street that leads to SnowflakeServers" ([Snowflake Server](https://martinfowler.com/bliki/SnowflakeServer.html), [Phoenix Server](https://martinfowler.com/bliki/PhoenixServer.html)), and Kief Morris, on Fowler's site, described configuration synchronization's inherent scope for drift and the immutable server as its logical conclusion ([Immutable Server](https://martinfowler.com/bliki/ImmutableServer.html)). The uploaded documents sit at the end of that lineage and at the beginning of the current enforcement-model debate.

**What does the actual picture/graphic look like?**

The authentic version is a set of Elsevier-published tables in Information and Software Technology 137 (2021), one atomic practice per row, with parallel columns for independent, Ansible, Chef, and Puppet practices and their source identifiers. The uploaded PDFs are OCR extracts in which that alignment has partially collapsed: several rows in the Best Practice 1 and Bad Practice 2 tables misplace source identifiers (S38 through S67 appear in cells adjacent to practices they do not support), and the tool columns blur together. Anyone quoting a specific source identifier from the extracts should verify it against the published tables before relying on the attribution.

**What is (some of) the larger discourse context?**

* Absolutist positions in this space correlate with commercial motivation, while qualified positions correlate with documentation-backed sources; this pattern held across all three rounds of verification.
* The live debate has shifted from "which tool" to "which enforcement model": continuous pull-based reconciliation versus scheduled push-based convergence ([Stribog](https://stribog.com/blog/puppet-vs-ansible-continuous-enforcement-versus-push)).
* The agentic-AI question extends the taxonomy's first best practice from "write IaC programs for people" to writing them as guardrails for AI agents ([Kief Morris](https://infrastructure-as-code.com/posts/why-i-use-infra-code-with-agents.html)).

**What is (some of) the larger topical context?**

Infrastructure as code, configuration drift, snowflake servers, idempotence, orchestration versus configuration, push versus pull enforcement, Ansible best practices, gray literature review, immutable infrastructure, desired state.

***

## Sources Table (Round 3)

| Source | Description of position on issue | Link | Initial Usefulness Rating | Specificity of claims |
| --- | --- | --- | --- | --- |
| Martin Fowler, Snowflake Server (2012) | Named the concept; a manually maintained server is "a unique snowflake, good for a ski resort, bad for a data center"; the core defect is that it cannot be reproduced | [martinfowler.com](https://martinfowler.com/bliki/SnowflakeServer.html) | 5 | Dated (July 2012), the primary source for the term used in the keywords document |
| Martin Fowler, Phoenix Server (2012) | "Drift is the name of a street that leads to SnowflakeServers"; periodic rebuilds catch drift outside what configuration tools manage | [martinfowler.com](https://martinfowler.com/bliki/PhoenixServer.html) | 5 | Dated (July 2012), primary source for the drift framing |
| Kief Morris, Immutable Server (2013, on Fowler's site) | Configuration synchronization cannot manage a server completely, so drift has scope; the immutable server is the logical conclusion | [martinfowler.com](https://martinfowler.com/bliki/ImmutableServer.html) | 4 | Dated (June 2013), first-person analysis by the author quoted in the definitions document |
| Red Hat, What is IaC (updated October 2026) | IaC is an automated approach to managing and provisioning infrastructure through configuration files, ensuring the same environment every time | [redhat.com](https://www.redhat.com/en/topics/automation/what-is-infrastructure-as-code-iac) | 4 | Dated and current-maintained; vendor but authoritative for the Ansible ecosystem |
| Red Hat, Ansible vs. Terraform | The tools are complementary: Terraform provisions (Day 0), Ansible configures and operates (Days 1 and 2); supports the majority view against the migration position | [redhat.com](https://www.redhat.com/en/topics/automation/ansible-vs-terraform) | 4 | Dated; explicit lifecycle handoff model with named roles |
| Stribog, Puppet vs Ansible (October 2026) | The choice is an enforcement model, not a syntax: pull-based agents correct drift by construction on a timer; push-based Ansible bounds drift by whatever schedule you build | [stribog.com](https://stribog.com/blog/puppet-vs-ansible-continuous-enforcement-versus-push) | 3 | Dated (October 2026), qualified analysis; no primary data |
| stepbypacket, Agent vs Agentless | Push and agent are not opposites: Salt runs an agent and pushes; Ansible is agentless and can pull via ansible-pull | [stepbypacket.com](https://stepbypacket.com/agent-vs-agentless) | 3 | Undated educational reference keyed to Cisco exam objectives |
| HAMS Tech (October 2026) | Hybrid answer for large fleets: pull for the platform baseline, push for the application | [hams.tech](https://www.hams.tech/blog/head-to-head-ansible-pull-vs-push-aws-fleet-architecture-2026.html) | 2 | Dated (October 2026), consultancy blog with services to sell |

### Post-Round Update (Round 3)

Round three added provenance rather than conflict. The primary sources for the taxonomy's problem framing were located in Fowler's 2012 bliki entries, which confirm the keywords document's "what solved" row at its origin, and the enforcement-model framing supplied a genuinely different lens on the drift debate: the question is not whether IaC solves drift but which reconciliation cadence a team is prepared to own. Red Hat's current positioning, notably, resolves the round-two minority position by declining it: the vendor of Ansible itself assigns provisioning to Terraform and configuration to Ansible, which makes "Ansible is not IaC" true only under a definition of IaC that excludes configuration management by fiat.