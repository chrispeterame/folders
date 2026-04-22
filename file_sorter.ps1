param([string]$FolderPath, [switch]$NoRecursive)

function Get-UniquePath {
    param([string]$TargetPath)
    
    if (-not (Test-Path $TargetPath)) {
        return $TargetPath
    }
    
    $directory = Split-Path -Path $TargetPath -Parent
    $filename = Split-Path -Path $TargetPath -Leaf
    $name = [System.IO.Path]::GetFileNameWithoutExtension($filename)
    $ext = [System.IO.Path]::GetExtension($filename)
    $counter = 1
    
    while ($true) {
        $newFilename = "$name`_$counter$ext"
        $newPath = Join-Path -Path $directory -ChildPath $newFilename
        if (-not (Test-Path $newPath)) {
            return $newPath
        }
        $counter++
    }
}

function Sort-FilesByExtension {
    param(
        [string]$TargetFolder,
        [bool]$Recursive = $true
    )

    if (-not (Test-Path $TargetFolder -PathType Container)) {
        Write-Host "错误: '$TargetFolder' 不是有效的文件夹" -ForegroundColor Red
        return
    }

    Write-Host "正在处理文件夹: $TargetFolder" -ForegroundColor Cyan
    if ($Recursive) {
        Write-Host "模式: 递归处理（包括所有子文件夹）" -ForegroundColor Yellow
    } else {
        Write-Host "模式: 非递归（仅顶层文件）" -ForegroundColor Yellow
    }
    Write-Host "--------------------------------------------------"

    $filesMoved = 0
    $foldersCreated = @{}
    $filesRenamed = 0
    $emptyFoldersRemoved = 0

    $allFiles = @()
    $originalSubfolders = @()

    if ($Recursive) {
        $allFiles = Get-ChildItem -Path $TargetFolder -File -Recurse
        $originalSubfolders = Get-ChildItem -Path $TargetFolder -Directory -Recurse
    } else {
        $allFiles = Get-ChildItem -Path $TargetFolder -File
    }

    Write-Host "找到 $($allFiles.Count) 个文件需要处理" -ForegroundColor Gray
    if ($Recursive -and $originalSubfolders.Count -gt 0) {
        Write-Host "找到 $($originalSubfolders.Count) 个子文件夹" -ForegroundColor Gray
    }
    Write-Host "--------------------------------------------------"

    foreach ($file in $allFiles) {
        $extension = $file.Extension.ToLower().TrimStart('.')

        if ([string]::IsNullOrEmpty($extension)) {
            $extension = "other"
        }

        $targetFolderPath = Join-Path -Path $TargetFolder -ChildPath $extension

        if (-not (Test-Path $targetFolderPath -PathType Container)) {
            New-Item -ItemType Directory -Path $targetFolderPath | Out-Null
            $foldersCreated[$extension] = $true
            Write-Host "创建文件夹: $extension" -ForegroundColor Green
        }

        $targetPath = Join-Path -Path $targetFolderPath -ChildPath $file.Name
        $originalTargetPath = $targetPath
        $targetPath = Get-UniquePath -TargetPath $targetPath

        try {
            Move-Item -Path $file.FullName -Destination $targetPath -Force
            $filesMoved++
            if ($targetPath -ne $originalTargetPath) {
                $filesRenamed++
                $newName = Split-Path -Path $targetPath -Leaf
                Write-Host "移动文件: $($file.Name) -> $extension/$newName (重命名以避免冲突)" -ForegroundColor Yellow
            } else {
                Write-Host "移动文件: $($file.Name) -> $extension/" -ForegroundColor Yellow
            }
        }
        catch {
            Write-Host "移动文件失败 $($file.Name): $_" -ForegroundColor Red
        }
    }

    if ($Recursive -and $originalSubfolders.Count -gt 0) {
        Write-Host "--------------------------------------------------"
        Write-Host "正在清理空文件夹..." -ForegroundColor Cyan
        
        $sortedSubfolders = $originalSubfolders | Sort-Object -Property FullName -Descending
        
        foreach ($folder in $sortedSubfolders) {
            if ((Test-Path $folder.FullName) -and (Get-ChildItem -Path $folder.FullName | Measure-Object).Count -eq 0) {
                try {
                    Remove-Item -Path $folder.FullName -Force
                    $emptyFoldersRemoved++
                    $relativePath = $folder.FullName.Substring($TargetFolder.Length).TrimStart('\', '/')
                    Write-Host "删除空文件夹: $relativePath" -ForegroundColor Green
                }
                catch {
                    Write-Host "删除空文件夹失败 $($folder.FullName): $_" -ForegroundColor Red
                }
            }
        }
    }

    Write-Host "--------------------------------------------------"
    Write-Host "处理完成!" -ForegroundColor Green
    Write-Host "移动的文件数量: $filesMoved" -ForegroundColor Cyan
    if ($filesRenamed -gt 0) {
        Write-Host "重命名的文件数量: $filesRenamed (避免文件名冲突)" -ForegroundColor Cyan
    }
    if ($emptyFoldersRemoved -gt 0) {
        Write-Host "删除的空文件夹: $emptyFoldersRemoved" -ForegroundColor Cyan
    }
    if ($foldersCreated.Count -gt 0) {
        Write-Host "创建的新文件夹: $($foldersCreated.Keys -join ', ')" -ForegroundColor Cyan
    } else {
        Write-Host "创建的新文件夹: 无" -ForegroundColor Cyan
    }
}

function Show-MainMenu {
    Clear-Host
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "          文件夹管理工具 - 自动按后缀名分类文件" -ForegroundColor White
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "功能说明:" -ForegroundColor Yellow
    Write-Host "  - 默认递归处理所有子文件夹" -ForegroundColor Gray
    Write-Host "  - 所有文件整理到根目录下的对应后缀文件夹" -ForegroundColor Gray
    Write-Host "  - 自动处理文件名冲突" -ForegroundColor Gray
    Write-Host "  - 自动删除空的子文件夹" -ForegroundColor Gray
    Write-Host ""
}

$continueProcessing = $true

if (-not [string]::IsNullOrEmpty($FolderPath)) {
    $recursive = -not $NoRecursive
    Show-MainMenu
    Sort-FilesByExtension -TargetFolder $FolderPath -Recursive $recursive
    Write-Host ""
    Write-Host "按回车键继续处理下一个文件夹，或输入 'q' 退出..." -ForegroundColor DarkGray
    $userInput = Read-Host
    if ($userInput -eq 'q' -or $userInput -eq 'quit') {
        $continueProcessing = $false
    }
}

while ($continueProcessing) {
    Show-MainMenu
    
    Write-Host "请选择操作:" -ForegroundColor Yellow
    Write-Host "  1. 整理文件夹（递归处理子文件夹）" -ForegroundColor Gray
    Write-Host "  2. 整理文件夹（仅顶层文件，不递归）" -ForegroundColor Gray
    Write-Host "  3. 退出" -ForegroundColor Gray
    Write-Host ""
    Write-Host "请输入选项 (1/2/3)，或直接拖拽文件夹到此处: " -ForegroundColor Yellow -NoNewline
    $userChoice = Read-Host
    $userChoice = $userChoice.Trim('"').Trim("'")
    
    if ($userChoice -eq '3' -or $userChoice -eq 'q' -or $userChoice -eq 'quit') {
        $continueProcessing = $false
        break
    }
    
    $folderToProcess = ""
    $recursive = $true
    
    if ($userChoice -eq '1') {
        Write-Host "请输入或拖拽文件夹路径: " -ForegroundColor Yellow -NoNewline
        $folderToProcess = Read-Host
        $folderToProcess = $folderToProcess.Trim('"').Trim("'")
        $recursive = $true
    }
    elseif ($userChoice -eq '2') {
        Write-Host "请输入或拖拽文件夹路径: " -ForegroundColor Yellow -NoNewline
        $folderToProcess = Read-Host
        $folderToProcess = $folderToProcess.Trim('"').Trim("'")
        $recursive = $false
    }
    else {
        if (-not [string]::IsNullOrEmpty($userChoice) -and (Test-Path $userChoice -PathType Container)) {
            $folderToProcess = $userChoice
            Write-Host ""
            Write-Host "检测到拖拽的文件夹: $folderToProcess" -ForegroundColor Cyan
            Write-Host "是否递归处理子文件夹? (Y/n): " -ForegroundColor Yellow -NoNewline
            $recursiveInput = Read-Host
            if ($recursiveInput -eq 'n' -or $recursiveInput -eq 'no') {
                $recursive = $false
            }
        }
        else {
            Write-Host ""
            Write-Host "无效的选项或路径，请重试。" -ForegroundColor Red
            Write-Host "按回车键继续..." -ForegroundColor DarkGray
            $null = Read-Host
            continue
        }
    }
    
    if ([string]::IsNullOrEmpty($folderToProcess)) {
        Write-Host ""
        Write-Host "未输入文件夹路径，请重试。" -ForegroundColor Red
        Write-Host "按回车键继续..." -ForegroundColor DarkGray
        $null = Read-Host
        continue
    }
    
    if (-not (Test-Path $folderToProcess -PathType Container)) {
        Write-Host ""
        Write-Host "错误: '$folderToProcess' 不是有效的文件夹" -ForegroundColor Red
        Write-Host "按回车键继续..." -ForegroundColor DarkGray
        $null = Read-Host
        continue
    }
    
    Write-Host ""
    Sort-FilesByExtension -TargetFolder $folderToProcess -Recursive $recursive
    
    Write-Host ""
    Write-Host "按回车键继续处理下一个文件夹..." -ForegroundColor DarkGray
    $null = Read-Host
}

Write-Host ""
Write-Host "感谢使用文件夹管理工具！" -ForegroundColor Green
Write-Host "按回车键退出..." -ForegroundColor DarkGray
$null = Read-Host
