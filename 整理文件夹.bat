@echo off
chcp 65001 >nul
title 文件夹管理工具 - 自动按后缀名分类文件

echo ============================================================
echo           文件夹管理工具
echo ============================================================
echo.

:: 检查是否有拖拽的文件夹路径
if "%~1"=="" (
    :: 没有拖拽参数，提示用户输入
    echo 请输入要整理的文件夹路径，或者直接拖拽文件夹到此窗口：
    set /p folder_path="路径: "
) else (
    :: 有拖拽参数，使用拖拽的路径
    set folder_path=%~1
    echo 检测到拖拽的文件夹: %folder_path%
)

:: 获取脚本所在目录
set script_dir=%~dp0

:: 运行PowerShell脚本
echo.
echo 正在整理文件，请稍候...
echo.
powershell -ExecutionPolicy Bypass -File "%script_dir%file_sorter.ps1" -FolderPath "%folder_path%"

echo.
pause
