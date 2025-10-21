-- =====================
-- 1. 创建 romo_system 模块的 schema
-- =====================
CREATE SCHEMA IF NOT EXISTS romo_system;

-- 注意：supabase 的 PGRST_DB_SCHEMAS 环境变量需要包含该 schema 名，否则 API 访问不到
-- 修改.env文件后需要 docker compose up -d --force-recreate 重新创建容器
-- 放在最后，等表格创建完毕后再执行

-- =====================
-- 2. 启用 ltree 扩展（部门路径）
-- =====================
-- 创建安全扩展 schema（如果不存在）
CREATE SCHEMA IF NOT EXISTS extensions;
CREATE EXTENSION IF NOT EXISTS ltree WITH SCHEMA extensions;

-- =====================
-- 3. 创建表
-- =====================

-- -------- 用户表 users --------
CREATE TABLE IF NOT EXISTS romo_system.users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    nickname VARCHAR(50) NOT NULL,
    users_type VARCHAR(2) DEFAULT '00',
    email VARCHAR(50) DEFAULT NULL,
    phone VARCHAR(20) DEFAULT NULL,
    gender CHAR(1) DEFAULT '2',
    avatar TEXT DEFAULT NULL,
    users_status CHAR(1) DEFAULT '0',
    last_login_ip VARCHAR(128) DEFAULT NULL,
    last_login_at TIMESTAMPTZ DEFAULT NULL,
    remark TEXT DEFAULT NULL,
    created_by UUID DEFAULT NULL,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_by UUID DEFAULT NULL,
    updated_at TIMESTAMPTZ DEFAULT now()
);
COMMENT ON TABLE romo_system.users IS '用户表';
COMMENT ON COLUMN romo_system.users.id IS '用户ID';
COMMENT ON COLUMN romo_system.users.nickname IS '用户昵称';
COMMENT ON COLUMN romo_system.users.users_type IS '用户类型（00系统用户 01外部用户）';
COMMENT ON COLUMN romo_system.users.email IS '用户邮箱';
COMMENT ON COLUMN romo_system.users.phone IS '手机号码';
COMMENT ON COLUMN romo_system.users.gender IS '用户性别（0男 1女 2未知）';
COMMENT ON COLUMN romo_system.users.avatar IS '头像地址';
COMMENT ON COLUMN romo_system.users.users_status IS '状态（0正常 1停用 2删除）';
COMMENT ON COLUMN romo_system.users.last_login_ip IS '最后登录IP';
COMMENT ON COLUMN romo_system.users.last_login_at IS '最后登录时间';
COMMENT ON COLUMN romo_system.users.remark IS '备注';
COMMENT ON COLUMN romo_system.users.created_by IS '创建者';
COMMENT ON COLUMN romo_system.users.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.users.updated_by IS '更新者';
COMMENT ON COLUMN romo_system.users.updated_at IS '更新时间';

-- -------- 角色表 role --------
CREATE TABLE IF NOT EXISTS romo_system.role (
    id BIGSERIAL PRIMARY KEY,
    role_name VARCHAR(50) NOT NULL,
    role_key VARCHAR(100) NOT NULL UNIQUE,
    role_status CHAR(1) DEFAULT '0',
    remark TEXT DEFAULT NULL,
    created_by UUID DEFAULT NULL,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_by UUID DEFAULT NULL,
    updated_at TIMESTAMPTZ DEFAULT now()
);
COMMENT ON TABLE romo_system.role IS '角色表';
COMMENT ON COLUMN romo_system.role.id IS '角色ID';
COMMENT ON COLUMN romo_system.role.role_name IS '角色名称';
COMMENT ON COLUMN romo_system.role.role_key IS '角色权限字符串';
COMMENT ON COLUMN romo_system.role.role_status IS '角色状态（0正常 1停用 2删除）';
COMMENT ON COLUMN romo_system.role.remark IS '备注';
COMMENT ON COLUMN romo_system.role.created_by IS '创建者';
COMMENT ON COLUMN romo_system.role.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.role.updated_by IS '更新者';
COMMENT ON COLUMN romo_system.role.updated_at IS '更新时间';

-- -------- 用户-角色关联表 users_role --------
CREATE TABLE IF NOT EXISTS romo_system.users_role (
    id BIGSERIAL PRIMARY KEY,
    users_id UUID NOT NULL,
    role_id BIGINT NOT NULL,
    del_flag CHAR(1) DEFAULT '0',
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE(users_id, role_id),
    CONSTRAINT fk_user_role_user FOREIGN KEY (users_id) REFERENCES romo_system.users(id) ON DELETE CASCADE,
    CONSTRAINT fk_user_role_role FOREIGN KEY (role_id) REFERENCES romo_system.role(id) ON DELETE CASCADE
);
COMMENT ON TABLE romo_system.users_role IS '用户-角色关联表';
COMMENT ON COLUMN romo_system.users_role.users_id IS '用户ID';
COMMENT ON COLUMN romo_system.users_role.role_id IS '角色ID';
COMMENT ON COLUMN romo_system.users_role.del_flag IS '删除标志（0存在 1停用 2删除）';
COMMENT ON COLUMN romo_system.users_role.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.users_role.updated_at IS '更新时间';

-- -------- 部门表 depts --------
CREATE TABLE IF NOT EXISTS romo_system.depts (
    id BIGSERIAL PRIMARY KEY,
    parent_id BIGINT DEFAULT 0,
    depts_path extensions.ltree NOT NULL DEFAULT '0',
    depts_name VARCHAR(50) NOT NULL,
    depts_status CHAR(1) DEFAULT '0',
    created_by UUID DEFAULT NULL,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_by UUID DEFAULT NULL,
    updated_at TIMESTAMPTZ DEFAULT now()
);
COMMENT ON TABLE romo_system.depts IS '部门表';
COMMENT ON COLUMN romo_system.depts.id IS '部门ID';
COMMENT ON COLUMN romo_system.depts.parent_id IS '父部门ID';
COMMENT ON COLUMN romo_system.depts.depts_path IS '部门路径，ltree格式';
COMMENT ON COLUMN romo_system.depts.depts_name IS '部门名称';
COMMENT ON COLUMN romo_system.depts.depts_status IS '状态（0正常 1停用 2删除）';
COMMENT ON COLUMN romo_system.depts.created_by IS '创建者';
COMMENT ON COLUMN romo_system.depts.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.depts.updated_by IS '更新者';
COMMENT ON COLUMN romo_system.depts.updated_at IS '更新时间';

-- -------- 用户-部门关联表 users_depts --------
CREATE TABLE IF NOT EXISTS romo_system.users_depts (
    id BIGSERIAL PRIMARY KEY,
    users_id UUID NOT NULL,
    depts_id BIGINT NOT NULL,
    del_flag CHAR(1) DEFAULT '0',
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE(users_id, depts_id),
    CONSTRAINT fk_users_depts_user FOREIGN KEY (users_id) REFERENCES romo_system.users(id) ON DELETE CASCADE,
    CONSTRAINT fk_users_depts_dept FOREIGN KEY (depts_id) REFERENCES romo_system.depts(id) ON DELETE CASCADE
);
COMMENT ON TABLE romo_system.users_depts IS '用户-部门关联表';
COMMENT ON COLUMN romo_system.users_depts.users_id IS '用户ID';
COMMENT ON COLUMN romo_system.users_depts.depts_id IS '部门ID';
COMMENT ON COLUMN romo_system.users_depts.del_flag IS '删除标志（0存在 1停用 2删除）';
COMMENT ON COLUMN romo_system.users_depts.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.users_depts.updated_at IS '更新时间';

-- -------- 岗位表 post --------
CREATE TABLE IF NOT EXISTS romo_system.post (
    id BIGSERIAL PRIMARY KEY,
    post_name VARCHAR(50) NOT NULL,
    post_status CHAR(1) DEFAULT '0',
    remark TEXT DEFAULT NULL,
    created_by UUID DEFAULT NULL,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_by UUID DEFAULT NULL,
    updated_at TIMESTAMPTZ DEFAULT now()
);
COMMENT ON TABLE romo_system.post IS '岗位表';
COMMENT ON COLUMN romo_system.post.id IS '岗位ID';
COMMENT ON COLUMN romo_system.post.post_name IS '岗位名称';
COMMENT ON COLUMN romo_system.post.post_status IS '状态（0正常 1停用 2删除）';
COMMENT ON COLUMN romo_system.post.remark IS '备注';
COMMENT ON COLUMN romo_system.post.created_by IS '创建者';
COMMENT ON COLUMN romo_system.post.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.post.updated_by IS '更新者';
COMMENT ON COLUMN romo_system.post.updated_at IS '更新时间';

-- -------- 用户-岗位关联表 users_post --------
CREATE TABLE IF NOT EXISTS romo_system.users_post (
    id BIGSERIAL PRIMARY KEY,
    users_id UUID NOT NULL,
    post_id BIGINT NOT NULL,
    del_flag CHAR(1) DEFAULT '0',
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE(users_id, post_id),
    CONSTRAINT fk_users_post_user FOREIGN KEY (users_id) REFERENCES romo_system.users(id) ON DELETE CASCADE,
    CONSTRAINT fk_users_post_post FOREIGN KEY (post_id) REFERENCES romo_system.post(id) ON DELETE CASCADE
);
COMMENT ON TABLE romo_system.users_post IS '用户-岗位关联表';
COMMENT ON COLUMN romo_system.users_post.users_id IS '用户ID';
COMMENT ON COLUMN romo_system.users_post.post_id IS '岗位ID';
COMMENT ON COLUMN romo_system.users_post.del_flag IS '删除标志（0存在 1停用 2删除）';
COMMENT ON COLUMN romo_system.users_post.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.users_post.updated_at IS '更新时间';

-- =====================
-- 4. 创建索引
-- =====================
CREATE INDEX IF NOT EXISTS idx_users_nickname ON romo_system.users(nickname);
CREATE INDEX IF NOT EXISTS idx_role_key ON romo_system.role(role_key);
CREATE INDEX IF NOT EXISTS idx_users_role_users_id ON romo_system.users_role(users_id);
CREATE INDEX IF NOT EXISTS idx_users_role_role_id ON romo_system.users_role(role_id);
CREATE INDEX IF NOT EXISTS idx_dept_parent_id ON romo_system.depts(parent_id);
CREATE INDEX IF NOT EXISTS idx_dept_path_gist ON romo_system.depts USING GIST(depts_path);
CREATE INDEX IF NOT EXISTS idx_users_depts_users_id ON romo_system.users_depts(users_id);
CREATE INDEX IF NOT EXISTS idx_users_depts_depts_id ON romo_system.users_depts(depts_id);
CREATE INDEX IF NOT EXISTS idx_users_post_users_id ON romo_system.users_post(users_id);
CREATE INDEX IF NOT EXISTS idx_users_post_post_id ON romo_system.users_post(post_id);

-- =====================
-- 5. 创建触发器函数
-- =====================
-- 自动更新时间
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION public.set_updated_at() TO authenticated;

-- 同步新用户
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $function$
BEGIN
  INSERT INTO romo_system.users (id, nickname, email)
  VALUES (
    NEW.id, 
    COALESCE(NEW.raw_user_meta_data->>'nickname', split_part(NEW.email, '@', 1)),
    NEW.email
  );
  RETURN NEW;
END;
$function$;

-- 更新部门路径
CREATE OR REPLACE FUNCTION public.update_depts_path()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
DECLARE
    old_path extensions.ltree;
    new_path extensions.ltree;
BEGIN
    SELECT depts_path INTO old_path
    FROM romo_system.depts
    WHERE id = NEW.id;

    IF NEW.parent_id IS NULL OR NEW.parent_id = 0 THEN
        new_path := NEW.id::text::extensions.ltree;
    ELSE
        SELECT (depts_path || '.' || NEW.id::text) INTO new_path
        FROM romo_system.depts
        WHERE id = NEW.parent_id;
    END IF;

    UPDATE romo_system.depts
    SET depts_path = new_path
    WHERE id = NEW.id;

    UPDATE romo_system.depts
    SET depts_path = (new_path || '.' || extensions.subpath(depts_path, extensions.nlevel(old_path)))::extensions.ltree
    WHERE depts_path OPERATOR(extensions.<@) old_path
      AND id <> NEW.id;

    RETURN NULL;
END;
$$;

-- 判断 admin
CREATE OR REPLACE FUNCTION romo_system.is_admin(p_user_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
SET search_path = ''
AS $$
SELECT EXISTS (
    SELECT 1
    FROM romo_system.users_role ur
    JOIN romo_system.role r ON ur.role_id = r.id
    WHERE ur.users_id = p_user_id
      AND r.role_key = 'admin'
      AND r.role_status <> '2'
);
$$;

-- =====================
-- 6. 创建触发器
-- =====================
-- 更新 updated_at
DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.users;
CREATE TRIGGER trg_customer_updated_at BEFORE UPDATE ON romo_system.users FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.role;
CREATE TRIGGER trg_customer_updated_at BEFORE UPDATE ON romo_system.role FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.users_role;
CREATE TRIGGER trg_customer_updated_at BEFORE UPDATE ON romo_system.users_role FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.depts;
CREATE TRIGGER trg_customer_updated_at BEFORE UPDATE ON romo_system.depts FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.users_depts;
CREATE TRIGGER trg_customer_updated_at BEFORE UPDATE ON romo_system.users_depts FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.post;
CREATE TRIGGER trg_customer_updated_at BEFORE UPDATE ON romo_system.post FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_customer_updated_at ON romo_system.users_post;
CREATE TRIGGER trg_customer_updated_at BEFORE UPDATE ON romo_system.users_post FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- 同步新用户
DROP TRIGGER IF EXISTS trg_auth_users_created ON auth.users;
CREATE TRIGGER trg_auth_users_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 更新部门路径
DROP TRIGGER IF EXISTS trg_update_dept_path ON romo_system.depts;
CREATE TRIGGER trg_update_dept_path AFTER INSERT OR UPDATE OF parent_id ON romo_system.depts
FOR EACH ROW EXECUTE FUNCTION public.update_depts_path();

-- =====================
-- 7. RLS 策略
-- =====================
ALTER TABLE romo_system.users ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS admin_can_view_all_users ON romo_system.users;
CREATE POLICY "admin_can_view_all_users" ON romo_system.users FOR SELECT USING ( romo_system.is_admin(auth.uid()) OR (users_status <> '2') );
DROP POLICY IF EXISTS admin_can_update_all_users ON romo_system.users;
CREATE POLICY "admin_can_update_all_users" ON romo_system.users FOR UPDATE USING ( romo_system.is_admin(auth.uid()) );
DROP POLICY IF EXISTS admin_can_create_all_users ON romo_system.users;
CREATE POLICY "admin_can_create_all_users" ON romo_system.users FOR INSERT WITH CHECK ( romo_system.is_admin(auth.uid()) );

ALTER TABLE romo_system.role ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS admin_can_view_all_roles ON romo_system.role;
CREATE POLICY "admin_can_view_all_roles" ON romo_system.role FOR SELECT USING ( romo_system.is_admin(auth.uid()) OR (role_status <> '2') );
DROP POLICY IF EXISTS admin_can_update_all_roles ON romo_system.role;
CREATE POLICY "admin_can_update_all_roles" ON romo_system.role FOR UPDATE USING ( romo_system.is_admin(auth.uid()) );
DROP POLICY IF EXISTS admin_can_create_all_roles ON romo_system.role;
CREATE POLICY "admin_can_create_all_roles" ON romo_system.role FOR INSERT WITH CHECK ( romo_system.is_admin(auth.uid()) );

ALTER TABLE romo_system.depts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS admin_can_view_all_depts ON romo_system.depts;
CREATE POLICY "admin_can_view_all_depts" ON romo_system.depts FOR SELECT USING ( romo_system.is_admin(auth.uid()) OR (depts_status <> '2') );
DROP POLICY IF EXISTS admin_can_update_all_depts ON romo_system.depts;
CREATE POLICY "admin_can_update_all_depts" ON romo_system.depts FOR UPDATE USING ( romo_system.is_admin(auth.uid()) );
DROP POLICY IF EXISTS admin_can_create_all_depts ON romo_system.depts;
CREATE POLICY "admin_can_create_all_depts" ON romo_system.depts FOR INSERT WITH CHECK ( romo_system.is_admin(auth.uid()) );

ALTER TABLE romo_system.post ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS admin_can_view_all_posts ON romo_system.post;
CREATE POLICY "admin_can_view_all_posts" ON romo_system.post FOR SELECT USING ( romo_system.is_admin(auth.uid()) OR (post_status <> '2') );
DROP POLICY IF EXISTS admin_can_update_all_posts ON romo_system.post;
CREATE POLICY "admin_can_update_all_posts" ON romo_system.post FOR UPDATE USING ( romo_system.is_admin(auth.uid()) );
DROP POLICY IF EXISTS admin_can_create_all_posts ON romo_system.post;
CREATE POLICY "admin_can_create_all_posts" ON romo_system.post FOR INSERT WITH CHECK ( romo_system.is_admin(auth.uid()) );

-- =====================
-- 8. 初始化数据
-- =====================
INSERT INTO romo_system.users (id, nickname, email, created_at, updated_at)
SELECT 
    u.id,
    COALESCE(u.raw_user_meta_data->>'nickname', split_part(u.email, '@', 1)),
    u.email,
    now(),
    now()
FROM auth.users u
WHERE NOT EXISTS (
    SELECT 1 FROM romo_system.users t WHERE t.id = u.id
);

INSERT INTO romo_system.role (id, role_name, role_key, created_at, updated_at)
VALUES (1, '管理员', 'admin', now(), now());

-- =====================
-- 9. 授权
-- =====================
-- supabase_auth_admin
GRANT USAGE ON SCHEMA romo_system TO supabase_auth_admin;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE romo_system.users TO supabase_auth_admin;

-- authenticated
GRANT USAGE ON SCHEMA romo_system TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON ALL TABLES IN SCHEMA romo_system TO authenticated;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA romo_system TO authenticated;
GRANT UPDATE ON ALL SEQUENCES IN SCHEMA romo_system TO authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA romo_system
GRANT USAGE, SELECT, UPDATE ON SEQUENCES TO authenticated;
