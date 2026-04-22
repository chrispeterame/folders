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
        Write-Host "Error: '$TargetFolder' is not a valid folder" -ForegroundColor Red
        return
    }

    Write-Host "Processing folder: $TargetFolder" -ForegroundColor Cyan
    if ($Recursive) {
        Write-Host "Mode: Recursive (including subfolders)" -ForegroundColor Yellow
    } else {
        Write-Host "Mode: Non-recursive (top level only)" -ForegroundColor Yellow
    }
    Write-Host "--------------------------------------------------"

    $filesMoved = 0
    $foldersCreated = @{}
    $filesRenamed = 0
    $emptyFoldersRemoved = 0

    $allFiles = @()
    $subfolders = @()

    if ($Recursive) {
        $allFiles = Get-ChildItem -Path $TargetFolder -File -Recurse
        $subfolders = Get-ChildItem -Path $TargetFolder -Directory -Recurse
    } else {
        $allFiles = Get-ChildItem -Path $TargetFolder -File
    }

    foreach ($file in $allFiles) {
        $extension = $file.Extension.ToLower().TrimStart('.')

        if ([string]::IsNullOrEmpty($extension)) {
            $extension = "other"
        }

        $targetFolderPath = Join-Path -Path $TargetFolder -ChildPath $extension

        if (-not (Test-Path $targetFolderPath -PathType Container)) {
            New-Item -ItemType Directory -Path $targetFolderPath | Out-Null
            $foldersCreated[$extension] = $true
            Write-Host "Created folder: $extension" -ForegroundColor Green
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
                Write-Host "Moved file: $($file.Name) -> $extension/$newName (renamed to avoid conflict)" -ForegroundColor Yellow
            } else {
                Write-Host "Moved file: $($file.Name) -> $extension/" -ForegroundColor Yellow
            }
        }
        catch {
            Write-Host "Failed to move file $($file.Name): $_" -ForegroundColor Red
        }
    }

    if ($Recursive -and $subfolders.Count -gt 0) {
        Write-Host "--------------------------------------------------"
        Write-Host "Cleaning up empty folders..." -ForegroundColor Cyan
        
        $sortedSubfolders = $subfolders | Sort-Object -Property FullName -Descending
        
        foreach ($folder in $sortedSubfolders) {
            if ((Test-Path $folder.FullName) -and (Get-ChildItem -Path $folder.FullName | Measure-Object).Count -eq 0) {
                try {
                    Remove-Item -Path $folder.FullName -Force
                    $emptyFoldersRemoved++
                    $relativePath = $folder.FullName.Substring($TargetFolder.Length).TrimStart('\', '/')
                    Write-Host "Removed empty folder: $relativePath" -ForegroundColor Green
                }
                catch {
                    Write-Host "Failed to remove empty folder $($folder.FullName): $_" -ForegroundColor Red
                }
            }
        }
    }

    Write-Host "--------------------------------------------------"
    Write-Host "Processing complete!" -ForegroundColor Green
    Write-Host "Files moved: $filesMoved" -ForegroundColor Cyan
    if ($filesRenamed -gt 0) {
        Write-Host "Files renamed: $filesRenamed (to avoid conflicts)" -ForegroundColor Cyan
    }
    if ($emptyFoldersRemoved -gt 0) {
        Write-Host "Empty folders removed: $emptyFoldersRemoved" -ForegroundColor Cyan
    }
    if ($foldersCreated.Count -gt 0) {
        Write-Host "New folders created: $($foldersCreated.Keys -join ', ')" -ForegroundColor Cyan
    } else {
        Write-Host "New folders created: None" -ForegroundColor Cyan
    }
}

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "          Folder Management Tool" -ForegroundColor White
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Features:" -ForegroundColor Yellow
Write-Host "  - Default: Recursive processing of all subfolders" -ForegroundColor Gray
Write-Host "  - All files organized by extension in root folder" -ForegroundColor Gray
Write-Host "  - Automatic filename conflict resolution" -ForegroundColor Gray
Write-Host "  - Automatic empty folder cleanup" -ForegroundColor Gray
Write-Host ""

$recursive = -not $NoRecursive

if ([string]::IsNullOrEmpty($FolderPath)) {
    Write-Host "Please enter the folder path: " -ForegroundColor Yellow -NoNewline
    $FolderPath = Read-Host
    $FolderPath = $FolderPath.Trim('"').Trim("'")
    
    Write-Host "Process subfolders recursively? (Y/n): " -ForegroundColor Yellow -NoNewline
    $recursiveInput = Read-Host
    if ($recursiveInput -eq 'n' -or $recursiveInput -eq 'no') {
        $recursive = $false
    }
} else {
    Write-Host "Detected folder path: $FolderPath" -ForegroundColor Cyan
}

Sort-FilesByExtension -TargetFolder $FolderPath -Recursive $recursive

Write-Host ""
Write-Host "Press Enter to exit..." -ForegroundColor DarkGray
$null = Read-Host
