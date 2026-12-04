# Handover stage 03 – Integrations

Date: 2026-12-04

## Done

- RestedXP adapter (`WayfarersTale/Adapters/RestedXP.lua`, PR #12): focus on the quest of the current guide step
  that is in the log (turn-in before complete), `GUIDE_STEP_CHANGED` with a plain copy of the step
  (`guide`, `index`, `accept`, `complete`, `turnin`), guide name as `section` in the history.
- Questie adapter (`WayfarersTale/Adapters/Questie.lua`, PR #13): focus on the quest whose objectives progressed
  last, through the stable `Questie.API`.
- Polestar adapter (`WayfarersTale/Adapters/Polestar.lua`, PR #14): focus on the quest of the target Polestar's
  arrow shows, through its versioned APIs (`Polestar.API` 1 messages, `Polestar.Nav.API` 1.1 `Target()`).
- Adapter interface checks: each adapter may have a `Check`; `/wt selftest` runs them and lists the integrations,
  `/wt` lists them too.
- Specs imitate the other addons' APIs (`spec/helpers/addons.lua`): all combinations, addons present without their
  APIs, addons loading later, internals changing at runtime.

## Decisions

- RestedXP has no public API for the current step. The adapter reads its AceAddon object (`currentGuide`,
  `GetGuideProgress()`) and the messages it sends for WeakAuras (`RXP_STEP_ACTIVATED`, `RXP_STEP_DEACTIVATED`).
  Every read is guarded; if this breaks after a RestedXP update, the focus falls back and the self-test names it.
- A RestedXP step that only accepts a quest gives no focus (the quest is not in the log yet); its quest IDs are in
  the step event for the later accept preview.
- Questie names no current quest, so "progressed last" is the closest honest signal.
- Polestar: `Nav.API.Follow` is not used, because it makes Polestar sample positions every 0.25 s for us.
- No RestedXP extras yet (accept preview, "what next"): only the data and the event.

## Not tested

- Everything in the real WoW: Forever client, including RestedXP's and Questie's real behaviour.
  Checked against their source as of 2026-12-04 (RXPGuides 20d585c, Questie e9162b2, Polestar 401707b).

## Next stage (proposal)

Stage 4: the reading window (story beside the quest log, history, settings), then the Durotar stories.
