-- =========================================
-- 安全卸载 romo_system 模块（幂等、可重复运行）
-- =========================================

-- 1) 删除触发器
DO $$
BEGIN
  IF to_regclass('auth.users') IS NOT NULL THEN
    EXECUTE 'DROP TRIGGER IF EXISTS trg_auth_users_created ON auth.users';
  END IF;

  IF to_regclass('romo_system.depts') IS NOT NULL THEN
    EXECUTE 'DROP TRIGGER IF EXISTS trg_update_dept_path ON romo_system.depts';
  END IF;

  IF to_regclass('romo_system.users') IS NOT NULL THEN
    EXECUTE 'DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.users';
  END IF;

  IF to_regclass('romo_system.role') IS NOT NULL THEN
    EXECUTE 'DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.role';
  END IF;

  IF to_regclass('romo_system.post') IS NOT NULL THEN
    EXECUTE 'DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.post';
  END IF;

  IF to_regclass('romo_system.users_depts') IS NOT NULL THEN
    EXECUTE 'DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.users_depts';
  END IF;

  IF to_regclass('romo_system.users_post') IS NOT NULL THEN
    EXECUTE 'DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.users_post';
  END IF;

  IF to_regclass('romo_system.users_role') IS NOT NULL THEN
    EXECUTE 'DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.users_role';
  END IF;
END$$;

-- 2) 删除触发器函数
DROP FUNCTION IF EXISTS public.set_updated_at() CASCADE;
DROP FUNCTION IF EXISTS public.handle_new_user() CASCADE;
DROP FUNCTION IF EXISTS public.update_dept_path() CASCADE;

-- 3) 删除函数 is_admin
DROP FUNCTION IF EXISTS romo_system.is_admin(UUID) CASCADE;

-- 4) 删除 RLS policy
DO $$
BEGIN
  IF to_regclass('romo_system.depts') IS NOT NULL THEN
    EXECUTE 'DROP POLICY IF EXISTS admin_can_view_all_depts ON romo_system.depts';
    EXECUTE 'DROP POLICY IF EXISTS admin_can_update_all_depts ON romo_system.depts';
    EXECUTE 'DROP POLICY IF EXISTS admin_can_create_all_depts ON romo_system.depts';
  END IF;

  IF to_regclass('romo_system.post') IS NOT NULL THEN
    EXECUTE 'DROP POLICY IF EXISTS admin_can_view_all_posts ON romo_system.post';
    EXECUTE 'DROP POLICY IF EXISTS admin_can_update_all_posts ON romo_system.post';
    EXECUTE 'DROP POLICY IF EXISTS admin_can_create_all_posts ON romo_system.post';
  END IF;

  IF to_regclass('romo_system.role') IS NOT NULL THEN
    EXECUTE 'DROP POLICY IF EXISTS admin_can_view_all_roles ON romo_system.role';
    EXECUTE 'DROP POLICY IF EXISTS admin_can_update_all_roles ON romo_system.role';
    EXECUTE 'DROP POLICY IF EXISTS admin_can_create_all_roles ON romo_system.role';
  END IF;

  IF to_regclass('romo_system.users') IS NOT NULL THEN
    EXECUTE 'DROP POLICY IF EXISTS admin_can_view_all_users ON romo_system.users';
    EXECUTE 'DROP POLICY IF EXISTS admin_can_update_all_users ON romo_system.users';
    EXECUTE 'DROP POLICY IF EXISTS admin_can_create_all_users ON romo_system.users';
  END IF;
END$$;

-- 5) 删除关联表
DROP TABLE IF EXISTS romo_system.users_depts CASCADE;
DROP TABLE IF EXISTS romo_system.users_post CASCADE;
DROP TABLE IF EXISTS romo_system.users_role CASCADE;

-- 6) 删除主表
DROP TABLE IF EXISTS romo_system.depts CASCADE;
DROP TABLE IF EXISTS romo_system.post CASCADE;
DROP TABLE IF EXISTS romo_system.role CASCADE;
DROP TABLE IF EXISTS romo_system.users CASCADE;

-- 7) 删除索引
DROP INDEX IF EXISTS idx_users_nickname;
DROP INDEX IF EXISTS idx_dept_parent_id;
DROP INDEX IF EXISTS idx_dept_path_gist;
DROP INDEX IF EXISTS idx_users_depts_users_id;
DROP INDEX IF EXISTS idx_users_depts_depts_id;
DROP INDEX IF EXISTS idx_users_post_users_id;
DROP INDEX IF EXISTS idx_users_post_post_id;
DROP INDEX IF EXISTS idx_role_key;
DROP INDEX IF EXISTS idx_users_role_users_id;
DROP INDEX IF EXISTS idx_users_role_role_id;

-- 8) 收回授权
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'romo_system') THEN
    EXECUTE 'REVOKE ALL PRIVILEGES ON SCHEMA romo_system FROM authenticated';
    EXECUTE 'REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA romo_system FROM authenticated';
    EXECUTE 'REVOKE ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA romo_system FROM authenticated';
    EXECUTE 'ALTER DEFAULT PRIVILEGES IN SCHEMA romo_system REVOKE ALL ON SEQUENCES FROM authenticated';
    EXECUTE 'REVOKE ALL PRIVILEGES ON SCHEMA romo_system FROM supabase_auth_admin';
  END IF;
END$$;

-- 9) 删除 schema
DROP SCHEMA IF EXISTS romo_system CASCADE;

-- 10) 可选：安全删除 extensions 中的 ltree 扩展（仅在确认没有其他模块使用时）
-- DO $$
-- BEGIN
--     IF EXISTS (SELECT 1 FROM pg_extension e 
--                JOIN pg_namespace n ON e.extnamespace = n.oid
--                WHERE e.extname = 'ltree' AND n.nspname = 'extensions') THEN
--         EXECUTE 'DROP EXTENSION ltree CASCADE';
--     END IF;
-- END$$;

