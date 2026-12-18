import {
  login, config, wallet, pickBuilding, pickMenu, ensureBalance,
  createOrder, saveCsv, rupiah,
} from './common.mjs';

const rounds = Number(process.argv[2] ?? 3);
const users = [];
for (const email of config.customers) users.push(await login(email));

const building = await pickBuilding(users[0].client);
const menu = await pickMenu(users[0].client, users.length);
for (const u of users) await ensureBalance(u, 60000);

const log = [];
let failedRounds = 0;

for (let round = 1; round <= rounds; round++) {
  const before = await Promise.all(users.map(wallet));
  const plan = users.map((u, i) => {
    const item = menu[i % menu.length];
    const quantity = (i % 3) + 1;
    return { u, item, quantity, token: `R${round}-C${i + 1}-${Date.now()}` };
  });

  const started = Date.now();
  const results = await Promise.all(
    plan.map((p) =>
      createOrder(p.u, building, [{ id: p.item.id, quantity: p.quantity }], p.token).then(
        (r) => ({ ...p, ...r }),
      ),
    ),
  );
  const elapsed = Date.now() - started;

  const checks = [];
  const ids = results.map((r) => r.data).filter(Boolean);
  checks.push(['5 order berhasil dibuat', ids.length === users.length,
    results.filter((r) => r.error).map((r) => r.error.message).join(' | ')]);
  checks.push(['ID order unik', new Set(ids).size === ids.length, '']);

  const codes = [];
  for (let i = 0; i < results.length; i++) {
    const r = results[i];
    const label = `Customer ${i + 1}`;
    if (!r.data) continue;
    const { data: o, error } = await r.u.client.from('orders').select('*').eq('id', r.data).single();
    if (error) { checks.push([`${label}: baca order`, false, error.message]); continue; }
    codes.push(o.order_code);
    const expectedFood = r.item.price * r.quantity;
    checks.push([`${label}: pemilik order benar`, o.customer_id === r.u.uid, '']);
    checks.push([`${label}: catatan tidak tertukar`, o.note === r.token, `${o.note} vs ${r.token}`]);
    checks.push([`${label}: porsi benar`, Number(o.total_portions) === r.quantity, `${o.total_portions} vs ${r.quantity}`]);
    checks.push([`${label}: harga makanan benar`, Number(o.food_total) === expectedFood, `${o.food_total} vs ${expectedFood}`]);
    const sum = Number(o.food_total) + Number(o.service_fee) + Number(o.delivery_fee) + Number(o.floor_fee) + Number(o.platform_fee ?? 0);
    checks.push([`${label}: total = komponen biaya`, Number(o.total) === sum, `${o.total} vs ${sum}`]);
    const after = await wallet(r.u);
    const heldDelta = after.held - before[i].held;
    checks.push([`${label}: saldo tertahan = total`, heldDelta === Number(o.total), `${heldDelta} vs ${o.total}`]);
    checks.push([`${label}: saldo utama tidak berkurang`, after.balance === before[i].balance, '']);
    const { data: tx } = await r.u.client.from('wallet_transactions').select('type, amount').eq('order_id', r.data);
    checks.push([`${label}: ada catatan transaksi hold`, !!tx?.some((t) => t.type === 'hold' && Number(t.amount) === Number(o.total)), '']);
  }
  checks.push(['order_code unik', new Set(codes).size === codes.length, codes.join(',')]);

  const failed = checks.filter((c) => !c[1]);
  if (failed.length) failedRounds++;
  console.log(`\nPutaran ${round}: ${failed.length ? 'GAGAL' : 'LULUS'} (${checks.length} pengecekan, ${elapsed} ms)`);
  for (const f of failed) console.log(`  x ${f[0]} ${f[2] ? '-> ' + f[2] : ''}`);
  for (const c of checks) log.push({ putaran: round, pengecekan: c[0], hasil: c[1] ? 'LULUS' : 'GAGAL', detail: c[2] });

  for (const r of results) {
    if (r.data) await r.u.client.rpc('cancel_order', { p_order: r.data });
  }
}

const file = saveCsv('order-serentak', log);
console.log(`\nRingkasan: ${rounds - failedRounds}/${rounds} putaran lulus. Log: ${file}`);
console.log(`Contoh nominal: ${rupiah(menu[0].price)}`);
process.exit(failedRounds ? 1 : 0);