-- =============================================================================
-- Plarita Initial Supabase Schema
-- Covers: Profiles, Run Sessions, Challenges, Rewards & PlaCoins,
--         Leaderboard RPC, Storage Buckets, Triggers, and Row Level Security.
-- =============================================================================

create extension if not exists pgcrypto;

-- -----------------------------------------------------------------------------
-- 1. Helper Triggers
-- -----------------------------------------------------------------------------
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- -----------------------------------------------------------------------------
-- 2. Profiles (1:1 with auth.users)
-- -----------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'Plarita Runner',
  avatar_url text,
  weekly_goal_km integer not null default 25 check (weekly_goal_km between 5 and 150),
  placoins integer not null default 0 check (placoins >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Prevent direct client-side tampering with placoins balance.
create or replace function public.protect_profile_placoins()
returns trigger
language plpgsql
as $$
begin
  if new.placoins is distinct from old.placoins
     and coalesce(current_setting('plarita.allow_coin_mutation', true), '') <> 'true'
     and auth.role() = 'authenticated' then
    raise exception 'placoins balance can only be modified by server RPCs or triggers';
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_protect_placoins on public.profiles;
create trigger profiles_protect_placoins
  before update on public.profiles
  for each row execute function public.protect_profile_placoins();

-- Auto-create profile row when a user signs up via Email or Google OAuth.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_display_name text;
  v_avatar_url text;
begin
  v_display_name := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'full_name'), ''),
    nullif(trim(new.raw_user_meta_data ->> 'name'), ''),
    nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''),
    nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
    'Plarita Runner'
  );

  v_avatar_url := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'avatar_url'), ''),
    nullif(trim(new.raw_user_meta_data ->> 'picture'), '')
  );

  insert into public.profiles (id, display_name, avatar_url)
  values (new.id, v_display_name, v_avatar_url)
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- -----------------------------------------------------------------------------
-- 3. Run Sessions (Outdoor GPS & Indoor Treadmill)
-- -----------------------------------------------------------------------------
create table if not exists public.run_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  activity_type text not null default 'Running'
    check (activity_type in ('Running', 'Walking', 'Cycling', 'Treadmill')),
  is_indoor boolean not null default false,
  started_at timestamptz not null default now(),
  distance_km double precision not null default 0 check (distance_km >= 0),
  duration_sec integer not null default 0 check (duration_sec >= 0),
  calories integer not null default 0 check (calories >= 0),
  elevation_gain_m integer not null default 0 check (elevation_gain_m >= 0),
  steps integer not null default 0 check (steps >= 0),
  route_points jsonb not null default '[]'::jsonb,
  photo_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists run_sessions_user_started_idx
  on public.run_sessions (user_id, started_at desc);

create index if not exists run_sessions_started_idx
  on public.run_sessions (started_at desc);

drop trigger if exists run_sessions_set_updated_at on public.run_sessions;
create trigger run_sessions_set_updated_at
  before update on public.run_sessions
  for each row execute function public.set_updated_at();

-- -----------------------------------------------------------------------------
-- 4. Challenges & User Challenge Progress
-- -----------------------------------------------------------------------------
create table if not exists public.challenges (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  category text not null check (category in ('On-Route', 'Virtual', 'Walking')),
  featured_badge text not null,
  title text not null,
  subtitle text not null,
  target_km double precision not null check (target_km > 0),
  reward_coins integer not null default 0 check (reward_coins >= 0),
  starts_at timestamptz not null default now(),
  ends_at timestamptz not null,
  location_label text,
  image_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists challenges_set_updated_at on public.challenges;
create trigger challenges_set_updated_at
  before update on public.challenges
  for each row execute function public.set_updated_at();

create table if not exists public.user_challenges (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  challenge_id uuid not null references public.challenges(id) on delete cascade,
  progress_km double precision not null default 0 check (progress_km >= 0),
  status text not null default 'active' check (status in ('active', 'completed')),
  joined_at timestamptz not null default now(),
  completed_at timestamptz,
  updated_at timestamptz not null default now(),
  unique (user_id, challenge_id)
);

create index if not exists user_challenges_user_status_idx
  on public.user_challenges (user_id, status);

drop trigger if exists user_challenges_set_updated_at on public.user_challenges;
create trigger user_challenges_set_updated_at
  before update on public.user_challenges
  for each row execute function public.set_updated_at();

-- -----------------------------------------------------------------------------
-- 5. Rewards, Redemptions & PlaCoins Ledger
-- -----------------------------------------------------------------------------
create table if not exists public.rewards (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  category text not null,
  merchant text not null,
  title text not null,
  cost_coins integer not null check (cost_coins > 0),
  image_url text,
  stock integer check (stock is null or stock >= 0),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

drop trigger if exists rewards_set_updated_at on public.rewards;
create trigger rewards_set_updated_at
  before update on public.rewards
  for each row execute function public.set_updated_at();

create table if not exists public.reward_redemptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  reward_id uuid not null references public.rewards(id) on delete restrict,
  voucher_code text not null unique,
  cost_coins integer not null check (cost_coins > 0),
  redeemed_at timestamptz not null default now()
);

create index if not exists reward_redemptions_user_idx
  on public.reward_redemptions (user_id, redeemed_at desc);

create table if not exists public.coin_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  title text not null,
  delta integer not null,
  source_type text not null check (source_type in ('challenge', 'run', 'streak', 'redeem', 'bonus')),
  reference_id uuid,
  created_at timestamptz not null default now()
);

create index if not exists coin_transactions_user_idx
  on public.coin_transactions (user_id, created_at desc);

-- -----------------------------------------------------------------------------
-- 6. Automatic Challenge Progress & PlaCoins Award on New Run
-- -----------------------------------------------------------------------------
create or replace function public.sync_challenge_progress_on_run()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row record;
  v_next_progress double precision;
begin
  if new.distance_km <= 0 then
    return new;
  end if;

  for v_row in
    select
      uc.id as user_challenge_id,
      uc.progress_km,
      c.id as challenge_id,
      c.title,
      c.category,
      c.target_km,
      c.reward_coins
    from public.user_challenges uc
    join public.challenges c on c.id = uc.challenge_id
    where uc.user_id = new.user_id
      and uc.status = 'active'
      and c.is_active = true
      and c.ends_at >= now()
      and (
        (c.category = 'Walking' and new.activity_type = 'Walking')
        or (c.category in ('On-Route', 'Virtual') and new.activity_type in ('Running', 'Treadmill', 'Walking'))
      )
  loop
    v_next_progress := v_row.progress_km + new.distance_km;

    if v_next_progress >= v_row.target_km then
      update public.user_challenges
      set progress_km = v_row.target_km,
          status = 'completed',
          completed_at = now()
      where id = v_row.user_challenge_id;

      if v_row.reward_coins > 0 then
        perform set_config('plarita.allow_coin_mutation', 'true', true);

        update public.profiles
        set placoins = placoins + v_row.reward_coins
        where id = new.user_id;

        insert into public.coin_transactions (user_id, title, delta, source_type, reference_id)
        values (new.user_id, v_row.title, v_row.reward_coins, 'challenge', v_row.challenge_id);
      end if;
    else
      update public.user_challenges
      set progress_km = v_next_progress
      where id = v_row.user_challenge_id;
    end if;
  end loop;

  return new;
end;
$$;

drop trigger if exists run_sessions_sync_challenges on public.run_sessions;
create trigger run_sessions_sync_challenges
  after insert on public.run_sessions
  for each row execute function public.sync_challenge_progress_on_run();

-- -----------------------------------------------------------------------------
-- 7. RPC Functions (Join Challenge, Redeem Reward, Leaderboard)
-- -----------------------------------------------------------------------------
create or replace function public.join_challenge(p_challenge_id uuid)
returns public.user_challenges
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_result public.user_challenges;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  if not exists (
    select 1 from public.challenges
    where id = p_challenge_id and is_active = true
  ) then
    raise exception 'Challenge not found or inactive';
  end if;

  insert into public.user_challenges (user_id, challenge_id)
  values (v_uid, p_challenge_id)
  on conflict (user_id, challenge_id) do update
    set updated_at = now()
  returning * into v_result;

  return v_result;
end;
$$;

create or replace function public.redeem_reward(p_reward_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_reward public.rewards;
  v_balance integer;
  v_voucher_code text;
  v_redemption_id uuid;
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_reward
  from public.rewards
  where id = p_reward_id and is_active = true
  for update;

  if not found then
    raise exception 'Reward is unavailable';
  end if;

  if v_reward.stock is not null and v_reward.stock <= 0 then
    raise exception 'Reward is out of stock';
  end if;

  select placoins into v_balance
  from public.profiles
  where id = v_uid
  for update;

  if not found then
    raise exception 'User profile not found';
  end if;

  if v_balance < v_reward.cost_coins then
    raise exception 'Insufficient PlaCoins balance';
  end if;

  perform set_config('plarita.allow_coin_mutation', 'true', true);

  update public.profiles
  set placoins = placoins - v_reward.cost_coins
  where id = v_uid
  returning placoins into v_balance;

  if v_reward.stock is not null then
    update public.rewards
    set stock = stock - 1
    where id = v_reward.id;
  end if;

  v_voucher_code := 'PLR-' || upper(substr(encode(gen_random_bytes(5), 'hex'), 1, 8));

  insert into public.reward_redemptions (user_id, reward_id, voucher_code, cost_coins)
  values (v_uid, v_reward.id, v_voucher_code, v_reward.cost_coins)
  returning id into v_redemption_id;

  insert into public.coin_transactions (user_id, title, delta, source_type, reference_id)
  values (v_uid, 'Redeem: ' || v_reward.title, -v_reward.cost_coins, 'redeem', v_redemption_id);

  return jsonb_build_object(
    'redemption_id', v_redemption_id,
    'voucher_code', v_voucher_code,
    'remaining_coins', v_balance,
    'reward_title', v_reward.title
  );
end;
$$;

create or replace function public.get_leaderboard(
  p_period text default 'this_week',
  p_limit integer default 50
)
returns table (
  rank bigint,
  user_id uuid,
  display_name text,
  avatar_url text,
  distance_km double precision,
  total_runners bigint,
  is_current_user boolean
)
language sql
stable
security definer
set search_path = public
as $$
  with window_start as (
    select case p_period
      when 'this_week' then date_trunc('week', now())
      when 'this_month' then date_trunc('month', now())
      else '-infinity'::timestamptz
    end as since_ts
  ),
  totals as (
    select
      p.id as user_id,
      p.display_name,
      p.avatar_url,
      round(coalesce(sum(r.distance_km), 0)::numeric, 2)::double precision as distance_km
    from public.profiles p
    join public.run_sessions r
      on r.user_id = p.id
     and r.started_at >= (select since_ts from window_start)
    group by p.id, p.display_name, p.avatar_url
    having coalesce(sum(r.distance_km), 0) > 0
  ),
  ranked as (
    select
      row_number() over (order by t.distance_km desc, t.display_name asc) as rank,
      t.user_id,
      t.display_name,
      t.avatar_url,
      t.distance_km,
      count(*) over () as total_runners,
      (t.user_id = auth.uid()) as is_current_user
    from totals t
  )
  select
    ranked.rank,
    ranked.user_id,
    ranked.display_name,
    ranked.avatar_url,
    ranked.distance_km,
    ranked.total_runners,
    ranked.is_current_user
  from ranked
  order by ranked.rank asc
  limit greatest(1, least(coalesce(p_limit, 50), 200));
$$;

grant execute on function public.join_challenge(uuid) to authenticated;
grant execute on function public.redeem_reward(uuid) to authenticated;
grant execute on function public.get_leaderboard(text, integer) to authenticated, anon;

-- -----------------------------------------------------------------------------
-- 8. Row Level Security (RLS)
-- -----------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.run_sessions enable row level security;
alter table public.challenges enable row level security;
alter table public.user_challenges enable row level security;
alter table public.rewards enable row level security;
alter table public.reward_redemptions enable row level security;
alter table public.coin_transactions enable row level security;

-- Profiles
drop policy if exists "Users can view own profile" on public.profiles;
create policy "Users can view own profile"
  on public.profiles for select
  using (auth.uid() = id);

drop policy if exists "Users can insert own profile" on public.profiles;
create policy "Users can insert own profile"
  on public.profiles for insert
  with check (auth.uid() = id);

drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile"
  on public.profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Run Sessions
drop policy if exists "Users can view own run sessions" on public.run_sessions;
create policy "Users can view own run sessions"
  on public.run_sessions for select
  using (auth.uid() = user_id);

drop policy if exists "Users can insert own run sessions" on public.run_sessions;
create policy "Users can insert own run sessions"
  on public.run_sessions for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users can update own run sessions" on public.run_sessions;
create policy "Users can update own run sessions"
  on public.run_sessions for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users can delete own run sessions" on public.run_sessions;
create policy "Users can delete own run sessions"
  on public.run_sessions for delete
  using (auth.uid() = user_id);

-- Challenges (public catalog read-only)
drop policy if exists "Anyone can read active challenges" on public.challenges;
create policy "Anyone can read active challenges"
  on public.challenges for select
  using (is_active = true);

-- User Challenges
drop policy if exists "Users can view own challenge progress" on public.user_challenges;
create policy "Users can view own challenge progress"
  on public.user_challenges for select
  using (auth.uid() = user_id);

drop policy if exists "Users can join challenges" on public.user_challenges;
create policy "Users can join challenges"
  on public.user_challenges for insert
  with check (auth.uid() = user_id);

drop policy if exists "Users can update own challenge progress" on public.user_challenges;
create policy "Users can update own challenge progress"
  on public.user_challenges for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Rewards (public catalog read-only)
drop policy if exists "Anyone can read active rewards" on public.rewards;
create policy "Anyone can read active rewards"
  on public.rewards for select
  using (is_active = true);

-- Reward Redemptions (read own only; inserts happen via redeem_reward RPC)
drop policy if exists "Users can view own redemptions" on public.reward_redemptions;
create policy "Users can view own redemptions"
  on public.reward_redemptions for select
  using (auth.uid() = user_id);

-- Coin Transactions (read own only; inserts happen via RPC/triggers)
drop policy if exists "Users can view own coin transactions" on public.coin_transactions;
create policy "Users can view own coin transactions"
  on public.coin_transactions for select
  using (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- 9. Storage Buckets & Policies
-- -----------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values
  ('avatars', 'avatars', true),
  ('activity-photos', 'activity-photos', true)
on conflict (id) do nothing;

drop policy if exists "Public read avatars" on storage.objects;
create policy "Public read avatars"
  on storage.objects for select
  using (bucket_id = 'avatars');

drop policy if exists "Users upload own avatar" on storage.objects;
create policy "Users upload own avatar"
  on storage.objects for insert
  with check (
    bucket_id = 'avatars'
    and auth.uid()::text = (storage.foldername(name))[1]
  );

drop policy if exists "Users update own avatar" on storage.objects;
create policy "Users update own avatar"
  on storage.objects for update
  using (
    bucket_id = 'avatars'
    and auth.uid()::text = (storage.foldername(name))[1]
  );

drop policy if exists "Users delete own avatar" on storage.objects;
create policy "Users delete own avatar"
  on storage.objects for delete
  using (
    bucket_id = 'avatars'
    and auth.uid()::text = (storage.foldername(name))[1]
  );

drop policy if exists "Public read activity photos" on storage.objects;
create policy "Public read activity photos"
  on storage.objects for select
  using (bucket_id = 'activity-photos');

drop policy if exists "Users upload own activity photo" on storage.objects;
create policy "Users upload own activity photo"
  on storage.objects for insert
  with check (
    bucket_id = 'activity-photos'
    and auth.uid()::text = (storage.foldername(name))[1]
  );

drop policy if exists "Users update own activity photo" on storage.objects;
create policy "Users update own activity photo"
  on storage.objects for update
  using (
    bucket_id = 'activity-photos'
    and auth.uid()::text = (storage.foldername(name))[1]
  );

drop policy if exists "Users delete own activity photo" on storage.objects;
create policy "Users delete own activity photo"
  on storage.objects for delete
  using (
    bucket_id = 'activity-photos'
    and auth.uid()::text = (storage.foldername(name))[1]
  );
