import React, { useState, useEffect } from "react";
import { Table, Button, message, Drawer, Popconfirm } from "antd";
import { PlusOutlined, EditOutlined, DeleteOutlined } from "@ant-design/icons";
import { supabaseClient } from "../../../utility";
import { TAssetCreate } from "./create";
import { TAssetEdit } from "./edit";

type AssetRow = {
  id: number;
  asset_name: string;
  asset_type: string;
  owner_id: string;
  owner_name?: string;
  create_time?: string;
  update_time?: string;
};

const assetTypeLabel: Record<string, string> = { image: "图片", video: "视频", group: "群组" };

export const TAssetDashboard: React.FC = () => {
  const [data, setData] = useState<AssetRow[]>([]);
  const [loading, setLoading] = useState(false);
  const [createVisible, setCreateVisible] = useState(false);
  const [editVisible, setEditVisible] = useState(false);
  const [editingRecord, setEditingRecord] = useState<AssetRow | null>(null);

  const fetchData = async () => {
    setLoading(true);
    try {
      const { data: assets, error } = await supabaseClient
        .schema("romo_dafen")
        .from("asset_with_owner") // 视图包含 owner_name
        .select("*");
      if (error) throw error;
      setData(assets.map((item: any) => ({ ...item, owner_name: item.owner_name || "—" })));
    } catch (err: any) {
      message.error(err.message || "获取数据失败");
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => { fetchData(); }, []);

  const handleDelete = async (id: number) => {
    try {
      const { error } = await supabaseClient.schema("romo_dafen").from("asset").delete().eq("id", id);
      if (error) throw error;
      message.success("删除成功");
      fetchData();
    } catch (err: any) {
      message.error(err.message || "删除失败");
    }
  };

  return (
    <>
      <div style={{ display: "flex", justifyContent: "flex-end", marginBottom: 16 }}>
        <Button type="primary" icon={<PlusOutlined />} onClick={() => setCreateVisible(true)}>新建资产</Button>
      </div>
      <Table
        rowKey="id"
        columns={[
          { title: "资产名称", dataIndex: "asset_name", key: "asset_name", sorter: (a, b) => a.asset_name.localeCompare(b.asset_name) },
          { title: "资产类型", dataIndex: "asset_type", key: "asset_type", sorter: (a, b) => a.asset_type.localeCompare(b.asset_type), filters: Object.entries(assetTypeLabel).map(([value, text]) => ({ text, value })), onFilter: (value, record) => record.asset_type === value, render: val => assetTypeLabel[val] || val },
          { title: "创建时间", dataIndex: "create_time", key: "create_time", sorter: (a, b) => new Date(a.create_time || 0).getTime() - new Date(b.create_time || 0).getTime(), render: val => val ? new Date(val).toLocaleString() : "—" },
          { title: "更新时间", dataIndex: "update_time", key: "update_time", sorter: (a, b) => new Date(a.update_time || 0).getTime() - new Date(b.update_time || 0).getTime(), render: val => val ? new Date(val).toLocaleString() : "—" },
          { title: "所属用户", dataIndex: "owner_name", key: "owner_name", sorter: (a, b) => (a.owner_name || "").localeCompare(b.owner_name || "") },
          {
            title: "操作",
            key: "action",
            render: (_, record) => (
              <>
                <Button type="link" icon={<EditOutlined />} onClick={() => { setEditingRecord(record); setEditVisible(true); }}>编辑</Button>
                <Popconfirm title="确定删除吗？" onConfirm={() => handleDelete(record.id)}>
                  <Button danger type="link" icon={<DeleteOutlined />}>删除</Button>
                </Popconfirm>
              </>
            ),
          },
        ]}
        dataSource={data}
        loading={loading}
      />
      <Drawer title="新建资产" width={480} onClose={() => setCreateVisible(false)} open={createVisible} destroyOnClose>
        <TAssetCreate onSuccess={() => { setCreateVisible(false); fetchData(); }} />
      </Drawer>
      <Drawer title="编辑资产" width={480} onClose={() => setEditVisible(false)} open={editVisible} destroyOnClose>
        {editingRecord && <TAssetEdit record={editingRecord} onSuccess={() => { setEditVisible(false); fetchData(); }} />}
      </Drawer>
    </>
  );
};
