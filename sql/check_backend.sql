-- READ-ONLY: bantu cek project Supabase, jangan mengubah database.
-- SQL Editor: Run setiap bagian secara terpisah bila ingin menelaah hasil.

-- 1. Ada berapa data yang benar-benar terisi?
SELECT 'profiles' AS table_name, COUNT(*) AS rows FROM public.profiles
UNION ALL SELECT 'buildings', COUNT(*) FROM public.buildings
UNION ALL SELECT 'kantins', COUNT(*) FROM public.kantins
UNION ALL SELECT 'menu_items', COUNT(*) FROM public.menu_items
UNION ALL SELECT 'wallets', COUNT(*) FROM public.wallets;

-- 2. Owner sudah dipasangkan atau belum? Nama kantin yang masih tanpa owner akan muncul.
SELECT k.name AS kantin, b.name AS gedung, k.is_open,
       p.email AS email_owner, p.role AS role_owner
FROM public.kantins k
JOIN public.buildings b ON b.id = k.building_id
LEFT JOIN public.profiles p ON p.id = k.owner_id
ORDER BY b.name, k.name;

-- 3. Adakah API bisnis yang diperlukan aplikasi?
SELECT p.proname AS function_name
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
AND p.proname IN ('calc_fees','create_order','cancel_order','customer_decide_order')
ORDER BY p.proname;

-- 4. Publikasi Realtime pada tabel customer.
SELECT tablename
FROM pg_publication_tables
WHERE pubname = 'supabase_realtime'
  AND schemaname = 'public'
  AND tablename IN ('orders','order_kantins','deliveries')
ORDER BY tablename;

-- 5. Role akun tes dan saldo (kalau sudah dibuat).
SELECT p.email, p.role, w.balance, w.held
FROM public.profiles p
LEFT JOIN public.wallets w ON w.user_id = p.id
WHERE p.email IN ('customer@test.com','kantin@test.com','kurir@test.com')
ORDER BY p.email;
