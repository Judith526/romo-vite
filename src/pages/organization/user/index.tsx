// src/pages/organization/t_user/list.tsx
import React, { useEffect, useState } from "react";
import { List, useTable } from "@refinedev/antd";
import { Table, Input, Select, Tag, Space, Button, message } from "antd";
import type { ColumnsType } from "antd/es/table";
import { supabaseClient } from "../../../utility";


type UserRow = {
  id: string;
  nickname: string | null;
  email?: string | null;
  phone?: string | null;
  gender?: '0' | '1' | '2';            // 用户性别（0男 1女 2未知）
  user_status?: '0' | '1' | '2';       // 状态（0正常 1停用 2删除）
  remark?: string | null;
  created_at?: string | null;
};

type OptionItem = { value: number; label: string };

export const TUserDashboard: React.FC = () => {
  const { tableProps, tableQuery } = useTable<any>({
    resource: "user",
    meta: { schema: "romo_system" },
    sorters: { initial: [{ field: "created_at", order: "asc" }] },
  });

  // 下拉选项
  const [departments, setDepartments] = useState<OptionItem[]>([]);
  const [posts, setPosts] = useState<OptionItem[]>([]);
  const [roles, setRoles] = useState<OptionItem[]>([]);

  // 用户关联缓存
  const [assocCache, setAssocCache] = useState<Record<string, {
    dept_ids: number[];
    post_ids: number[];
    role_ids: number[];
  }>>({});

  // 编辑状态
  const [editing, setEditing] = useState<{ userId: string | null; field: string | null }>({
    userId: null,
    field: null,
  });
  const [editingValue, setEditingValue] = useState<any>(null);

  // 加载下拉选项
  useEffect(() => {
    const loadOptions = async () => {
      const { data: d1 } = await supabaseClient.schema("romo_system").from("dept").select("id,dept_name").order("dept_name");
      const { data: d2 } = await supabaseClient.schema("romo_system").from("post").select("id,post_name").order("post_name");
      const { data: d3 } = await supabaseClient.schema("romo_system").from("role").select("id,role_name").order("role_name");

      setDepartments((d1 || []).map((r: any) => ({ value: r.id, label: r.dept_name })));
      setPosts((d2 || []).map((r: any) => ({ value: r.id, label: r.post_name })));
      setRoles((d3 || []).map((r: any) => ({ value: r.id, label: r.role_name })));
    };
    loadOptions().catch(console.error);
  }, []);

  // 加载当前页面用户关联数据
  useEffect(() => {
    const rows = tableProps?.dataSource ?? [];
    if (!rows || rows.length === 0) return;
    const userIds = Array.from(new Set(rows.map((r: any) => r.id))).filter(Boolean) as string[];
    if (userIds.length === 0) return;

    const loadAssoc = async () => {
      const { data: ud } = await supabaseClient.schema("romo_system").from("user_dept").select("user_id,dept_id").in("user_id", userIds);
      const { data: up } = await supabaseClient.schema("romo_system").from("user_post").select("user_id,post_id").in("user_id", userIds);
      const { data: ur } = await supabaseClient.schema("romo_system").from("user_role").select("user_id,role_id").in("user_id", userIds);

      const newCache: Record<string, any> = {};
      userIds.forEach((id) => {
        newCache[id] = { dept_ids: [], post_ids: [], role_ids: [] };
      });

      (ud || []).forEach((rec: any) => { if (newCache[rec.user_id]) newCache[rec.user_id].dept_ids.push(rec.dept_id); });
      (up || []).forEach((rec: any) => { if (newCache[rec.user_id]) newCache[rec.user_id].post_ids.push(rec.post_id); });
      (ur || []).forEach((rec: any) => { if (newCache[rec.user_id]) newCache[rec.user_id].role_ids.push(rec.role_id); });

      setAssocCache((prev) => ({ ...prev, ...newCache }));
    };
    loadAssoc().catch(console.error);
  }, [tableProps?.dataSource]);

  // 启动编辑
  const startEdit = async (userId: string, field: string, currentValue?: any) => {
    setEditing({ userId, field });
    if (field === "dept_ids" || field === "post_ids" || field === "role_ids") {
      const cached = assocCache[userId];
      if (cached) {
        setEditingValue(cached[field as "dept_ids" | "post_ids" | "role_ids"] || []);
        return;
      }
      const tblMap: Record<string, string> = { dept_ids: "user_dept", post_ids: "user_post", role_ids: "user_role" };
      const colMap: Record<string, string> = { dept_ids: "dept_id", post_ids: "post_id", role_ids: "role_id" };
      const { data } = await supabaseClient.schema("romo_system").from(tblMap[field]).select(colMap[field]).eq("user_id", userId);
      setEditingValue((data || []).map((r: any) => r[colMap[field]]));
    } else {
      setEditingValue(currentValue ?? null);
    }
  };

  const cancelEdit = () => {
    setEditing({ userId: null, field: null });
    setEditingValue(null);
  };

  // 保存编辑
  const saveEdit = async (userId: string) => {
    const field = editing.field;
    const value = editingValue;
    if (!userId || !field) { message.error("无效的编辑上下文"); return; }

    try {
      if (field === "dept_ids" || field === "post_ids" || field === "role_ids") {
        const tblMap: Record<string, string> = { dept_ids: "user_dept", post_ids: "user_post", role_ids: "user_role" };
        const colMap: Record<string, string> = { dept_ids: "dept_id", post_ids: "post_id", role_ids: "role_id" };

        await supabaseClient.schema("romo_system").from(tblMap[field]).delete().eq("user_id", userId);
        if (Array.isArray(value) && value.length > 0) {
          const rows = (value as number[]).map((id) => ({
            user_id: userId,
            [colMap[field]]: id,
            del_flag: "0",
            created_at: new Date().toISOString(),
            updated_at: new Date().toISOString(),
          }));
          await supabaseClient.schema("romo_system").from(tblMap[field]).insert(rows);
        }
        setAssocCache((prev) => ({
          ...prev,
          [userId]: { ...(prev[userId] || { dept_ids: [], post_ids: [], role_ids: [] }), [field]: value || [] }
        }));
        message.success(field === "dept_ids" ? "部门保存成功" : field === "post_ids" ? "岗位保存成功" : "角色保存成功");
      } else {
        // 标量字段
        const updates: any = { updated_at: new Date().toISOString() };
        const fieldMap: Record<string, string> = {
          user_nickname: "nickname",
          user_email: "email",
          user_phone: "phone",
          user_gender: "gender",
          user_status: "user_status",
          remark: "remark",
        };
        const dbField = fieldMap[field] || field;
        updates[dbField] = value;

        const { error } = await supabaseClient.schema("romo_system").from("user").update(updates).eq("id", userId);
        if (error) throw error;
        message.success("保存成功");
      }
      tableQuery?.refetch?.();
      cancelEdit();
    } catch (err: any) {
      console.error(err);
      message.error(String(err?.message || "保存失败"));
    }
  };

  // 渲染 id 数组为标签
  const renderAssocTags = (userId: string, type: "dept" | "post" | "role") => {
    const cache = assocCache[userId];
    const ids = cache ? (type === "dept" ? cache.dept_ids : type === "post" ? cache.post_ids : cache.role_ids) : [];
    const options = type === "dept" ? departments : type === "post" ? posts : roles;
    if (!ids || ids.length === 0) return <span style={{ color: "#999" }}>—</span>;
    return (
      <>
        {ids.map((id: number) => {
          const opt = options.find((o) => o.value === id);
          return <Tag key={String(id)}>{opt ? opt.label : String(id)}</Tag>;
        })}
      </>
    );
  };

  const columns: ColumnsType<UserRow> = [
    {
      title: "昵称",
      dataIndex: "nickname",
      key: "nickname",
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "user_nickname";
        return editingThis ? (
          <Space>
            <Input value={editingValue} onChange={e => setEditingValue(e.target.value)} />
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <span style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "user_nickname", record.nickname)}>
            {record.nickname ?? <span style={{ color: "#999" }}>（未设置）</span>}
          </span>
        );
      },
    },
    {
      title: "邮箱",
      dataIndex: "email",
      key: "email",
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "user_email";
        return editingThis ? (
          <Space>
            <Input value={editingValue} onChange={e => setEditingValue(e.target.value)} />
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <span style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "user_email", record.email)}>
            {record.email ?? <span style={{ color: "#999" }}>—</span>}
          </span>
        );
      },
    },
    {
      title: "手机号",
      dataIndex: "phone",
      key: "phone",
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "user_phone";
        return editingThis ? (
          <Space>
            <Input value={editingValue} onChange={e => setEditingValue(e.target.value)} />
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <span style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "user_phone", record.phone)}>
            {record.phone ?? <span style={{ color: "#999" }}>—</span>}
          </span>
        );
      },
    },
    {
      title: "性别",
      dataIndex: "gender",
      key: "gender",
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "user_gender";
        const map = { "0": "男", "1": "女", "2": "未知" };
        return editingThis ? (
          <Space>
            <Select value={editingValue} onChange={v => setEditingValue(v)} options={[
              { label: "男", value: "0" }, { label: "女", value: "1" }, { label: "未知", value: "2" }
            ]}/>
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <span style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "user_gender", record.gender)}>
            {map[record.gender ?? "2"]}
          </span>
        );
      },
    },
    {
      title: "状态",
      dataIndex: "user_status",
      key: "user_status",
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "user_status";
        const map: Record<string, { text: string; color: string }> = {
          "0": { text: "正常", color: "green" },
          "1": { text: "停用", color: "orange" },
          "2": { text: "删除", color: "red" },
        };
        return editingThis ? (
          <Space>
            <Select value={editingValue} onChange={v => setEditingValue(v)} options={[
              { label: "正常", value: "0" }, { label: "停用", value: "1" }, { label: "删除", value: "2" }
            ]}/>
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <Tag color={map[record.user_status ?? "0"].color} style={{ cursor: "pointer" }}
               onClick={() => startEdit(record.id, "user_status", record.user_status)}>
            {map[record.user_status ?? "0"].text}
          </Tag>
        );
      },
    },
    {
      title: "部门",
      dataIndex: "dept_ids",
      key: "dept_ids",
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "dept_ids";
        if (editingThis) {
          return (
            <Space>
              <Select mode="multiple" value={editingValue} onChange={v => setEditingValue(v)} options={departments} style={{ minWidth: 260 }}/>
              <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
              <Button onClick={cancelEdit}>取消</Button>
            </Space>
          );
        }
        return <div style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "dept_ids")}>{renderAssocTags(record.id, "dept")}</div>;
      },
    },
    {
      title: "岗位",
      dataIndex: "post_ids",
      key: "post_ids",
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "post_ids";
        if (editingThis) {
          return (
            <Space>
              <Select mode="multiple" value={editingValue} onChange={v => setEditingValue(v)} options={posts} style={{ minWidth: 220 }}/>
              <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
              <Button onClick={cancelEdit}>取消</Button>
            </Space>
          );
        }
        return <div style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "post_ids")}>{renderAssocTags(record.id, "post")}</div>;
      },
    },
    {
      title: "角色权限",
      dataIndex: "role_ids",
      key: "role_ids",
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "role_ids";
        if (editingThis) {
          return (
            <Space>
              <Select mode="multiple" value={editingValue} onChange={v => setEditingValue(v)} options={roles} style={{ minWidth: 220 }}/>
              <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
              <Button onClick={cancelEdit}>取消</Button>
            </Space>
          );
        }
        return <div style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "role_ids")}>{renderAssocTags(record.id, "role")}</div>;
      },
    },
  ];

  return (
    <List canCreate={false}>
      <Table {...(tableProps as any)} rowKey="id" columns={columns as any} pagination={(tableProps as any).pagination} />
    </List>
  );
};
