param([string]$FolderPath)

function Sort-FilesByExtension {
    param([string]$TargetFolder)

    if (-not (Test-Path $TargetFolder -PathType Container)) {
        Write-Host "Error: '$TargetFolder' is not a valid folder" -ForegroundColor Red
        return
    }

    Write-Host "Processing folder: $TargetFolder" -ForegroundColor Cyan
    Write-Host "--------------------------------------------------"

    $filesMoved = 0
    $foldersCreated = @{}

    $files = Get-ChildItem -Path $TargetFolder -File

    foreach ($file in $files) {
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

        try {
            Move-Item -Path $file.FullName -Destination $targetPath -Force
            $filesMoved++
            Write-Host "Moved file: $($file.Name) -> $extension/" -ForegroundColor Yellow
        }
        catch {
            Write-Host "Failed to move file $($file.Name): $_" -ForegroundColor Red
        }
    }

    Write-Host "--------------------------------------------------"
    Write-Host "Processing complete!" -ForegroundColor Green
    Write-Host "Files moved: $filesMoved" -ForegroundColor Cyan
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

if ([string]::IsNullOrEmpty($FolderPath)) {
    Write-Host "Please enter the folder path: " -ForegroundColor Yellow -NoNewline
    $FolderPath = Read-Host
    $FolderPath = $FolderPath.Trim('"').Trim("'")
} else {
    Write-Host "Detected folder path: $FolderPath" -ForegroundColor Cyan
}

Sort-FilesByExtension -TargetFolder $FolderPath

Write-Host ""
Write-Host "Press Enter to exit..." -ForegroundColor DarkGray
$null = Read-Host
