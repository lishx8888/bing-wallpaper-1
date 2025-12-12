# Win7 终极双版本方案（真4K归档 + 199KB稳妥设置 + 立即清理199KB）

$folder = "$env:USERPROFILE\Pictures\BingWallpapers"
if(!(Test-Path $folder)){New-Item $folder -ItemType Directory -Force | Out-Null}

# 强制 TLS 1.2
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# 获取信息（用 uhd=1 API，确保有 urlbase 字段）
$json = Invoke-RestMethod "https://cn.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=zh-CN&uhd=1"

$baseUrl = "https://cn.bing.com"

# 日期用于4K归档（纯英文文件名，避免中文bug）
$dateStr = $json.images[0].enddate
$fileDate = $dateStr.Substring(2,6)  # 251212
$uhdFile = "$folder\Bing${fileDate}.jpg"  # Bing251212.jpg

# 199KB稳妥版临时文件
$safeFile = "$folder\BingTemp.jpg"

# === 第一步：下载真4K版（归档用）===
$true4KSuccess = $false
try {
    $uhdUrl = $baseUrl + $json.images[0].urlbase + "_UHD.jpg"
    Invoke-WebRequest $uhdUrl -OutFile $uhdFile -UseBasicParsing -TimeoutSec 45 -Headers @{
        "Referer"    = "https://cn.bing.com/"
        "User-Agent" = "Mozilla/5.0 (Windows NT 6.1; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/98.0.4758.102 Safari/537.36"
    } -ErrorAction Stop

    if ((Get-Item $uhdFile).Length -gt 500KB) {
        $true4KSuccess = $true
        $sizeMB = "{0:N1}" -f ((Get-Item $uhdFile).Length / 1MB)
        Write-Host "真4K下载成功！体积 $sizeMB MB → Bing${fileDate}.jpg" -ForegroundColor Green
    } else {
        throw "假图"
    }
} catch {
    Write-Host "真4K下载失败或为假图，仅用稳妥版设置壁纸" -ForegroundColor Yellow
}

# === 第二步：单独下载199KB稳妥版（用于设置壁纸）===
# 用 uhd=1 API 直接返回的链接（基本都是199KB稳妥版）
$safeUrl = $baseUrl + $json.images[0].url
Invoke-WebRequest $safeUrl -OutFile $safeFile -UseBasicParsing -TimeoutSec 30

Write-Host "199KB稳妥版下载完成，用于设置壁纸" -ForegroundColor Cyan

# === 第三步：清理30天前真4K归档（199KB临时文件不归档）===
Get-ChildItem $folder -File | Where-Object {
    $_.Name -match '^Bing\d{6}\.jpg$' -and $_.CreationTime -lt (Get-Date).AddDays(-30)
} | Remove-Item -Force -ErrorAction SilentlyContinue

# === 第四步：用199KB版设置壁纸（最稳）===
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
$null = [Wp]::SystemParametersInfo(20, 0, $safeFile, 3)

Start-Sleep -Milliseconds 800
1..10 | ForEach-Object { rundll32.exe user32.dll,UpdatePerUserSystemParameters }

# === 第五步：设置成功后立即删除199KB临时文件 ===
Remove-Item $safeFile -Force -ErrorAction SilentlyContinue

Write-Host "壁纸设置完成！199KB临时文件已清理" -ForegroundColor Green

if ($true4KSuccess) {
    Write-Host "真4K已永久归档：Bing${fileDate}.jpg（可手动查看收藏）" -ForegroundColor Green
} else {
    Write-Host "今日无真4K，仅桌面更新" -ForegroundColor Yellow
}

Write-Host "今日图片：$($json.images[0].copyright)" -ForegroundColor Cyan