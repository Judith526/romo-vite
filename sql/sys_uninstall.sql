-- =====================
-- 卸载中间表
-- =====================
DROP TABLE IF EXISTS romo_system.user_role CASCADE;
DROP TABLE IF EXISTS romo_system.user_post CASCADE;
DROP TABLE IF EXISTS romo_system.user_dept CASCADE;

-- =====================
-- 卸载主表
-- =====================
DROP TABLE IF EXISTS romo_system.role CASCADE;
DROP TABLE IF EXISTS romo_system.post CASCADE;
DROP TABLE IF EXISTS romo_system.user CASCADE;
DROP TABLE IF EXISTS romo_system.dept CASCADE;

-- =====================
-- ltree 扩展仅在确认不再使用时卸载
-- =====================
-- DROP EXTENSION IF EXISTS ltree;

-- 删除旧触发器和函数
drop trigger if exists trg_auth_user_created on auth.users;
drop function if exists public.handle_new_user();

drop trigger if exists trg_update_dept_path on romo_system.dept;
drop function if exists public.update_dept_path();