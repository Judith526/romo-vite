-- =====================
-- 卸载中间表
-- =====================
DROP TABLE IF EXISTS romo_dafen.user_asset CASCADE;
DROP TABLE IF EXISTS romo_dafen.customer_asset CASCADE;
DROP TABLE IF EXISTS romo_dafen.group_asset CASCADE;

-- =====================
-- 卸载主表
-- =====================
DROP TABLE IF EXISTS romo_dafen.customer_track CASCADE;
DROP TABLE IF EXISTS romo_dafen.customer_trading CASCADE;
DROP TABLE IF EXISTS romo_dafen.role CASCADE;
DROP TABLE IF EXISTS romo_dafen.group CASCADE;
DROP TABLE IF EXISTS romo_dafen.asset CASCADE;
DROP TABLE IF EXISTS romo_dafen.customer CASCADE;


-- =====================
-- 卸载RLS策略
-- =====================
DROP POLICY IF EXISTS "Authenticated users can upload to their folder" ON storage.objects;