import React, { useEffect, useState } from "react";
import { List, useTable } from "@refinedev/antd";
import { Table, Input, Select, Tag, Space, Button, message } from "antd";
import type { ColumnsType, TableProps } from "antd/es/table";
import { supabaseClient } from "../../../utility";


type UserRow = {
  id: string;
  nickname: string | null;
  email?: string | null;
  phone?: string | null;
  gender?: '0' | '1' | '2';            // 用户性别（0男 1女 2未知）
  users_status?: '0' | '1' | '2';       // 状态（0正常 1停用 2删除）
  remark?: string | null;
  created_at?: string | null;
};

type OptionItem = { value: number; label: string };

export const TUserDashboard: React.FC = () => {
  // 编辑状态
  const [editing, setEditing] = useState<{ userId: string | null; field: string | null }>({ userId: null, field: null, });
  const [editingValue, setEditingValue] = useState<any>(null);

  // 当前筛选
  const [filters, setFilters] = useState<any[]>([]);

  // 动态 select 语句
  function getSelect() {
    const hasDept = filters.some(f => f.field === "users_depts.depts_id" && f.value?.length);
    const hasPost = filters.some(f => f.field === "users_post.post_id" && f.value?.length);
    const hasRole = filters.some(f => f.field === "users_role.role_id" && f.value?.length);

    return [
      "*",
      "gender",
      "users_status",
      hasDept ? "users_depts!inner(depts_id)" : "users_depts(depts_id)",
      hasPost ? "users_post!inner(post_id)" : "users_post(post_id)",
      hasRole ? "users_role!inner(role_id)" : "users_role(role_id)"
    ].join(", ");
  }

  const { tableProps, tableQuery, setFilters: setTableFilters } = useTable<any>({
    resource: "users",
    meta: { schema: "romo_system", select: getSelect() },
    sorters: { initial: [{ field: "created_at", order: "asc" }] },
    syncWithLocation: false,
  });

  // 下拉选项
  const [departments, setDepartments] = useState<OptionItem[]>([]);
  const [posts, setPosts] = useState<OptionItem[]>([]);
  const [roles, setRoles] = useState<OptionItem[]>([]);
  // 加载下拉选项
  useEffect(() => {
    const loadOptions = async () => {
      const [d1, d2, d3] = await Promise.all([
        supabaseClient.schema("romo_system").from("depts").select("id,depts_name").order("depts_name").then(r => r.data || []),
        supabaseClient.schema("romo_system").from("post").select("id,post_name").order("post_name").then(r => r.data || []),
        supabaseClient.schema("romo_system").from("role").select("id,role_name").order("role_name").then(r => r.data || [])
      ]);

      setDepartments(d1.map(r => ({ value: r.id, label: r.depts_name })));
      setPosts(d2.map(r => ({ value: r.id, label: r.post_name })));
      setRoles(d3.map(r => ({ value: r.id, label: r.role_name })));
    };

    loadOptions().catch(console.error);
  }, []);

  // 用户关联缓存
  const [assocCache, setAssocCache] = useState<Record<string, { depts_ids: number[]; post_ids: number[]; role_ids: number[]; }>>({});
  // 关联缓存 加载当前页面用户关联数据
  useEffect(() => {
    const rows = tableProps?.dataSource ?? [];
    if (!rows.length) return;

    const userIds = Array.from(new Set(rows.map(r => r.id))).filter(Boolean) as string[];
    if (!userIds.length) return;

    const loadAssoc = async () => {
      const [ud, up, ur] = await Promise.all([
        supabaseClient.schema("romo_system").from("users_depts").select("users_id,depts_id").in("users_id", userIds).then(r => r.data || []),
        supabaseClient.schema("romo_system").from("users_post").select("users_id,post_id").in("users_id", userIds).then(r => r.data || []),
        supabaseClient.schema("romo_system").from("users_role").select("users_id,role_id").in("users_id", userIds).then(r => r.data || []),
      ]);

      const newCache: Record<string, any> = {};
      userIds.forEach(id => newCache[id] = { depts_ids: [], post_ids: [], role_ids: [] });

      const fillCache = (arr: any[], key: keyof typeof newCache[string], prop: string) => arr.forEach(item => {
        if (newCache[item.users_id]) newCache[item.users_id][key].push(item[prop]);
      });

      fillCache(ud, "depts_ids", "depts_id");
      fillCache(up, "post_ids", "post_id");
      fillCache(ur, "role_ids", "role_id");

      setAssocCache(prev => ({ ...prev, ...newCache }));
    };

    loadAssoc().catch(console.error);
  }, [tableProps?.dataSource]);

  // 启动编辑
  const startEdit = async (userId: string, field: string, currentValue?: any) => {
    setEditing({ userId, field });
    if (field === "depts_ids" || field === "post_ids" || field === "role_ids") {
      const cached = assocCache[userId];
      if (cached) {
        setEditingValue(cached[field as "depts_ids" | "post_ids" | "role_ids"] || []);
        return;
      }
      const tblMap: Record<string, string> = { depts_ids: "users_depts", post_ids: "users_post", role_ids: "users_role" };
      const colMap: Record<string, string> = { depts_ids: "depts_id", post_ids: "post_id", role_ids: "role_id" };
      const { data } = await supabaseClient.schema("romo_system").from(tblMap[field]).select(colMap[field]).eq("users_id", userId);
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
      if (field === "depts_ids" || field === "post_ids" || field === "role_ids") {
        const tblMap: Record<string, string> = { depts_ids: "users_depts", post_ids: "users_post", role_ids: "users_role" };
        const colMap: Record<string, string> = { depts_ids: "depts_id", post_ids: "post_id", role_ids: "role_id" };

        await supabaseClient.schema("romo_system").from(tblMap[field]).delete().eq("users_id", userId);
        if (Array.isArray(value) && value.length > 0) {
          const rows = (value as number[]).map((id) => ({
            users_id: userId,
            [colMap[field]]: id,
            del_flag: "0",
            created_at: new Date().toISOString(),
            updated_at: new Date().toISOString(),
          }));
          await supabaseClient.schema("romo_system").from(tblMap[field]).insert(rows);
        }
        setAssocCache((prev) => ({
          ...prev,
          [userId]: { ...(prev[userId] || { depts_ids: [], post_ids: [], role_ids: [] }), [field]: value || [] }
        }));
        message.success(field === "depts_ids" ? "部门保存成功" : field === "post_ids" ? "岗位保存成功" : "角色保存成功");
      } else {
        // 标量字段
        const updates: any = { updated_at: new Date().toISOString() };
        const fieldMap: Record<string, string> = {
          users_nickname: "nickname",
          users_email: "email",
          users_phone: "phone",
          users_gender: "gender",
          users_status: "users_status",
          remark: "remark",
        };
        const dbField = fieldMap[field] || field;
        updates[dbField] = value;

        const { error } = await supabaseClient.schema("romo_system").from("users").update(updates).eq("id", userId);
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
  const renderAssocTags = (userId: string, type: "depts" | "post" | "role") => {
    const cache = assocCache[userId];
    const ids = cache ? (type === "depts" ? cache.depts_ids : type === "post" ? cache.post_ids : cache.role_ids) : [];
    const options = type === "depts" ? departments : type === "post" ? posts : roles;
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

  // Table 筛选事件
  const handleTableChange: TableProps<UserRow>["onChange"] = (_pagination, tableFilters, _sorter) => {
    const newFilters: any[] = [
      { field: "gender", operator: "in", value: tableFilters.gender },
      { field: "users_status", operator: "in", value: tableFilters.users_status }
    ];
    if (tableFilters.depts_ids && tableFilters.depts_ids.length > 0) {
      newFilters.push({ field: "users_depts.depts_id", operator: "in", value: tableFilters.depts_ids });
    }
    if (tableFilters.post_ids && tableFilters.post_ids.length > 0) {
      newFilters.push({ field: "users_post.post_id", operator: "in", value: tableFilters.post_ids });
    }
    if (tableFilters.role_ids && tableFilters.role_ids.length > 0) {
      newFilters.push({ field: "users_role.role_id", operator: "in", value: tableFilters.role_ids });
    }
    setFilters(newFilters);
    setTableFilters(newFilters);
  };

  const columns: ColumnsType<UserRow> = [
    {
      title: "昵称",
      dataIndex: "nickname",
      key: "nickname",
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "users_nickname";
        return editingThis ? (
          <Space>
            <Input value={editingValue} onChange={e => setEditingValue(e.target.value)} />
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <span style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "users_nickname", record.nickname)}>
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
        const editingThis = editing.userId === record.id && editing.field === "users_email";
        return editingThis ? (
          <Space>
            <Input value={editingValue} onChange={e => setEditingValue(e.target.value)} />
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <span style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "users_email", record.email)}>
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
        const editingThis = editing.userId === record.id && editing.field === "users_phone";
        return editingThis ? (
          <Space>
            <Input value={editingValue} onChange={e => setEditingValue(e.target.value)} />
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <span style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "users_phone", record.phone)}>
            {record.phone ?? <span style={{ color: "#999" }}>—</span>}
          </span>
        );
      },
    },
    {
      title: "性别",
      // dataIndex: "gender",
      key: "gender",
      filters: [
        { text: "男", value: "0" },
        { text: "女", value: "1" },
        { text: "未知", value: "2" },
      ],
      filteredValue: filters.find(f => f.field === "gender")?.value || null,
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "users_gender";
        const map = { "0": "男", "1": "女", "2": "未知" };
        return editingThis ? (
          <Space>
            <Select value={editingValue} onChange={v => setEditingValue(v)} options={[
              { label: "男", value: "0" }, { label: "女", value: "1" }, { label: "未知", value: "2" }
            ]} />
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <span style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "users_gender", record.gender)}>
            {map[record.gender ?? "2"]}
          </span>
        );
      },
    },
    {
      title: "状态",
      // dataIndex: "users_status",
      key: "users_status",
      filters: [
        { text: "正常", value: "0" },
        { text: "停用", value: "1" },
        { text: "删除", value: "2" },
      ],
      filteredValue: filters.find(f => f.field === "users_status")?.value || null,
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "users_status";
        const map: Record<string, { text: string; color: string }> = {
          "0": { text: "正常", color: "green" },
          "1": { text: "停用", color: "orange" },
          "2": { text: "删除", color: "red" },
        };
        return editingThis ? (
          <Space>
            <Select value={editingValue} onChange={v => setEditingValue(v)} options={[
              { label: "正常", value: "0" }, { label: "停用", value: "1" }, { label: "删除", value: "2" }
            ]} />
            <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
            <Button onClick={cancelEdit}>取消</Button>
          </Space>
        ) : (
          <Tag color={map[record.users_status ?? "0"].color} style={{ cursor: "pointer" }}
            onClick={() => startEdit(record.id, "users_status", record.users_status)}>
            {map[record.users_status ?? "0"].text}
          </Tag>
        );
      },
    },
    {
      title: "部门",
      // dataIndex: "depts_ids", // 不绑定 dataIndex 避免自动生成 REST 查询
      key: "depts_ids",
      filters: departments.map(d => ({ text: d.label, value: d.value })),
      filteredValue: filters.find(f => f.field === "users_depts.depts_id")?.value || null,
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "depts_ids";
        if (editingThis) {
          return (
            <Space>
              <Select mode="multiple" value={editingValue} onChange={v => setEditingValue(v)} options={departments} style={{ minWidth: 260 }} />
              <Button type="primary" onClick={() => saveEdit(record.id)}>保存</Button>
              <Button onClick={cancelEdit}>取消</Button>
            </Space>
          );
        }
        return <div style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, "depts_ids")}>{renderAssocTags(record.id, "depts")}</div>;
      },
    },
    {
      title: "岗位",
      // dataIndex: "post_ids",
      key: "post_ids",
      filters: posts.map(p => ({ text: p.label, value: p.value })),
      filteredValue: filters.find(f => f.field === "users_post.post_id")?.value || null,
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "post_ids";
        if (editingThis) {
          return (
            <Space>
              <Select mode="multiple" value={editingValue} onChange={v => setEditingValue(v)} options={posts} style={{ minWidth: 220 }} />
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
      // dataIndex: "role_ids",
      key: "role_ids",
      filters: roles.map(r => ({ text: r.label, value: r.value })),
      filteredValue: filters.find(f => f.field === "users_role.role_id")?.value || null,
      render: (_: any, record) => {
        const editingThis = editing.userId === record.id && editing.field === "role_ids";
        if (editingThis) {
          return (
            <Space>
              <Select mode="multiple" value={editingValue} onChange={v => setEditingValue(v)} options={roles} style={{ minWidth: 220 }} />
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
      <Table {...(tableProps as any)} rowKey="id" columns={columns as any} pagination={(tableProps as any).pagination} onChange={handleTableChange} />
    </List>
  );
};
