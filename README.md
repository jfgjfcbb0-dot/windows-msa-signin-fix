# Windows MSA Sign-in Fix

修复 Windows 登录微软账户（Microsoft Account / Microsoft 365 / OneDrive / Xbox 账户）时出现「出错了。[xxxxxx] / An unexpected error occurred.」的 PowerShell 脚本。

适用于双系统时间不同步、身份缓存损坏、凭据管理器残留、WebView2/Edge 登录窗口缓存异常等常见场景。

## 用法

1. 右键开始菜单，选择「终端（管理员）」或「PowerShell（管理员）」。
2. 执行：

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
.\fix-msa-signin.ps1
```

脚本会依次执行 7 步：同步系统时间、清空 IdentityCRL 身份缓存、清空 IdentityCache / TokenBroker 缓存、清理 Microsoft 相关凭据管理器条目、清理 WebView2 / Edge 登录缓存、重置网络栈与 DNS、确认身份相关服务状态。

## 注意

- 脚本会删除本机保存的 Microsoft 账户登录缓存和凭据条目，执行前请确认你知道自己的账户密码，并关闭正在运行的 Outlook / OneDrive / Xbox 等应用。
- 执行后建议重启电脑，再重新登录微软账户。
- 如果仍失败，可按脚本末尾提示排查网络代理、热点登录和系统时区设置。
- 本脚本只针对 Windows 本机配置，不涉及任何账号密码输入或上传。

## 许可证

MIT License，详见 `LICENSE`。