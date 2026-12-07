-- =============================================================================
-- Plarita Seed Data (Idempotent)
-- Safe to run multiple times in Supabase SQL Editor or via `supabase db reset`.
-- =============================================================================

insert into public.challenges (
  slug, category, featured_badge, title, subtitle,
  target_km, reward_coins, starts_at, ends_at, location_label, image_url
)
values
  (
    'kota-lama-heritage-5k',
    'On-Route',
    'On-Location',
    'Kota Lama Heritage 5K',
    'Complete a 5 km morning run in Kota Lama.',
    5.0,
    5000,
    now() - interval '2 days',
    now() + interval '14 days',
    'Kota Lama, Semarang',
    null
  ),
  (
    'simpang-lima-loop-5k',
    'On-Route',
    'On-Location',
    'Simpang Lima Loop 5K',
    'Complete a 5 km morning run in Simpang Lima.',
    5.0,
    5000,
    now() - interval '1 day',
    now() + interval '21 days',
    'Simpang Lima, Semarang',
    null
  ),
  (
    'semarang-virtual-10k',
    'Virtual',
    'Virtual',
    'Semarang Virtual 10K',
    'Run 10 km anywhere, anytime this month.',
    10.0,
    5000,
    now() - interval '3 days',
    now() + interval '30 days',
    null,
    null
  ),
  (
    'tugu-muda-evening-walk-3k',
    'Walking',
    'Walking',
    'Tugu Muda Evening Walk 3K',
    'Take a relaxing 3 km evening walk around Tugu Muda.',
    3.0,
    2500,
    now() - interval '1 day',
    now() + interval '10 days',
    'Tugu Muda, Semarang',
    null
  )
on conflict (slug) do nothing;

insert into public.rewards (
  slug, category, merchant, title, cost_coins, stock
)
values
  (
    'mie-gacoan-udang-keju',
    'Food & Beverage',
    'Mie Gacoan',
    'Mie Gacoan - Free Udang Keju',
    4000,
    100
  ),
  (
    'kopi-kenangan-35-off',
    'Food & Beverage',
    'Kopi Kenangan',
    'Kopi Kenangan - 35% Off',
    4000,
    100
  ),
  (
    'plarita-running-cap',
    'Fashion',
    'Plarita Merch',
    'Plarita Dry-Fit Running Cap',
    7500,
    30
  )
on conflict (slug) do nothing;
