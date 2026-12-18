import { createClient } from '@supabase/supabase-js';
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const env = JSON.parse(readFileSync(join(here, '..', 'env.json'), 'utf8'));
export const config = JSON.parse(readFileSync(join(here, 'accounts.json'), 'utf8'));

export async function login(email) {
  const client = createClient(env.SUPABASE_URL, env.SUPABASE_PUBLISHABLE_KEY, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data, error } = await client.auth.signInWithPassword({
    email,
    password: config.password,
  });
  if (error) throw new Error(`Login ${email} gagal: ${error.message}`);
  return { client, uid: data.user.id, email };
}

export async function wallet(user) {
  const { data, error } = await user.client
    .from('wallets')
    .select('balance, held')
    .eq('user_id', user.uid)
    .single();
  if (error) throw new Error(`Baca saldo ${user.email}: ${error.message}`);
  return { balance: Number(data.balance), held: Number(data.held) };
}

export async function pickBuilding(client) {
  const { data, error } = await client
    .from('buildings')
    .select('id, name, max_floor')
    .ilike('name', `%${config.buildingName}%`)
    .limit(1)
    .single();
  if (error) throw new Error(`Gedung ${config.buildingName} tidak ditemukan: ${error.message}`);
  return data;
}

export async function pickMenu(client, count) {
  let query = client.from('menu_items').select('id, name, price, kantin_id');
  if (config.menuItemIds?.length) {
    query = query.in('id', config.menuItemIds);
  } else {
    query = query.eq('is_available', true).limit(30);
  }
  const { data, error } = await query;
  if (error) throw new Error(`Baca menu: ${error.message}`);
  if (!data.length) throw new Error('Tidak ada menu tersedia. Isi menuItemIds di accounts.json.');
  return data.slice(0, Math.max(count, 1));
}

export async function ensureBalance(user, minimum) {
  let w = await wallet(user);
  let guard = 0;
  while (w.balance - w.held < minimum && guard++ < 20) {
    const { error } = await user.client.rpc('topup_wallet', { p_amount: 50000 });
    if (error) throw new Error(`Top up ${user.email}: ${error.message}`);
    w = await wallet(user);
  }
  return w;
}

export function createOrder(user, building, items, note) {
  return user.client.rpc('create_order', {
    p_building: building.id,
    p_floor: Math.min(config.floor ?? 1, building.max_floor ?? 1),
    p_room: config.room ?? 'R. Uji',
    p_instruction: '',
    p_note: note,
    p_items: items.map((i) => ({
      menu_item_id: i.id,
      quantity: i.quantity,
      note: null,
      option_ids: [],
    })),
  });
}

export function rupiah(n) {
  return 'Rp ' + Number(n).toLocaleString('id-ID');
}

export function saveCsv(name, rows) {
  const dir = join(here, 'results');
  mkdirSync(dir, { recursive: true });
  const stamp = new Date().toISOString().replace(/[:.]/g, '-');
  const file = join(dir, `${name}-${stamp}.csv`);
  const header = Object.keys(rows[0]);
  const lines = [header.join(',')].concat(
    rows.map((r) => header.map((h) => `"${String(r[h] ?? '').replace(/"/g, '""')}"`).join(',')),
  );
  writeFileSync(file, lines.join('\n'));
  return file;
}