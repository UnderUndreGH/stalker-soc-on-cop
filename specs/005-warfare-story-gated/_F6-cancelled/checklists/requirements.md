# Specification Quality Checklist: F6 — Проводники + Fast Travel + создание Беса

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-05-19
**Feature**: [spec.md](../spec.md)

## Content Quality

- [X] No implementation details (languages, frameworks, APIs)
- [X] Focused on user value and business needs
- [X] Written for non-technical stakeholders
- [X] All mandatory sections completed

## Requirement Completeness

- [ ] No [NEEDS CLARIFICATION] markers remain (3 outstanding: Q1 тарификация, Q2 Бес местоположение, Q3 destinations scope — resolve via `/speckit.clarify`)
- [X] Requirements are testable and unambiguous
- [X] Success criteria are measurable
- [X] Success criteria are technology-agnostic (no implementation details)
- [X] All acceptance scenarios are defined
- [X] Edge cases are identified (EC-1..EC-10)
- [X] Scope is clearly bounded (2 NPC + travel mech + tariff + unlock matrix)
- [X] Dependencies and assumptions identified (D-1..D-8, A-1..A-9)

## Feature Readiness

- [X] All functional requirements have clear acceptance criteria
- [X] User scenarios cover primary flows (5 user stories P1×2, P2×2, P3×1)
- [X] Feature meets measurable outcomes defined in Success Criteria
- [X] No implementation details leak into specification

## Iteration Log

### Iteration 1 (initial draft, 2026-05-19 12:46)

**Verdict**: ⚠️ Pending clarifications — 3 `[NEEDS CLARIFICATION]` markers in FR-040, FR-020, FR-070 (mapped to roadmap Q5 + new Q2/Q3 for F6).

**Pass count**: 14/15 (excluding clarifications marker).

**Action**: Resolve Q1, Q2, Q3 via `/speckit.clarify` before `/speckit.plan`.

## Notes

- F6 — **L feature** (5-7 days, расширено per roadmap 2026-05-17). User stories priority-sliced:
  - **MVP = US-1 + US-2** (Проводник + Бес creation + basic travel) — ~3-4 dev days
  - **+US-3 + US-4** (тарификация + блокировки) — +1-2 days
  - **+US-5** (лор polish) — +0.5-1 day
- 3 clarifications are intentional max:
  - Q1 → 0-2 day delta depending on pricing model complexity
  - Q2 → minimal delta (just spawn point choice)
  - Q3 → 1-2 day delta if все 16 vs 7-8 destinations
- Default answers documented (Q1=A, Q2=A, Q3=B) — proceed if no customer feedback within reasonable time.
- F1/F2/F3a/F4 regression suite MUST pass с F6 active (SC-091).
- A-9 sets budget ceiling: ≤5h playtest для acceptance.
