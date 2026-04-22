@echo off
chcp 65001 >nul
title 文件夹管理工具 - 自动按后缀名分类文件

:: 获取脚本所在目录
set script_dir=%~dp0

:: 检查是否有拖拽的文件夹路径
if "%~1"=="" (
    :: 没有拖拽参数，直接运行PowerShell脚本（显示菜单）
    powershell -ExecutionPolicy Bypass -File "%script_dir%file_sorter.ps1"
) else (
    :: 有拖拽参数，使用拖拽的路径
    powershell -ExecutionPolicy Bypass -File "%script_dir%file_sorter.ps1" -FolderPath "%~1"
)
