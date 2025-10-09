import React, { useEffect, useState } from "react";
import { List, useTable, useDrawerForm } from "@refinedev/antd";
import { Table, Input, Tag, Space, Button, message, Select, Drawer, Popconfirm } from "antd";
import type { ColumnsType } from "antd/es/table";
import { supabaseClient } from "../../../utility";
import { DeleteOutlined, PlusOutlined } from "@ant-design/icons";
import { TPostCreate } from "./create";
import { useIsAdmin } from "@/hooks/useIsAdmin";

type PostRow = {
    id: number; // 数据库字段 id
    post_name: string;
    post_status: string;
    remark?: string | null;
    created_at?: string | null;
};

const statusOptions = [
    { value: "0", label: "正常", color: "green" },
    { value: "1", label: "停用", color: "orange" },
    { value: "2", label: "删除", color: "red" },
];

export const TPostDashboard: React.FC = () => {
    const { isAdmin } = useIsAdmin();

    const { tableProps, tableQuery } = useTable<PostRow>({
        resource: "post", // 改为真实表名
        meta: { schema: "romo_system" }, // 指定 schema
        sorters: { initial: [{ field: "id", order: "asc" }] },
    });

    // 新建岗位 Drawer
    const {
        formProps: createFormProps,
        drawerProps: createDrawerProps,
        show: showCreateDrawer,
        saveButtonProps: createSaveButtonProps,
        form: createForm,
    } = useDrawerForm({
        resource: "post",
        action: "create",
        redirect: false,
        defaultFormValues: { post_status: "0" },
        autoResetForm: true,
        meta: { schema: "romo_system" },
        onMutationSuccess: () => tableQuery.refetch(),
    });

    // 每次打开 Drawer 时设置默认值
    useEffect(() => {
        if (createDrawerProps.open) {
            createForm.resetFields();
            createForm.setFieldsValue({ post_status: "0" });
        }
    }, [createDrawerProps.open]);

    // 编辑状态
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
        if (id == null || !field) {
            message.error("无效的编辑上下文");
            return;
        }
        try {
            const updates: any = { updated_at: new Date().toISOString() };
            updates[field] = value;
            const { error } = await supabaseClient
                .schema("romo_system")
                .from("post") // 真实表名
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
            const { error } = await supabaseClient.schema("romo_system").from("post").update({ post_status: "2", updated_at: new Date().toISOString() }).eq("id", id);
            if (error) throw error;
            message.success("删除成功");
            tableQuery?.refetch?.();
        } catch (err: any) {
            message.error(err.message || "删除失败");
        }
    };

    // 渲染可编辑列
    const renderEditableColumn = (
        record: PostRow,
        field: keyof PostRow,
        options?: { type?: "input" | "select"; selectOptions?: any[]; tagMap?: Record<string, { label: string; color: string }> }
    ) => {
        const editingThis = editing.id === record.id && editing.field === field;

        if (editingThis) {
            return (
                <Space>
                    {options?.type === "select" ? (
                        <Select
                            style={{ minWidth: 120 }}
                            value={editingValue}
                            onChange={(v) => setEditingValue(v)}
                            options={options.selectOptions}
                        />
                    ) : (
                        <Input
                            style={{ minWidth: 180 }}
                            value={editingValue}
                            onChange={(e) => setEditingValue(e.target.value)}
                        />
                    )}
                    <Button type="primary" onClick={() => saveEdit(record.id)}>
                        保存
                    </Button>
                    <Button onClick={cancelEdit}>取消</Button>
                </Space>
            );
        }

        // 非管理员只读
        if (!isAdmin) {
            if (options?.tagMap) {
                const tag = options.tagMap[record[field] as string];
                return tag ? <Tag color={tag.color}>{tag.label}</Tag> : record[field] ?? <span style={{ color: "#999" }}>—</span>;
            }
            return record[field] ?? <span style={{ color: "#999" }}>—</span>;
        }

        // 管理员可点击编辑
        const content = options?.tagMap
            ? (() => {
                const tag = options.tagMap[record[field] as string];
                return tag ? <Tag color={tag.color}>{tag.label}</Tag> : record[field];
            })()
            : record[field] ?? <span style={{ color: "#999" }}>—</span>;

        return (
            <span
                style={{ cursor: "pointer" }}
                onClick={() => startEdit(record.id, field, record[field])}
            >
                {content}
            </span>
        );
    };

    // 定义操作列生成函数
    const getActionColumn = (record: PostRow) => {
        const actions: React.ReactNode[] = [];

        // 删除按钮，仅管理员可见
        if (isAdmin) {
            actions.push(
                <Popconfirm title="确定删除吗？" onConfirm={() => handleDelete(record.id)} key="delete">
                    <Button danger type="link" icon={<DeleteOutlined />}> 删除 </Button>
                </Popconfirm>
            );
        }

        // 如果没有任何按钮可显示，返回 null
        if (actions.length === 0) return null;

        return <Space>{actions}</Space>;
    };

    const columns: ColumnsType<PostRow> = [
        {
            title: "岗位名称",
            dataIndex: "post_name",
            key: "post_name",
            render: (_: any, record: PostRow) => renderEditableColumn(record, "post_name"),
        },
        {
            title: "状态",
            dataIndex: "post_status",
            key: "post_status",
            render: (_: any, record: PostRow) => renderEditableColumn(record, "post_status", {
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
            render: (_: any, record: PostRow) => renderEditableColumn(record, "remark"),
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
                render: (_: any, record: PostRow) => getActionColumn(record),
            },] : []),
    ];

    return (
        <List
            headerButtons={
                <>
                    {isAdmin && (
                        <Button
                            type="primary"
                            icon={<PlusOutlined />}
                            onClick={() => showCreateDrawer()}
                        >
                            新建岗位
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
                <TPostCreate formProps={createFormProps} saveButtonProps={createSaveButtonProps} />
            </Drawer>
        </List>
    );
};
