# SpecKit Review: 006-artifacts-zones-soc

**Reviewer**: antigravity
**Reviewed at**: 2026-05-23T05:42:00Z
**Commit**: HEAD
**Artifacts reviewed**: spec.md, plan.md, tasks.md, data-model.md

## Summary

The feature specification and plan are comprehensive, capturing the SoC Total Conversion vision effectively across UI, audio, and configuration. However, there are critical contradictions in how the MCM hiding mechanism interacts with the dynamic restore toggle, and performance implications regarding how audio fallbacks are handled.

## Findings

| ID | Severity | Area | Finding | Recommendation |
|---|---|---|---|---|
| F1 | HIGH | Architecture / MCM | Contradiction between T025 (static DLTX override to hide MCM) and T027 (dynamic Lua toggle to restore UI). If DLTX statically removes or hides the registration, the Lua toggle cannot restore it dynamically without a game restart. | Abandon the static DLTX patch for MCM hiding (T025). Instead, implement visibility entirely via Lua (T026) using Anomaly MCM's native visibility callbacks or by intercepting the registration phase at runtime. |
| F2 | HIGH | Performance / Audio | EC-2 requires fallback to Anomaly defaults if SoC audio files are missing. Checking file existence via `getFS():exist()` during `on_combat_start` will cause micro-stutters (disk I/O on main thread). | Caching mechanism must be added to T021 (`soc_location_audio_registry.script`). The registry should scan and cache the existence of all required SoC audio files once during game load/initialization. |
| F3 | MEDIUM | Authenticity / Audio | `data-model.md` assigns combat tracks to underground labs (`x18_combat`, `x16_combat`, `agr_ugnd_combat`). In the original Shadow of Chernobyl, combat music is intentionally disabled in labs to preserve the horror atmosphere. | Update `data-model.md` and `soc_music_manager.script` to disable combat music triggers when the player is in an underground laboratory, matching authentic SoC behavior. |
| F4 | MEDIUM | Naming / Convention | The specification is stored in `specs/006-artifacts-zones-soc/`, but the feature branch, slug, and documentation internally use `006-artifacts-zones-soc`. The original F6 "Artifacts/zones" was cancelled, but the directory was reused. This will break snapshot scripts and pathing. | Standardize the feature slug. Either rename the directory to `006-artifacts-zones-soc` or update the internal documentation to use `006-artifacts-zones-soc` consistently. |

## Author Response (2026-05-23)

| ID | Disposition | Action taken |
|----|------------|--------------|
| F1 | **Accepted** | T025 (DLTX MCM whitelist) marked OBSOLETE. MCM hiding now pure Lua via `valera_mcm_filter.script` (T026 expanded). No DLTX file created — dynamic restore toggle works at runtime. Updated: contracts/mcm_whitelist, tasks.md, plan.md, research.md, data-model.md, quickstart.md. |
| F2 | **Accepted** | Audio file existence caching added as INV-A6 in contracts/soc_location_audio.contract.md. Registry (`soc_location_audio_registry.script`) scans and caches all SoC audio paths once during `on_game_start`. No runtime `getFS():exist()` calls. Updated: contracts, data-model.md, tasks.md. |
| F3 | **Accepted** | Underground lab combat music suppression added as INV-A7. New field `disable_combat_music = true` for agroprom_underground, l04_labx18, l06_labx16 in data-model.md. Music manager skips combat track in these locations. Updated: contracts, data-model.md, tasks.md. |
| F4 | **Accepted** | Slug standardized to `006-artifacts-zones-soc` across all artifacts. Branch name, stage tags, internal references updated. Directory name unchanged. Updated: plan.md, spec.md, tasks.md. |
| Alt | **Rejected** | DLTX for static UI elements (menu background) is correct approach — config-time only, zero runtime cost. Script-based background swap adds unnecessary complexity for a feature that doesn't need runtime toggling. Restart for menu theme change is acceptable. |

## Alternative approaches considered

Instead of a full DLTX override for the main menu background, consider checking if the engine supports a script-based background swap. This would allow an MCM toggle to instantly switch between the Anomaly and SoC main menus without requiring a restart or DLTX uninstallation.

> **Author note**: Rejected — DLTX for static UI is correct. Script-based swap overcomplicates a config-time concern.

## VERDICT

```yaml
verdict: HIGH
reviewer: antigravity
reviewed_at: 2026-05-23T05:42:00Z
commit: HEAD
critical_count: 0
high_count: 2
medium_count: 2
low_count: 0
```
