-- EMS BOX QR scan counter
-- Adds ONE table and three views. Touches nothing else in the project.
-- The public link page may only INSERT rows; it can never read, change or delete them.

create table if not exists public.qr_events (
  id         bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  event      text not null check (event ~ '^(scan|tap:[a-z0-9-]{1,30})$'),
  device     text check (device in ('iphone', 'android', 'other')),
  lang       text check (char_length(lang) <= 10)
);
comment on table public.qr_events is 'One row per QR scan or button tap on the EMS BOX link page (fastfitos.github.io/EmsBox-QR-Scanner).';

alter table public.qr_events enable row level security;

-- Public page: insert only
revoke all on public.qr_events from anon, authenticated;
grant insert (event, device, lang) on public.qr_events to anon;
drop policy if exists "link page can add events" on public.qr_events;
create policy "link page can add events" on public.qr_events
  for insert to anon with check (true);

-- Summary views (Saudi time). Readable only in your dashboard, not by the public.
create or replace view public.qr_stats with (security_invoker = true) as
select
  count(*) filter (where event = 'scan')                                                                          as scans_all_time,
  count(*) filter (where event = 'scan' and (created_at at time zone 'Asia/Riyadh')::date = (now() at time zone 'Asia/Riyadh')::date) as scans_today,
  count(*) filter (where event = 'scan' and created_at >= now() - interval '7 days')                             as scans_last_7_days,
  count(*) filter (where event = 'scan' and date_trunc('month', created_at at time zone 'Asia/Riyadh') = date_trunc('month', now() at time zone 'Asia/Riyadh')) as scans_this_month,
  count(*) filter (where event like 'tap:%')                                                                     as taps_all_time,
  max(created_at) filter (where event = 'scan')                                                                  as last_scan_at
from public.qr_events;

create or replace view public.qr_taps with (security_invoker = true) as
select replace(event, 'tap:', '') as button, count(*) as taps, max(created_at) as last_tap_at
from public.qr_events
where event like 'tap:%'
group by 1
order by taps desc;

create or replace view public.qr_daily with (security_invoker = true) as
select (created_at at time zone 'Asia/Riyadh')::date as day,
       count(*) filter (where event = 'scan')     as scans,
       count(*) filter (where event like 'tap:%') as taps,
       count(*) filter (where event = 'scan' and device = 'iphone')  as iphone_scans,
       count(*) filter (where event = 'scan' and device = 'android') as android_scans
from public.qr_events
group by 1
order by 1 desc;

revoke all on public.qr_stats, public.qr_taps, public.qr_daily from anon, authenticated;

-- ---------------------------------------------------------------------------
-- Saved details (private: readable only in your dashboard)
-- ---------------------------------------------------------------------------

-- The 8 buttons on the link page
create table if not exists public.link_page_buttons (
  position   int primary key,
  track_key  text not null unique,
  label_en   text not null,
  label_ar   text not null,
  url        text not null
);
alter table public.link_page_buttons enable row level security;
revoke all on public.link_page_buttons from anon, authenticated;

insert into public.link_page_buttons (position, track_key, label_en, label_ar, url) values
  (1, 'google-review', 'Review us on Google',   'قيّمنا على جوجل',            'https://g.page/r/Cf-utc51CYRgEB0/review'),
  (2, 'whatsapp',      'Chat with us',          'تواصل معنا عبر واتساب',       'https://wa.me/966551401284'),
  (3, 'instagram',     'Instagram',             'تابعنا على إنستغرام',          'https://www.instagram.com/emsbox.ksa/'),
  (4, 'tiktok',        'TikTok',                'تابعنا على تيك توك',           'https://www.tiktok.com/@emsbox.ksa'),
  (5, 'snapchat',      'Join our community',    'انضم لمجتمعنا على سناب شات',   'https://www.snapchat.com/add/emsbox.ksa'),
  (6, 'app-iphone',    'EMS BOX app – iPhone',  'تطبيق آيفون',                  'https://apps.apple.com/sa/app/ems-box/id6470920418'),
  (7, 'app-android',   'EMS BOX app – Android', 'تطبيق أندرويد',                'https://play.google.com/store/apps/details?id=com.perfectgym.perfectgymgo2.emsbox'),
  (8, 'website',       'EMS BOX website',       'الموقع الإلكتروني',            'https://emsbox.fit')
on conflict (position) do update set track_key = excluded.track_key, label_en = excluded.label_en,
  label_ar = excluded.label_ar, url = excluded.url;

-- Setup notes: where everything lives
create table if not exists public.setup_info (
  key   text primary key,
  value text not null,
  note  text
);
alter table public.setup_info enable row level security;
revoke all on public.setup_info from anon, authenticated;

insert into public.setup_info (key, value, note) values
  ('link_page_url',     'https://fastfitos.github.io/EmsBox-QR-Scanner/',        'What the new QR code opens'),
  ('github_repo',       'https://github.com/FastFitOS/EmsBox-QR-Scanner',        'Edit index.html here to change links'),
  ('qr_png',            'https://fastfitos.github.io/EmsBox-QR-Scanner/qr/emsbox-qr.png', 'Print-ready QR image'),
  ('qr_svg',            'https://fastfitos.github.io/EmsBox-QR-Scanner/qr/emsbox-qr.svg', 'Vector QR for designers'),
  ('old_qrcg_short_url','https://qrco.de/bebibO',                                'Old QR (QR Code Generator) – keep until scans drop'),
  ('old_qrcg_plan',     'Starter (yearly), $60/year, paid until 2027-12-03',     'Cancel before renewal once replaced; saved card expired 07/26'),
  ('old_qrcg_totals',   '2,134 total scans / 1,987 unique (as of 2026-12-09)',  'Created 2023-12-03'),
  ('counter_started',   '2026-12-09',                                            'New Supabase counter start date')
on conflict (key) do update set value = excluded.value, note = excluded.note;
