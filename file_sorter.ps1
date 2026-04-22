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
    $filesNotProcessed = @()

    Write-Host "Scanning for files using multiple methods..." -ForegroundColor Cyan
    
    $filePaths1 = @([System.IO.Directory]::GetFiles($TargetFolder, "*.*", [System.IO.SearchOption]::TopDirectoryOnly))
    $filePaths2 = @([System.IO.Directory]::GetFiles($TargetFolder, "*", [System.IO.SearchOption]::TopDirectoryOnly))
    
    $allFilePaths = $filePaths1 + $filePaths2 | Select-Object -Unique
    
    $filePaths3 = @()
    try {
        $files = Get-ChildItem -Path $TargetFolder -File -Force -ErrorAction Stop
        $filePaths3 = @($files | Select-Object -ExpandProperty FullName)
        $allFilePaths = $allFilePaths + $filePaths3 | Select-Object -Unique
    }
    catch {
        Write-Host "Get-ChildItem failed: $_" -ForegroundColor Yellow
    }
    
    $totalFiles = $allFilePaths.Count
    Write-Host "Total unique files found: $totalFiles" -ForegroundColor Cyan
    
    if ($totalFiles -eq 0) {
        Write-Host "No files found in the folder." -ForegroundColor Yellow
        Write-Host "--------------------------------------------------"
        Write-Host "Processing complete!" -ForegroundColor Green
        return
    }
    
    Write-Host "Files will be processed in order:" -ForegroundColor DarkGray
    for ($i = 0; $i -lt $allFilePaths.Count; $i++) {
        $fn = Split-Path -Path $allFilePaths[$i] -Leaf
        Write-Host "  [$($i+1)] $fn" -ForegroundColor DarkGray
    }
    
    Write-Host "--------------------------------------------------"
    Write-Host "Starting file processing..." -ForegroundColor Cyan
    Write-Host "--------------------------------------------------"

    for ($i = 0; $i -lt $allFilePaths.Count; $i++) {
        $filePath = $allFilePaths[$i]
        
        Write-Host "[$($i+1)/$totalFiles] Processing: $filePath" -ForegroundColor White
        
        if (-not [System.IO.File]::Exists($filePath)) {
            Write-Host "  -> File no longer exists, skipping" -ForegroundColor DarkGray
            $filesSkipped++
            continue
        }

        $fileName = [System.IO.Path]::GetFileName($filePath)
        
        $extension = [System.IO.Path]::GetExtension($filePath)
        if ($extension) {
            $extension = $extension.TrimStart('.').ToLower()
        }
        
        if ([string]::IsNullOrEmpty($extension)) {
            $extension = "other"
            Write-Host "  -> No extension detected, using 'other'" -ForegroundColor DarkGray
        } else {
            Write-Host "  -> Detected extension: .$extension" -ForegroundColor DarkGray
        }

        $targetFolderPath = [System.IO.Path]::Combine($TargetFolder, $extension)

        if (-not [System.IO.Directory]::Exists($targetFolderPath)) {
            try {
                [System.IO.Directory]::CreateDirectory($targetFolderPath) | Out-Null
                $foldersCreated[$extension] = $true
                Write-Host "  -> Created folder: $extension" -ForegroundColor Green
            }
            catch {
                Write-Host "  -> Failed to create folder '$extension': $_" -ForegroundColor Red
                $errorsEncountered++
                $filesNotProcessed += $fileName
                $filesSkipped++
                continue
            }
        }

        $targetPath = [System.IO.Path]::Combine($targetFolderPath, $fileName)

        if ([System.IO.File]::Exists($targetPath)) {
            try {
                $timestamp = Get-Date -Format "yyyyMMdd_HHmmss_fff"
                $fileNameWithoutExt = [System.IO.Path]::GetFileNameWithoutExtension($fileName)
                $newFileName = "$fileNameWithoutExt`_$timestamp.$extension"
                $targetPath = [System.IO.Path]::Combine($targetFolderPath, $newFileName)
                Write-Host "  -> File exists, renaming to: $newFileName" -ForegroundColor Yellow
            }
            catch {
                Write-Host "  -> File already exists and cannot rename: $fileName" -ForegroundColor Yellow
                $filesSkipped++
                $filesNotProcessed += $fileName
                continue
            }
        }

        try {
            Write-Host "  -> Attempting to move file..." -ForegroundColor DarkGray
            [System.IO.File]::Move($filePath, $targetPath)
            $filesMoved++
            Write-Host "  -> SUCCESS: Moved to $extension/" -ForegroundColor Green
        }
        catch {
            $errorMsg = $_.Exception.Message
            Write-Host "  -> FAILED: $errorMsg" -ForegroundColor Red
            
            try {
                Write-Host "  -> Retrying with Move-Item cmdlet..." -ForegroundColor DarkGray
                Move-Item -Path $filePath -Destination $targetPath -Force -ErrorAction Stop
                $filesMoved++
                Write-Host "  -> SUCCESS on retry: Moved to $extension/" -ForegroundColor Green
            }
            catch {
                Write-Host "  -> FAILED on retry: $($_.Exception.Message)" -ForegroundColor Red
                $errorsEncountered++
                $filesNotProcessed += $fileName
                $filesSkipped++
            }
        }
        
        Write-Host "  -> Waiting briefly before next file..." -ForegroundColor DarkGray
        Start-Sleep -Milliseconds 50
    }

    Write-Host "--------------------------------------------------"
    Write-Host "Processing complete!" -ForegroundColor Green
    Write-Host "=================================================="
    Write-Host "FINAL SUMMARY:" -ForegroundColor Cyan
    Write-Host "  Total files found:    $totalFiles" -ForegroundColor White
    Write-Host "  Files moved:          $filesMoved" -ForegroundColor $(if ($filesMoved -eq $totalFiles) { "Green" } else { "Yellow" })
    Write-Host "  Files skipped:        $filesSkipped" -ForegroundColor Yellow
    Write-Host "  Errors encountered:   $errorsEncountered" -ForegroundColor $(if ($errorsEncountered -gt 0) { "Red" } else { "White" })
    
    $unprocessedCount = $totalFiles - $filesMoved - $filesSkipped
    if ($unprocessedCount -gt 0) {
        Write-Host ""
        Write-Host "  ⚠️  WARNING: $unprocessedCount file(s) were NOT processed at all!" -ForegroundColor Red
        Write-Host "  This indicates a bug in the script." -ForegroundColor Red
    }
    elseif ($filesMoved -eq $totalFiles) {
        Write-Host ""
        Write-Host "  ✅ All files were processed successfully!" -ForegroundColor Green
    }
    
    if ($filesNotProcessed.Count -gt 0) {
        Write-Host ""
        Write-Host "  Files that encountered errors:" -ForegroundColor Red
        foreach ($f in $filesNotProcessed) {
            Write-Host "    - $f" -ForegroundColor Red
        }
    }
    
    if ($foldersCreated.Count -gt 0) {
        Write-Host ""
        Write-Host "  New folders created: $($foldersCreated.Keys -join ', ')" -ForegroundColor Cyan
    }
    
    Write-Host "=================================================="
}

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "          Folder Management Tool (Ultra-Stable Version)" -ForegroundColor White
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "This version uses multiple methods to ensure all files are found." -ForegroundColor DarkGray
Write-Host "It also provides detailed debugging information for each file." -ForegroundColor DarkGray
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
