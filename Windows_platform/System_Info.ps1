<#
.SYNOPSIS
    电脑详细信息收集脚本
.DESCRIPTION
    收集并输出电脑详细硬件与系统信息。
    涵盖系统、CPU、内存、磁盘、网络、显卡、软件、服务、用户、电池及 BIOS 信息。
    支持自动导出报告至临时目录，便于归档或分享。
.AUTHOR
    幸运锦鲤 (luckykoi)
.CREATED
    2025-03-04 17:40:06
.VERSION
    PowerShell 5.1+
.LINK
    https://github.com/luckykoi/
.EXAMPLE
    .\System_Info.ps1
.EXAMPLE
    # 以管理员身份运行以获取完整信息
    Start-Process powershell -Verb RunAs -FilePath ".\System_Info.ps1"
.NOTES
    部分信息（如 BIOS 序列号、详细硬件信息）需要管理员权限才能完整获取。
    默认使用 Get-WmiObject，适用于 Windows PowerShell 5.1。
#>

# 加载公共多语言支持库 Common_Lib/i18n.ps1
$__i18nDir = $PSScriptRoot
while ($__i18nDir -and -not (Test-Path (Join-Path $__i18nDir "Common_Lib\i18n.ps1"))) {
    $__i18nDir = Split-Path $__i18nDir -Parent
}
if (-not $__i18nDir) {
    Write-Host "[X] 找不到公共库 Common_Lib/i18n.ps1，请确认仓库文件完整。" -ForegroundColor Red
    exit 1
}
. (Join-Path $__i18nDir "Common_Lib\i18n.ps1")
Remove-Variable __i18nDir -ErrorAction SilentlyContinue


# 检查管理员权限
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

# 在最开始启动转录，确保所有输出都被捕获到报告中
$outputPath = "$env:TEMP\SystemInfo_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
$null = Start-Transcript -Path $outputPath -Append

# 颜色输出函数
function Write-Color {
    param($Text, $Color = "White")
    Write-Host $Text -ForegroundColor $Color
}

# 分隔线
function Write-Separator {
    Write-Host ("=" * 62) -ForegroundColor Cyan
}

# 标题
Write-Color "╔════════════════════════════════════════════════════════════╗" "Green"
Write-Color (T "║                    电脑详细信息报告                        ║" "║            Detailed Computer Information Report            ║") "Green"
Write-Color "╚════════════════════════════════════════════════════════════╝" "Green"
Write-Separator
Write-Host (T "生成时间：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" "Generated at: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')") -ForegroundColor Yellow
Write-Separator

# 1. 系统信息
Write-Color (T "`n【1】系统信息" "`n[1] System Information") "Magenta"
$os = Get-WmiObject -Class Win32_OperatingSystem
$cs = Get-WmiObject -Class Win32_ComputerSystem
Write-Host (T "操作系统：$($os.Caption)" "OS: $($os.Caption)")
Write-Host (T "版本号：$($os.Version)" "Version: $($os.Version)")
Write-Host (T "系统架构：$($os.OSArchitecture)" "System Architecture: $($os.OSArchitecture)")
Write-Host (T "计算机名：$($cs.Name)" "Computer Name: $($cs.Name)")
Write-Host (T "制造商：$($cs.Manufacturer)" "Manufacturer: $($cs.Manufacturer)")
Write-Host (T "型号：$($cs.Model)" "Model: $($cs.Model)")
Write-Host (T "系统目录：$($os.SystemDirectory)" "System Directory: $($os.SystemDirectory)")
Write-Host (T "启动时间：$($os.ConvertToDateTime($os.LastBootUpTime))" "Boot Time: $($os.ConvertToDateTime($os.LastBootUpTime))")
Write-Host (T "运行时间：$((New-TimeSpan -Start $os.ConvertToDateTime($os.LastBootUpTime) -End (Get-Date)).ToString('d\.hh\:mm\:ss'))" "Uptime: $((New-TimeSpan -Start $os.ConvertToDateTime($os.LastBootUpTime) -End (Get-Date)).ToString('d\.hh\:mm\:ss'))")

# 2. CPU 信息
Write-Color (T "`n【2】CPU 信息" "`n[2] CPU Information") "Magenta"
$cpu = Get-WmiObject -Class Win32_Processor
Write-Host (T "处理器名称：$($cpu.Name)" "Processor Name: $($cpu.Name)")
Write-Host (T "核心数：$($cpu.NumberOfCores)" "Cores: $($cpu.NumberOfCores)")
Write-Host (T "逻辑处理器数：$($cpu.NumberOfLogicalProcessors)" "Logical Processors: $($cpu.NumberOfLogicalProcessors)")
Write-Host (T "最大时钟频率：$($cpu.MaxClockSpeed) MHz" "Max Clock Speed: $($cpu.MaxClockSpeed) MHz")
Write-Host (T "架构：$($cpu.Architecture)" "Architecture: $($cpu.Architecture)")

# 3. 内存信息
Write-Color (T "`n【3】内存信息" "`n[3] Memory Information") "Magenta"
$mem = Get-WmiObject -Class Win32_PhysicalMemory
$totalMem = ($mem | Measure-Object -Property Capacity -Sum).Sum / 1GB
Write-Host (T "总内存：$([math]::Round($totalMem, 2)) GB" "Total Memory: $([math]::Round($totalMem, 2)) GB")
Write-Host (T "内存条数量：$($mem.Count)" "Memory Modules: $($mem.Count)")
$mem | ForEach-Object {
    Write-Host (T "  - 容量：$([math]::Round($_.Capacity / 1GB, 2)) GB, 速度：$($_.Speed) MHz, 制造商：$($_.Manufacturer)" "  - Capacity: $([math]::Round($_.Capacity / 1GB, 2)) GB, Speed: $($_.Speed) MHz, Manufacturer: $($_.Manufacturer)")
}

# 4. 磁盘信息
Write-Color (T "`n【4】磁盘信息" "`n[4] Disk Information") "Magenta"
$disk = Get-WmiObject -Class Win32_DiskDrive
$disk | ForEach-Object {
    Write-Host (T "磁盘：$($_.Model)" "Disk: $($_.Model)")
    Write-Host (T "  容量：$([math]::Round($_.Size / 1GB, 2)) GB" "  Capacity: $([math]::Round($_.Size / 1GB, 2)) GB")
    Write-Host (T "  接口类型：$($_.InterfaceType)" "  Interface Type: $($_.InterfaceType)")
}
$vol = Get-WmiObject -Class Win32_LogicalDisk -Filter "DriveType=3"
$vol | ForEach-Object {
    $free = [math]::Round($_.FreeSpace / 1GB, 2)
    $total = [math]::Round($_.Size / 1GB, 2)
    $percent = [math]::Round(($_.FreeSpace / $_.Size) * 100, 2)
    Write-Host (T "盘符：$($_.DeviceID) - 总容量：$total GB, 可用：$free GB ($percent%)" "Drive: $($_.DeviceID) - Total: $total GB, Free: $free GB ($percent%)")
}

# 5. 网络信息
Write-Color (T "`n【5】网络信息" "`n[5] Network Information") "Magenta"
$net = Get-WmiObject -Class Win32_NetworkAdapterConfiguration | Where-Object { $_.IPEnabled }
$net | ForEach-Object {
    Write-Host (T "网卡：$($_.Description)" "Adapter: $($_.Description)")
    Write-Host (T "  MAC 地址：$($_.MACAddress)" "  MAC Address: $($_.MACAddress)")
    Write-Host (T "  IP 地址：$($_.IPAddress -join ', ')" "  IP Address: $($_.IPAddress -join ', ')")
    Write-Host (T "  默认网关：$($_.DefaultIPGateway -join ', ')" "  Default Gateway: $($_.DefaultIPGateway -join ', ')")
    Write-Host (T "  DNS 服务器：$($_.DNSServerSearchOrder -join ', ')" "  DNS Servers: $($_.DNSServerSearchOrder -join ', ')")
}

# 6. 显卡信息
Write-Color (T "`n【6】显卡信息" "`n[6] Graphics Card Information") "Magenta"
$gpu = Get-WmiObject -Class Win32_VideoController
$gpu | ForEach-Object {
    Write-Host (T "显卡：$($_.Name)" "GPU: $($_.Name)")
    Write-Host (T "  显存：$([math]::Round($_.AdapterRAM / 1MB, 2)) MB" "  VRAM: $([math]::Round($_.AdapterRAM / 1MB, 2)) MB")
    Write-Host (T "  驱动版本：$($_.DriverVersion)" "  Driver Version: $($_.DriverVersion)")
}

# 7. 已安装软件
Write-Color (T "`n【7】已安装软件（部分）" "`n[7] Installed Software (Partial)") "Magenta"
$apps = Get-ItemProperty HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*,
HKLM:\Software\Wow6432Node\Microsoft\Windows\CurrentVersion\Uninstall\* |
Where-Object { $_.DisplayName } | Select-Object DisplayName, DisplayVersion, Publisher
$apps | Select-Object -First 20 | Format-Table -AutoSize

# 8. 服务状态
Write-Color (T "`n【8】关键服务状态" "`n[8] Key Service Status") "Magenta"
$services = Get-Service | Where-Object { $_.Status -eq 'Running' } | Select-Object -First 10
$services | Format-Table Name, DisplayName, Status -AutoSize

# 9. 用户信息
Write-Color (T "`n【9】用户信息" "`n[9] User Information") "Magenta"
Write-Host (T "当前用户：$($env:USERNAME)" "Current User: $($env:USERNAME)")
Write-Host (T "用户域：$($env:USERDOMAIN)" "User Domain: $($env:USERDOMAIN)")
Write-Host (T "用户主目录：$($env:USERPROFILE)" "User Home: $($env:USERPROFILE)")

# 10. 电池信息（仅笔记本）
Write-Color (T "`n【10】电池信息" "`n[10] Battery Information") "Magenta"
$battery = Get-WmiObject -Class Win32_Battery -ErrorAction SilentlyContinue
if ($battery) {
    $battery | ForEach-Object {
        Write-Host (T "电池：$($_.Name)" "Battery: $($_.Name)")
        Write-Host (T "  设计容量：$($_.DesignCapacity) mAh" "  Design Capacity: $($_.DesignCapacity) mAh")
        Write-Host (T "  当前电量：$($_.EstimatedChargeRemaining)%" "  Current Charge: $($_.EstimatedChargeRemaining)%")
        Write-Host (T "  状态：$($_.BatteryStatus)" "  Status: $($_.BatteryStatus)")
    }
}
else {
    Write-Host (T "未检测到电池（可能为台式机）" "No battery detected (possibly a desktop)") -ForegroundColor Gray
}

# 11. BIOS 信息
Write-Color (T "`n【11】BIOS 信息" "`n[11] BIOS Information") "Magenta"
$bios = Get-WmiObject -Class Win32_BIOS
Write-Host (T "BIOS 版本：$($bios.SMBIOSBIOSVersion)" "BIOS Version: $($bios.SMBIOSBIOSVersion)")
Write-Host (T "BIOS 制造商：$($bios.Manufacturer)" "BIOS Manufacturer: $($bios.Manufacturer)")
Write-Host (T "序列号：$($bios.SerialNumber)" "Serial Number: $($bios.SerialNumber)")

# 12. 导出报告
Write-Color (T "`n【12】导出报告" "`n[12] Export Report") "Magenta"
Write-Host (T "报告已保存至：$outputPath" "Report saved to: $outputPath") -ForegroundColor Green
Stop-Transcript

Write-Separator
Write-Color (T "报告生成完成！" "Report generated successfully!") "Green"
Write-Separator

# 如果不是管理员，提示部分信息可能受限
if (-not $isAdmin) {
    Write-Color (T "⚠ 注意：部分信息需要管理员权限才能完整获取" "⚠ Note: Some information requires administrator privileges to retrieve fully") "Yellow"
}

Write-Color (T "`n按任意键退出..." "`nPress any key to exit...") "Gray"
$null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
