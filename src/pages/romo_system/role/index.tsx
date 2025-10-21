import React, { useEffect, useState } from "react";
import { List, useTable, useDrawerForm } from "@refinedev/antd";
import { Table, Space, Button, message, Drawer, Popconfirm } from "antd";
import type { ColumnsType } from "antd/es/table";
import { supabaseClient } from "../../../utility";
import { DeleteOutlined, PlusOutlined } from "@ant-design/icons";
import { TRoleCreate } from "./create";
import { usePermission } from "@/hooks/usePermission";
import { renderEditableColumnWithPermission } from "@/components/permissions/renderEditableColumn";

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
  const { hasPermission } = usePermission({ or: [{ role: "admin" }, { role: "manager" }] });

  const { tableProps, tableQuery } = useTable<RoleRow>({
    resource: "role",
    meta: { schema: "romo_system" },
    sorters: { initial: [{ field: "id", order: "asc" }] },
  });

  // 新建 Drawer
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
  // 每次打开 Drawer 时设置默认值
  useEffect(() => {
    if (createDrawerProps.open) {
      createForm.resetFields();
      createForm.setFieldsValue({ role_status: "0" });
    }
  }, [createDrawerProps.open]);

  // 编辑状态
  const [editing, setEditing] = useState<{ id: number | null; field: keyof RoleRow | null }>({ id: null, field: null });
  const [editingValue, setEditingValue] = useState<any>(null);
  // 保存编辑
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
      setEditing({ id: null, field: null });
      setEditingValue(null);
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
    if (hasPermission) {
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
      render: (_: any, record: RoleRow) => renderEditableColumnWithPermission(record, "role_name", hasPermission ?? false, { editing, editingValue, setEditing, setEditingValue, saveEdit })
    },
    {
      title: "权限标识",
      dataIndex: "role_key",
      key: "role_key",
      render: (_: any, record: RoleRow) => renderEditableColumnWithPermission(record, "role_key", hasPermission ?? false, { editing, editingValue, setEditing, setEditingValue, saveEdit })
    },
    {
      title: "状态",
      dataIndex: "role_status",
      key: "role_status",
      render: (_: any, record: RoleRow) =>
        renderEditableColumnWithPermission(record, "role_status", hasPermission ?? false, { editing, editingValue, setEditing, setEditingValue, saveEdit }, {
          type: "select",
          selectOptions: statusOptions,
          tagMap: statusOptions.reduce((acc, cur) => {
            acc[cur.value] = { label: cur.label, color: cur.color };
            return acc;
          }, {} as Record<string, { label: string; color: string }>)
        }),
    },
    {
      title: "备注",
      dataIndex: "remark",
      key: "remark",
      render: (_: any, record: RoleRow) => renderEditableColumnWithPermission(record, "remark", hasPermission ?? false, { editing, editingValue, setEditing, setEditingValue, saveEdit })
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
      },] : []),
  ];

  return (
    <List
      headerButtons={
        <>
          {hasPermission && (
            <Button type="primary" icon={<PlusOutlined />} onClick={() => showCreateDrawer()}>
              新建角色
            </Button>
          )}
        </>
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
