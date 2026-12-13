# Cover Wear Implementation Plan

> **For agentic workers:** Test first; verify contextual presentation in real game frames before delivery.

**Goal:** When a crate intercepts fire or takes a hit, the player can see that it is spent cover before it fails.
**Architecture:** Use the authoritative crate HP snapshot with no new gameplay rules. Readable damage to wood on the existing y-sorted sprite (split top slat and front face, extra chips on badly damaged crates). Salt-stained and soot-darkened wood help place recognition while keeping the same cover silhouette. Use broken sprite and existing impact/audio rules unchanged. Do not add health bars, labels or loud danger colors to props.
**Tech:** Godot 4.4.1, existing prop atlas. Rust unchanged.
**Spec:** Visual contract and UX sections in 2026-12-11-drowned-street-overhaul.md; user wants details visible, but no clutter.

- [x] Write failing test for stage thresholds (18, 17, 7, 6, 1), whole/partial/break through ordinary core inputs. Verify that an untouched second crate stays whole and that a same-seed retry after defeat starts intact.
- [x] Implement deterministic render with unchanged marked collision bounds. Give damage two readable stages; choose stage from HP fresh each render. Shading must stay inside the art; readable on all three floor palettes, not confused with a hazard.
- [x] Inspect normal and compact window after one and two ordinary strikes; compare crop before/after; validate sound suite, Rust cover behavior, old actions and 19 automated victories.
- [ ] Exact import and Windows export/natively windowed suites. Verify commit and hashes and deliver privately.

Local evidence: test failed on missing presentation hook; green in headless plus two game windows 960×704/799×586. Same crate damaged and destroyed by ordinary input; intact neighboring crate and actual defeat/retry checked. All 73 Rust tests and 19 Linux automated wins had the same end states/metrics as the parent. Representative board appearance verified after the slash animation finished. Hostile-cover interception physics are still tested in the Rust suite, not changed by this visual patch.
