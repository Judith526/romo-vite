数据库设计

# 命名规范
数据库名：与系统名相同，如 user, role

表名：t_ 开头，如 t_user, t_role
如果是中间表，则可结合两个表名，如 t_user_role

视图名：v_ 开头，如 v_userInfo

字段名：表名开头，如 user_id

外键：与原来名称相同；如果引用多个相同外键，用 $ 标记，如 resource_id$1, resource_id$2


===


# 用户表 t_user
COMMENT ON TABLE t_user IS '用户表';
COMMENT ON COLUMN t_user.user_id IS '用户ID';
COMMENT ON COLUMN t_user.user_nickname IS '用户昵称';
COMMENT ON COLUMN t_user.user_type IS '用户类型（00系统用户 01外部用户）';
COMMENT ON COLUMN t_user.user_email IS '用户邮箱';
COMMENT ON COLUMN t_user.user_phone IS '手机号码';
COMMENT ON COLUMN t_user.user_gender IS '用户性别（0男 1女 2未知）';
COMMENT ON COLUMN t_user.user_avatar IS '头像地址';
COMMENT ON COLUMN t_user.user_status IS '状态（0正常 1停用 2删除）';
COMMENT ON COLUMN t_user.user_last_login_ip IS '最后登录IP';
COMMENT ON COLUMN t_user.user_last_login_at IS '最后登录时间';
COMMENT ON COLUMN t_user.user_remark IS '备注';
COMMENT ON COLUMN t_user.created_by IS '创建者';
COMMENT ON COLUMN t_user.created_at IS '创建时间';
COMMENT ON COLUMN t_user.updated_by IS '更新者';
COMMENT ON COLUMN t_user.updated_at IS '更新时间';

# 部门表 t_dept
COMMENT ON TABLE t_dept IS '部门表';
COMMENT ON COLUMN t_dept.dept_id IS '部门ID';
COMMENT ON COLUMN t_dept.dept_parent_id IS '父部门ID';
COMMENT ON COLUMN t_dept.dept_path IS '部门路径，ltree格式';
COMMENT ON COLUMN t_dept.dept_name IS '部门名称';
COMMENT ON COLUMN t_dept.dept_status IS '状态（0正常 1停用 2删除）';
COMMENT ON COLUMN t_dept.created_by IS '创建者';
COMMENT ON COLUMN t_dept.created_at IS '创建时间';
COMMENT ON COLUMN t_dept.updated_by IS '更新者';
COMMENT ON COLUMN t_dept.updated_at IS '更新时间';

# 岗位表 t_post
COMMENT ON TABLE t_post IS '岗位表';
COMMENT ON COLUMN t_post.post_id IS '岗位ID';
COMMENT ON COLUMN t_post.post_name IS '岗位名称';
COMMENT ON COLUMN t_post.post_status IS '状态（0正常 1停用 2删除）';
COMMENT ON COLUMN t_post.post_remark IS '备注';
COMMENT ON COLUMN t_post.created_by IS '创建者';
COMMENT ON COLUMN t_post.created_at IS '创建时间';
COMMENT ON COLUMN t_post.updated_by IS '更新者';
COMMENT ON COLUMN t_post.updated_at IS '更新时间';

# 角色表 t_role
COMMENT ON TABLE t_role IS '角色表';
COMMENT ON COLUMN t_role.role_name IS '角色名称';
COMMENT ON COLUMN t_role.role_key IS '角色权限字符串';
COMMENT ON COLUMN t_role.role_status IS '角色状态（0正常 1停用 2删除）';
COMMENT ON COLUMN t_role.role_remark IS '备注';
COMMENT ON COLUMN t_role.created_by IS '创建者';
COMMENT ON COLUMN t_role.created_at IS '创建时间';
COMMENT ON COLUMN t_role.updated_by IS '更新者';
COMMENT ON COLUMN t_role.updated_at IS '更新时间';


===


# 用 Supabase CLI + migrations 管理（pnpm 环境）
Supabase CLI 是官方推荐的数据库 schema 管理方式。
你可以把每一次表结构修改、函数更新、RLS 政策等，都写成 migration 文件，和代码一起版本化。

✅ 1️⃣ 安装 CLI（用 pnpm）
```bash
pnpm add -D supabase
```
或全局安装（推荐开发环境全局装一次）：
```bash
pnpm add -g supabase
```

✅ 2️⃣ 初始化 Supabase 项目（如果未初始化过）
在项目根目录运行：
```bash
pnpm dlx supabase init
```

这会创建文件夹结构：
```bash
supabase/
 ├── config.toml
 ├── migrations/
 ├── seed.sql
```
config.toml 中记录了数据库连接信息。

✅ 3️⃣ 创建 migration 文件
每当你要添加表 / 函数 / RLS 时，执行：
```bash
pnpm dlx supabase migration new 函数名称
```

生成文件：
```bash
supabase/migrations/时间_函数名称.sql
```

编辑这个文件，写入要执行的 SQL 语句（创建函数）：
```sql
CREATE OR REPLACE FUNCTION public.函数名称()
RETURNS TABLE (
    user_id UUID,
    user_nickname TEXT,
    dept_id BIGINT,
    dept_name TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT u.user_id, u.user_nickname, d.dept_id, d.dept_name
    FROM t_user u
    JOIN t_user_dept ud ON u.user_id = ud.user_id
    JOIN t_dept d ON ud.dept_id = d.dept_id
    WHERE d.dept_path <@ (
        SELECT dept_path
        FROM t_dept d2
        JOIN t_user_dept ud2 ON d2.dept_id = ud2.dept_id
        WHERE ud2.user_id = auth.uid()
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
```

✅ 4️⃣ 推送到数据库
启动本地 Supabase
```bash
pnpm dlx supabase start
```

连接并执行：
```bash
pnpm dlx supabase db push
```

（可选）连接远程 Supabase 项目
若你已有线上项目，执行：
```bash
npx supabase link --project-ref your-project-ref
```
然后：
```bash
npx supabase db push
```
即可将表结构同步到线上数据库。

CLI 会：
- 连接你的本地或云 Supabase 项目；
- 检查未执行的 migration；
- 顺序执行并记录在 supabase_migrations 表。

✅ 5️⃣ 检查函数已存在
执行：
```bash
pnpm dlx supabase db remote commit
```

或在 Dashboard → SQL Editor 里运行：
```sql
SELECT routine_name FROM information_schema.routines WHERE routine_schema='public';
```

✅ 6️⃣ refine 端调用
```js
const { data, error } = await supabase.rpc('fn_current_user_scope_members');
console.log(data);
```
函数无参数（函数允许设计成带参数的）。Supabase SDK 会自动附带当前用户的 JWT。
