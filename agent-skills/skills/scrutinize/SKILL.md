---
name: scrutinize
description: Stress-test a spec, plan, or document against the code it describes. Use when the user says "scrutinize" and points at a file, or when an orchestrator hands over a freshly written spec.
---

A spec is a synthesis of a conversation. The code was not in the room. Scrutiny puts them face to face: every claim the artifact makes about existing code, every term it borrows from the domain, every behaviour it assumes, checked against what the repository actually does.

Read applicable `AGENTS.md` and `CLAUDE.md` for project vocabulary, documentation conventions, and editing boundaries. Read any existing glossary and decision records relevant to the area, then explore the code the artifact touches until you can say how the domain model is actually implemented: the names, the signatures, the existing behaviour. Do not require another skill collection or a particular documentation layout.

## The checks

Apply all four to every section. Each has a shape.

**Terminology.** Does the artifact's word match the code's? *"The spec says 'message' throughout. The codebase has `Event`, the router API takes `Event`, and the glossary has no 'message'. I recommend aligning the spec to `Event`. Is 'message' a deliberate distinction, or the same thing?"*

**Stated behaviour.** Does the code do what the artifact says it does? *"The spec says alerts are deduplicated by external id. `AlertIngest::upsert` keys on `(source, external_id)`, so two sources with the same id are two alerts. The spec should say the pair, or the behaviour has to change."*

**Fuzzy language.** Where a word could mean several things, propose the precise one. *"The spec says the webhook responds 'quickly'. The existing handler budget in `config.toml` is 100ms p99. Should the spec say that?"*

**Concrete scenarios.** Invent an edge case that forces a boundary into the open. *"The spec says critical events are never dropped, and also that retry tops out at three. What happens on the fourth failure of a payment event?"*

## The walk

Read the artifact, then walk it section by section in order. A clean section gets no commentary; the next one begins.

Facts are yours. A finding the code can settle, you settle: fix the artifact when editing is authorized, or record the proposed correction for a read-only review. Note it for the summary. Only findings the code cannot settle reach the user: whether a distinction is deliberate, which of two consistent readings was meant, what should happen in the scenario nobody wrote down. Distinguish claims about current code from proposed behavior; the latter need acceptance criteria, not proof that they already exist.

Raise unresolved findings one at a time, using an available question tool when permitted or a concise message:

```
**<Section>**: <the finding, with what the code says>

Recommendation: <your recommended resolution and why>

<one question>
```

Wait for the answer. It may open further findings in the same section; take those before moving on. Findings that span sections wait until the walk is done, then follow the same cadence: a term resolved one way in section 2 that appears with another meaning in section 5 is a cross-cutting finding, raised once the whole artifact has been seen.

Record each resolution as it happens. When editing is authorized, update the artifact and any existing glossary in scope according to repository conventions. If the glossary defines a term differently, raise that conflict before overwriting it. For a read-only review, keep proposed corrections in the report instead. Do not create a new glossary or decision-record hierarchy as a side effect.

## Decisions go back

Some answers are decisions, not clarifications. A clarification picks the reading the user already meant. A decision picks between alternatives the artifact never settled, reverses one it did, or supersedes an ADR. *"Should the spec say `(source, external_id)`?"* is a clarification. *"Should alerts from different sources with the same id merge?"* is a decision.

Name a design decision, state the alternatives and recommendation, and pause dependent work until the user resolves it. If another workflow invoked you, return the decision to that workflow. No external design skill is required. On resume, record the resolution and continue from where you stopped. Follow the repository's decision-record conventions when an authorized design change warrants one.

## Done

Done when every section has been cross-referenced against the code, every claim about existing code has been checked, every cross-cutting finding has been raised, and every finding is either applied to the artifact or handed back.

Close with a summary: sections walked, findings settled from the code, findings settled with the user, glossary terms added, decisions handed back, and where each landed.

This workflow checks documents against code. It does not replace code review, design work, or debugging.
