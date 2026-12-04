# Changelog

## 0.1.0 – unreleased

- Data: one source file per quest with name placeholders, name lists per language, build script
  `tools/build.lua` with data checks (CI fails on invalid or stale packs).

- Core: event bus, focus resolver with source priorities, story data interface with on-demand language packs,
  per-character history, adapter registry, `/wt`, `/wt verlauf`, `/wt selftest`.
- Tests with WoW API stand-ins (busted), luacheck and GitHub Actions; contribution rules and templates.
