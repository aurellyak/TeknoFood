create table public.notifications (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  order_id uuid references public.orders(id) on delete cascade,
  title text not null,
  body text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index notifications_user_idx on public.notifications (user_id, created_at desc);

alter table public.notifications enable row level security;

create policy notifications_read_own on public.notifications for select to authenticated
  using (user_id = (select auth.uid()));
create policy notifications_update_own on public.notifications for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

revoke insert, update, delete on public.notifications from authenticated;
grant update (is_read) on public.notifications to authenticated;

create function public.notify_order_status() returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_title text;
  v_body text;
begin
  select case new.status
    when 'awaiting_decision' then 'Salah satu kantin menolak'
    when 'accepted' then 'Pesanan diterima kantin'
    when 'preparing' then 'Pesananmu sedang dimasak'
    when 'delivering' then 'Pesananmu sedang diantar'
    when 'completed' then 'Pesanan selesai'
    when 'cancelled' then 'Pesanan dibatalkan'
  end into v_title;

  if v_title is null then return null; end if;

  v_body := case new.status
    when 'awaiting_decision' then 'Pesanan ' || new.order_code || ' menunggu keputusanmu: lanjut tanpa kantin yang menolak atau batalkan.'
    when 'accepted' then 'Semua kantin sudah menerima pesanan ' || new.order_code || '.'
    when 'preparing' then 'Kantin sedang menyiapkan pesanan ' || new.order_code || '.'
    when 'delivering' then 'Kurir membawa pesanan ' || new.order_code || ' ke tujuanmu. Konfirmasi setelah makanan kamu terima.'
    when 'completed' then 'Pesanan ' || new.order_code || ' selesai. Terima kasih sudah memesan!'
    when 'cancelled' then coalesce(new.cancel_reason, 'Pesanan dibatalkan') || '. Saldo yang ditahan sudah dikembalikan.'
  end;

  insert into notifications (user_id, order_id, title, body) values (new.customer_id, new.id, v_title, v_body);
  return null;
end $$;

create trigger orders_notify_status
after update of status on public.orders
for each row when (old.status is distinct from new.status)
execute function public.notify_order_status();

drop policy order_kantins_read on public.order_kantins;
create policy order_kantins_read on public.order_kantins for select to authenticated
  using (public.can_view_order(order_id));

create function public.customer_confirm_delivery(p_order uuid) returns void language plpgsql security definer set search_path = public as $$
declare
  v_status order_status;
begin
  select status into v_status from orders where id = p_order and customer_id = auth.uid() for update;
  if not found then raise exception 'ORDER_NOT_FOUND'; end if;
  if v_status <> 'delivering' then raise exception 'INVALID_STATE'; end if;
  update deliveries set delivered_at = coalesce(delivered_at, now()) where order_id = p_order;
  perform finalize_order(p_order);
end $$;

revoke execute on function public.notify_order_status() from public, anon, authenticated;
revoke execute on function public.customer_confirm_delivery(uuid) from public, anon;
grant execute on function public.customer_confirm_delivery(uuid) to authenticated;

do $$
begin
  alter publication supabase_realtime add table public.notifications;
exception when others then
  null;
end $$;
