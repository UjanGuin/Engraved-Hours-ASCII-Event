-- Run as the project owner in the Supabase SQL editor.
select coalesce(day_utc::text, 'All time') as period_utc,
       coalesce(sum(first_plays), 0) as estimated_players,
       coalesce(sum(sessions), 0) as play_sessions
from eh_private.plays
group by rollup(day_utc)
order by day_utc desc nulls first;
