-- Report A: "Your Top Songs This Year"
-- Problem: plays has no index that starts with user_id, so PostgreSQL has to
-- read the whole plays table (or every 2025 row through idx_plays_played_at)
-- and then throw away everything that is not user 1.
-- Fix: a composite B-tree index with the equality column first (user_id),
-- the range column second (played_at), and track_id last so the join column
-- comes straight from the index (index-only scan, no heap visits).
-- The query itself was already SARGable, so it does not change.

CREATE INDEX IF NOT EXISTS idx_plays_user_played_track
    ON plays (user_id, played_at, track_id);

-- VACUUM sets the visibility map so an Index Only Scan can skip the heap.
-- ANALYZE alone does not do that after a bulk load.
VACUUM ANALYZE plays;

EXPLAIN (ANALYZE, BUFFERS)
SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
  AND  p.played_at >= '2025-01-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY s.song_id, s.title
ORDER  BY play_count DESC, s.song_id ASC
LIMIT  20;
