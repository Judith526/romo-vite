// src/hooks/usePermission.ts
import { useEffect, useState } from "react";
import { RoleExpr, userHasRole } from "@/utility/supabaseClient";

/**
 * 通用权限 Hook
 * @param expr 角色表达式 RoleExpr
 * @returns { hasPermission, loading, reload }
 */
export function usePermission(expr: RoleExpr) {
  const [hasPermission, setHasPermission] = useState<boolean | null>(null);

  const check = async () => {
    try {
      const res = await userHasRole(expr);
      setHasPermission(res);
    } catch {
      setHasPermission(false);
    }
  };

  useEffect(() => {
    check();
  }, []);

  return { hasPermission, loading: hasPermission === null, reload: check };
}
