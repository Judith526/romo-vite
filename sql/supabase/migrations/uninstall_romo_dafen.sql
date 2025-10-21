-- =====================
-- 卸载 romo_dafen schema 相关对象
-- =====================

-- ---------------------
-- 1️⃣ 删除视图
-- ---------------------
DROP VIEW IF EXISTS romo_dafen.asset_with_owner CASCADE;

-- ---------------------
-- 2️⃣ 删除表格（依赖反向顺序）
-- ---------------------
DROP TABLE IF EXISTS romo_dafen.customer_trading CASCADE;
DROP TABLE IF EXISTS romo_dafen.customer_track CASCADE;
DROP TABLE IF EXISTS romo_dafen.social_group_asset CASCADE;
DROP TABLE IF EXISTS romo_dafen.customer_asset CASCADE;
DROP TABLE IF EXISTS romo_dafen.user_asset CASCADE;
DROP TABLE IF EXISTS romo_dafen.social_group CASCADE;
DROP TABLE IF EXISTS romo_dafen.asset CASCADE;
DROP TABLE IF EXISTS romo_dafen.customer CASCADE;

-- ---------------------
-- 3️⃣ 删除索引（如 CASCADE 未自动清理，可安全重复执行）
-- ---------------------
DROP INDEX IF EXISTS romo_dafen.idx_customer_fdafen_user_id;
DROP INDEX IF EXISTS romo_dafen.idx_customer_bdafen_user_id;
DROP INDEX IF EXISTS romo_dafen.idx_customer_states;
DROP INDEX IF EXISTS romo_dafen.idx_asset_owner_id;
DROP INDEX IF EXISTS romo_dafen.idx_asset_type;
DROP INDEX IF EXISTS romo_dafen.idx_group_type;
DROP INDEX IF EXISTS romo_dafen.idx_group_status;
DROP INDEX IF EXISTS romo_dafen.idx_customer_track_info_jsonb;
DROP INDEX IF EXISTS romo_dafen.idx_customer_trading_trade_info_gin;

-- ---------------------
-- 4️⃣ 删除枚举类型
-- ---------------------
DROP TYPE IF EXISTS romo_dafen.customer_state CASCADE;

-- ---------------------
-- 5️⃣ 收回授权
-- ---------------------
REVOKE ALL PRIVILEGES ON SCHEMA romo_dafen FROM authenticated;
REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA romo_dafen FROM authenticated;
REVOKE ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA romo_dafen FROM authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA romo_dafen REVOKE ALL ON SEQUENCES FROM authenticated;

-- ---------------------
-- 6️⃣ 删除 schema（最后执行）
-- ---------------------
DROP SCHEMA IF EXISTS romo_dafen CASCADE;
