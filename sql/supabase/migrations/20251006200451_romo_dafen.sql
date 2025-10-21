-- =====================
-- 1️⃣ 创建 romo_dafen schema
-- =====================
CREATE SCHEMA IF NOT EXISTS romo_dafen;

-- 注意：supabase 的 PGRST_DB_SCHEMAS 环境变量需要包含该 schema 名，否则 API 访问不到
-- 修改.env文件后需要 docker compose up -d --force-recreate 重新创建容器
-- 放在最后，等表格创建完毕后再执行

-- =====================
-- 2️⃣ 创建表格
-- =====================

-- ---------------------
-- 2.1 打粉客户信息表 customer
-- ---------------------
-- 客户审核状态枚举（invalid:失效、draft:草稿、pending:待审核、pass:通过、fail:不通过、blacklist:黑名单）
CREATE TYPE romo_dafen.customer_state AS ENUM ('invalid', 'draft', 'pending', 'pass', 'fail', 'blacklist');
CREATE TABLE romo_dafen.customer (
    id BIGSERIAL PRIMARY KEY,
    fdafen_user_id UUID, -- 前端对接人用户ID（关联 romo_system.users.id）
    bdafen_user_id UUID, -- 后端对接人ID（关联 romo_system.users.id）
    bool_phone_status BOOLEAN DEFAULT FALSE,
    bool_group_status BOOLEAN DEFAULT FALSE,
    bool_usstock_account_status BOOLEAN DEFAULT FALSE,
    phone_number TEXT,
    device TEXT,
    fname TEXT,
    lname TEXT,
    birthday DATE,
    gender CHAR(1),
    country TEXT,
    stand TEXT,
    city TEXT,
    street TEXT,
    zip TEXT,
    occupation TEXT,
    work_time TEXT,
    states romo_dafen.customer_state DEFAULT 'draft',
    fdafen_remark TEXT,
    bdafen_remark TEXT,
    created_by UUID,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_by UUID,
    updated_at TIMESTAMP DEFAULT NOW()
);
-- 注释
COMMENT ON TABLE romo_dafen.customer IS '打粉客户信息表';
COMMENT ON COLUMN romo_dafen.customer.id IS '主键ID';
COMMENT ON COLUMN romo_dafen.customer.fdafen_user_id IS '前端对接人用户ID；关联 romo_system.users.id';
COMMENT ON COLUMN romo_dafen.customer.bdafen_user_id IS '后端对接人ID；关联 romo_system.users.id';
COMMENT ON COLUMN romo_dafen.customer.bool_phone_status IS '客户电话能否打通';
COMMENT ON COLUMN romo_dafen.customer.bool_group_status IS '进群时间是否达标';
COMMENT ON COLUMN romo_dafen.customer.bool_usstock_account_status IS '是否拥有美股账户';
COMMENT ON COLUMN romo_dafen.customer.phone_number IS '电话号码';
COMMENT ON COLUMN romo_dafen.customer.device IS '设备';
COMMENT ON COLUMN romo_dafen.customer.fname IS '名字';
COMMENT ON COLUMN romo_dafen.customer.lname IS '姓氏';
COMMENT ON COLUMN romo_dafen.customer.birthday IS '生日';
COMMENT ON COLUMN romo_dafen.customer.gender IS '性别';
COMMENT ON COLUMN romo_dafen.customer.country IS '国家/地区';
COMMENT ON COLUMN romo_dafen.customer.stand IS '州/省/自治区/直辖市';
COMMENT ON COLUMN romo_dafen.customer.city IS '城市';
COMMENT ON COLUMN romo_dafen.customer.street IS '街道地址';
COMMENT ON COLUMN romo_dafen.customer.zip IS '邮政编码';
COMMENT ON COLUMN romo_dafen.customer.occupation IS '职业';
COMMENT ON COLUMN romo_dafen.customer.work_time IS '工作时间';
COMMENT ON COLUMN romo_dafen.customer.states IS '状态';
COMMENT ON COLUMN romo_dafen.customer.fdafen_remark IS '前端备注';
COMMENT ON COLUMN romo_dafen.customer.bdafen_remark IS '后端备注';
COMMENT ON COLUMN romo_dafen.customer.created_by IS '创建者';
COMMENT ON COLUMN romo_dafen.customer.created_at IS '创建时间';
COMMENT ON COLUMN romo_dafen.customer.updated_by IS '更新者';
COMMENT ON COLUMN romo_dafen.customer.updated_at IS '更新时间';

-- ---------------------
-- 2.2 打粉资产信息表 asset
-- ---------------------
CREATE TABLE romo_dafen.asset (
    id BIGSERIAL PRIMARY KEY,
    asset_name TEXT NOT NULL,
    asset_type TEXT NOT NULL,
    owner_id UUID,
    content JSONB,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW()
);
-- 注释
COMMENT ON TABLE romo_dafen.asset IS '打粉资产信息表';
COMMENT ON COLUMN romo_dafen.asset.id IS '主键ID';
COMMENT ON COLUMN romo_dafen.asset.asset_name IS '资产名称';
COMMENT ON COLUMN romo_dafen.asset.asset_type IS '资产类型（如：图片、视频、群组等）';
COMMENT ON COLUMN romo_dafen.asset.owner_id IS '所属用户ID（关联当前用户id UUID）';
COMMENT ON COLUMN romo_dafen.asset.content IS '资产内容';
COMMENT ON COLUMN romo_dafen.asset.create_time IS '创建时间';
COMMENT ON COLUMN romo_dafen.asset.update_time IS '更新时间';

-- ---------------------
-- 2.3 打粉用户-资产关联表 user_asset
-- ---------------------
CREATE TABLE romo_dafen.user_asset (
    users_id UUID NOT NULL REFERENCES romo_system.users(id) ON DELETE CASCADE,
    asset_id BIGINT NOT NULL REFERENCES romo_dafen.asset(id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (users_id, asset_id)
);
COMMENT ON TABLE romo_dafen.user_asset IS '打粉 用户-资产 关联表';
COMMENT ON COLUMN romo_dafen.user_asset.users_id IS '用户ID';
COMMENT ON COLUMN romo_dafen.user_asset.asset_id IS '资产ID';
COMMENT ON COLUMN romo_dafen.user_asset.created_at IS '创建时间';
COMMENT ON COLUMN romo_dafen.user_asset.updated_at IS '更新时间';

-- ---------------------
-- 2.4 打粉群组信息表 social_group
-- ---------------------
CREATE TABLE romo_dafen.social_group (
    id BIGSERIAL PRIMARY KEY,
    social_group_name TEXT NOT NULL,
    social_group_type TEXT NOT NULL,
    social_group_status SMALLINT DEFAULT 0,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW()
);
COMMENT ON TABLE romo_dafen.social_group IS '打粉群组信息表';
COMMENT ON COLUMN romo_dafen.social_group.id IS '主键ID';
COMMENT ON COLUMN romo_dafen.social_group.social_group_name IS '群组名称';
COMMENT ON COLUMN romo_dafen.social_group.social_group_type IS '群组类型（如：大群、一对一群、VIP群）';
COMMENT ON COLUMN romo_dafen.social_group.social_group_status IS '状态（0：待审核 1:已进群 2:已退群）';
COMMENT ON COLUMN romo_dafen.social_group.create_time IS '创建时间';
COMMENT ON COLUMN romo_dafen.social_group.update_time IS '更新时间';

-- ---------------------
-- 2.5 打粉客户-资产关联表 customer_asset
-- ---------------------
CREATE TABLE romo_dafen.customer_asset (
    customer_id BIGINT NOT NULL REFERENCES romo_dafen.customer(id) ON DELETE CASCADE,
    asset_id BIGINT REFERENCES romo_dafen.asset(id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (customer_id, asset_id)
);
COMMENT ON TABLE romo_dafen.customer_asset IS '打粉 客户-资产 关联表';
COMMENT ON COLUMN romo_dafen.customer_asset.customer_id IS '客户ID';
COMMENT ON COLUMN romo_dafen.customer_asset.asset_id IS '资产ID';
COMMENT ON COLUMN romo_dafen.customer_asset.created_at IS '创建时间';
COMMENT ON COLUMN romo_dafen.customer_asset.updated_at IS '更新时间';

-- ---------------------
-- 2.6 打粉群组-资产关联表 social_group_asset
-- ---------------------
CREATE TABLE romo_dafen.social_group_asset (
    social_group_id BIGINT NOT NULL REFERENCES romo_dafen.social_group(id) ON DELETE CASCADE,
    asset_id BIGINT REFERENCES romo_dafen.asset(id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (social_group_id, asset_id)
);
COMMENT ON TABLE romo_dafen.social_group_asset IS '打粉 群组-资产 关联表';
COMMENT ON COLUMN romo_dafen.social_group_asset.social_group_id IS '群组ID';
COMMENT ON COLUMN romo_dafen.social_group_asset.asset_id IS '资产ID';
COMMENT ON COLUMN romo_dafen.social_group_asset.created_at IS '创建时间';
COMMENT ON COLUMN romo_dafen.social_group_asset.updated_at IS '更新时间';

-- ---------------------
-- 2.7 打粉客户追踪记录表 customer_track
-- ---------------------
CREATE TABLE romo_dafen.customer_track (
    id BIGSERIAL PRIMARY KEY,
    customer_id BIGINT NOT NULL REFERENCES romo_dafen.customer(id) ON DELETE CASCADE,
    users_id UUID NOT NULL,                        -- 操作人
    action_type TEXT,                             -- 操作类型（可选）
    track_info JSONB NOT NULL,                    -- 追踪信息（JSON结构）
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);
COMMENT ON TABLE romo_dafen.customer_track IS '打粉客户追踪日志表';
COMMENT ON COLUMN romo_dafen.customer_track.id IS '主键ID';
COMMENT ON COLUMN romo_dafen.customer_track.customer_id IS '客户ID；关联 romo_dafen.customer.id';
COMMENT ON COLUMN romo_dafen.customer_track.users_id IS '操作人ID；关联 romo_system.users.id';
COMMENT ON COLUMN romo_dafen.customer_track.action_type IS '操作类型';
COMMENT ON COLUMN romo_dafen.customer_track.track_info IS '追踪信息(JSONB)';
COMMENT ON COLUMN romo_dafen.customer_track.created_at IS '创建时间';
COMMENT ON COLUMN romo_dafen.customer_track.updated_at IS '更新时间';

-- ---------------------
-- 2.8 打粉客户交易记录表 customer_trading
-- ---------------------
CREATE TABLE romo_dafen.customer_trading (
    id BIGSERIAL PRIMARY KEY,
    customer_id BIGINT NOT NULL REFERENCES romo_dafen.customer(id) ON DELETE CASCADE,
    trade_info JSONB NOT NULL,                     -- 所有交易详情放这里
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);
COMMENT ON TABLE romo_dafen.customer_trading IS '打粉客户交易记录表';
COMMENT ON COLUMN romo_dafen.customer_trading.id IS '主键ID';
COMMENT ON COLUMN romo_dafen.customer_trading.customer_id IS '客户ID';
COMMENT ON COLUMN romo_dafen.customer_trading.trade_info IS '交易信息(JSONB)';
COMMENT ON COLUMN romo_dafen.customer_trading.created_at IS '创建时间';
COMMENT ON COLUMN romo_dafen.customer_trading.updated_at IS '更新时间';

-- =====================
-- 3️⃣ 创建索引
-- =====================
-- customer
CREATE INDEX idx_customer_fdafen_user_id ON romo_dafen.customer(fdafen_user_id);
CREATE INDEX idx_customer_bdafen_user_id ON romo_dafen.customer(bdafen_user_id);
CREATE INDEX idx_customer_states ON romo_dafen.customer(states);

-- asset
CREATE INDEX idx_asset_owner_id ON romo_dafen.asset(owner_id);
CREATE INDEX idx_asset_type ON romo_dafen.asset(asset_type);

-- social_group
CREATE INDEX idx_group_type ON romo_dafen.social_group(social_group_type);
CREATE INDEX idx_group_status ON romo_dafen.social_group(social_group_status);

-- customer_track
CREATE INDEX idx_customer_track_info_jsonb ON romo_dafen.customer_track USING GIN (track_info);

-- customer_trading
CREATE INDEX idx_customer_trading_trade_info_gin ON romo_dafen.customer_trading USING GIN (trade_info);

-- =====================
-- 4️⃣ 创建视图
-- =====================
-- 视图：从 romo_system.users 表中获取 nickname
CREATE OR REPLACE VIEW romo_dafen.asset_with_owner AS
SELECT a.id, a.asset_name, a.asset_type, a.owner_id, a.content, a.create_time, a.update_time, u.nickname AS owner_name
FROM romo_dafen.asset a
LEFT JOIN romo_system.users u ON a.owner_id = u.id;

-- 视图权限
GRANT SELECT ON romo_dafen.asset_with_owner TO authenticated;

-- =====================
-- 5️⃣ 赋权操作
-- =====================
-- 赋予已登录角色对 romo_dafen schema 的访问权限
GRANT USAGE ON SCHEMA romo_dafen TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON ALL TABLES IN SCHEMA romo_dafen TO authenticated;

-- 授权 authenticated 用户使用 schema 中的 sequence
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA romo_dafen TO authenticated;
GRANT UPDATE ON ALL SEQUENCES IN SCHEMA romo_dafen TO authenticated;

-- 为未来新建的 sequence 自动赋权
ALTER DEFAULT PRIVILEGES IN SCHEMA romo_dafen
GRANT USAGE, SELECT, UPDATE ON SEQUENCES TO authenticated;
