begin;

create schema if not exists eh_private;
revoke all on schema eh_private from public, anon, authenticated;

create table if not exists eh_private.plays (
  day_utc date primary key,
  first_plays bigint not null default 0,
  sessions bigint not null default 0
);
alter table eh_private.plays enable row level security;
revoke all on eh_private.plays from public, anon, authenticated;

-- One fixed increment per call. No caller-supplied counts, dates or identifiers.
create or replace function public.eh_record_play(first_play boolean)
returns void language sql volatile security definer set search_path = ''
as $$
  insert into eh_private.plays as totals (day_utc, first_plays, sessions)
    values ((now() at time zone 'UTC')::date, case when first_play then 1 else 0 end, 1)
  on conflict (day_utc) do update
    set first_plays = totals.first_plays + excluded.first_plays,
        sessions = totals.sessions + 1;
$$;
revoke all on function public.eh_record_play(boolean) from public, anon, authenticated;
grant execute on function public.eh_record_play(boolean) to anon;
notify pgrst, 'reload schema';
commit;
