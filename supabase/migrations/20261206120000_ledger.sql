-- Pocket Ledger: the tables the app syncs, with row-level security.
--
-- Each table mirrors a table of the app's local database (see
-- lib/core/database/tables.dart) plus two server columns:
--
--   user_id  the owner; set from the signed-in user, never from the client.
--   seq      a number from one shared sequence, set on every insert and
--            update. A device pulls "everything after the last seq it saw",
--            which, unlike a timestamp, never skips a row because of clock
--            differences between devices.
--
-- updated_at is the device's time of the change (ms since the epoch, UTC).
-- Conflicts are resolved by last writer wins on updated_at, here on the
-- server: an older version never replaces a newer one. Deletes are
-- tombstones (deleted_at), so nothing is ever deleted through the API.

create sequence public.ledger_seq;

-- Shared columns and checks, repeated per table because Postgres has no
-- table inheritance that works well with row-level security.

create table public.accounts (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 40),
  type text not null check (type in ('cash', 'card')),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  opening_balance_minor bigint not null,
  archived boolean not null default false,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  seq bigint not null
);

create table public.categories (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (char_length(name) between 1 and 30),
  kind text not null check (kind in ('expense', 'income')),
  icon text not null,
  color_index integer not null check (color_index >= 0),
  archived boolean not null default false,
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  seq bigint not null
);

create table public.transactions (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  account_id uuid not null,
  category_id uuid,
  kind text not null check (kind in ('expense', 'income')),
  amount_minor bigint not null check (amount_minor > 0),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  date integer not null check (date between 19000101 and 29991231),
  note text not null default '' check (char_length(note) <= 200),
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  seq bigint not null
);

create table public.budget_limits (
  id uuid primary key,
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  category_id uuid not null,
  month integer not null check (month between 190001 and 299912),
  limit_minor bigint not null check (limit_minor > 0),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  created_at bigint not null,
  updated_at bigint not null,
  deleted_at bigint,
  seq bigint not null
);

-- Pulls read "my rows after seq N, in seq order".
create index accounts_user_seq on public.accounts (user_id, seq);
create index categories_user_seq on public.categories (user_id, seq);
create index transactions_user_seq on public.transactions (user_id, seq);
create index budget_limits_user_seq on public.budget_limits (user_id, seq);

-- Before every insert and update:
-- - the owner is the signed-in user; a row cannot be given to someone else;
-- - an update with an older updated_at than the stored row is skipped
--   (last writer wins), so a slow device cannot overwrite a newer change;
-- - the row gets a new seq, so other devices pull it.
create function public.ledger_before_write() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' then
    if new.user_id is distinct from old.user_id then
      raise exception 'user_id cannot change' using errcode = '42501';
    end if;
    if new.updated_at < old.updated_at then
      return null;
    end if;
  end if;
  new.seq := nextval('public.ledger_seq');
  return new;
end;
$$;

create trigger accounts_before_write before insert or update on public.accounts
  for each row execute function public.ledger_before_write();
create trigger categories_before_write before insert or update on public.categories
  for each row execute function public.ledger_before_write();
create trigger transactions_before_write before insert or update on public.transactions
  for each row execute function public.ledger_before_write();
create trigger budget_limits_before_write before insert or update on public.budget_limits
  for each row execute function public.ledger_before_write();

-- Row-level security: a signed-in user sees and writes only their own
-- rows. There is no delete policy; deletes are tombstones.
alter table public.accounts enable row level security;
alter table public.categories enable row level security;
alter table public.transactions enable row level security;
alter table public.budget_limits enable row level security;

create policy "own rows: read" on public.accounts
  for select to authenticated using (user_id = (select auth.uid()));
create policy "own rows: insert" on public.accounts
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "own rows: update" on public.accounts
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "own rows: read" on public.categories
  for select to authenticated using (user_id = (select auth.uid()));
create policy "own rows: insert" on public.categories
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "own rows: update" on public.categories
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "own rows: read" on public.transactions
  for select to authenticated using (user_id = (select auth.uid()));
create policy "own rows: insert" on public.transactions
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "own rows: update" on public.transactions
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "own rows: read" on public.budget_limits
  for select to authenticated using (user_id = (select auth.uid()));
create policy "own rows: insert" on public.budget_limits
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "own rows: update" on public.budget_limits
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- The anon role gets nothing; authenticated users get no delete.
revoke all on public.accounts, public.categories, public.transactions,
  public.budget_limits from anon;
revoke delete, truncate on public.accounts, public.categories,
  public.transactions, public.budget_limits from authenticated;
revoke all on sequence public.ledger_seq from anon;
