-- Scan history of the OLD QR code (QR Code Generator, qrco.de/bebibO), Dec 2023 – Dec 9 2026.
-- Copied from the QRCG insights page on 2026-12-09. Monthly totals add up to 2,134 total / 1,987 unique.
-- Private tables: readable only in the Supabase dashboard.

create table if not exists public.qrcg_monthly (
  month         date primary key,
  total_scans   int not null,
  unique_scans  int not null
);
create table if not exists public.qrcg_countries (
  country text primary key,
  scans   int not null
);
create table if not exists public.qrcg_cities (
  city  text primary key,
  scans int not null
);
create table if not exists public.qrcg_devices (
  operating_system text primary key,
  percent_of_scans numeric(5,2) not null
);
alter table public.qrcg_monthly   enable row level security;
alter table public.qrcg_countries enable row level security;
alter table public.qrcg_cities    enable row level security;
alter table public.qrcg_devices   enable row level security;
revoke all on public.qrcg_monthly, public.qrcg_countries, public.qrcg_cities, public.qrcg_devices from anon, authenticated;

insert into public.qrcg_monthly (month, total_scans, unique_scans) values
  ('2023-12-01', 77, 67), ('2024-01-01', 138, 109), ('2024-02-01', 124, 113), ('2024-03-01', 113, 103),
  ('2024-04-01', 61, 58), ('2024-05-01', 188, 180), ('2024-06-01', 113, 111), ('2024-07-01', 121, 115),
  ('2024-08-01', 90, 85), ('2024-09-01', 99, 89), ('2024-10-01', 71, 61), ('2024-11-01', 64, 60),
  ('2024-12-01', 62, 58), ('2025-01-01', 168, 159), ('2025-02-01', 144, 142), ('2025-03-01', 91, 90),
  ('2025-04-01', 56, 52), ('2025-05-01', 64, 58), ('2025-06-01', 28, 27), ('2025-07-01', 38, 38),
  ('2025-08-01', 44, 42), ('2025-09-01', 30, 28), ('2025-10-01', 39, 35), ('2025-11-01', 8, 8),
  ('2025-12-01', 11, 11), ('2026-01-01', 4, 4), ('2026-02-01', 19, 19), ('2026-03-01', 9, 9),
  ('2026-04-01', 10, 9), ('2026-05-01', 14, 13), ('2026-06-01', 2, 2), ('2026-07-01', 4, 4),
  ('2026-08-01', 0, 0), ('2026-09-01', 0, 0), ('2026-10-01', 0, 0), ('2026-11-01', 11, 11),
  ('2026-12-01', 19, 17)
on conflict (month) do update set total_scans = excluded.total_scans, unique_scans = excluded.unique_scans;

insert into public.qrcg_countries (country, scans) values
  ('Saudi Arabia', 1614), ('Ireland', 491), ('United States', 12), ('United Kingdom', 4), ('Germany', 2),
  ('France', 2), ('Romania', 1), ('Sweden', 1), ('Canada', 1), ('India', 1), ('Italy', 1), ('Argentina', 1),
  ('Netherlands', 1), ('Switzerland', 1), ('Egypt', 1)
on conflict (country) do update set scans = excluded.scans;

insert into public.qrcg_cities (city, scans) values
  ('Riyadh', 1328), ('Dublin', 491), ('Riyadh (Al Olaya)', 56), ('Dammam', 51), ('Buraidah', 33),
  ('Riyadh (Umm Al Hamam Al Sharqi)', 23), ('Al Kharj', 14), ('Jeddah', 13), ('Ad Dir‘īyah', 10), ('Onizah', 7),
  ('Ha''il', 6), ('Sterling', 6), ('shokhaibٍ', 5), ('Al Bukayrīyah', 5), ('Afif', 4), ('Ad Dawādimī', 4),
  ('Al Majma''ah', 4), ('Ar Rass', 4), ('Az Zulfī', 3), ('Marāt', 3), ('Tabuk', 3), ('London', 3),
  ('Riyadh (Al Mursalat)', 3), ('al Haql', 3), ('Hofuf', 2), ('Khobar (Qurtoba)', 2), ('Al Muwayh', 2),
  ('Abqaiq', 2), ('Al Mithnab', 2), ('Ashburn', 2), ('Riyadh (Gharnāţah)', 2), ('Ţubarjal', 2), ('Paris', 2),
  ('Ad Dilam', 2), ('Makkah al Mukarramah', 2), ('Frankfurt am Main', 2), ('Riyadh (Al Raed)', 2),
  ('Oberengstringen', 1), ('At Tūbī', 1), ('Al Qaţīf', 1), ('Mountain View', 1), ('Medina', 1), ('Giza', 1),
  ('Buzău', 1), ('Unaizah', 1), ('Al Arţāwīyah', 1), ('Wadi ad-Dawasir', 1), ('Boston', 1), ('Rumāḩ', 1),
  ('Tumayr', 1), ('Los Angeles', 1), ('Al Awjām', 1), ('Amsterdam', 1), ('Stockholm', 1), ('Kansas City', 1),
  ('Dymchurch', 1), ('Raḩīmah', 1), ('Jubail', 1), ('Buenos Aires', 1), ('Beauharnois', 1), ('Al Fuwayliq', 1),
  ('Milan', 1), ('Mumbai (Rajan Pada)', 1)
on conflict (city) do update set scans = excluded.scans;

insert into public.qrcg_devices (operating_system, percent_of_scans) values
  ('iOS', 73.90), ('AndroidOS', 9.84), ('OS X', 1.73), ('Windows', 1.31), ('Linux', 0.05)
on conflict (operating_system) do update set percent_of_scans = excluded.percent_of_scans;

-- One view combining old (QRCG) and new (Supabase) scans per month
create or replace view public.all_scans_by_month with (security_invoker = true) as
select month, sum(total_scans)::int as scans, string_agg(distinct source, ' + ') as source
from (
  select month, total_scans, 'old QR (QRCG)' as source from public.qrcg_monthly
  union all
  select date_trunc('month', created_at at time zone 'Asia/Riyadh')::date, 1, 'new QR' from public.qr_events where event = 'scan'
) s
group by month
order by month desc;
revoke all on public.all_scans_by_month from anon, authenticated;
