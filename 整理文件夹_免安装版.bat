@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul
title 文件夹整理工具 v2.0 (免安装版)

echo ============================================================
echo           文件夹整理工具 v2.0 (免安装版)
echo ============================================================
echo.

:: 获取当前脚本的完整路径和文件名
set "self_full_path=%~f0"
set "self_name=%~nx0"

:: 获取脚本所在目录
set "target_dir=%~dp0"
set "target_dir=%target_dir:~0,-1%"

echo 目标文件夹: %target_dir%
echo 当前脚本: %self_name%
echo.
echo 正在扫描文件...
echo.

:: 统计信息
set "total_files=0"
set "files_moved=0"
set "files_skipped=0"
set "folders_created=0"

:: 排除的文件列表（硬编码的已知脚本文件）
set "exclude_list=整理文件夹_免安装版.bat;整理文件夹.exe;file_sorter.py;file_sorter.ps1;file_sorter_exe.py;整理文件夹.bat;generate_test_files.ps1;打包工具.bat"

:: 首先统计文件数量
for %%f in ("%target_dir%\*") do (
    set "skip_file=0"
    set "current_file=%%~ff"
    set "current_name=%%~nxf"
    
    :: 动态排除当前正在运行的脚本（通过完整路径比较，最准确）
    if /i "!current_file!"=="!self_full_path!" (
        set "skip_file=1"
    )
    
    :: 动态排除当前正在运行的脚本（通过文件名比较，作为备份）
    if "!skip_file!"=="0" (
        if /i "!current_name!"=="!self_name!" (
            set "skip_file=1"
        )
    )
    
    :: 检查硬编码的排除列表
    if "!skip_file!"=="0" (
        for %%e in (%exclude_list%) do (
            if /i "!current_name!"=="%%e" (
                set "skip_file=1"
            )
        )
    )
    
    if "!skip_file!"=="0" (
        set /a "total_files+=1"
    )
)

if "%total_files%"=="0" (
    echo 当前文件夹中没有需要整理的文件。
    echo.
    echo 整理完成!
    echo.
    pause
    exit /b 0
)

echo 找到 %total_files% 个文件需要整理。
echo.
echo 开始整理...
echo.

:: 处理文件
set "current_file=0"
for %%f in ("%target_dir%\*") do (
    set "skip_file=0"
    set "file_full_path=%%~ff"
    set "file_name=%%~nxf"
    
    :: 动态排除当前正在运行的脚本（通过完整路径比较，最准确）
    if /i "!file_full_path!"=="!self_full_path!" (
        set "skip_file=1"
    )
    
    :: 动态排除当前正在运行的脚本（通过文件名比较，作为备份）
    if "!skip_file!"=="0" (
        if /i "!file_name!"=="!self_name!" (
            set "skip_file=1"
        )
    )
    
    :: 检查硬编码的排除列表
    if "!skip_file!"=="0" (
        for %%e in (%exclude_list%) do (
            if /i "!file_name!"=="%%e" (
                set "skip_file=1"
            )
        )
    )
    
    if "!skip_file!"=="0" (
        set /a "current_file+=1"
        
        set "file_ext=%%~xf"
        
        :: 获取后缀名（不带点）
        if "!file_ext!"=="" (
            set "ext_folder=other"
        ) else (
            set "ext_folder=!file_ext:~1!"
            set "ext_folder=!ext_folder: =_!"
            if "!ext_folder!"=="" set "ext_folder=other"
        )
        
        :: 转换为小写
        for /f "usebackq delims=" %%a in (`powershell -Command "'!ext_folder!'.ToLower()"`) do set "ext_folder=%%a"
        
        :: 目标文件夹
        set "target_folder=%target_dir%\!ext_folder!"
        
        :: 创建目标文件夹如果不存在
        if not exist "!target_folder!" (
            mkdir "!target_folder!" >nul 2>&1
            set /a "folders_created+=1"
            echo   [创建] 文件夹: !ext_folder!\
        )
        
        :: 目标路径
        set "target_path=!target_folder!\!file_name!"
        
        :: 检查文件是否已存在
        if exist "!target_path!" (
            :: 生成时间戳
            for /f "usebackq delims=" %%a in (`powershell -Command "Get-Date -Format 'yyyyMMdd_HHmmss_fff'"`) do set "timestamp=%%a"
            set "name_no_ext=%%~nf"
            if "!file_ext!"=="" (
                set "new_name=!name_no_ext!_!timestamp!"
            ) else (
                set "new_name=!name_no_ext!_!timestamp!!file_ext!"
            )
            set "target_path=!target_folder!\!new_name!"
            echo   [重命名] !file_name! -^> !new_name!
        )
        
        :: 移动文件
        set "progress=0"
        if %total_files% gtr 0 (
            set /a "progress=(!current_file! * 100) / %total_files%"
        )
        
        move "!file_full_path!" "!target_path!" >nul 2>&1
        if !errorlevel! equ 0 (
            set /a "files_moved+=1"
            echo   [!progress!%%] 移动: !file_name! -^> !ext_folder!\
        ) else (
            set /a "files_skipped+=1"
            echo   [错误] 移动失败: !file_name!
        )
    )
)

echo.
echo ============================================================
echo 整理完成!
echo ============================================================
echo.
echo 统计信息:
echo   总文件数:     %total_files%
echo   已移动:       %files_moved%
echo   已跳过:       %files_skipped%
echo   新建文件夹:   %folders_created%
echo.
echo ============================================================
echo.
echo 按任意键退出...
pause >nul
