// Checks the migrations in ../migrations against Postgres (PGlite, Postgres
// compiled to WebAssembly), with a small stand-in for Supabase's auth schema:
// row-level security, ownership, last-writer-wins and the seq cursor.
//
//   npm ci && npm test
//
// The stand-in models only auth.uid() and the anon and authenticated roles;
// it is not Supabase itself.
import { PGlite } from '@electric-sql/pglite';
import { readFileSync, readdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const dir = fileURLToPath(new URL('../migrations/', import.meta.url));
const migrations = readdirSync(dir).filter((f) => f.endsWith('.sql')).sort()
  .map((f) => readFileSync(dir + f, 'utf8'));

const db = new PGlite();
// Minimal stand-in for Supabase's auth schema and roles.
await db.exec(`
  create role anon nologin; create role authenticated nologin;
  create schema auth;
  create table auth.users (id uuid primary key);
  create function auth.uid() returns uuid language sql stable as
    $$ select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid $$;
  grant usage on schema auth to anon, authenticated;
  grant execute on function auth.uid() to anon, authenticated;
  grant usage on schema public to anon, authenticated;
`);
for (const sql of migrations) await db.exec(sql);
await db.exec(`
  grant select, insert, update, delete on all tables in schema public to anon, authenticated;
  grant usage on sequence public.ledger_seq to authenticated;
  insert into auth.users values ('11111111-1111-1111-1111-111111111111'), ('22222222-2222-2222-2222-222222222222');
`);
// Supabase grants table privileges to these roles by default, and the
// migrations revoke what is not allowed. The grant above came later, so
// apply the revokes again.
for (const sql of migrations) {
  const i = sql.indexOf('-- The anon role gets nothing');
  if (i >= 0) await db.exec(sql.slice(i));
}

const A = '11111111-1111-1111-1111-111111111111', B = '22222222-2222-2222-2222-222222222222';
async function as(user, sql, params) {
  await db.exec(`reset role; select set_config('request.jwt.claim.sub', '${user ?? ''}', false); set role ${user ? 'authenticated' : 'anon'};`);
  return db.query(sql, params);
}
let failures = 0;
async function expect(name, fn) {
  try { const r = await fn(); if (r === false) throw new Error('returned false'); console.log('ok   ', name); }
  catch (e) { failures++; console.log('FAIL ', name, '-', e.message); }
}
async function throws(name, fn) {
  try { await fn(); failures++; console.log('FAIL ', name, '- did not throw'); }
  catch (e) { console.log('ok   ', name, '(', e.message.split('\n')[0], ')'); }
}
const acc = (id, upd, name = 'Card') => [
  `insert into public.accounts (id, name, type, currency, opening_balance_minor, created_at, updated_at)
   values ($1, $2, 'card', 'EUR', 0, 1, $3)
   on conflict (id) do update set name = excluded.name, updated_at = excluded.updated_at`, [id, name, upd]];
const a1 = 'aaaaaaaa-0000-0000-0000-000000000001';

await expect('insert sets owner and seq', async () => {
  await as(A, ...acc(a1, 100));
  const r = await as(A, 'select user_id, seq from public.accounts');
  return r.rows.length === 1 && r.rows[0].user_id === A && Number(r.rows[0].seq) > 0;
});
await expect('other user sees nothing', async () => (await as(B, 'select * from public.accounts')).rows.length === 0);
await expect('anon sees nothing', async () => {
  try { return (await as(null, 'select * from public.accounts')).rows.length === 0; } catch (e) { return /permission/.test(e.message); }
});
await expect('newer update wins and bumps seq', async () => {
  const before = Number((await as(A, 'select seq from public.accounts')).rows[0].seq);
  await as(A, ...acc(a1, 200, 'Newer'));
  const r = (await as(A, 'select name, seq from public.accounts')).rows[0];
  return r.name === 'Newer' && Number(r.seq) > before;
});
await expect('older update is skipped', async () => {
  const before = (await as(A, 'select name, seq from public.accounts')).rows[0];
  await as(A, ...acc(a1, 150, 'Older'));
  const r = (await as(A, 'select name, seq from public.accounts')).rows[0];
  return r.name === 'Newer' && r.seq === before.seq;
});
await throws('other user cannot overwrite by id', () => as(B, ...acc(a1, 999, 'Stolen')));
await expect('row still belongs to A', async () => (await as(A, 'select name from public.accounts')).rows[0].name === 'Newer');
await throws('cannot insert for someone else', () => as(B, `insert into public.accounts (id, user_id, name, type, currency, opening_balance_minor, created_at, updated_at) values ('aaaaaaaa-0000-0000-0000-000000000002', '${A}', 'x', 'card', 'EUR', 0, 1, 1)`));
await throws('cannot give a row away', () => as(A, `update public.accounts set user_id = '${B}', updated_at = 300`));
await throws('cannot delete', () => as(A, 'delete from public.accounts'));
await throws('checks the name length', () => as(A, ...acc('aaaaaaaa-0000-0000-0000-000000000003', 1, 'x'.repeat(41))));
await expect('tombstone syncs like an update', async () => {
  await as(A, `update public.accounts set deleted_at = 400, updated_at = 400 where id = '${a1}'`);
  return (await as(A, 'select deleted_at from public.accounts')).rows[0].deleted_at == 400;
});
await expect('all four tables accept a row', async () => {
  await as(A, `insert into public.categories (id, name, kind, icon, color_index, created_at, updated_at) values ('cccccccc-0000-0000-0000-000000000001', 'Food', 'expense', 'groceries', 0, 1, 1)`);
  await as(A, `insert into public.transactions (id, account_id, category_id, kind, amount_minor, currency, date, created_at, updated_at) values ('dddddddd-0000-0000-0000-000000000001', '${a1}', 'cccccccc-0000-0000-0000-000000000001', 'expense', 500, 'EUR', 20261206, 1, 1)`);
  await as(A, `insert into public.budget_limits (id, category_id, month, limit_minor, currency, created_at, updated_at) values ('eeeeeeee-0000-0000-0000-000000000001', 'cccccccc-0000-0000-0000-000000000001', 202612, 20000, 'EUR', 1, 1)`);
  const r = await as(A, `select seq from public.accounts union all select seq from public.categories union all select seq from public.transactions union all select seq from public.budget_limits`);
  return new Set(r.rows.map((x) => x.seq)).size === 4;
});
await expect('pull after seq returns only newer rows', async () => {
  const max = (await as(A, 'select max(seq) m from public.categories')).rows[0].m;
  await as(A, `update public.categories set name = 'Groceries', updated_at = 2`);
  const r = await as(A, 'select name from public.categories where seq > $1 order by seq', [max]);
  return r.rows.length === 1 && r.rows[0].name === 'Groceries';
});
console.log(failures ? `${failures} FAILED` : 'all passed');
process.exit(failures ? 1 : 0);
