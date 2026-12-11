-- Bonus Report C: "Your Recent Listening"
-- Problem: with only idx_plays_played_at, PostgreSQL walks every listener's
-- plays newest first and throws away the ones that are not user 1 (about
-- 7,000 rows removed by filter) until it has found 50.
-- Fix: no new index. idx_plays_user_played_track (user_id, played_at, track_id),
-- created for Report A, already holds every plays column this query needs.
-- PostgreSQL jumps to user_id = 1, walks played_at backward (Index Only Scan
-- Backward), stops after 50 rows, and needs no Sort node.
-- Reusing one index for two reports also keeps write cost down on plays.

EXPLAIN (ANALYZE, BUFFERS)
SELECT p.played_at, s.title
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
ORDER  BY p.played_at DESC
LIMIT  50;
