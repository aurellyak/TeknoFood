do $$
declare
  v_code constant text := 'TF-2001';
  v_order orders%rowtype;
  v_courier uuid;
begin
  select * into v_order from orders where order_code = v_code for update;
  if not found then raise exception 'Pesanan % tidak ditemukan', v_code; end if;
  if v_order.status not in ('accepted', 'preparing') then
    raise exception 'Status pesanan harus accepted/preparing, sekarang %', v_order.status;
  end if;
  if exists (select 1 from order_kantins where order_id = v_order.id and status in ('pending', 'accepted', 'preparing')) then
    raise exception 'Semua kantin harus menekan "Pesanan Siap Diambil" dulu';
  end if;

  select p.id into v_courier from profiles p where p.role = 'kurir' order by p.created_at limit 1;
  if v_courier is null then raise exception 'Belum ada akun dengan role kurir'; end if;

  insert into deliveries (order_id, courier_id, courier_name, earning)
  select v_order.id, v_courier, p.username, (v_order.delivery_fee + v_order.floor_fee) / v_order.courier_count
  from profiles p where p.id = v_courier
  on conflict (order_id, courier_id) do nothing;

  update order_kantins set status = 'picked_up', picked_up_at = now()
  where order_id = v_order.id and status = 'ready';
end $$;
