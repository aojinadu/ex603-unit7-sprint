# EX603 Unit 7: Year in Music Performance Sprint

**Name:** Ayotola Jinadu
**Teammates:** _add teammates' names_

## Layout

| Path | Contents |
| --- | --- |
| `report_a/` | Top songs this year: composite index fix, before and after plans |
| `report_b/` | Top listeners this month: SARGable rewrite plus covering index, before and after plans |
| `report_c_bonus/` | Recent listening: reuses Report A's index, before and after plans |
| `indexes.sql` | Every index kept, one line of reasoning each |
| `schema_recommendation.md` | Region schema decision |

## Run order

1. Load the Unit 4 DDL and data, then `load_data_unit7_scaleup.sql` (check: about 3,000,226 rows in plays).
2. Run the starting script (`idx_plays_played_at`, `ANALYZE plays`).
3. Capture all three **before** plans first. Report C's before plan must be taken before Report A's index exists, or it will already be fast.
4. Run `report_a/fix.sql`, then `report_b/fix.sql`, then `report_c_bonus/fix.sql`, saving each after plan. Run with auto-commit on, because `VACUUM` cannot run inside a transaction.
5. Confirm no overlapping indexes with `SELECT indexname, indexdef FROM pg_indexes WHERE tablename = 'plays';`

## Summary of fixes

- **Report A:** no index started with `user_id`. Added `(user_id, played_at, track_id)`.
- **Report B:** `DATE(played_at)` hid the column from `idx_plays_played_at`. Rewrote it as `played_at >= '2025-12-01' AND played_at < '2026-01-01'`. The rewrite alone only produced a Bitmap Heap Scan that still read nearly every page, because December's rows are spread across the table, so `idx_plays_played_at` was replaced with a covering index `(played_at) INCLUDE (user_id, play_duration_seconds)`.
- **Report C:** no new index. Report A's composite serves it as a backward index-only scan with no sort.
