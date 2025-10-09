import React, { useEffect, useState } from "react";
import { List, useTable, useDrawerForm } from "@refinedev/antd";
import { Table, Input, Tag, Space, Button, message, Select, Drawer, Popconfirm } from "antd";
import type { ColumnsType } from "antd/es/table";
import { supabaseClient } from "../../../utility";
import { DeleteOutlined, PlusOutlined } from "@ant-design/icons";
import { TRoleCreate } from "./create";
import { useIsAdmin } from "@/hooks/useIsAdmin";

type RoleRow = {
  id: number;
  role_name: string;
  role_key: string;
  role_status: string;
  remark?: string | null;
  created_at?: string | null;
};

const statusOptions = [
  { value: "0", label: "正常", color: "green" },
  { value: "1", label: "停用", color: "orange" },
  { value: "2", label: "删除", color: "red" },
];

export const TRoleDashboard: React.FC = () => {
  const { isAdmin } = useIsAdmin();

  const { tableProps, tableQuery } = useTable<RoleRow>({
    resource: "role",
    meta: { schema: "romo_system" },
    sorters: { initial: [{ field: "id", order: "asc" }] },
  });

  const {
    formProps: createFormProps,
    drawerProps: createDrawerProps,
    show: showCreateDrawer,
    saveButtonProps: createSaveButtonProps,
    form: createForm,
  } = useDrawerForm({
    resource: "role",
    action: "create",
    redirect: false,
    defaultFormValues: { role_status: "0" },
    meta: { schema: "romo_system" },
    onMutationSuccess: () => tableQuery.refetch(),
  });

  useEffect(() => {
    if (createDrawerProps.open) {
      createForm.resetFields();
      createForm.setFieldsValue({ role_status: "0" });
    }
  }, [createDrawerProps.open]);

  const [editing, setEditing] = useState<{ id: number | null; field: string | null }>({
    id: null,
    field: null,
  });
  const [editingValue, setEditingValue] = useState<any>(null);

  const startEdit = (id: number, field: string, currentValue?: any) => {
    setEditing({ id, field });
    setEditingValue(currentValue ?? null);
  };

  const cancelEdit = () => {
    setEditing({ id: null, field: null });
    setEditingValue(null);
  };

  const saveEdit = async (id: number) => {
    const field = editing.field;
    const value = editingValue;
    if (!id || !field) {
      message.error("无效的编辑上下文");
      return;
    }
    try {
      const updates: any = { updated_at: new Date().toISOString() };
      updates[field] = value;
      const { error } = await supabaseClient
        .schema("romo_system")
        .from("role")
        .update(updates)
        .eq("id", id);
      if (error) throw error;
      message.success("保存成功");
      tableQuery?.refetch?.();
      cancelEdit();
    } catch (err: any) {
      message.error(String(err?.message || "保存失败"));
    }
  };

  // 逻辑删除
  const handleDelete = async (id: number) => {
    try {
      const { error } = await supabaseClient.schema("romo_system").from("role").update({ role_status: "2", updated_at: new Date().toISOString() }).eq("id", id);
      if (error) throw error;
      message.success("删除成功");
      tableQuery?.refetch?.();
    } catch (err: any) {
      message.error(err.message || "删除失败");
    }
  };

  // 定义操作列生成函数
  const getActionColumn = (record: RoleRow) => {
    const actions: React.ReactNode[] = [];

    // 删除按钮，仅管理员可见
    if (isAdmin) {
      actions.push(
        <Popconfirm title="确定删除吗？" onConfirm={() => handleDelete(record.id)} key="delete">
          <Button danger type="link" icon={<DeleteOutlined />}>
            删除
          </Button>
        </Popconfirm>
      );
    }

    // 如果没有任何按钮可显示，返回 null
    if (actions.length === 0) return null;

    return <Space>{actions}</Space>;
  };

  const columns: ColumnsType<RoleRow> = [
    {
      title: "角色名称",
      dataIndex: "role_name",
      key: "role_name",
      render: (_: any, record: RoleRow) => {
        const editingThis = editing.id === record.id && editing.field === "role_name";
        return editingThis ? (
          <Space>
            <Input style={{ minWidth: 180 }} value={editingValue} onChange={(e) => setEditingValue(e.target.value)} />
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <span style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "role_name", record.role_name)}>
            {record.role_name}
          </span>
        );
      },
    },
    {
      title: "权限标识",
      dataIndex: "role_key",
      key: "role_key",
      render: (_: any, record: RoleRow) => {
        const editingThis = editing.id === record.id && editing.field === "role_key";
        return editingThis ? (
          <Space>
            <Input style={{ minWidth: 180 }} value={editingValue} onChange={(e) => setEditingValue(e.target.value)} />
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <span style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "role_key", record.role_key)}>
            {record.role_key}
          </span>
        );
      },
    },
    {
      title: "状态",
      dataIndex: "role_status",
      key: "role_status",
      render: (_: any, record: RoleRow) => {
        const editingThis = editing.id === record.id && editing.field === "role_status";
        return editingThis ? (
          <Space>
            <Select
              style={{ minWidth: 120 }}
              value={editingValue}
              onChange={(v) => setEditingValue(v)}
              options={statusOptions}
            />
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <Tag
            color={statusOptions.find(opt => opt.value === record.role_status)?.color}
            style={{ cursor: "pointer" }}
            onClick={() => startEdit(record.id, "role_status", record.role_status)}
          >
            {statusOptions.find(opt => opt.value === record.role_status)?.label || record.role_status}
          </Tag>
        );
      },
    },
    {
      title: "备注",
      dataIndex: "remark",
      key: "remark",
      render: (_: any, record: RoleRow) => {
        const editingThis = editing.id === record.id && editing.field === "remark";
        return editingThis ? (
          <Space>
            <Input style={{ minWidth: 220 }} value={editingValue} onChange={(e) => setEditingValue(e.target.value)} />
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <span style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "remark", record.remark)}>
            {record.remark ?? <span style={{ color: "#999" }}>—</span>}
          </span>
        );
      },
    },
    {
      title: "创建时间",
      dataIndex: "created_at",
      key: "created_at",
      render: (val: string) => val ? new Date(val).toLocaleString() : "—",
    },
    // 仅当至少有一行操作列不为空时，才添加操作列
    ...(tableProps?.dataSource?.some(record => getActionColumn(record) !== null) ? [
        {
          title: "操作",
          key: "action",
          render: (_: any, record: RoleRow) => getActionColumn(record),
        }, ] : []),
  ];

  return (
    <List
      headerButtons={
        <Button type="primary" icon={<PlusOutlined />} onClick={() => showCreateDrawer()}>
          新建角色
        </Button>
      }
    >
      <Table
        {...(tableProps as any)}
        rowKey="id"
        columns={columns as any}
        pagination={(tableProps as any).pagination}
      />
      <Drawer {...createDrawerProps} width={480}>
        <TRoleCreate formProps={createFormProps} saveButtonProps={createSaveButtonProps} />
      </Drawer>
    </List>
  );
};
