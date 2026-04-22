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

function Invoke-FileSorter {
    param(
        [string]$TargetFolder,
        [bool]$Recursive = $true
    )

    if (-not (Test-Path $TargetFolder -PathType Container)) {
        Write-Host "错误: '$TargetFolder' 不是有效的文件夹" -ForegroundColor Red
        return
    }

    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "正在处理文件夹: $TargetFolder" -ForegroundColor Cyan
    if ($Recursive) {
        Write-Host "处理模式: 递归处理所有子文件夹" -ForegroundColor Yellow
    } else {
        Write-Host "处理模式: 仅处理顶层文件" -ForegroundColor Yellow
    }
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host ""

    $filesMoved = 0
    $foldersCreated = @{}
    $filesRenamed = 0
    $emptyFoldersRemoved = 0

    $allFiles = @()
    $originalSubfolders = @()

    Write-Host "[步骤 1/4] 正在扫描文件夹..." -ForegroundColor Cyan
    
    if ($Recursive) {
        Write-Host "      递归扫描所有子文件夹..." -ForegroundColor Gray
        $allFiles = Get-ChildItem -Path $TargetFolder -File -Recurse
        $originalSubfolders = Get-ChildItem -Path $TargetFolder -Directory -Recurse
    } else {
        Write-Host "      仅扫描顶层文件..." -ForegroundColor Gray
        $allFiles = Get-ChildItem -Path $TargetFolder -File
    }

    Write-Host "      找到 $($allFiles.Count) 个文件" -ForegroundColor Green
    if ($Recursive -and $originalSubfolders.Count -gt 0) {
        Write-Host "      找到 $($originalSubfolders.Count) 个子文件夹" -ForegroundColor Green
        
        foreach ($folder in $originalSubfolders) {
            $relativePath = $folder.FullName.Substring($TargetFolder.Length).TrimStart('\', '/')
            Write-Host "        - $relativePath" -ForegroundColor Gray
        }
    }
    Write-Host ""

    if ($allFiles.Count -eq 0) {
        Write-Host "没有找到需要处理的文件。" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "处理完成!" -ForegroundColor Green
        return
    }

    Write-Host "[步骤 2/4] 正在创建分类文件夹..." -ForegroundColor Cyan
    
    $uniqueExtensions = @{}
    foreach ($file in $allFiles) {
        $ext = $file.Extension.ToLower().TrimStart('.')
        if ([string]::IsNullOrEmpty($ext)) {
            $ext = "other"
        }
        $uniqueExtensions[$ext] = $true
    }
    
    Write-Host "      需要创建 $($uniqueExtensions.Count) 个分类文件夹..." -ForegroundColor Gray
    
    foreach ($ext in $uniqueExtensions.Keys) {
        $targetFolderPath = Join-Path -Path $TargetFolder -ChildPath $ext
        if (-not (Test-Path $targetFolderPath -PathType Container)) {
            New-Item -ItemType Directory -Path $targetFolderPath | Out-Null
            $foldersCreated[$ext] = $true
            Write-Host "      [创建] $ext" -ForegroundColor Green
        } else {
            Write-Host "      [已存在] $ext" -ForegroundColor Gray
        }
    }
    Write-Host ""

    Write-Host "[步骤 3/4] 正在移动文件..." -ForegroundColor Cyan
    Write-Host ""

    foreach ($file in $allFiles) {
        $extension = $file.Extension.ToLower().TrimStart('.')

        if ([string]::IsNullOrEmpty($extension)) {
            $extension = "other"
        }

        $targetFolderPath = Join-Path -Path $TargetFolder -ChildPath $extension
        $targetPath = Join-Path -Path $targetFolderPath -ChildPath $file.Name
        $originalTargetPath = $targetPath
        $targetPath = Get-UniquePath -TargetPath $targetPath

        try {
            Move-Item -Path $file.FullName -Destination $targetPath -Force
            $filesMoved++
            
            $relativePath = $file.FullName.Substring($TargetFolder.Length).TrimStart('\', '/')
            
            if ($targetPath -ne $originalTargetPath) {
                $filesRenamed++
                $newName = Split-Path -Path $targetPath -Leaf
                Write-Host "      [OK] $relativePath -> $extension/$newName (重命名)" -ForegroundColor Yellow
            } else {
                Write-Host "      [OK] $relativePath -> $extension/" -ForegroundColor Yellow
            }
        }
        catch {
            $relativePath = $file.FullName.Substring($TargetFolder.Length).TrimStart('\', '/')
            Write-Host "      [失败] $relativePath : $_" -ForegroundColor Red
        }
    }
    
    Write-Host ""

    if ($Recursive -and $originalSubfolders.Count -gt 0) {
        Write-Host "[步骤 4/4] 正在清理空文件夹..." -ForegroundColor Cyan
        
        $sortedSubfolders = $originalSubfolders | Sort-Object -Property FullName -Descending
        
        foreach ($folder in $sortedSubfolders) {
            if ((Test-Path $folder.FullName) -and (Get-ChildItem -Path $folder.FullName | Measure-Object).Count -eq 0) {
                try {
                    Remove-Item -Path $folder.FullName -Force
                    $emptyFoldersRemoved++
                    $relativePath = $folder.FullName.Substring($TargetFolder.Length).TrimStart('\', '/')
                    Write-Host "      [删除] $relativePath" -ForegroundColor Green
                }
                catch {
                    $relativePath = $folder.FullName.Substring($TargetFolder.Length).TrimStart('\', '/')
                    Write-Host "      [失败] 无法删除 $relativePath : $_" -ForegroundColor Red
                }
            }
        }
        
        if ($emptyFoldersRemoved -eq 0) {
            Write-Host "      没有需要删除的空文件夹" -ForegroundColor Gray
        }
    } else {
        Write-Host "[步骤 4/4] 跳过空文件夹清理（非递归模式）" -ForegroundColor Gray
    }
    
    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "处理完成!" -ForegroundColor Green
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "  移动的文件数量: $filesMoved" -ForegroundColor Cyan
    if ($filesRenamed -gt 0) {
        Write-Host "  重命名的文件数量: $filesRenamed (避免文件名冲突)" -ForegroundColor Cyan
    }
    if ($emptyFoldersRemoved -gt 0) {
        Write-Host "  删除的空文件夹: $emptyFoldersRemoved" -ForegroundColor Cyan
    }
    if ($foldersCreated.Count -gt 0) {
        Write-Host "  创建的新文件夹: $($foldersCreated.Keys -join ', ')" -ForegroundColor Cyan
    }
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host ""
}

function Show-Welcome {
    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "          文件夹管理工具 - 自动按后缀名分类文件" -ForegroundColor White
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "功能说明:" -ForegroundColor Yellow
    Write-Host "  - 自动将文件按后缀名分类到对应文件夹" -ForegroundColor Gray
    Write-Host "  - 支持递归处理所有子文件夹（默认）" -ForegroundColor Gray
    Write-Host "  - 自动处理文件名冲突（添加数字后缀）" -ForegroundColor Gray
    Write-Host "  - 自动删除处理后的空文件夹" -ForegroundColor Gray
    Write-Host "  - 支持连续处理多个文件夹" -ForegroundColor Gray
    Write-Host ""
}

function Show-Menu {
    Write-Host "------------------------------------------------------------" -ForegroundColor Cyan
    Write-Host "请选择操作:" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  1. 整理文件夹（递归处理所有子文件夹）" -ForegroundColor White
    Write-Host "  2. 整理文件夹（仅处理顶层文件）" -ForegroundColor White
    Write-Host "  3. 退出程序" -ForegroundColor White
    Write-Host ""
    Write-Host "提示: 也可以直接将文件夹拖拽到此处" -ForegroundColor DarkGray
    Write-Host "------------------------------------------------------------" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "请输入选项 (1/2/3) 或拖拽文件夹: " -ForegroundColor Yellow -NoNewline
}

$continueProcessing = $true

if (-not [string]::IsNullOrEmpty($FolderPath)) {
    $recursive = -not $NoRecursive
    
    Show-Welcome
    
    Write-Host "检测到拖拽的文件夹: $FolderPath" -ForegroundColor Cyan
    Write-Host ""
    
    if ($recursive) {
        Write-Host "即将递归处理所有子文件夹..." -ForegroundColor Yellow
    } else {
        Write-Host "即将仅处理顶层文件..." -ForegroundColor Yellow
    }
    
    Invoke-FileSorter -TargetFolder $FolderPath -Recursive $recursive
    
    Write-Host ""
    Write-Host "下一步操作:" -ForegroundColor Yellow
    Write-Host "  - 按回车键继续处理下一个文件夹" -ForegroundColor Gray
    Write-Host "  - 输入 'q' 或 'quit' 退出程序" -ForegroundColor Gray
    Write-Host ""
    Write-Host "请选择: " -ForegroundColor Yellow -NoNewline
    $userInput = Read-Host
    
    if ($userInput -eq 'q' -or $userInput -eq 'quit' -or $userInput -eq '3') {
        $continueProcessing = $false
    }
}

while ($continueProcessing) {
    Show-Welcome
    Show-Menu
    
    $userChoice = Read-Host
    $userChoice = $userChoice.Trim('"').Trim("'")
    
    if ($userChoice -eq '3' -or $userChoice -eq 'q' -or $userChoice -eq 'quit') {
        $continueProcessing = $false
        break
    }
    
    $folderToProcess = ""
    $recursive = $true
    
    if ($userChoice -eq '1') {
        Write-Host ""
        Write-Host "请输入文件夹路径，或将文件夹拖拽到此处: " -ForegroundColor Yellow -NoNewline
        $folderToProcess = Read-Host
        $folderToProcess = $folderToProcess.Trim('"').Trim("'")
        $recursive = $true
    }
    elseif ($userChoice -eq '2') {
        Write-Host ""
        Write-Host "请输入文件夹路径，或将文件夹拖拽到此处: " -ForegroundColor Yellow -NoNewline
        $folderToProcess = Read-Host
        $folderToProcess = $folderToProcess.Trim('"').Trim("'")
        $recursive = $false
    }
    else {
        if (-not [string]::IsNullOrEmpty($userChoice) -and (Test-Path $userChoice -PathType Container)) {
            $folderToProcess = $userChoice
            Write-Host ""
            Write-Host "检测到拖拽的文件夹: $folderToProcess" -ForegroundColor Cyan
            Write-Host ""
            Write-Host "请选择处理模式:" -ForegroundColor Yellow
            Write-Host "  1. 递归处理所有子文件夹（默认）" -ForegroundColor Gray
            Write-Host "  2. 仅处理顶层文件" -ForegroundColor Gray
            Write-Host ""
            Write-Host "请选择 (1/2，默认1): " -ForegroundColor Yellow -NoNewline
            $modeInput = Read-Host
            if ($modeInput -eq '2') {
                $recursive = $false
            } else {
                $recursive = $true
            }
        }
        else {
            Write-Host ""
            Write-Host "无效的选项或路径，请重试。" -ForegroundColor Red
            Write-Host ""
            Write-Host "按回车键继续..." -ForegroundColor DarkGray
            $null = Read-Host
            continue
        }
    }
    
    if ([string]::IsNullOrEmpty($folderToProcess)) {
        Write-Host ""
        Write-Host "未输入文件夹路径，请重试。" -ForegroundColor Red
        Write-Host ""
        Write-Host "按回车键继续..." -ForegroundColor DarkGray
        $null = Read-Host
        continue
    }
    
    if (-not (Test-Path $folderToProcess -PathType Container)) {
        Write-Host ""
        Write-Host "错误: '$folderToProcess' 不是有效的文件夹" -ForegroundColor Red
        Write-Host ""
        Write-Host "按回车键继续..." -ForegroundColor DarkGray
        $null = Read-Host
        continue
    }
    
    Invoke-FileSorter -TargetFolder $folderToProcess -Recursive $recursive
    
    Write-Host ""
    Write-Host "下一步操作:" -ForegroundColor Yellow
    Write-Host "  - 按回车键继续处理下一个文件夹" -ForegroundColor Gray
    Write-Host "  - 输入 'q' 或 'quit' 退出程序" -ForegroundColor Gray
    Write-Host ""
    Write-Host "请选择: " -ForegroundColor Yellow -NoNewline
    $nextInput = Read-Host
    
    if ($nextInput -eq 'q' -or $nextInput -eq 'quit' -or $nextInput -eq '3') {
        $continueProcessing = $false
    }
}

Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "感谢使用文件夹管理工具！" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "按回车键退出..." -ForegroundColor DarkGray
$null = Read-Host
