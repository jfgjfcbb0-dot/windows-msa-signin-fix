# fix-msa-signin.ps1
# 修复 Windows 登录微软账户时报错："出错了。[xxxxxx] / An unexpected error occurred."
# 用法：右键开始菜单 -> 终端(管理员) / PowerShell(管理员)，然后执行：
#   Set-ExecutionPolicy Bypass -Scope Process -Force
#   .\fix-msa-signin.ps1

#Requires -RunAsAdministrator
$ErrorActionPreference = 'SilentlyContinue'

Write-Host "===== [1/7] 校验并强制同步系统时间 =====" -ForegroundColor Cyan
# 双系统常见坑：硬件时钟一个当 UTC、一个当本地时间，差 8 小时会让 OAuth/JWT 校验直接失败
w32tm /unregister | Out-Null
w32tm /register | Out-Null
net start w32time | Out-Null
w32tm /config /update /manualpeerlist:"time.windows.com,0x9 ntp.aliyun.com,0x9" | Out-Null
w32tm /resync /force
Write-Host "当前时间：$(Get-Date)" -ForegroundColor Green

Write-Host "===== [2/7] 清空 IdentityCRL 存储的登录身份 =====" -ForegroundColor Cyan
# 这是微软社区里对应"无法登录微软账户"最常被点名的注册表项
Remove-Item "HKU:\.DEFAULT\Software\Microsoft\IdentityCRL\StoredIdentities\*" -Recurse -Force
Remove-Item "HKCU:\Software\Microsoft\IdentityCRL\StoredIdentities\*" -Recurse -Force
Write-Host "已清空 StoredIdentities" -ForegroundColor Green

Write-Host "===== [3/7] 清空本地身份缓存 IdentityCache =====" -ForegroundColor Cyan
Remove-Item "$env:LOCALAPPDATA\Microsoft\IdentityCache" -Recurse -Force
Remove-Item "$env:LOCALAPPDATA\Microsoft\TokenBroker\Cache" -Recurse -Force
Write-Host "已清空 IdentityCache / TokenBroker 缓存" -ForegroundColor Green

Write-Host "===== [4/7] 清空凭据管理器里的 MicrosoftAccount / OneDrive / Xbox 条目 =====" -ForegroundColor Cyan
$targets = cmdkey /list | Select-String -Pattern 'Target:.*(MicrosoftAccount|OneDrive|Xbox|microsoftonline|live\.com)' |
    ForEach-Object { ($_ -replace 'Target:\s*', '').Trim() }
foreach ($t in $targets) {
    cmdkey /delete:"$t" | Out-Null
    Write-Host "  已删除凭据：$t"
}
if (-not $targets) { Write-Host "  未发现残留 Microsoft 凭据" }

Write-Host "===== [5/7] 清空 WebView2 / Edge 缓存（登录弹窗就是它渲染的） =====" -ForegroundColor Cyan
$cacheRoots = @(
    "$env:LOCALAPPDATA\Microsoft\EdgeWebView\User Data\Default\Cache",
    "$env:LOCALAPPDATA\Microsoft\EdgeWebView\User Data\Default\Code Cache",
    "$env:LOCALAPPDATA\Microsoft\EdgeWebView\User Data\Default\GPUCache",
    "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache",
    "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Code Cache"
)
foreach ($c in $cacheRoots) {
    if (Test-Path $c) {
        Get-ChildItem $c -Force | Remove-Item -Recurse -Force
        Write-Host "  已清：$c"
    }
}

Write-Host "===== [6/7] 重置网络栈 + 刷新 DNS =====" -ForegroundColor Cyan
ipconfig /flushdns | Out-Null
netsh winsock reset | Out-Null
netsh int ip reset | Out-Null
# 放行微软认证端点（如果你之前手动改过防火墙规则）
Write-Host "请确认已关闭 VPN / 代理 / 广告拦截插件后再重试登录" -ForegroundColor Yellow

Write-Host "===== [7/7] 确保关键身份服务处于可用状态 =====" -ForegroundColor Cyan
$svcs = 'wlidsvc','AppXSvc','ClipSVC','TokenBroker'
foreach ($s in $svcs) {
    Set-Service $s -StartupType Manual
    Start-Service $s
    Write-Host "  $s : $((Get-Service $s).Status)"
}

Write-Host "`n===== 完成，建议现在重启电脑，再去 设置 -> 账户 登录微软账户 =====" -ForegroundColor Green
Write-Host "如果重启后仍报同样的 6 字符 tag 错误：" -ForegroundColor Yellow
Write-Host "  1) 换手机热点试一次（排除家里宽带对 login.live.com 的干扰）"
Write-Host "  2) 浏览器打开 https://account.live.com 先在网页端登录成功，再回 Windows 登录"
Write-Host "  3) 检查时区：设置 -> 时间和语言 -> 时区应为 (UTC+08:00) 北京，且不要勾选'自动设置时区'以外的怪选项"
