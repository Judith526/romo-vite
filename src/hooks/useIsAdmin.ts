// src/hooks/useIsAdmin.ts
import { useEffect, useState } from "react";
import { checkIsAdmin } from "../utility/supabaseClient";

export function useIsAdmin() {
  const [isAdmin, setIsAdmin] = useState<boolean | null>(null); // null 表示还在加载
  useEffect(() => {
    let mounted = true;
    checkIsAdmin()
      .then((res) => mounted && setIsAdmin(res))
      .catch(() => mounted && setIsAdmin(false));
    return () => {
      mounted = false;
    };
  }, []);
  return { isAdmin, reload: async () => setIsAdmin(await checkIsAdmin()) };
}
