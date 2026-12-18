import {
  login, config, wallet, pickBuilding, pickMenu, ensureBalance,
  createOrder, saveCsv,
} from './common.mjs';

const user = await login(config.customers[0]);
const building = await pickBuilding(user.client);
const [item] = await pickMenu(user.client, 1);
await ensureBalance(user, 100000);

const rows = [];
const orderIds = [];
let n = 0;

async function step(name, action, expect) {
  n++;
  const before = await wallet(user);
  let error = '';
  let context = {};
  try {
    context = (await action()) ?? {};
  } catch (e) {
    error = e.message;
  }
  const after = await wallet(user);
  const want = expect(before, context);
  const ok = !error && after.balance === want.balance && after.held === want.held;
  rows.push({
    no: n,
    transaksi: name,
    saldo_sebelum: before.balance,
    tertahan_sebelum: before.held,
    saldo_diharapkan: want.balance,
    tertahan_diharapkan: want.held,
    saldo_aktual: after.balance,
    tertahan_aktual: after.held,
    hasil: ok ? 'SUKSES' : 'GAGAL',
    catatan: error,
  });
  console.log(`${String(n).padStart(2)}. ${ok ? 'SUKSES' : 'GAGAL '} ${name} ${error}`);
}

for (const amount of [10000, 25000, 50000, 15000, 20000, 5000]) {
  await step(
    `Top up ${amount}`,
    async () => {
      const { error } = await user.client.rpc('topup_wallet', { p_amount: amount });
      if (error) throw new Error(error.message);
    },
    (b) => ({ balance: b.balance + amount, held: b.held }),
  );
}

for (let i = 1; i <= 8; i++) {
  await step(
    `Buat pesanan ${i} (tahan saldo)`,
    async () => {
      const { data, error } = await createOrder(
        user, building, [{ id: item.id, quantity: (i % 3) + 1 }], `uji-saldo-${i}`,
      );
      if (error) throw new Error(error.message);
      orderIds.push(data);
      const { data: o } = await user.client.from('orders').select('total').eq('id', data).single();
      return { total: Number(o.total) };
    },
    (b, c) => ({ balance: b.balance, held: b.held + (c.total ?? 0) }),
  );
}

for (let i = 0; i < 6; i++) {
  const id = orderIds[i];
  let released = 0;
  await step(
    `Batalkan pesanan ${i + 1} (saldo dikembalikan)`,
    async () => {
      const { data: o } = await user.client.from('orders').select('held_amount').eq('id', id).single();
      released = Number(o.held_amount);
      const { error } = await user.client.rpc('cancel_order', { p_order: id });
      if (error) throw new Error(error.message);
      return { released };
    },
    (b, c) => ({ balance: b.balance, held: b.held - (c.released ?? released) }),
  );
}

const { data: active } = await user.client
  .from('orders')
  .select('held_amount')
  .eq('customer_id', user.uid)
  .not('status', 'in', '(completed,cancelled)');
const heldSum = (active ?? []).reduce((s, o) => s + Number(o.held_amount), 0);
const final = await wallet(user);
const invariant = final.held === heldSum;
console.log(`\nKekekalan: saldo tertahan ${final.held} vs jumlah held_amount pesanan aktif ${heldSum} -> ${invariant ? 'COCOK' : 'TIDAK COCOK'}`);

const success = rows.filter((r) => r.hasil === 'SUKSES').length;
const rate = (success / rows.length) * 100;
const file = saveCsv('transaksi-keuangan', rows);
console.log(`Hasil: ${success}/${rows.length} sukses (${rate.toFixed(1)}%) -> ${rate >= 95 && invariant ? 'MEMENUHI ≥95%' : 'BELUM MEMENUHI'}`);
console.log(`Log: ${file}`);
console.log('Pesanan yang belum dibatalkan (2 buah) masih menahan saldo, batalkan dari aplikasi atau biarkan untuk uji lanjutan.');
process.exit(rate >= 95 && invariant ? 0 : 1);