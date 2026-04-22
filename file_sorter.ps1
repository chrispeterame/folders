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
    $filesSkipped = 0
    $errorsEncountered = 0

    Write-Host "Scanning for files..." -ForegroundColor Cyan
    
    $files = Get-ChildItem -Path $TargetFolder -File -Force
    
    $totalFiles = $files.Count
    Write-Host "Total files found: $totalFiles" -ForegroundColor Cyan
    Write-Host "--------------------------------------------------"

    foreach ($file in $files) {
        Write-Host "Processing: $($file.Name)" -ForegroundColor White
        
        $extension = $file.Extension.ToLower().TrimStart('.')

        if ([string]::IsNullOrEmpty($extension)) {
            $extension = "other"
            Write-Host "  -> No extension, using 'other'" -ForegroundColor DarkGray
        } else {
            Write-Host "  -> Extension: $extension" -ForegroundColor DarkGray
        }

        $targetFolderPath = Join-Path -Path $TargetFolder -ChildPath $extension

        if (-not (Test-Path $targetFolderPath -PathType Container)) {
            try {
                New-Item -ItemType Directory -Path $targetFolderPath | Out-Null
                $foldersCreated[$extension] = $true
                Write-Host "  -> Created folder: $extension" -ForegroundColor Green
            }
            catch {
                Write-Host "  -> Failed to create folder '$extension': $_" -ForegroundColor Red
                $errorsEncountered++
                $filesSkipped++
                continue
            }
        }

        $targetPath = Join-Path -Path $targetFolderPath -ChildPath $file.Name

        if (Test-Path $targetPath) {
            Write-Host "  -> File already exists in target folder: $($file.Name)" -ForegroundColor Yellow
            $filesSkipped++
            continue
        }

        try {
            Move-Item -Path $file.FullName -Destination $targetPath -Force -ErrorAction Stop
            $filesMoved++
            Write-Host "  -> Moved successfully" -ForegroundColor Green
        }
        catch {
            Write-Host "  -> Failed to move: $_" -ForegroundColor Red
            $errorsEncountered++
            $filesSkipped++
        }
    }

    Write-Host "--------------------------------------------------"
    Write-Host "Processing complete!" -ForegroundColor Green
    Write-Host "=================================================="
    Write-Host "Summary:" -ForegroundColor Cyan
    Write-Host "  Total files found:  $totalFiles" -ForegroundColor White
    Write-Host "  Files moved:        $filesMoved" -ForegroundColor Green
    Write-Host "  Files skipped:      $filesSkipped" -ForegroundColor Yellow
    Write-Host "  Errors encountered: $errorsEncountered" -ForegroundColor $(if ($errorsEncountered -gt 0) { "Red" } else { "White" })
    
    if ($foldersCreated.Count -gt 0) {
        Write-Host "  New folders created: $($foldersCreated.Keys -join ', ')" -ForegroundColor Cyan
    } else {
        Write-Host "  New folders created: None" -ForegroundColor Cyan
    }
    Write-Host "=================================================="
}

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "          Folder Management Tool (Enhanced)" -ForegroundColor White
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

if ([string]::IsNullOrEmpty($FolderPath)) {
    Write-Host "Please enter the folder path: " -ForegroundColor Yellow -NoNewline
    $FolderPath = Read-Host
    $FolderPath = $FolderPath.Trim('"').Trim("'")
} else {
    Write-Host "Detected folder path: $FolderPath" -ForegroundColor Cyan
}

Write-Host ""
Sort-FilesByExtension -TargetFolder $FolderPath

Write-Host ""
Write-Host "Press Enter to exit..." -ForegroundColor DarkGray
$null = Read-Host
