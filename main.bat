@echo off
rem ============================================================================
rem  @Author      ：幸运锦鲤
rem  @Time        : 2026-08-08 15:04:00
rem  @version     : cmd
rem  @Update time : 2026-12-26
rem  @Description : Auto Scripts Tools 一键脚本主程序 (Windows CMD 版，默认中文，系统没有中文时自动显示英文)
rem ============================================================================

setlocal enabledelayedexpansion
chcp 65001 >nul
title Auto Scripts Tools v2.0.0 (Windows CMD)

rem ────────────────────────────────────────────────────────────
rem  全局配置区
rem ────────────────────────────────────────────────────────────
set "ROOT_PATH=%~dp0"
set "ROOT_PATH=%ROOT_PATH:~0,-1%"
rem 若去掉反斜杠后变成了裸盘符 (如 C:)，则补回反斜杠，避免盘符相对路径
if "%ROOT_PATH%"=="%ROOT_PATH:\=@" set "ROOT_PATH=%ROOT_PATH%\"
set "VERSION=v2.0.0"

rem 颜色定义 (ANSI 转义序列)
set "C_RED=[0;31m"
set "C_GREEN=[0;32m"
set "C_YELLOW=[1;33m"
set "C_BLUE=[0;34m"
set "C_PURPLE=[0;35m"
set "C_CYAN=[0;36m"
set "C_WHITE=[1;37m"
set "C_GRAY=[0;90m"
set "C_NC=[0m"

rem ════════════════════════════════════════════════════════════
rem  语言检测区
rem  默认中文；系统没有中文 (界面语言/系统区域非中文，或缺少中文字体)
rem  时自动切换为英文显示。
rem  可通过环境变量手动指定: set AST_LANG=zh 或 set AST_LANG=en
rem ════════════════════════════════════════════════════════════
set "UI_LANG=zh"
if /i "!AST_LANG:~0,2!"=="zh" goto :lang_ready
if /i "!AST_LANG:~0,2!"=="en" (
    set "UI_LANG=en"
    goto :lang_ready
)

set "HAS_ZH_LOCALE=0"
set "HAS_ZH_FONT=0"

rem 1) 系统界面语言是否为中文
set "UI_CULTURE="
for /f "usebackq delims=" %%i in (`powershell -NoProfile -Command "[System.Globalization.CultureInfo]::CurrentUICulture.Name + ',' + [System.Globalization.CultureInfo]::InstalledUICulture.Name" 2^>nul`) do set "UI_CULTURE=%%i"
if not "!UI_CULTURE!"=="!UI_CULTURE:zh=!" set "HAS_ZH_LOCALE=1"

rem 2) 系统区域是否为中文 (InstallLanguage: 0804 简体 / 0404 繁体 / 0c04 香港 / 1004 新加坡)
if "!HAS_ZH_LOCALE!"=="0" (
    set "SYS_LANG="
    for /f "tokens=3" %%i in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\Nls\Language" /v InstallLanguage 2^>nul ^| findstr /i "InstallLanguage"') do set "SYS_LANG=%%i"
    for %%L in (0804 0404 0c04 1004) do (
        if /i "!SYS_LANG!"=="%%L" set "HAS_ZH_LOCALE=1"
    )
)

rem 3) 是否已安装中文字体
for %%f in (msyh.ttc msyh.ttf msyhbd.ttc simsun.ttc simsunb.ttf simhei.ttf simkai.ttf simfang.ttf msjh.ttc msjh.ttf mingliu.ttc Deng.ttf Dengb.ttf simyou.ttf) do (
    if exist "%WINDIR%\Fonts\%%f" set "HAS_ZH_FONT=1"
)

rem 系统有中文环境且具备中文字体时才使用中文
if not "!HAS_ZH_LOCALE!"=="1" set "UI_LANG=en"
if not "!HAS_ZH_FONT!"=="1" set "UI_LANG=en"

:lang_ready

rem ────────────────────────────────────────────────────────────
rem  环境检测
rem ────────────────────────────────────────────────────────────
net session >nul 2>&1
if %errorlevel% equ 0 (
    set "IS_ADMIN=1"
    set "ENV_COLOR=%C_GREEN%"
) else (
    set "IS_ADMIN=0"
    set "ENV_COLOR=%C_CYAN%"
)

if /i "!UI_LANG!"=="en" (
    set "ENV_LABEL=Detected environment: "
    if "!IS_ADMIN!"=="1" (
        set "ENV_TEXT=[Admin]"
        set "ENV_LINE_W=38"
    ) else (
        set "ENV_TEXT=[Standard User]"
        set "ENV_LINE_W=46"
    )
) else (
    set "ENV_LABEL=检测到当前环境："
    if "!IS_ADMIN!"=="1" (
        set "ENV_TEXT=[管理员]"
        set "ENV_LINE_W=33"
    ) else (
        set "ENV_TEXT=[普通用户]"
        set "ENV_LINE_W=35"
    )
)

rem 预生成 72 个空格，供边框行补齐使用
call :make_spaces 72
set "SPACES72=!SPACES!"

rem 主入口
goto :main_menu

rem ────────────────────────────────────────────────────────────
rem  工具函数
rem ────────────────────────────────────────────────────────────

rem 等待按键
:wait_key
echo.
call :t ">>> 按任意键返回菜单..." ">>> Press any key to return to menu..."
echo %C_YELLOW%!TXT!%C_NC%
pause >nul
echo.
exit /b 0

rem 读取用户输入
:read_choice
set "choice="
set /p "choice=%~1"
exit /b 0

rem 中英文文案选择: call :t "中文" "English"  (结果写入 TXT)
:t
if /i "!UI_LANG!"=="en" (
    set "TXT=%~2"
) else (
    set "TXT=%~1"
)
exit /b 0

rem 生成指定数量的空格: call :make_spaces 数量  (结果写入 SPACES)
:make_spaces
set "SPACES="
for /l %%i in (1,1,%~1) do set "SPACES=!SPACES! "
exit /b 0

rem 计算字符串长度: call :strlen "字符串"  (结果写入 LEN)
:strlen
set "STR=%~1"
set "LEN=0"
:strlen_loop
if not "!STR!"=="" (
    set "STR=!STR:~1!"
    set /a "LEN+=1"
    goto :strlen_loop
)
exit /b 0

rem 输出普通边框行: 先 call :t 设置 TXT，再 call :box_echo 中文宽度 英文宽度
:box_echo
set "W=%~1"
if /i "!UI_LANG!"=="en" set "W=%~2"
set /a "PAD=72-W"
if !PAD! lss 0 set "PAD=0"
set "SP=!SPACES72:~0,%PAD%!"
echo %C_CYAN%║%C_NC% !TXT!!SP!%C_CYAN%║%C_NC%
exit /b 0

rem 输出居中边框行: 先 call :t 设置 TXT，再 call :box_center 中文宽度 英文宽度
:box_center
set "W=%~1"
if /i "!UI_LANG!"=="en" set "W=%~2"
set /a "LPAD=(73-W)/2"
set /a "RPAD=73-LPAD-W"
if !LPAD! lss 0 set "LPAD=0"
if !RPAD! lss 0 set "RPAD=0"
set "LSP=!SPACES72:~0,%LPAD%!"
set "RSP=!SPACES72:~0,%RPAD%!"
echo %C_CYAN%║%C_NC%!LSP!!TXT!!RSP!%C_CYAN%║%C_NC%
exit /b 0

rem ────────────────────────────────────────────────────────────
rem  脚本执行 (类型: ps1 / admin / py)
rem  参数: %1=目录  %2=脚本名  %3=类型
rem ────────────────────────────────────────────────────────────
:invoke_script
set "SCRIPT_DIR=%~1"
set "SCRIPT_NAME=%~2"
set "SCRIPT_TYPE=%~3"

cls
echo %C_CYAN%╔═════════════════════════════════════════════════════════════════════════╗%C_NC%
call :strlen "%SCRIPT_NAME%"
call :t "=> 正在启动:" "=> Running:"
if /i "!UI_LANG!"=="en" (
    set /a "PAD=60-LEN"
) else (
    set /a "PAD=59-LEN"
)
if !PAD! lss 0 set "PAD=0"
call :make_spaces !PAD!
echo %C_CYAN%║%C_NC% !TXT! !SCRIPT_NAME!!SPACES!%C_CYAN%║%C_NC%
echo %C_CYAN%╚═════════════════════════════════════════════════════════════════════════╝%C_NC%
echo.

set "FULL_PATH=%ROOT_PATH%\%SCRIPT_DIR%\%SCRIPT_NAME%"
if not exist "%FULL_PATH%" (
    call :t "[X] 错误: 脚本不存在 -- %FULL_PATH%" "[X] Error: script not found -- %FULL_PATH%"
    echo %C_RED%!TXT!%C_NC%
    echo.
    call :t "请检查仓库文件是否完整。" "Please check that the repository files are complete."
    echo %C_YELLOW%!TXT!%C_NC%
    call :wait_key
    exit /b 0
)

pushd "%ROOT_PATH%\%SCRIPT_DIR%"
set "EXIT_CODE=0"

if "%SCRIPT_TYPE%"=="admin" (
    rem 检查管理员权限
    net session >nul 2>&1
    if !errorlevel! equ 0 (
        powershell -NoProfile -ExecutionPolicy Bypass -File "%FULL_PATH%"
        set "EXIT_CODE=!errorlevel!"
    ) else (
        if /i "!UI_LANG!"=="en" (
            echo %C_YELLOW%[!] Administrator privileges required, requesting UAC elevation...%C_NC%
        ) else (
            echo %C_YELLOW%[!] 此功能需要管理员权限，正在请求 UAC 提权...%C_NC%
        )
        powershell -NoProfile -Command "Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','!FULL_PATH!' -Wait"
        if !errorlevel! neq 0 (
            echo.
            call :t "[X] 管理员授权已取消或提权失败" "[X] Administrator authorization cancelled or elevation failed"
            echo %C_RED%!TXT!%C_NC%
            set "EXIT_CODE=1"
        )
    )
) else if "%SCRIPT_TYPE%"=="py" (
    where python >nul 2>&1
    if !errorlevel! equ 0 (
        python "%FULL_PATH%"
        set "EXIT_CODE=!errorlevel!"
    ) else (
        call :t "[X] 未检测到 python，请先安装 Python" "[X] Python not found, please install Python first"
        echo %C_RED%!TXT!%C_NC%
        set "EXIT_CODE=1"
    )
) else (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%FULL_PATH%"
    set "EXIT_CODE=!errorlevel!"
)

popd

echo.
if "%EXIT_CODE%"=="0" (
    call :t "[OK] 脚本执行结束 (退出码: %EXIT_CODE%)" "[OK] Script finished (exit code: %EXIT_CODE%)"
    echo %C_GREEN%!TXT!%C_NC%
) else (
    call :t "[X] 脚本执行异常 (退出码: %EXIT_CODE%)" "[X] Script failed (exit code: %EXIT_CODE%)"
    echo %C_RED%!TXT!%C_NC%
)
call :wait_key
exit /b 0

rem ────────────────────────────────────────────────────────────
rem  快速系统信息 (内置功能)
rem ────────────────────────────────────────────────────────────
:quick_sysinfo
cls
echo %C_CYAN%╔═════════════════════════════════════════════════════════════════════════╗%C_NC%
call :t "系统基本信息" "System Information"
call :box_center 12 18
echo %C_CYAN%╚═════════════════════════════════════════════════════════════════════════╝%C_NC%
echo.
if /i "!UI_LANG!"=="en" goto :quick_sysinfo_en

powershell -NoProfile -Command ^
  "$os=Get-CimInstance Win32_OperatingSystem; $cs=Get-CimInstance Win32_ComputerSystem; $cpu=Get-CimInstance Win32_Processor; " ^
  "Write-Host ('操作系统     ：' + $os.Caption); " ^
  "Write-Host ('计算机名     ：' + $cs.Name); " ^
  "Write-Host ('当前用户     ：' + $env:USERDOMAIN + '\' + $env:USERNAME); " ^
  "Write-Host ('处理器       ：' + $cpu.Name); " ^
  "Write-Host ('逻辑核心数   ：' + $cpu.NumberOfLogicalProcessors); " ^
  "Write-Host ('物理内存     ：' + [math]::Round($cs.TotalPhysicalMemory/1GB,2) + ' GB'); " ^
  "Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object { Write-Host ('磁盘 ' + $_.DeviceID + '     ：总容量 ' + [math]::Round($_.Size/1GB,2) + ' GB / 可用 ' + [math]::Round($_.FreeSpace/1GB,2) + ' GB') }; " ^
  "Write-Host ('启动时间     ：' + $os.LastBootUpTime); " ^
  "$up=(Get-Date)-$os.LastBootUpTime; " ^
  "Write-Host ('运行时长     ：' + $up.Days + ' 天 ' + $up.Hours + ' 小时 ' + $up.Minutes + ' 分钟'); " ^
  "Write-Host ('PowerShell   ：' + $PSVersionTable.PSVersion.ToString())"
goto :quick_sysinfo_done

:quick_sysinfo_en
powershell -NoProfile -Command ^
  "$os=Get-CimInstance Win32_OperatingSystem; $cs=Get-CimInstance Win32_ComputerSystem; $cpu=Get-CimInstance Win32_Processor; " ^
  "Write-Host ('OS            : ' + $os.Caption); " ^
  "Write-Host ('Computer Name : ' + $cs.Name); " ^
  "Write-Host ('Current User  : ' + $env:USERDOMAIN + '\' + $env:USERNAME); " ^
  "Write-Host ('CPU           : ' + $cpu.Name); " ^
  "Write-Host ('Logical Cores : ' + $cpu.NumberOfLogicalProcessors); " ^
  "Write-Host ('Memory        : ' + [math]::Round($cs.TotalPhysicalMemory/1GB,2) + ' GB'); " ^
  "Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object { Write-Host ('Disk ' + $_.DeviceID + ' : Total ' + [math]::Round($_.Size/1GB,2) + ' GB / Free ' + [math]::Round($_.FreeSpace/1GB,2) + ' GB') }; " ^
  "Write-Host ('Boot Time     : ' + $os.LastBootUpTime); " ^
  "$up=(Get-Date)-$os.LastBootUpTime; " ^
  "Write-Host ('Uptime        : ' + $up.Days + ' days ' + $up.Hours + ' h ' + $up.Minutes + ' min'); " ^
  "Write-Host ('PowerShell    : ' + $PSVersionTable.PSVersion.ToString())"

:quick_sysinfo_done
call :wait_key
exit /b 0

rem ────────────────────────────────────────────────────────────
rem  mkfile_manager 交互式封装
rem ────────────────────────────────────────────────────────────
:mkfile_manager
set "MK_PATH=%ROOT_PATH%\Windows_platform\Mkfile_Manager.ps1"
if not exist "%MK_PATH%" (
    call :t "[X] 错误: 脚本不存在 -- %MK_PATH%" "[X] Error: script not found -- %MK_PATH%"
    echo %C_RED%!TXT!%C_NC%
    call :wait_key
    exit /b 0
)

cls
echo %C_CYAN%╔═════════════════════════════════════════════════════════════════════════╗%C_NC%
call :t "mkfile_manager -- 创建/管理脚本文件模板" "mkfile_manager -- script template manager"
call :box_center 39 41
echo %C_CYAN%╚═════════════════════════════════════════════════════════════════════════╝%C_NC%
echo.
call :t "1) 创建新脚本文件 (-c)      支持 .sh / .py / .ps1" "1) Create new script file (-c)    supports .sh / .py / .ps1"
echo   !TXT!
call :t "2) 更新文件的 @Update time (-u)" "2) Update file @Update time (-u)"
echo   !TXT!
call :t "0) 返回" "0) Back"
echo   !TXT!
echo.
call :t "请选择操作: " "Select operation: "
call :read_choice "!TXT!"
set "MK_OP=!choice!"

if "!MK_OP!"=="1" (
    call :t "请输入要创建的文件名 (如 hello.ps1): " "Enter file name to create (e.g. hello.ps1): "
    set /p "FNAME=!TXT!"
    call :t "请输入脚本描述 (可留空): " "Enter script description (optional): "
    set /p "FDESC=!TXT!"
    if not "!FNAME!"=="" (
        pushd "%ROOT_PATH%"
        powershell -NoProfile -ExecutionPolicy Bypass -File "%MK_PATH%" -c "!FNAME!" -d "!FDESC!"
        popd
    ) else (
        call :t "[X] 文件名不能为空，已取消" "[X] File name cannot be empty, cancelled"
        echo %C_RED%!TXT!%C_NC%
    )
    call :wait_key
) else if "!MK_OP!"=="2" (
    call :t "请输入目标文件路径: " "Enter target file path: "
    set /p "FPATH=!TXT!"
    if not "!FPATH!"=="" (
        pushd "%ROOT_PATH%"
        powershell -NoProfile -ExecutionPolicy Bypass -File "%MK_PATH%" -u "!FPATH!"
        popd
    ) else (
        call :t "[X] 文件路径不能为空，已取消" "[X] File path cannot be empty, cancelled"
        echo %C_RED%!TXT!%C_NC%
    )
    call :wait_key
)
exit /b 0

rem ────────────────────────────────────────────────────────────
rem  子菜单
rem ────────────────────────────────────────────────────────────

rem ---- 1. 系统信息查询 ----
:sysinfo_menu
cls
echo %C_CYAN%╔═════════════════════════════════════════════════════════════════════════╗%C_NC%
call :t "[1] 系统信息查询" "[1] System Info"
call :box_echo 16 15
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
call :t "编号 | 功能说明" "No. | Description"
call :box_echo 15 17
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
call :t "1   | 查看系统综合信息 (System_Info)" "1   | View full system info (System_Info)"
call :box_echo 36 41
call :t "2   | 快速获取系统基本信息 (内置)" "2   | Quick system basic info (built-in)"
call :box_echo 33 40
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
call :t "0 / b = 返回上级     q = 退出程序" "0 / b = Back     q = Quit"
call :box_echo 33 25
echo %C_CYAN%╚═════════════════════════════════════════════════════════════════════════╝%C_NC%
echo.
call :t "请输入序号: " "Enter number: "
call :read_choice "!TXT!"
if "!choice!"=="1" (
    call :invoke_script "Windows_platform" "System_Info.ps1" "ps1"
) else if "!choice!"=="2" (
    call :quick_sysinfo
) else if "!choice!"=="q" (
    call :exit_safe
    exit /b 0
) else if "!choice!"=="b" (
    goto :main_menu
) else if "!choice!"=="0" (
    goto :main_menu
)
goto :sysinfo_menu

rem ---- 2. 开发环境管理 ----
:devenv_menu
cls
echo %C_CYAN%╔═════════════════════════════════════════════════════════════════════════╗%C_NC%
call :t "[2] 开发环境管理" "[2] Dev Environment"
call :box_echo 16 19
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
call :t "编号 | 功能说明" "No. | Description"
call :box_echo 15 17
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
call :t "1   | 安装 MinGW-w64 (C/C++ 编译环境) [需管理员]" "1   | Install MinGW-w64 (C/C++ toolchain) [Admin]"
call :box_echo 48 49
call :t "2   | 安装 Go 语言环境 (Go 官方二进制包) [需管理员]" "2   | Install Go (official binary) [Admin]"
call :box_echo 51 42
call :t "3   | 安装 Rust 语言环境 (rustup 官方工具链)" "3   | Install Rust (rustup toolchain)"
call :box_echo 44 37
call :t "4   | 安装 Flutter SDK (官方二进制包) [需管理员]" "4   | Install Flutter SDK (official binary) [Admin]"
call :box_echo 48 51
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
call :t "0 / b = 返回上级     q = 退出程序" "0 / b = Back     q = Quit"
call :box_echo 33 25
echo %C_CYAN%╚═════════════════════════════════════════════════════════════════════════╝%C_NC%
echo.
call :t "请输入序号: " "Enter number: "
call :read_choice "!TXT!"
if "!choice!"=="1" (
    call :invoke_script "Windows_platform" "MinGW-w64-Builds.ps1" "admin"
) else if "!choice!"=="2" (
    call :invoke_script "Windows_platform" "go_install.ps1" "admin"
) else if "!choice!"=="3" (
    call :invoke_script "Windows_platform" "rust_install.ps1" "ps1"
) else if "!choice!"=="4" (
    call :invoke_script "Windows_platform" "flutter_install.ps1" "admin"
) else if "!choice!"=="q" (
    call :exit_safe
    exit /b 0
) else if "!choice!"=="b" (
    goto :main_menu
) else if "!choice!"=="0" (
    goto :main_menu
)
goto :devenv_menu

rem ---- 3. 实用工具箱 ----
:tools_menu
cls
echo %C_CYAN%╔═════════════════════════════════════════════════════════════════════════╗%C_NC%
call :t "[3] 实用工具箱" "[3] Toolbox"
call :box_echo 14 11
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
call :t "编号 | 功能说明" "No. | Description"
call :box_echo 15 17
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
call :t "1   | PowerShell 运行环境测试 (Powershell_Test)" "1   | PowerShell environment test (Powershell_Test)"
call :box_echo 47 51
call :t "2   | mkfile_manager -- 创建/管理脚本文件模板" "2   | mkfile_manager -- script template manager"
call :box_echo 45 47
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
call :t "0 / b = 返回上级     q = 退出程序" "0 / b = Back     q = Quit"
call :box_echo 33 25
echo %C_CYAN%╚═════════════════════════════════════════════════════════════════════════╝%C_NC%
echo.
call :t "请输入序号: " "Enter number: "
call :read_choice "!TXT!"
if "!choice!"=="1" (
    call :invoke_script "Windows_platform" "Powershell_Test.ps1" "ps1"
) else if "!choice!"=="2" (
    call :mkfile_manager
) else if "!choice!"=="q" (
    call :exit_safe
    exit /b 0
) else if "!choice!"=="b" (
    goto :main_menu
) else if "!choice!"=="0" (
    goto :main_menu
)
goto :tools_menu

rem ────────────────────────────────────────────────────────────
rem  退出
rem ────────────────────────────────────────────────────────────
:exit_safe
cls
echo %C_CYAN%╔═════════════════════════════════════════════════════════════════════════╗%C_NC%
echo %C_CYAN%║%C_NC%                                                                         %C_CYAN%║%C_NC%
call :t "感谢使用 Auto Scripts Tools，再见！" "Thank you for using Auto Scripts Tools, goodbye."
call :box_center 35 48
echo %C_CYAN%║%C_NC%                                                                         %C_CYAN%║%C_NC%
echo %C_CYAN%╚═════════════════════════════════════════════════════════════════════════╝%C_NC%
echo.
exit 0

rem ────────────────────────────────────────────────────────────
rem  主菜单
rem ────────────────────────────────────────────────────────────
:main_menu
cls
echo %C_CYAN%╔═════════════════════════════════════════════════════════════════════════╗%C_NC%
echo %C_CYAN%║%C_NC%                                                                         %C_CYAN%║%C_NC%
call :t "Auto Scripts Tools 一键脚本主界面 v2.0.0" "Auto Scripts Tools Main Menu v2.0.0"
call :box_center 40 35
echo %C_CYAN%║%C_NC%                                                                         %C_CYAN%║%C_NC%
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
set "TXT=!ENV_LABEL!!ENV_COLOR!!ENV_TEXT!%C_NC%  Windows"
call :box_echo !ENV_LINE_W! !ENV_LINE_W!
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
call :t "编号 | 功能分类" "No. | Category"
call :box_echo 15 14
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
call :t "1   | 系统信息查询" "1   | System Info"
call :box_echo 18 17
call :t "        └── 查看系统综合信息 (硬件/软件/网络)" "        └── View full system info (hardware/software/network)"
call :box_echo 45 61
call :t "2   | 开发环境管理" "2   | Dev Environment"
call :box_echo 18 21
call :t "        └── MinGW-w64、Go、Rust、Flutter 语言环境安装" "        └── Install MinGW-w64, Go, Rust, Flutter toolchains"
call :box_echo 53 59
call :t "3   | 实用工具箱" "3   | Toolbox"
call :box_echo 16 13
call :t "        └── PowerShell 环境测试、脚本文件模板管理" "        └── PowerShell environment test, script template manager"
call :box_echo 49 64
echo %C_CYAN%╠═════════════════════════════════════════════════════════════════════════╣%C_NC%
call :t "q   | 退出程序" "q   | Quit"
call :box_echo 14 10
echo %C_CYAN%╚═════════════════════════════════════════════════════════════════════════╝%C_NC%
echo.
call :t "请输入序号进入: " "Enter menu number: "
call :read_choice "!TXT!"
if "!choice!"=="1" (
    call :sysinfo_menu
) else if "!choice!"=="2" (
    call :devenv_menu
) else if "!choice!"=="3" (
    call :tools_menu
) else if "!choice!"=="q" (
    call :exit_safe
    exit /b 0
)
goto :main_menu
