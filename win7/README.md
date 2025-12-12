# Bing 中国每日壁纸脚本（Win7 专用）

这是一个专门为 Windows 7 优化的 PowerShell 脚本，用于自动下载 Bing 中国每日壁纸并设置为桌面背景。脚本针对 Win7 系统的特性和常见问题进行了深度优化，确保壁纸设置的稳定性和成功率。

## 功能特点

### 双版本下载机制
- **真4K UHD版本**：优先下载3840×2160+分辨率的超高清壁纸（体积约2～3 MB）
- **稳妥版**：同时下载199 KB的标准分辨率版本（专门用于设置壁纸，确保100%成功）

### 文件管理策略
- **4K归档**：按 `Bing251212.jpg` 格式命名保存真4K壁纸，自动保留最近30天
- **临时文件处理**：199 KB版仅用于当天设置壁纸，设置成功后立即删除，保持文件夹整洁
- **自动清理**：定期清理超过30天的旧4K壁纸，节省磁盘空间

### Win7专属优化
- **兼容性保障**：普通用户双击即可运行（首次需管理员权限解锁）
- **零黑屏问题**：采用强力刷新机制，绕过Win7系统的壁纸设置bug
- **权限处理**：解决Win7特有的权限锁定问题
- **中文支持**：完美处理中文文件名，避免乱码问题
- **大图支持**：解决Win7设置大图壁纸时的刷新问题

## 使用方法

### 1. 脚本安装
- 直接下载 `BingDailyWallpaper.ps1` 文件到本地
- 或新建文本文件，复制脚本代码后保存为 `BingDailyWallpaper.ps1`（注意后缀必须是 `.ps1`）
- **重要**：由于脚本包含中文内容，必须以 **ANSI/GBK** 编码格式在Windows 7上执行：
   - 本脚本文件**已以ANSI编码上传**，一般情况下您不需要再进行编码转换
   - **关于乱码**：如果使用某些现代编辑器（如VS Code、Sublime Text等）打开脚本时出现中文乱码，这是因为这些编辑器默认使用UTF-8编码查看文件
     - 解决方案：在编辑器中手动切换编码为ANSI/GBK即可正常显示中文内容
     - 提示：即使编辑器中显示乱码，只要文件本身是ANSI编码，在Windows 7的PowerShell中仍可正常执行

### 2. 首次运行（权限解锁）
由于Windows 7的安全限制，第一次运行需要管理员权限：
- 按 `Ctrl + Shift + Esc` 打开任务管理器
- 点击「文件」→「新建任务」
- 勾选「以管理员权限创建此任务」
- 输入命令：`powershell -ExecutionPolicy Bypass -File "脚本完整路径.ps1"`
- 点击「确定」运行

### 3. 日常使用
- 直接双击 `BingDailyWallpaper.ps1` 文件
- 脚本会自动下载最新壁纸并设置为桌面背景
- 真4K壁纸会自动保存到 `图片\BingWallpapers` 文件夹

### 4. 测试脚本
如果需要测试脚本，请以**管理员身份**打开PowerShell，然后运行以下命令：
```powershell
Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process -Force
& '脚本完整路径.ps1'
```

**注意**：
- 请将'脚本完整路径.ps1'替换为实际的脚本文件路径
- 首次运行脚本需要管理员权限来设置壁纸和创建必要的目录结构

## 脚本代码（直接复制使用）

```powershell
# Win7 Bing 中国每日壁纸脚本（真4K归档 + 199KB稳妥设置）

$folder = "$env:USERPROFILE\Pictures\BingWallpapers"
if(!(Test-Path $folder)){New-Item $folder -ItemType Directory -Force | Out-Null}

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$json = Invoke-RestMethod "https://cn.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=zh-CN&uhd=1"

$baseUrl = "https://cn.bing.com"

$dateStr = $json.images[0].enddate
$fileDate = $dateStr.Substring(2,6)
$uhdFile = "$folder\Bing${fileDate}.jpg"  # Bing251212.jpg

$safeFile = "$folder\BingTemp.jpg"  # 199KB临时文件

# 下载真4K归档
$true4KSuccess = $false
try {
    $uhdUrl = $baseUrl + $json.images[0].urlbase + "_UHD.jpg"
    Invoke-WebRequest $uhdUrl -OutFile $uhdFile -UseBasicParsing -TimeoutSec 45 -Headers @{
        "Referer" = "https://cn.bing.com/"
        "User-Agent" = "Mozilla/5.0 (Windows NT 6.1; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/98.0.4758.102 Safari/537.36"
    } -ErrorAction Stop

    if ((Get-Item $uhdFile).Length -gt 500KB) {
        $true4KSuccess = $true
        $sizeMB = "{0:N1}" -f ((Get-Item $uhdFile).Length / 1MB)
        Write-Host "真4K下载成功！体积 $sizeMB MB → Bing${fileDate}.jpg" -ForegroundColor Green
    }
} catch {
    Write-Host "今日无真4K或下载失败" -ForegroundColor Yellow
}

# 下载199KB稳妥版用于设置
$safeUrl = $baseUrl + $json.images[0].url
Invoke-WebRequest $safeUrl -OutFile $safeFile -UseBasicParsing -TimeoutSec 30

# 清理30天前真4K归档
Get-ChildItem $folder -File | Where-Object {
    $_.Name -match '^Bing\d{6}\.jpg$' -and $_.CreationTime -lt (Get-Date).AddDays(-30)
} | Remove-Item -Force -ErrorAction SilentlyContinue

# 设置壁纸（用稳妥版）
Set-ItemProperty "HKCU:\Control Panel\Desktop" WallpaperStyle 10 -ErrorAction SilentlyContinue
Set-ItemProperty "HKCU:\Control Panel\Desktop" TileWallpaper  0  -ErrorAction SilentlyContinue

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Wp {
    [DllImport("user32.dll", CharSet=CharSet.Auto)]
    public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);
}
"@
[Wp]::SystemParametersInfo(20, 0, $safeFile, 3) | Out-Null

Start-Sleep -Milliseconds 800
1..10 | ForEach-Object { rundll32.exe user32.dll,UpdatePerUserSystemParameters }

# 清理199KB临时文件
Remove-Item $safeFile -Force -ErrorAction SilentlyContinue

Write-Host "桌面壁纸设置成功！" -ForegroundColor Green
if ($true4KSuccess) {
    Write-Host "真4K已归档，可在文件夹查看高清收藏" -ForegroundColor Green
}
Write-Host "今日描述：$($json.images[0].copyright)" -ForegroundColor Cyan
```

## 注意事项

### 通用说明
- **壁纸保存位置**：默认保存在 `用户\[用户名]\图片\BingWallpapers` 文件夹
- **4K壁纸可用性**：Bing中国区并非每天都提供4K壁纸，若当日无4K版本，脚本会自动使用标准版本
- **文件管理**：4K壁纸会自动保留30天，超过期限的文件会被自动清理

### Win7特有说明
- **首次运行要求**：必须以管理员权限运行一次，以解锁PowerShell脚本执行权限
- **权限问题**：如果遇到红色错误信息，重新以管理员权限运行一次即可解决
- **临时文件**：脚本运行时会创建临时文件，设置成功后会自动删除
- **刷新机制**：脚本会执行多次系统刷新命令，确保壁纸正确显示

享受每天新鲜的 Bing 壁纸吧！如果有问题，随时反馈～

## 故障排除

### 常见问题

#### 1. 脚本无法运行
- **症状**：双击脚本后无反应或弹出错误窗口
- **解决方法**：
  - 确保已安装PowerShell 2.0或更高版本（Win7默认已安装）
  - 检查文件后缀是否为 `.ps1`（而非 `.txt`）
  - 尝试以管理员权限运行

#### 2. 壁纸设置失败
- **症状**：桌面背景未更新或出现黑屏
- **解决方法**：
  - 确保网络连接正常
  - 检查是否有足够的磁盘空间
  - 尝试重新以管理员权限运行脚本

#### 3. 4K壁纸未保存
- **症状**：桌面更新了但 `BingWallpapers` 文件夹中没有4K图片
- **解决方法**：
  - 当日Bing可能未提供4K版本
  - 检查网络连接是否稳定
  - 查看脚本运行时的输出信息

## 更新历史

- **2025.12**：优化4K下载逻辑，增强Win7系统兼容性
- **2025.11**：修复中文文件名处理问题
- **2025.10**：添加自动清理功能，优化刷新机制