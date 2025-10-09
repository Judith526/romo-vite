import { BrowserRouter, Route, Routes, Outlet, Navigate } from "react-router";
import { Refine, Authenticated, } from "@refinedev/core";
import routerProvider, { NavigateToResource, CatchAllNavigate, UnsavedChangesNotifier, DocumentTitleHandler, } from "@refinedev/react-router";
import { DevtoolsPanel, DevtoolsProvider } from "@refinedev/devtools";
import { RefineKbar, RefineKbarProvider } from "@refinedev/kbar";

// 前端样式
import {
  ErrorComponent,
  useNotificationProvider,
  // ThemedLayout,
  // ThemedSider,
  // ThemedTitle,
} from "@refinedev/antd";
import "@refinedev/antd/dist/reset.css";
import { App as AntdApp, ConfigProvider } from "antd";
import { GithubOutlined, AppstoreOutlined } from "@ant-design/icons";

import { ColorModeContextProvider } from "./contexts/color-mode";
import { ThemedLayout,ThemedHeader,ThemedSider,ThemedTitle, } from "./components/layout";

// supabase 后端服务
import { dataProvider, liveProvider } from "@refinedev/supabase";
import { supabaseClient } from "./utility";
import { AuthPage } from "./pages/auth";
import authProvider from "./provider/authProvider";

//自定义功能
import { TUserDashboard, TDeptDashboard, TRoleDashboard, TPostDashboard } from "./pages/romo_system";
import { TAssetDashboard } from "./pages/romo_dafen";

function App() {
  return (
    <BrowserRouter>
      <div style={{ background: "#1677ff", color: "#fff", padding: "4px 16px", textAlign: "center" }}>
        🚀 欢迎使用数据管理系统！
      </div>
      <RefineKbarProvider>
        <ColorModeContextProvider>
        {/* <ConfigProvider
          theme={{
            token: {
              colorPrimary: "#3ecf8e",
              colorText: "#80808a",
              colorError: "#fa541c",
              colorBgLayout: "#f0f2f5",
              colorLink: "#3ecf8e",
              colorLinkActive: "#3ecf8e",
              colorLinkHover: "#3ecf8e",
            },
          }}
        > */}
          <AntdApp>
            <DevtoolsProvider>
              <Refine
                dataProvider={dataProvider(supabaseClient)}
                liveProvider={liveProvider(supabaseClient)}
                authProvider={authProvider}
                routerProvider={routerProvider}
                notificationProvider={useNotificationProvider}
                options={{
                  syncWithLocation: true,
                  warnWhenUnsavedChanges: true,
                  projectId: "lbPq2D-6XcsGl-yka7Ae",
                  title: {
                    text: "数据管理系统",
                    // icon: <AppstoreOutlined style={{ fontSize: 20 }} />,
                    icon: <img src="/Volcano-logo.ico" alt="logo" style={{ width: "1.5em", }} />
                  },
                }}
                resources={[
                  { name: "organization", meta: { label: "组织管理", }, }, 
                  { name: "romo_sys_user", list: "/romo_system/user", meta: { label: "用户管理", parent: "organization", }, }, 
                  { name: "romo_sys_dept", list: "/romo_system/dept", meta: { label: "部门管理", parent: "organization", }, }, 
                  { name: "romo_sys_post", list: "/romo_system/post", meta: { label: "岗位管理", parent: "organization", }, }, 
                  { name: "romo_sys_role", list: "/romo_system/role", meta: { label: "权限管理", parent: "organization", }, },
                  { name: "romo_dafen", meta: { label: "打粉管理", }, },
                  { name: "romo_dafen_asset", list: "/romo_dafen/asset", meta: { label: "资产管理", parent: "romo_dafen", }, },
                ]}
              >
                <Routes>
                  <Route
                    element={
                      <Authenticated key="authenticated-routes" fallback={<CatchAllNavigate to="/login" />} >
                        <ThemedLayout Header={ThemedHeader} Sider={ThemedSider} Title={ThemedTitle}>
                          <Outlet />
                        </ThemedLayout>
                      </Authenticated>
                    }
                  >
                    <Route index element={<NavigateToResource resource="romo_sys_user" />} />

                    <Route path="/romo_system/user">
                      <Route index element={<TUserDashboard />} />
                    </Route>
                    <Route path="/romo_system/dept">
                      <Route index element={<TDeptDashboard />} />
                    </Route>
                    <Route path="/romo_system/role">
                      <Route index element={<TRoleDashboard />} />
                    </Route>
                    <Route path="/romo_system/post">
                      <Route index element={<TPostDashboard />} />
                    </Route>

                    <Route path="/romo_dafen/asset">
                      <Route index element={<TAssetDashboard />} />
                    </Route>
                  </Route>

                  <Route
                    element={
                      <Authenticated key="auth-pages" fallback={<Outlet />}>
                        <Navigate to="/" />
                      </Authenticated>
                    }
                  >
                    <Route
                      path="/login"
                      element={
                        <AuthPage
                          type="login"
                          providers={[]}
                          rememberMe={false}
                          formProps={{
                            initialValues: {
                              email: "user1@example.com",
                              password: "123456",
                            },
                          }}
                        />
                      }
                    />
                    <Route path="/register" element={<AuthPage type="register" />} />
                    <Route path="/forgot-password" element={<AuthPage type="forgotPassword" />} />
                    <Route path="/update-password" element={<AuthPage type="updatePassword" />} />
                  </Route>

                  <Route
                    element={
                      <Authenticated key="catch-all">
                        <ThemedLayout>
                          <Outlet />
                        </ThemedLayout>
                      </Authenticated>
                    }
                  >
                    <Route path="*" element={<ErrorComponent />} />
                  </Route>
                </Routes>
                <RefineKbar />
                <UnsavedChangesNotifier />
                <DocumentTitleHandler />
              </Refine>
              <DevtoolsPanel />
            </DevtoolsProvider>
          </AntdApp>
        {/* </ConfigProvider> */}
        </ColorModeContextProvider>
      </RefineKbarProvider>
    </BrowserRouter>
  );
}

export default App;
