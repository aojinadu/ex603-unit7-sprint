-- Report B: "Top Listeners This Month"
-- Problem 1 (SARGability): WHERE DATE(p.played_at) BETWEEN ... wraps the
-- indexed column in a function. idx_plays_played_at stores played_at, not
-- DATE(played_at), so the planner cannot use it and reads all ~3 million
-- plays with a Seq Scan.
-- Problem 2 (scattered rows): December is about 123,000 plays (4% of the
-- table), and because played_at values are random, those rows sit on almost
-- every page of plays. The rewrite alone switches to a Bitmap Heap Scan that
-- still visits nearly the whole table, so it barely helps.
-- Fix: rewrite the filter as a half-open range (same rows: every moment from
-- 2025-12-01 00:00 up to, but not including, 2026-01-01 00:00), and replace
-- idx_plays_played_at with a covering version that also carries the two plays
-- columns this query reads. That gives an Index Only Scan with no heap visits.
-- The new index starts with played_at, so it does everything the old one did;
-- keeping both would be an overlapping index.

-- Step 1: SARGable rewrite only (save this plan too, it shows why step 2 is needed)
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.account_id, a.name,
       ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM   accounts a
JOIN   plays p ON p.user_id = a.account_id
WHERE  p.played_at >= '2025-12-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY a.account_id, a.name
ORDER  BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT  20;

-- Step 2: covering index replaces the plain one (run each line on its own, auto-commit on)
CREATE INDEX IF NOT EXISTS idx_plays_played_at_cover
    ON plays (played_at) INCLUDE (user_id, play_duration_seconds);
DROP INDEX IF EXISTS idx_plays_played_at;
VACUUM ANALYZE plays;

-- After plan
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.account_id, a.name,
       ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM   accounts a
JOIN   plays p ON p.user_id = a.account_id
WHERE  p.played_at >= '2025-12-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY a.account_id, a.name
ORDER  BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT  20;
