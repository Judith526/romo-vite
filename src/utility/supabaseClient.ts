import { createClient } from "@refinedev/supabase";

// const SUPABASE_URL = "https://iwdfzvfqbtokqetmbmbp.supabase.co";
// const SUPABASE_KEY =
//   "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoiYW5vbiIsImlhdCI6MTYzMDU2NzAxMCwiZXhwIjoxOTQ2MTQzMDEwfQ._gr6kXGkQBi9BM9dx5vKaNKYj_DJN1xlkarprGpM_fU";
const SUPABASE_URL = import.meta.env.VITE_SUPABASE_URL ?? "";
const SUPABASE_KEY = import.meta.env.VITE_SUPABASE_KEY ?? "";

export const supabaseClient = createClient(SUPABASE_URL, SUPABASE_KEY, {
  db: {
    schema: "public",
  },
  auth: {
    persistSession: true,
  },
});


/**
 * 返回当前用户拥有的 role_key 列表（从 romo_system.users_role -> romo_system.role 联查）
 */
export async function getUserRoles(): Promise<string[]> {
  try {
    // 1. 获取当前登录用户
    const { data: userData, error: userError } = await supabaseClient.auth.getUser();
    if (userError) throw userError;
    const user = userData?.user;
    if (!user) return [];

    // 2. 从 users_role 联查 role 的 role_key
    // 我们用 alias: role:role_id(role_key) ，因此每行的形状类似 { role: { role_key: "admin" } }
    const { data, error } = await supabaseClient
      .schema("romo_system")
      .from("users_role")
      .select("role(role_key)")
      .eq("users_id", user.id);

    if (error) throw error;
    if (!data || !Array.isArray(data)) return [];

    // 3. 提取 role_key（注意 data 是数组）
    const roleKeys = (data as any[]).map((r) => r.role?.role_key).filter(Boolean) as string[];
    return roleKeys;
  } catch (err) {
    console.error("getUserRoles error:", err);
    return [];
  }
}

/**
 * 判断当前用户是否包含 'admin' 角色
 */
export async function checkIsAdmin(): Promise<boolean> {
  const roleExpr: RoleExpr = { role: 'admin' }; // 单纯判断 admin
  return userHasRole(roleExpr);
}


// 复杂权限表达式类型定义
export type RoleExpr =
  | { role: string }                // 单个角色
  | { and: RoleExpr[] }             // AND 多条件
  | { or: RoleExpr[] }              // OR 多条件
  | { not: RoleExpr };              // NOT 条件

//递归权限判断函数
export function checkRoleExpr(userRoles: string[], expr: RoleExpr): boolean {
  if ('role' in expr) {
    return userRoles.includes(expr.role);
  }
  if ('and' in expr) {
    return expr.and.every(e => checkRoleExpr(userRoles, e));
  }
  if ('or' in expr) {
    return expr.or.some(e => checkRoleExpr(userRoles, e));
  }
  if ('not' in expr) {
    return !checkRoleExpr(userRoles, expr.not);
  }
  return false;
}

// 异步封装判断当前用户是否有权限
export async function userHasRole(expr: RoleExpr): Promise<boolean> {
  const roles = await getUserRoles();
  return checkRoleExpr(roles, expr);
}

// 使用示例：(fdafen AND manager) OR (admin AND NOT guest)
// const roleExpr: RoleExpr = {
//   or: [
//     { and: [{ role: 'fdafen' }, { role: 'manager' }] },
//     { and: [{ role: 'admin' }, { not: { role: 'guest' } }] }
//   ]
// };
// const canEdit = await userHasRole(roleExpr);