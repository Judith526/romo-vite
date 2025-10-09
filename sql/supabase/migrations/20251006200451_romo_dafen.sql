-- =====================
-- 创建 romo_dafen 模块的 schema
-- =====================
CREATE SCHEMA IF NOT EXISTS romo_dafen;

-- 注意：supabase 的 PGRST_DB_SCHEMAS 环境变量需要包含该 schema 名，否则 API 访问不到
-- 修改.env文件后需要 docker compose up -d --force-recreate 重新创建容器
-- 放在最后，等表格创建完毕后再执行

-- =====================
-- 打粉客户信息表 customer
-- =====================
CREATE TABLE romo_dafen.customer (
    id BIGSERIAL PRIMARY KEY,
    fdafen_user_id UUID, -- 前端对接人用户ID（关联 romo_system.user.id）
    bdafen_user_id UUID, -- 后端对接人ID（关联 romo_system.user.id）
    phone_number TEXT,
    bool_phone_status BOOLEAN DEFAULT FALSE,
    bool_group_status BOOLEAN DEFAULT FALSE,
    bool_usstock_account_status BOOLEAN DEFAULT FALSE,
    device TEXT,
    customer_name TEXT,
    customer_occupation TEXT,
    customer_address TEXT,
    customer_work_time TEXT,
    states TEXT CHECK (states IN ('invalid','draft','pending','pass','fail','blacklist')) DEFAULT 'draft',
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
-- 关键信息
COMMENT ON COLUMN romo_dafen.customer.fdafen_user_id IS '前端对接人用户ID；关联 romo_system.user.id';
COMMENT ON COLUMN romo_dafen.customer.bdafen_user_id IS '后端对接人ID；关联 romo_system.user.id';
-- 客户基本信息
COMMENT ON COLUMN romo_dafen.customer.phone_number IS '客户电话';
COMMENT ON COLUMN romo_dafen.customer.bool_phone_status IS '客户电话能否打通';
COMMENT ON COLUMN romo_dafen.customer.bool_group_status IS '进群时间是否达标';
COMMENT ON COLUMN romo_dafen.customer.bool_usstock_account_status IS '是否拥有美股账户';
COMMENT ON COLUMN romo_dafen.customer.device IS '设备';
COMMENT ON COLUMN romo_dafen.customer.customer_name IS '客户名字';
COMMENT ON COLUMN romo_dafen.customer.customer_occupation IS '客户职业';
COMMENT ON COLUMN romo_dafen.customer.customer_address IS '客户地址';
COMMENT ON COLUMN romo_dafen.customer.customer_work_time IS '客户工作时间';
-- 记录/状态信息
COMMENT ON COLUMN romo_dafen.customer.states IS '状态（invalid:失效、draft:草稿、pending:待审核、pass:通过、fail:不通过、blacklist:黑名单）';
COMMENT ON COLUMN romo_dafen.customer.fdafen_remark IS '前端备注';
COMMENT ON COLUMN romo_dafen.customer.bdafen_remark IS '后端备注';
-- 其他信息
COMMENT ON COLUMN romo_dafen.customer.created_by IS '创建者';
COMMENT ON COLUMN romo_dafen.customer.created_at IS '创建时间';
COMMENT ON COLUMN romo_dafen.customer.updated_by IS '更新者';
COMMENT ON COLUMN romo_dafen.customer.updated_at IS '更新时间';
-- 索引
CREATE INDEX idx_customer_fdafen_user_id ON romo_dafen.customer(fdafen_user_id);
CREATE INDEX idx_customer_bdafen_user_id ON romo_dafen.customer(bdafen_user_id);
CREATE INDEX idx_customer_states ON romo_dafen.customer(states);

-- =====================
-- 打粉资产信息表 asset
-- =====================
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
-- 索引
CREATE INDEX idx_asset_owner_id ON romo_dafen.asset(owner_id);
CREATE INDEX idx_asset_type ON romo_dafen.asset(asset_type);
-- 视图：从 romo_system.user 表中获取 nickname
CREATE OR REPLACE VIEW romo_dafen.asset_with_owner AS
SELECT a.id, a.asset_name, a.asset_type, a.owner_id, a.content, a.create_time, a.update_time, u.nickname AS owner_name
FROM romo_dafen.asset a
LEFT JOIN romo_system.user u ON a.owner_id = u.id;
-- 视图无法继承权限，需要单独赋权
GRANT SELECT ON romo_dafen.asset_with_owner TO authenticated;
-- 在supabase面板中创建 bucket romo.dafen.asset


-- =====================
-- 打粉用户-资产 关联表 user_asset
-- =====================
CREATE TABLE romo_dafen.user_asset (
    user_id UUID NOT NULL REFERENCES romo_system.user(id) ON DELETE CASCADE,
    asset_id BIGINT NOT NULL REFERENCES romo_dafen.asset(id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (user_id, asset_id)
);
-- 注释
COMMENT ON TABLE romo_dafen.user_asset IS '打粉 用户-资产 关联表';
COMMENT ON COLUMN romo_dafen.user_asset.user_id IS '用户ID';
COMMENT ON COLUMN romo_dafen.user_asset.asset_id IS '资产ID';
COMMENT ON COLUMN romo_dafen.user_asset.created_at IS '创建时间';
COMMENT ON COLUMN romo_dafen.user_asset.updated_at IS '更新时间';

-- =====================
-- 打粉群组信息表 group
-- =====================
CREATE TABLE romo_dafen.group (
    id BIGSERIAL PRIMARY KEY,
    group_name TEXT NOT NULL,
    group_type TEXT NOT NULL,
    group_status SMALLINT CHECK (group_status IN (0,1)) DEFAULT 0,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW()
);
-- 注释
COMMENT ON TABLE romo_dafen.group IS '打粉群组信息表';
COMMENT ON COLUMN romo_dafen.group.id IS '主键ID';
COMMENT ON COLUMN romo_dafen.group.group_name IS '群组名称';
COMMENT ON COLUMN romo_dafen.group.group_type IS '群组类型（如：大群、一对一群、VIP群）';
COMMENT ON COLUMN romo_dafen.group.group_status IS '状态（0：未进群 1:已进群）';
COMMENT ON COLUMN romo_dafen.group.create_time IS '创建时间';
COMMENT ON COLUMN romo_dafen.group.update_time IS '更新时间';
-- 索引
CREATE INDEX idx_group_type ON romo_dafen.group(group_type);
CREATE INDEX idx_group_status ON romo_dafen.group(group_status);

-- =====================
-- 打粉客户-资产 关联表 customer_asset
-- =====================
CREATE TABLE romo_dafen.customer_asset (
    customer_id BIGINT NOT NULL REFERENCES romo_dafen.customer(id) ON DELETE CASCADE,
    asset_id BIGINT REFERENCES romo_dafen.asset(id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (customer_id, asset_id)
);
-- 注释
COMMENT ON TABLE romo_dafen.customer_asset IS '打粉 客户-资产 关联表';
COMMENT ON COLUMN romo_dafen.customer_asset.customer_id IS '客户ID';
COMMENT ON COLUMN romo_dafen.customer_asset.asset_id IS '资产ID';
COMMENT ON COLUMN romo_dafen.customer_asset.created_at IS '创建时间';
COMMENT ON COLUMN romo_dafen.customer_asset.updated_at IS '更新时间';

-- =====================
-- 打粉群组-资产 关联表 group_asset
-- =====================
CREATE TABLE romo_dafen.group_asset (
    group_id BIGINT NOT NULL REFERENCES romo_dafen.group(id) ON DELETE CASCADE,
    asset_id BIGINT REFERENCES romo_dafen.asset(id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (group_id, asset_id)
);
-- 注释
COMMENT ON TABLE romo_dafen.group_asset IS '打粉 群组-资产 关联表';
COMMENT ON COLUMN romo_dafen.group_asset.group_id IS '群组ID';
COMMENT ON COLUMN romo_dafen.group_asset.asset_id IS '资产ID';
COMMENT ON COLUMN romo_dafen.group_asset.created_at IS '创建时间';
COMMENT ON COLUMN romo_dafen.group_asset.updated_at IS '更新时间';


-- =====================
-- 打粉客户追踪记录表 customer_track
-- =====================
CREATE TABLE romo_dafen.customer_track (
    id BIGSERIAL PRIMARY KEY,
    customer_id BIGINT NOT NULL REFERENCES romo_dafen.customer(id) ON DELETE CASCADE,
    user_id UUID NOT NULL,                        -- 操作人
    action_type TEXT,                             -- 操作类型（可选）
    track_info JSONB NOT NULL,                          -- 追踪信息（JSON结构）
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);
-- 注释
COMMENT ON TABLE romo_dafen.customer_track IS '打粉客户追踪日志表';
COMMENT ON COLUMN romo_dafen.customer_track.id IS '主键ID';
COMMENT ON COLUMN romo_dafen.customer_track.customer_id IS '客户ID；关联 romo_dafen.customer.id';
COMMENT ON COLUMN romo_dafen.customer_track.user_id IS '操作人ID；关联 romo_system.user.id';
COMMENT ON COLUMN romo_dafen.customer_track.action_type IS '操作类型';
COMMENT ON COLUMN romo_dafen.customer_track.track_info IS '追踪信息(JSONB)';
COMMENT ON COLUMN romo_dafen.customer_track.created_at IS '创建时间';
COMMENT ON COLUMN romo_dafen.customer_track.updated_at IS '更新时间';
-- 索引
CREATE INDEX idx_customer_track_info_jsonb ON romo_dafen.customer_track USING GIN (track_info);


-- =====================
-- 打粉客户交易记录表 customer_trading
-- =====================
CREATE TABLE romo_dafen.customer_trading (
    id BIGSERIAL PRIMARY KEY,
    customer_id BIGINT NOT NULL REFERENCES romo_dafen.customer(id) ON DELETE CASCADE,
    trade_info JSONB NOT NULL,                     -- 所有交易详情放这里
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);
-- 注释
COMMENT ON TABLE romo_dafen.customer_trading IS '打粉客户交易记录表';
COMMENT ON COLUMN romo_dafen.customer_trading.id IS '主键ID';
COMMENT ON COLUMN romo_dafen.customer_trading.customer_id IS '客户ID';
-- 交易信息: trade_platform(交易平台), stock_code(股票代码), trade_date(交易日期), trade_price(交易价格), trade_quantity(交易数量)
COMMENT ON COLUMN romo_dafen.customer_trading.trade_info IS '交易信息(JSONB)';
COMMENT ON COLUMN romo_dafen.customer_trading.created_at IS '创建时间';
COMMENT ON COLUMN romo_dafen.customer_trading.updated_at IS '更新时间';
-- 索引
CREATE INDEX idx_customer_trading_trade_info_gin ON romo_dafen.customer_trading USING GIN (trade_info);


-- =====================
-- 赋权操作
-- =====================
-- 赋予 已登录 角色对 romo_dafen schema 的访问权限
GRANT USAGE ON SCHEMA romo_dafen TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON ALL TABLES IN SCHEMA romo_dafen TO authenticated;
-- 授权 authenticated 用户使用该 schema 的 sequence
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA romo_dafen TO authenticated;
-- 并允许其使用 nextval() 生成 ID
GRANT UPDATE ON ALL SEQUENCES IN SCHEMA romo_dafen TO authenticated;
-- 为未来新建的 sequence 也自动赋权（非常关键）
ALTER DEFAULT PRIVILEGES IN SCHEMA romo_dafen
GRANT USAGE, SELECT, UPDATE ON SEQUENCES TO authenticated;