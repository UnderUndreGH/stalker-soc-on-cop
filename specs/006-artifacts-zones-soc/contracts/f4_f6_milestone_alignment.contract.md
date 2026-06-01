# Contract: F4↔F6 Milestone Music Trigger Alignment (Синхронизация F4↔F6)

**Feature**: F6 — 006-artifacts-zones-soc
**Scope**: Invariants для F4 storyline milestone → F6 stinger music trigger mapping
**Related**: FR-009, F4 spec, FR-017

---

## §1. Purpose / Назначение

Зафиксировать контракт между F4 (SoC storyline milestones) и F6 (SoC stinger music). F6 читает F4 info_portions для триггера stinger-музыки. F6 НЕ пишет F4 info_portions. Mapping 1:1 — каждый milestone → ровно один stinger. One-shot, non-looping.

---

## §2. Alignment table

| F4 milestone (info_portion) | F6 stinger track | Context |
|----------------------------|-------------------|---------|
| `esc_find_wolf` * | `music\stinger\esc_wolf` * | Meet Wolf, start SoC storyline |
| `esc_rescue_novice` * | `music\stinger\esc_rescue` * | Rescue novice at car park |
| `esc_meet_trader` * | `music\stinger\esc_trader` * | First Sidorovich meeting |
| `dar_x18_done` * | `music\stinger\x18_complete` * | X-18 lab cleared |
| `agr_duty_contact` * | `music\stinger\agr_duty` * | Duty contact at Agroprom |
| `agr_documents` * | `music\stinger\agr_docs` * | Documents retrieved from Agroprom |
| `yan_x16_done` * | `music\stinger\x16_complete` * | X-16 lab cleared |
| `mil_freedom_contact` * | `music\stinger\mil_freedom` * | Freedom contact at Army Warehouses |
| `red_forest_clear` * | `music\stinger\red_clear` * | Red Forest cleared |
| `limansk_crossing` * | `music\stinger\lim_crossing` * | Limansk crossing |
| `pri_arrived` * | `music\stinger\pri_arrive` * | Pripyat arrival |
| `sta_entered` * | `music\stinger\sta_enter` * | CNPP entrance |
| `sta2_final` * | `music\stinger\sta2_final` * | Final scene |

> \* Placeholder info_portion names и track paths. Exact names — TBD plan-phase, verified against F4 spec info_portion registry. Track paths verified via QS-3 (asset availability).

---

## §3. Invariants

| ID | Invariant | Rationale |
|----|-----------|-----------|
| INV-F1 | F6 ТОЛЬКО читает F4 info_portions, НИКОГДА не пишет | Separation of concerns: F4 owns storyline state, F6 is read-only consumer |
| INV-F2 | Stinger mapping 1:1 — каждый F4 milestone → ровно один stinger track | Predictable behavior, no ambiguity |
| INV-F3 | Stinger = one-shot, non-looping | Dramatic impact: play once, then silence/resume ambient. Not background music |
| INV-F4 | Missing stinger track file → no play + DEV_MODE warning через `DEV_F6_VERBOSE` | EC-2: graceful degradation — no crash, no silence assumption, just log |

---

## §4. Cross-references

| Ref | Direction | Description |
|-----|-----------|-------------|
| FR-009 | spec → this | Story-critical stinger at F4 milestones |
| FR-017 | spec → this | DEV_F6_VERBOSE debug logging |
| F4 spec | dependency | Source of truth for info_portion names |
| soc_location_audio.contract.md | sibling → this | STINGER_MAP in music manager references this table |
| valera_config.script | dependency F0 | DEV_F6_VERBOSE flag |

---

## §5. Quick-scan dependencies

| QS ID | Question | Impact on this contract |
|-------|----------|------------------------|
| D-11 | What are the exact F4 milestone info_portion names defined in F4 storyline scripts? Directly fills alignment table keys. Placeholder names used until resolved. Cross-reference with QS-4. |
