# EMS BOX – QR link page

The page customers see when they scan the EMS BOX QR code: Google review, WhatsApp, Instagram, TikTok, Snapchat, the apps and the website.

Live at: https://fastfitos.github.io/EmsBox-QR-Scanner/

To change a link, edit `index.html` and commit. The printed QR code stays the same.

## The QR code

- `qr/emsbox-qr.png`: print-ready, 2400 px at 300 dpi
- `qr/emsbox-qr.svg`: vector, for designers and large prints

It points to https://fastfitos.github.io/EmsBox-QR-Scanner/ and never expires.
To redraw it (Windows PowerShell): `tools/make-qr.ps1`

## Scan counter (Supabase)

Every visit (= QR scan) and every button tap is saved as a row in the Supabase project
**emsbox-qr-scanner** (FastFitOS org), table `qr_events`.

- Totals: view `qr_stats` · per button: `qr_taps` · per day: `qr_daily` · old + new by month: `all_scans_by_month`
- Old QR history (QR Code Generator, Dec 2023 – Dec 2026): tables `qrcg_monthly`, `qrcg_countries`, `qrcg_cities`, `qrcg_devices`
- The key in `index.html` is the *publishable* key. It can only add rows; it cannot read, change or delete anything.
- Database setup: `supabase/setup.sql`, `supabase/qrcg_history.sql`
