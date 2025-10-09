-- =====================
-- 创建 romo_system 模块的 schema
-- =====================
CREATE SCHEMA IF NOT EXISTS romo_system;

-- 注意：supabase 的 PGRST_DB_SCHEMAS 环境变量需要包含该 schema 名，否则 API 访问不到
-- 修改.env文件后需要 docker compose up -d --force-recreate 重新创建容器
-- 放在最后，等表格创建完毕后再执行

-- =====================
-- 启用 ltree 扩展（部门路径）
-- =====================
CREATE EXTENSION IF NOT EXISTS ltree;

-- =====================
-- 用户表 user
-- =====================
CREATE TABLE IF NOT EXISTS romo_system.user (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    nickname VARCHAR(50) NOT NULL,
    user_type VARCHAR(2) DEFAULT '00',
    email VARCHAR(50) DEFAULT NULL,
    phone VARCHAR(20) DEFAULT NULL,
    gender CHAR(1) DEFAULT '2',
    avatar TEXT DEFAULT NULL,
    user_status CHAR(1) DEFAULT '0',
    last_login_ip VARCHAR(128) DEFAULT NULL,
    last_login_at TIMESTAMPTZ DEFAULT NULL,
    remark TEXT DEFAULT NULL,
    created_by UUID DEFAULT NULL,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_by UUID DEFAULT NULL,
    updated_at TIMESTAMPTZ DEFAULT now()
);
-- 注释
COMMENT ON TABLE romo_system.user IS '用户表';
COMMENT ON COLUMN romo_system.user.id IS '用户ID';
COMMENT ON COLUMN romo_system.user.nickname IS '用户昵称';
COMMENT ON COLUMN romo_system.user.user_type IS '用户类型（00系统用户 01外部用户）';
COMMENT ON COLUMN romo_system.user.email IS '用户邮箱';
COMMENT ON COLUMN romo_system.user.phone IS '手机号码';
COMMENT ON COLUMN romo_system.user.gender IS '用户性别（0男 1女 2未知）';
COMMENT ON COLUMN romo_system.user.avatar IS '头像地址';
COMMENT ON COLUMN romo_system.user.user_status IS '状态（0正常 1停用 2删除）';
COMMENT ON COLUMN romo_system.user.last_login_ip IS '最后登录IP';
COMMENT ON COLUMN romo_system.user.last_login_at IS '最后登录时间';
COMMENT ON COLUMN romo_system.user.remark IS '备注';
COMMENT ON COLUMN romo_system.user.created_by IS '创建者';
COMMENT ON COLUMN romo_system.user.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.user.updated_by IS '更新者';
COMMENT ON COLUMN romo_system.user.updated_at IS '更新时间';
-- 索引
CREATE INDEX IF NOT EXISTS idx_user_nickname ON romo_system.user(nickname);


--- 初始化 romo_system.user 表数据，从 auth.users 复制过来
INSERT INTO romo_system.user (id, nickname, email, created_at, updated_at)
SELECT 
    u.id,
    COALESCE(u.raw_user_meta_data->>'nickname', split_part(u.email, '@', 1)), -- 用 meta 里的 nickname，没有就取 email 前缀
    u.email,
    now(),
    now()
FROM auth.users u
WHERE NOT EXISTS (
    SELECT 1 FROM romo_system.user t WHERE t.id = u.id
);

-- 创建函数：判断当前用户是否拥有 role_key = 'admin'
CREATE OR REPLACE FUNCTION romo_system.is_admin(p_user_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM romo_system.user_role ur
        JOIN romo_system.role r ON ur.role_id = r.id
        WHERE ur.user_id = p_user_id
          AND r.role_key = 'admin'
          AND r.role_status <> '2'  -- 排除逻辑删除的角色
    );
$$;

--- 创建触发器函数，在 auth.users 插入新用户时同步到 romo_system.user
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
AS $function$
BEGIN
  INSERT INTO romo_system.user (id, nickname, email)
  VALUES (
    NEW.id, 
    COALESCE(NEW.raw_user_meta_data->>'nickname', split_part(NEW.email, '@', 1)),
    NEW.email
);
  RETURN NEW;
END;
$function$;

--- 创建触发器，在 auth.users 插入新用户时调用上述函数
DROP TRIGGER IF EXISTS trg_auth_user_created ON auth.users;
CREATE TRIGGER trg_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW
EXECUTE FUNCTION public.handle_new_user();

--- 为批量注册用户的脚本开放权限（因为 romo_system.user 关联 auth.users，而 supabase_auth_admin 只能操作 auth.users，此时激活触发器但需要访问 romo_system.user）
--- 允许 supabase_auth_admin 访问 <自定义schema>
GRANT USAGE ON SCHEMA romo_system TO supabase_auth_admin;
--- 允许 supabase_auth_admin 对 <自定义schema.自定义数据表> 的增删改查
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE romo_system.user TO supabase_auth_admin;


-- =====================
-- 部门表 dept
-- =====================
CREATE TABLE IF NOT EXISTS romo_system.dept (
    id BIGSERIAL PRIMARY KEY,
    parent_id BIGINT DEFAULT 0,
    dept_path LTREE NOT NULL DEFAULT '0',
    dept_name VARCHAR(50) NOT NULL,
    dept_status CHAR(1) DEFAULT '0',
    created_by UUID DEFAULT NULL,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_by UUID DEFAULT NULL,
    updated_at TIMESTAMPTZ DEFAULT now()
);
-- 注释
COMMENT ON TABLE romo_system.dept IS '部门表';
COMMENT ON COLUMN romo_system.dept.id IS '部门ID';
COMMENT ON COLUMN romo_system.dept.parent_id IS '父部门ID';
COMMENT ON COLUMN romo_system.dept.dept_path IS '部门路径，ltree格式';
COMMENT ON COLUMN romo_system.dept.dept_name IS '部门名称';
COMMENT ON COLUMN romo_system.dept.dept_status IS '状态（0正常 1停用 2删除）';
COMMENT ON COLUMN romo_system.dept.created_by IS '创建者';
COMMENT ON COLUMN romo_system.dept.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.dept.updated_by IS '更新者';
COMMENT ON COLUMN romo_system.dept.updated_at IS '更新时间';
-- 索引
CREATE INDEX IF NOT EXISTS idx_dept_parent_id ON romo_system.dept(parent_id);
CREATE INDEX IF NOT EXISTS idx_dept_path_gist ON romo_system.dept USING GIST(dept_path);
-- 启用 RLS
ALTER TABLE romo_system.dept ENABLE ROW LEVEL SECURITY;
-- 默认策略：仅返回未删除的记录
DROP POLICY IF EXISTS select_active_depts ON romo_system.dept;
CREATE POLICY "select_active_depts" ON romo_system.dept FOR SELECT USING (dept_status <> '2');
-- 管理员策略：允许 admin 角色对所有记录（包括已删除的）进行查看、更新和创建
DROP POLICY IF EXISTS admin_can_view_all_depts ON romo_system.dept;
CREATE POLICY "admin_can_view_all_depts" ON romo_system.dept FOR SELECT USING ( romo_system.is_admin(auth.uid()) );
DROP POLICY IF EXISTS admin_can_update_all_depts ON romo_system.dept;
CREATE POLICY "admin_can_update_all_depts" ON romo_system.dept FOR UPDATE USING ( romo_system.is_admin(auth.uid()) );
DROP POLICY IF EXISTS admin_can_create_all_depts ON romo_system.dept;
CREATE POLICY "admin_can_create_all_depts" ON romo_system.dept FOR INSERT WITH CHECK ( romo_system.is_admin(auth.uid()) );

-- =====================
-- 用户-部门关联表 user_dept
-- =====================
CREATE TABLE IF NOT EXISTS romo_system.user_dept (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID NOT NULL,
    dept_id BIGINT NOT NULL,
    del_flag CHAR(1) DEFAULT '0',
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE(user_id, dept_id),
    -- 添加外键约束，级联删除
    CONSTRAINT fk_user_dept_user FOREIGN KEY (user_id) REFERENCES romo_system.user(id) ON DELETE CASCADE,
    CONSTRAINT fk_user_dept_dept FOREIGN KEY (dept_id) REFERENCES romo_system.dept(id) ON DELETE CASCADE
);
-- 注释
COMMENT ON TABLE romo_system.user_dept IS '用户-部门关联表';
COMMENT ON COLUMN romo_system.user_dept.user_id IS '用户ID';
COMMENT ON COLUMN romo_system.user_dept.dept_id IS '部门ID';
COMMENT ON COLUMN romo_system.user_dept.del_flag IS '删除标志（0存在 1停用 2删除）';
COMMENT ON COLUMN romo_system.user_dept.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.user_dept.updated_at IS '更新时间';
-- 索引
CREATE INDEX IF NOT EXISTS idx_user_dept_user_id ON romo_system.user_dept(user_id);
CREATE INDEX IF NOT EXISTS idx_user_dept_dept_id ON romo_system.user_dept(dept_id);


-- 创建触发器函数，dept_path 自动 = 父路径 + 自己的 id
CREATE OR REPLACE FUNCTION public.update_dept_path()
RETURNS trigger AS $$
DECLARE
    old_path ltree;
    new_path ltree;
BEGIN
    -- 获取当前节点旧路径
    SELECT dept_path INTO old_path
    FROM romo_system.dept
    WHERE id = NEW.id;

    -- 计算当前节点的新路径
    IF NEW.parent_id IS NULL OR NEW.parent_id = 0 THEN
        new_path := NEW.id::text::ltree;
    ELSE
        SELECT dept_path || NEW.id::text INTO new_path
        FROM romo_system.dept
        WHERE id = NEW.parent_id;
    END IF;

    -- 更新当前节点路径
    UPDATE romo_system.dept
    SET dept_path = new_path
    WHERE id = NEW.id;

    -- 更新所有子孙节点路径
    UPDATE romo_system.dept
    SET dept_path = new_path || subpath(dept_path, nlevel(old_path))
    WHERE dept_path <@ old_path
      AND id <> NEW.id;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

--- 创建触发器，在 public.t_dept 插入或更新时自动更新 dept_path
drop trigger if exists trg_update_dept_path on romo_system.dept;
create trigger trg_update_dept_path
after insert or update of parent_id on romo_system.dept
for each row
execute function public.update_dept_path();


-- =====================
-- 岗位表 post
-- =====================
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
-- 注释
COMMENT ON TABLE romo_system.post IS '岗位表';
COMMENT ON COLUMN romo_system.post.id IS '岗位ID';
COMMENT ON COLUMN romo_system.post.post_name IS '岗位名称';
COMMENT ON COLUMN romo_system.post.post_status IS '状态（0正常 1停用 2删除）';
COMMENT ON COLUMN romo_system.post.remark IS '备注';
COMMENT ON COLUMN romo_system.post.created_by IS '创建者';
COMMENT ON COLUMN romo_system.post.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.post.updated_by IS '更新者';
COMMENT ON COLUMN romo_system.post.updated_at IS '更新时间';
-- 启用 RLS
ALTER TABLE romo_system.post ENABLE ROW LEVEL SECURITY;
-- 默认策略：仅返回未删除的记录
DROP POLICY IF EXISTS select_active_posts ON romo_system.post;
CREATE POLICY "select_active_posts" ON romo_system.post FOR SELECT USING (post_status <> '2');
-- 管理员策略：允许 admin 角色对所有记录（包括已删除的）进行查看、更新和创建
DROP POLICY IF EXISTS admin_can_view_all_posts ON romo_system.post;
CREATE POLICY "admin_can_view_all_posts" ON romo_system.post FOR SELECT USING ( romo_system.is_admin(auth.uid()) );
DROP POLICY IF EXISTS admin_can_update_all_posts ON romo_system.post;
CREATE POLICY "admin_can_update_all_posts" ON romo_system.post FOR UPDATE USING ( romo_system.is_admin(auth.uid()) );
DROP POLICY IF EXISTS admin_can_create_all_posts ON romo_system.post;
CREATE POLICY "admin_can_create_all_posts" ON romo_system.post FOR INSERT WITH CHECK ( romo_system.is_admin(auth.uid()) );

-- =====================
-- 用户-岗位关联表 user_post
-- =====================
CREATE TABLE IF NOT EXISTS romo_system.user_post (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID NOT NULL,
    post_id BIGINT NOT NULL,
    del_flag CHAR(1) DEFAULT '0',
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE(user_id, post_id)
    -- 添加外键约束，级联删除
    CONSTRAINT fk_user_post_user FOREIGN KEY (user_id) REFERENCES romo_system.user(id) ON DELETE CASCADE,
    CONSTRAINT fk_user_post_post FOREIGN KEY (post_id) REFERENCES romo_system.post(id) ON DELETE CASCADE
);
-- 注释
COMMENT ON TABLE romo_system.user_post IS '用户-岗位关联表';
COMMENT ON COLUMN romo_system.user_post.user_id IS '用户ID';
COMMENT ON COLUMN romo_system.user_post.post_id IS '岗位ID';
COMMENT ON COLUMN romo_system.user_post.del_flag IS '删除标志（0存在 1停用 2删除）';
COMMENT ON COLUMN romo_system.user_post.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.user_post.updated_at IS '更新时间';
-- 索引
CREATE INDEX IF NOT EXISTS idx_user_post_user_id ON romo_system.user_post(user_id);
CREATE INDEX IF NOT EXISTS idx_user_post_post_id ON romo_system.user_post(post_id);


-- =====================
-- 角色表 role
-- =====================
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
-- 注释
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
-- 索引
CREATE INDEX IF NOT EXISTS idx_role_key ON romo_system.role(role_key);
-- 启用 RLS
ALTER TABLE romo_system.role ENABLE ROW LEVEL SECURITY;
-- 默认策略：仅返回未删除的记录
DROP POLICY IF EXISTS select_active_roles ON romo_system.role;
CREATE POLICY "select_active_roles" ON romo_system.role FOR SELECT USING (role_status <> '2');
-- 管理员策略：允许 admin 角色对所有记录（包括已删除的）进行查看、更新和创建
DROP POLICY IF EXISTS admin_can_view_all_roles ON romo_system.role;
CREATE POLICY "admin_can_view_all_roles" ON romo_system.role FOR SELECT USING ( romo_system.is_admin(auth.uid()) );
DROP POLICY IF EXISTS admin_can_update_all_roles ON romo_system.role;
CREATE POLICY "admin_can_update_all_roles" ON romo_system.role FOR UPDATE USING ( romo_system.is_admin(auth.uid()) );
DROP POLICY IF EXISTS admin_can_create_all_roles ON romo_system.role;
CREATE POLICY "admin_can_create_all_roles" ON romo_system.role FOR INSERT WITH CHECK ( romo_system.is_admin(auth.uid()) );

-- =====================
-- 用户-角色关联表 user_role
-- =====================
CREATE TABLE IF NOT EXISTS romo_system.user_role (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID NOT NULL,
    role_id BIGINT NOT NULL,
    del_flag CHAR(1) DEFAULT '0',
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    UNIQUE(user_id, role_id)
    -- 添加外键约束，级联删除
    CONSTRAINT fk_user_role_user FOREIGN KEY (user_id) REFERENCES romo_system.user(id) ON DELETE CASCADE,
    CONSTRAINT fk_user_role_role FOREIGN KEY (role_id) REFERENCES romo_system.role(id) ON DELETE CASCADE
);
-- 注释
COMMENT ON TABLE romo_system.user_role IS '用户-角色关联表';
COMMENT ON COLUMN romo_system.user_role.user_id IS '用户ID';
COMMENT ON COLUMN romo_system.user_role.role_id IS '角色ID';
COMMENT ON COLUMN romo_system.user_role.del_flag IS '删除标志（0存在 1停用 2删除）';
COMMENT ON COLUMN romo_system.user_role.created_at IS '创建时间';
COMMENT ON COLUMN romo_system.user_role.updated_at IS '更新时间';
-- 索引
CREATE INDEX IF NOT EXISTS idx_user_role_user_id ON romo_system.user_role(user_id);
CREATE INDEX IF NOT EXISTS idx_user_role_role_id ON romo_system.user_role(role_id);


-- =====================
-- 赋权操作
-- =====================
-- 赋予 已登录 角色对 romo_system schema 的访问权限
GRANT USAGE ON SCHEMA romo_system TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON ALL TABLES IN SCHEMA romo_system TO authenticated;
-- 授权 authenticated 用户使用该 schema 的 sequence
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA romo_system TO authenticated;
-- 并允许其使用 nextval() 生成 ID
GRANT UPDATE ON ALL SEQUENCES IN SCHEMA romo_system TO authenticated;
-- 为未来新建的 sequence 也自动赋权（非常关键）
ALTER DEFAULT PRIVILEGES IN SCHEMA romo_system
GRANT USAGE, SELECT, UPDATE ON SEQUENCES TO authenticated;