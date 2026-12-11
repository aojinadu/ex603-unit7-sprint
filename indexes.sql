-- Every index kept on plays for the Year in Music reports.
-- Check for overlaps first:
--   SELECT indexname, indexdef FROM pg_indexes WHERE tablename = 'plays';
-- If an index on (user_id) alone exists from Unit 4, drop it: the composite
-- below has user_id as its leading column, so it answers the same lookups.
-- idx_plays_played_at from the starting script is dropped: the covering index
-- below starts with played_at and replaces it.

-- Equality column first, range column second, join column last: serves
-- Report A (one listener, one year) and Report C (one listener, newest first)
-- as index-only scans.
CREATE INDEX IF NOT EXISTS idx_plays_user_played_track
    ON plays (user_id, played_at, track_id);

-- Range on played_at, carrying the two columns Report B sums and joins on, so
-- a month of plays is read from the index without visiting the table.
CREATE INDEX IF NOT EXISTS idx_plays_played_at_cover
    ON plays (played_at) INCLUDE (user_id, play_duration_seconds);
