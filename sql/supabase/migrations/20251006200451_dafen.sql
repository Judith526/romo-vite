-- 创建 dafen 模块的 schema
CREATE SCHEMA IF NOT EXISTS dafen;

-- =====================
-- 打粉客户信息表 customer
-- =====================
CREATE TABLE dafen.customer (
    id BIGSERIAL PRIMARY KEY,
    fdafen_user_id UUID, -- 前端对接人用户ID（关联 t_user.user_id）
    bdafen_user_id UUID, -- 后端对接人ID（关联 t_user.user_id）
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
COMMENT ON TABLE dafen.customer IS '打粉客户信息表';
COMMENT ON COLUMN dafen.customer.id IS '主键ID';
-- 关键信息
COMMENT ON COLUMN dafen.customer.fdafen_user_id IS '前端对接人用户ID；关联 t_user.user_id';
COMMENT ON COLUMN dafen.customer.bdafen_user_id IS '后端对接人ID；关联 t_user.user_id';
-- 客户基本信息
COMMENT ON COLUMN dafen.customer.phone_number IS '客户电话';
COMMENT ON COLUMN dafen.customer.bool_phone_status IS '客户电话能否打通';
COMMENT ON COLUMN dafen.customer.bool_group_status IS '进群时间是否达标';
COMMENT ON COLUMN dafen.customer.bool_usstock_account_status IS '是否拥有美股账户';
COMMENT ON COLUMN dafen.customer.device IS '设备';
COMMENT ON COLUMN dafen.customer.customer_name IS '客户名字';
COMMENT ON COLUMN dafen.customer.customer_occupation IS '客户职业';
COMMENT ON COLUMN dafen.customer.customer_address IS '客户地址';
COMMENT ON COLUMN dafen.customer.customer_work_time IS '客户工作时间';
-- 记录/状态信息
COMMENT ON COLUMN dafen.customer.states IS '状态（invalid:失效、draft:草稿、pending:待审核、pass:通过、fail:不通过、blacklist:黑名单）';
COMMENT ON COLUMN dafen.customer.fdafen_remark IS '前端备注';
COMMENT ON COLUMN dafen.customer.bdafen_remark IS '后端备注';
-- 其他信息
COMMENT ON COLUMN dafen.customer.created_by IS '创建者';
COMMENT ON COLUMN dafen.customer.created_at IS '创建时间';
COMMENT ON COLUMN dafen.customer.updated_by IS '更新者';
COMMENT ON COLUMN dafen.customer.updated_at IS '更新时间';

-- 索引
CREATE INDEX idx_customer_fdafen_user_id ON dafen.customer(fdafen_user_id);
CREATE INDEX idx_customer_bdafen_user_id ON dafen.customer(bdafen_user_id);
CREATE INDEX idx_customer_states ON dafen.customer(states);

-- =====================
-- 打粉资产信息表 asset
-- =====================
CREATE TABLE dafen.asset (
    id BIGSERIAL PRIMARY KEY,
    asset_name TEXT NOT NULL,
    asset_type TEXT NOT NULL,
    owner_id UUID,
    content JSONB,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW()
);
-- 注释
COMMENT ON TABLE dafen.asset IS '打粉资产信息表';
COMMENT ON COLUMN dafen.asset.id IS '主键ID';
COMMENT ON COLUMN dafen.asset.asset_name IS '资产名称';
COMMENT ON COLUMN dafen.asset.asset_type IS '资产类型（如：图片、视频、群组等）';
COMMENT ON COLUMN dafen.asset.owner_id IS '所属用户ID（关联当前用户id UUID）';
COMMENT ON COLUMN dafen.asset.content IS '资产内容';
COMMENT ON COLUMN dafen.asset.create_time IS '创建时间';
COMMENT ON COLUMN dafen.asset.update_time IS '更新时间';

CREATE INDEX idx_asset_owner_id ON dafen.asset(owner_id);
CREATE INDEX idx_asset_type ON dafen.asset(asset_type);

CREATE TABLE dafen.user_asset (
    user_id UUID NOT NULL REFERENCES public.t_user(user_id) ON DELETE CASCADE,
    asset_id BIGINT NOT NULL REFERENCES dafen.asset(id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (user_id, asset_id)
);
COMMENT ON TABLE dafen.user_asset IS '打粉 用户-资产 关联表';
COMMENT ON COLUMN dafen.user_asset.user_id IS '用户ID';
COMMENT ON COLUMN dafen.user_asset.asset_id IS '资产ID';
COMMENT ON COLUMN dafen.user_asset.created_at IS '创建时间';
COMMENT ON COLUMN dafen.user_asset.updated_at IS '更新时间';

-- =====================
-- 打粉群组信息表 group
-- =====================
CREATE TABLE dafen.group (
    id BIGSERIAL PRIMARY KEY,
    group_name TEXT NOT NULL,
    group_type TEXT NOT NULL,
    group_status SMALLINT CHECK (group_status IN (0,1)) DEFAULT 0,
    create_time TIMESTAMP DEFAULT NOW(),
    update_time TIMESTAMP DEFAULT NOW()
);
-- 注释
COMMENT ON TABLE dafen.group IS '打粉群组信息表';
COMMENT ON COLUMN dafen.group.id IS '主键ID';
COMMENT ON COLUMN dafen.group.group_name IS '群组名称';
COMMENT ON COLUMN dafen.group.group_type IS '群组类型（如：大群、一对一群、VIP群）';
COMMENT ON COLUMN dafen.group.group_status IS '状态（0：未进群 1:已进群）';
COMMENT ON COLUMN dafen.group.create_time IS '创建时间';
COMMENT ON COLUMN dafen.group.update_time IS '更新时间';

CREATE INDEX idx_group_type ON dafen.group(group_type);
CREATE INDEX idx_group_status ON dafen.group(group_status);

CREATE TABLE dafen.customer_asset (
    customer_id BIGINT NOT NULL REFERENCES dafen.customer(id) ON DELETE CASCADE,
    asset_id BIGINT REFERENCES dafen.asset(id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (customer_id, asset_id)
);
COMMENT ON TABLE dafen.customer_asset IS '打粉 客户-资产 关联表';
COMMENT ON COLUMN dafen.customer_asset.customer_id IS '客户ID';
COMMENT ON COLUMN dafen.customer_asset.asset_id IS '资产ID';
COMMENT ON COLUMN dafen.customer_asset.created_at IS '创建时间';
COMMENT ON COLUMN dafen.customer_asset.updated_at IS '更新时间';

CREATE TABLE dafen.group_asset (
    group_id BIGINT NOT NULL REFERENCES dafen.group(id) ON DELETE CASCADE,
    asset_id BIGINT REFERENCES dafen.asset(id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (group_id, asset_id)
);
COMMENT ON TABLE dafen.group_asset IS '打粉 群组-资产 关联表';
COMMENT ON COLUMN dafen.group_asset.group_id IS '群组ID';
COMMENT ON COLUMN dafen.group_asset.asset_id IS '资产ID';
COMMENT ON COLUMN dafen.group_asset.created_at IS '创建时间';
COMMENT ON COLUMN dafen.group_asset.updated_at IS '更新时间';

-- =====================
-- 打粉客户追踪记录表 track_log
-- =====================
CREATE TABLE dafen.track_log (
    id BIGSERIAL PRIMARY KEY,
    user_id UUID,
    info TEXT,
    create_time TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);
-- 注释
COMMENT ON TABLE dafen.track_log IS '打粉客户追踪记录表';
COMMENT ON COLUMN dafen.track_log.id IS '主键ID';
COMMENT ON COLUMN dafen.track_log.user_id IS '操作人；关联当前用户id UUID';
COMMENT ON COLUMN dafen.track_log.info IS '记录信息';
COMMENT ON COLUMN dafen.track_log.create_time IS '创建时间';
COMMENT ON COLUMN dafen.track_log.updated_at IS '更新时间';

CREATE TABLE dafen.customer_track (
    customer_id BIGINT NOT NULL REFERENCES dafen.customer(id) ON DELETE CASCADE,
    track_log_id BIGINT NOT NULL REFERENCES dafen.track_log(id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (customer_id, track_log_id)
);
COMMENT ON TABLE dafen.customer_track IS '打粉 客户-追踪记录 关联表';
COMMENT ON COLUMN dafen.customer_track.customer_id IS '客户ID';
COMMENT ON COLUMN dafen.customer_track.track_log_id IS '追踪记录ID';
COMMENT ON COLUMN dafen.customer_track.created_at IS '创建时间';
COMMENT ON COLUMN dafen.customer_track.updated_at IS '更新时间';


-- =====================
-- 打粉客户交易记录表 trading_log
-- =====================
CREATE TABLE dafen.trading_log (
    id BIGSERIAL PRIMARY KEY,
    trade_platform TEXT,
    stock_code TEXT,
    trade_date DATE,
    trade_price NUMERIC(12, 2),
    trade_quantity INTEGER,
    create_time TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);
-- 注释
COMMENT ON TABLE dafen.trading_log IS '打粉客户交易记录表';
COMMENT ON COLUMN dafen.trading_log.id IS '主键ID';
COMMENT ON COLUMN dafen.trading_log.trade_platform IS '交易平台';
COMMENT ON COLUMN dafen.trading_log.stock_code IS '股票代码';
COMMENT ON COLUMN dafen.trading_log.trade_date IS '交易日期';
COMMENT ON COLUMN dafen.trading_log.trade_price IS '交易价格';
COMMENT ON COLUMN dafen.trading_log.trade_quantity IS '交易数量';
COMMENT ON COLUMN dafen.trading_log.create_time IS '创建时间';
COMMENT ON COLUMN dafen.trading_log.updated_at IS '更新时间';

CREATE TABLE dafen.customer_trading (
    customer_id BIGINT NOT NULL REFERENCES dafen.customer(id) ON DELETE CASCADE,
    trading_log_id BIGINT NOT NULL REFERENCES dafen.trading_log(id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW(),
    PRIMARY KEY (customer_id, trading_log_id)
);
COMMENT ON TABLE dafen.customer_trading IS '打粉 客户-交易记录 关联表';
COMMENT ON COLUMN dafen.customer_trading.customer_id IS '客户ID';
COMMENT ON COLUMN dafen.customer_trading.trading_log_id IS '交易记录ID';
COMMENT ON COLUMN dafen.customer_trading.created_at IS '创建时间';
COMMENT ON COLUMN dafen.customer_trading.updated_at IS '更新时间';

