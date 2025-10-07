# 数据库设计

数据库（Database）
 └─ Schema（模式）
     ├─ 表（Table）
     ├─ 视图（View）
     ├─ 索引（Index）
     ├─ 函数/存储过程
     └─ 其他对象

## 命名规范
创建 schema （相当于命名空间）
CREATE SCHEMA IF NOT EXISTS schema名称;

表名：按功能命名，如 user, role；假设 schema 名称为 system，则表名为 system.user、system.role

视图名：v_ 开头，如 v_userInfo

字段名：主键一般都设置为id；有歧义的字段，如 name、status，则以表名开头，如 user_name、user_status

外键：与原来名称相同；如果引用多个相同外键，用 $ 标记，如 resource_id$1, resource_id$2；若使用其他表的主键，可用表名开头，如 user_id


===

（以下方法暂未跑通）
# 用 Supabase CLI + migrations 管理数据库（pnpm 环境）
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
 ├── .temp
```
config.toml 中记录了数据库连接信息。

✅ 3️⃣ 创建 migration 文件
每当你要添加表 / 函数 / RLS 时，执行：
```bash
pnpm dlx supabase migration new 函数名称
```

生成sql文件，放在migrations（不存在会自动创建）下：
```bash
supabase/migrations/时间_函数名称.sql
```

编辑这个文件，写入要执行的 SQL 语句

✅ 4️⃣ 推送到数据库

1. 获取 supabase 数据库 URL
使用docker-compose本地部署的supabase，假设.env内容如下
```yaml
POSTGRES_PASSWORD=your-super-secret-and-long-postgres-password
POSTGRES_DB=postgres
POSTGRES_PORT=5432
POSTGRES_HOST=localhost
```
则本地数据库连接 URL 是：
```
postgres://postgres:your-super-secret-and-long-postgres-password@localhost:5432/postgres
```
注意：这里 localhost 指宿主机，而不是容器内的 db。如果 CLI 在宿主机运行，需要用宿主机可访问的地址。

2.1. 推送到本地数据库
```bash
pnpm dlx supabase db push --db-url "postgres://postgres:your-super-secret-and-long-postgres-password@localhost:5432/postgres"
```

2.2. （可选）连接远程 Supabase 项目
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
