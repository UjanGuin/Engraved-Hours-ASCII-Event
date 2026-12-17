-- One read from the public GitHub releases API per refresh (latest 100 releases).
with response as materialized (
  select status, content::jsonb as body from eh_private.http(('GET', 'https://api.github.com/repos/UjanGuin/Engraved-Hours-ASCII-Event/releases?per_page=100', array[eh_private.http_header('User-Agent','Engraved-Hours-Report')], null, null)::eh_private.http_request)
), downloads as (
  select r->>'tag_name' as version, r->>'published_at' as published,
         sum((a->>'download_count')::bigint) filter (where a->>'name'='EngravedHours-Setup.exe') as installer,
         sum((a->>'download_count')::bigint) filter (where a->>'name'='EngravedHours-Windows-x64.zip') as zip
  from response, lateral jsonb_array_elements(case when status=200 then body else '[]'::jsonb end) r,
       lateral jsonb_array_elements(r->'assets') a
  group by 1,2
)
select coalesce(version,'Total') as release, sum(installer) as installers, sum(zip) as portable,
       sum(coalesce(installer,0) + coalesce(zip,0)) as downloads,
       (select status from response) as github_status
from downloads
group by rollup(version)
order by grouping(version) desc, max(published) desc;
