import React, { useState, useEffect, useMemo } from "react";
import { useList, useUpdate, useMany } from "@refinedev/core";
import { Tree, Form, Input, Button, Card, Select, Tag, Drawer, Spin, Avatar } from "antd";
import { useDrawerForm } from "@refinedev/antd";
import { PlusOutlined, UserOutlined } from "@ant-design/icons";
import { TDeptCreate } from "./create";

const statusOptions = [
    { value: "0", label: "正常" },
    { value: "1", label: "停用" },
    { value: "2", label: "删除" },
];

const statusColorMap: Record<string, string> = { "0": "green", "1": "orange", "2": "red" };
const statusTextMap: Record<string, string> = { "0": "正常", "1": "停用", "2": "删除" };

export const TDeptDashboard: React.FC = () => {
    // 部门列表
    const { result: deptResult, query: deptQuery } = useList({
        resource: "depts",
        pagination: { mode: "off" },
        meta: { schema: "romo_system" },
    });
    const deptList = deptResult?.data || [];

    // 用户-部门关联表
    const { result: userDeptResult } = useList({
        resource: "users_depts",
        pagination: { mode: "off" },
        meta: { schema: "romo_system" },
    });
    const userDeptList = userDeptResult?.data || [];

    // 用户表
    const { result: userResult } = useList({
        resource: "users",
        pagination: { mode: "off" },
        meta: { schema: "romo_system" },
    });
    const userList = userResult?.data || [];

    const [selectedDept, setSelectedDept] = useState<any>(null);
    const [form] = Form.useForm();
    const { mutate } = useUpdate();

    // Drawer 新建部门
    const {
        formProps: createFormProps,
        drawerProps: createDrawerProps,
        show: showCreateDrawer,
        saveButtonProps: createSaveButtonProps,
        form: createForm,
    } = useDrawerForm({
        resource: "depts",
        action: "create",
        redirect: false,
        onMutationSuccess: () => deptQuery.refetch(),
        defaultFormValues: { depts_status: "0" },
        meta: { schema: "romo_system" },
    });

    useEffect(() => {
        if (createDrawerProps.open) {
            createForm.resetFields();
            createForm.setFieldsValue({ depts_status: "0" });
        }
    }, [createDrawerProps.open]);

    // ✅ 统计每个部门的成员数量（用 depts_id 匹配）
    const deptMemberCount = useMemo(() => {
        const count: Record<number, number> = {};
        userDeptList.forEach((item: any) => {
            if (item.del_flag === "0") {
                count[item.depts_id] = (count[item.depts_id] || 0) + 1;
            }
        });
        return count;
    }, [userDeptList]);

    const [memberDrawerDeptId, setMemberDrawerDeptId] = useState<number | null>(null);

    // ✅ 构建树结构
    const buildTree = (list: any[]) => {
        const map: Record<number, any> = {};
        list.forEach(item => {
            map[item.id] = {
                ...item,
                key: item.id,
                title: (
                    <span style={{ fontWeight: 500 }}>
                        {item.depts_name}
                        <Tag color={statusColorMap[item.depts_status]} style={{ marginLeft: 8 }}>
                            {statusTextMap[item.depts_status]}
                        </Tag>
                        {deptMemberCount[item.id] > 0 && (
                            <a
                                style={{ marginLeft: 8 }}
                                onClick={e => {
                                    e.stopPropagation();
                                    setMemberDrawerDeptId(item.id);
                                }}
                            >
                                成员({deptMemberCount[item.id]})
                            </a>
                        )}
                    </span>
                ),
                children: [],
            };
        });
        const tree: any[] = [];
        list.forEach(item => {
            if (item.parent_id && item.parent_id !== 0 && map[item.parent_id]) {
                map[item.parent_id].children.push(map[item.id]);
            } else {
                tree.push(map[item.id]);
            }
        });
        return tree;
    };

    // 点击部门节点 → 填充编辑表单
    const onSelect = (_: React.Key[], info: any) => {
        const node = info.node;
        setSelectedDept(node);
        form.setFieldsValue({
            depts_name: node.depts_name,
            parent_id: node.parent_id,
            depts_status: node.depts_status,
        });
    };

    // 更新部门信息
    const onFinish = (values: any) => {
        if (!selectedDept) return;
        mutate(
            {
                resource: "depts",
                id: selectedDept.id,
                values,
                meta: { schema: "romo_system" },
            },
            { onSuccess: () => deptQuery.refetch() }
        );
    };

    // 递归获取所有子孙节点
    const getDescendantIds = (list: any[], parentId: number): number[] => {
        const map: Record<number, number[]> = {};
        list.forEach(item => {
            if (!map[item.parent_id]) map[item.parent_id] = [];
            map[item.parent_id].push(item.id);
        });
        const result: number[] = [];
        const traverse = (id: number) => {
            const children = map[id] || [];
            children.forEach(childId => {
                result.push(childId);
                traverse(childId);
            });
        };
        traverse(parentId);
        return result;
    };

    // 父部门下拉选项（排除自己及所有子孙节点）
    const parentOptions = useMemo(() => {
        if (!selectedDept?.id) return deptList.map(item => ({ value: Number(item.id), label: item.depts_name }));
        const descendants = getDescendantIds(deptList, selectedDept.id);
        return deptList
            .filter(item => item.id !== undefined && Number(item.id) !== selectedDept.id && !descendants.includes(Number(item.id)))
            .map(item => ({ value: Number(item.id), label: item.depts_name }));
    }, [deptList, selectedDept]);

    // ✅ 当前 Drawer 展示的成员 users_id 列表
    const memberUserIds = useMemo(() => {
        if (!memberDrawerDeptId) return [];
        return userDeptList
            .filter(item => item.depts_id === memberDrawerDeptId && item.del_flag === "0")
            .map(item => item.users_id);
    }, [memberDrawerDeptId, userDeptList]);

    // 查询这些成员详情
    const { result: memberUsersResult, query: memberUsersQuery } = useMany({
        resource: "users",
        ids: memberUserIds,
        queryOptions: { enabled: memberUserIds.length > 0 },
        meta: { schema: "romo_system" },
    });

    const memberUsers = memberUsersResult?.data || [];
    const memberUsersLoading = memberUsersQuery.isLoading;

    // 部门树展开控制
    const [expandedKeys, setExpandedKeys] = useState<React.Key[]>([]);

    // 每次 deptList 更新时，默认展开所有节点
    useEffect(() => {
        if (deptList.length > 0) {
            const allKeys = deptList.map(item => item.id).filter(id => id !== undefined);
            setExpandedKeys(allKeys);
        }
    }, [deptList]);


    return (
        <div style={{ display: "flex", gap: 24 }}>
            {/* 部门树 */}
            <Card title="部门树" style={{ flex: 1 }} extra={<Button type="primary" icon={<PlusOutlined />} onClick={() => showCreateDrawer()}>新建部门</Button>}>
                {/* <Tree treeData={buildTree(deptList)} onSelect={onSelect} /> */}
                <Tree
                    treeData={buildTree(deptList)}
                    expandedKeys={expandedKeys}
                    onExpand={keys => setExpandedKeys(keys)} // 用户手动展开/折叠同步
                    defaultExpandAll={false} // 保留，但不依赖它
                    onSelect={onSelect}
                />
            </Card>

            {/* 编辑部门 */}
            <Card title="编辑部门" style={{ flex: 1 }}>
                <Form form={form} onFinish={onFinish} layout="vertical">
                    <Form.Item label="部门名称" name="depts_name" rules={[{ required: true }]}><Input /></Form.Item>
                    <Form.Item label="父部门" name="parent_id">
                        <Select options={[{ value: 0, label: "无" }, ...parentOptions]} allowClear />
                    </Form.Item>
                    <Form.Item label="状态" name="depts_status" rules={[{ required: true }]}><Select options={statusOptions} /></Form.Item>
                    <Button type="primary" htmlType="submit" disabled={!selectedDept}>保存</Button>
                </Form>
            </Card>

            {/* Drawer: 新建部门 */}
            <Drawer {...createDrawerProps} width={480}>
                <TDeptCreate formProps={createFormProps} saveButtonProps={createSaveButtonProps} />
            </Drawer>

            {/* Drawer: 部门成员 */}
            <Drawer open={!!memberDrawerDeptId} onClose={() => setMemberDrawerDeptId(null)} title="部门成员" width={400}>
                {memberUsersLoading ? <Spin /> : (
                    <div>
                        {memberUsers.length === 0 && <div>暂无成员</div>}
                        {memberUsers.map((user: any) => (
                            <div key={user.id} style={{ display: "flex", alignItems: "center", marginBottom: 12 }}>
                                <Avatar src={user.avatar} icon={<UserOutlined />} style={{ marginRight: 12 }} />
                                <span>{user.nickname || user.email}</span>
                            </div>
                        ))}
                    </div>
                )}
            </Drawer>
        </div>
    );
};
