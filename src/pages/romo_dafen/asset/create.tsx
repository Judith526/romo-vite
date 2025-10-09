import React, { useState } from "react";
import { Form, Input, Select, Button, message } from "antd";
import { supabaseClient } from "../../../utility";
import { useGetIdentity } from "@refinedev/core";

const assetTypeOptions = [
  { label: "群组", value: "group" },
];

export const TAssetCreate: React.FC<{ onSuccess: () => void }> = ({ onSuccess }) => {
  const [form] = Form.useForm();
  const { data: currentUser } = useGetIdentity<{ id: string; name: string }>();
  const [contentValues, setContentValues] = useState<any>({});

  const handleContentChange = (field: string, value: any) =>
    setContentValues((prev: any) => ({ ...prev, [field]: value }));

  const onFinish = async (values: any) => {
    try {
      const insertData = {
        ...values,
        owner_id: currentUser?.id,
        asset_type: "group",
        content: contentValues,
      };

      const { error } = await supabaseClient
        .schema("romo_dafen")
        .from("asset")
        .insert([insertData]);

      if (error) throw error;
      message.success("创建成功");
      form.resetFields();
      setContentValues({});
      onSuccess();
    } catch (err: any) {
      message.error(err.message || "创建失败");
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
        <Select options={assetTypeOptions} />
      </Form.Item>

      {/* 群组类型表单 */}
      <Form.Item label="群ID">
        <Input onChange={(e) => handleContentChange("group_id", e.target.value)} />
      </Form.Item>
      <Form.Item label="群名称">
        <Input onChange={(e) => handleContentChange("group_name", e.target.value)} />
      </Form.Item>
      <Form.Item label="群链接">
        <Input onChange={(e) => handleContentChange("group_link", e.target.value)} />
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
