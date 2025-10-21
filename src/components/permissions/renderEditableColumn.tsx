import React from "react";
import { Select, Input, Tag, Button, Space } from "antd";
import { RoleExpr } from "@/utility/supabaseClient";

export type EditableOptions = {
    type?: "input" | "select";
    selectOptions?: any[];
    tagMap?: Record<string, { label: string; color: string }>;
};

export type EditingState<T extends { id: number }> = {
    editing: { id: number | null; field: keyof T | null };
    editingValue: any;
    setEditing: (state: { id: number | null; field: keyof T | null }) => void;
    setEditingValue: (value: any) => void;
    saveEdit?: (id: number) => void; // 保存函数
    startEdit?: (id: number, field: keyof T, currentValue?: any) => void;
    cancelEdit?: () => void;
};

/**
 * 通用可编辑列渲染函数
 */
export function renderEditableColumnWithPermission<T extends { id: number }>(
    record: T,
    field: keyof T,
    hasPermission: boolean,
    editingState: EditingState<T>,
    options: EditableOptions = {}
): React.ReactNode {
    const { editing, editingValue, setEditing, setEditingValue, saveEdit,
        startEdit = (id: number, field: keyof T, currentValue?: any) => {
            setEditing({ id, field });
            setEditingValue(currentValue ?? null);
        },
        cancelEdit = () => {
            setEditing({ id: null, field: null });
            setEditingValue(null);
        }
    } = editingState;

    const editingThis = editing.id === record.id && editing.field === field;

    if (editingThis) {
        return (
            <Space>
                {options.type === "select" ? (
                    <Select
                        style={{ minWidth: 120 }}
                        value={editingValue}
                        onChange={setEditingValue}
                        options={options.selectOptions}
                    />
                ) : (
                    <Input
                        style={{ minWidth: 180 }}
                        value={editingValue}
                        onChange={(e) => setEditingValue(e.target.value)}
                    />
                )}
                <Button type="primary" onClick={() => { saveEdit?.(record.id); }} >
                    保存
                </Button>
                <Button onClick={cancelEdit}>取消</Button>
            </Space>
        );
    }

    // 没权限，渲染只读
    if (!hasPermission) {
        if (options.tagMap) {
            const tag = options.tagMap[String(record[field])];
            return tag ? <Tag color={tag.color}>{tag.label}</Tag> : String(record[field] ?? "—");
        }
        return String(record[field] ?? "—");
    }

    // 有权限，可点击编辑
    const content = options.tagMap
        ? (() => {
            const tag = options.tagMap[String(record[field])];
            return tag ? <Tag color={tag.color}>{tag.label}</Tag> : String(record[field] ?? "—");
        })()
        : String(record[field] ?? "—");

    return <span style={{ cursor: "pointer" }} onClick={() => startEdit(record.id, field, record[field])}>{content}</span>;
}
