import React, { useState, useEffect } from "react";
import { Form, Input, Select, Button, message } from "antd";
import { supabaseClient } from "../../../utility";

export const TAssetEdit: React.FC<{ record: any; onSuccess: () => void }> = ({
  record,
  onSuccess,
}) => {
  const [form] = Form.useForm();
  const [contentValues, setContentValues] = useState<any>(record.content || {});

  useEffect(() => {
    form.setFieldsValue({
      asset_name: record.asset_name,
      asset_type: "group",
    });
  }, [record]);

  const handleContentChange = (field: string, value: any) =>
    setContentValues((prev: any) => ({ ...prev, [field]: value }));

  const onFinish = async (values: any) => {
    try {
      const updateData = {
        ...values,
        asset_type: "group",
        content: contentValues,
      };

      const { error } = await supabaseClient
        .schema("romo_dafen")
        .from("asset")
        .update(updateData)
        .eq("id", record.id);

      if (error) throw error;
      message.success("更新成功");
      onSuccess();
    } catch (err: any) {
      message.error(err.message || "更新失败");
    }
  };

  return (
    <Form form={form} layout="vertical" onFinish={onFinish}>
      <Form.Item
        label="资产名称"
        name="asset_name"
        rules={[{ required: true, message: "请输入资产名称" }]}
      >
        <Input />
      </Form.Item>

      <Form.Item
        label="资产类型"
        name="asset_type"
        initialValue="group"
        rules={[{ required: true }]}
      >
        <Select options={[{ label: "群组", value: "group" }]} />
      </Form.Item>

      {/* 群组信息字段 */}
      <Form.Item label="群ID">
        <Input
          value={contentValues.group_id || ""}
          onChange={(e) => handleContentChange("group_id", e.target.value)}
        />
      </Form.Item>
      <Form.Item label="群名称">
        <Input
          value={contentValues.group_name || ""}
          onChange={(e) => handleContentChange("group_name", e.target.value)}
        />
      </Form.Item>
      <Form.Item label="群链接">
        <Input
          value={contentValues.group_link || ""}
          onChange={(e) => handleContentChange("group_link", e.target.value)}
        />
      </Form.Item>

      <Form.Item label="备注">
        <Input.TextArea
          value={contentValues.remark || ""}
          onChange={(e) => handleContentChange("remark", e.target.value)}
        />
      </Form.Item>

      <Button type="primary" htmlType="submit">
        保存
      </Button>
    </Form>
  );
};
