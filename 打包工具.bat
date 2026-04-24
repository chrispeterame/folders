@echo off
chcp 65001 >nul
title 文件夹整理工具 - 打包程序

echo ============================================================
echo           文件夹整理工具 v2.0 - 打包工具
echo ============================================================
echo.

:: 获取脚本所在目录
set script_dir=%~dp0
cd /d "%script_dir%"

:: 检查Python是否安装
python --version >nul 2>&1
if errorlevel 1 (
    echo [错误] 未检测到Python，请先安装Python 3.6+
    echo.
    echo 下载地址: https://www.python.org/downloads/
    echo 安装时请勾选 "Add Python to PATH"
    echo.
    pause
    exit /b 1
)

echo [信息] 检测到Python环境
echo.

:: 检查并安装PyInstaller
echo [检查] PyInstaller...
pip show pyinstaller >nul 2>&1
if errorlevel 1 (
    echo [安装] PyInstaller...
    pip install pyinstaller -i https://pypi.tuna.tsinghua.edu.cn/simple
    if errorlevel 1 (
        echo [错误] PyInstaller安装失败
        pause
        exit /b 1
    )
) else (
    echo [已存在] PyInstaller
)
echo.

:: 开始打包
echo [开始] 打包程序...
echo.
echo [信息] 使用以下配置:
echo        - 单文件模式 (onefile)
echo        - 控制台模式 (显示整理进度)
echo        - 无控制台窗口
echo.

pyinstaller --onefile --noconsole --name "整理文件夹" --clean "file_sorter_exe.py"

if errorlevel 1 (
    echo.
    echo [错误] 打包失败!
    pause
    exit /b 1
)

echo.
echo ============================================================
echo [成功] 打包完成!
echo ============================================================
echo.
echo 输出文件:
echo   %script_dir%dist\整理文件夹.exe
echo.
echo ============================================================
echo 使用方法:
echo ============================================================
echo 1. 将 "整理文件夹.exe" 复制到任意需要整理的文件夹中
echo 2. 双击运行该exe文件
echo 3. 程序会自动整理当前文件夹中的所有文件
echo 4. 文件会按照后缀名分类到对应的子文件夹中
echo.
echo 注意事项:
echo - 程序会自动跳过自身以及其他脚本文件
echo - 如果目标文件夹已存在同名文件，会自动重命名
echo - 无后缀名的文件会放入 "other" 文件夹
echo.
echo ============================================================
pause
