param(
    [string]$TargetFolder = "f:\新建文件夹\3\测试大量文件",
    [int]$FileCount = 50
)

Write-Host "Generating $FileCount test files in: $TargetFolder" -ForegroundColor Cyan
Write-Host "--------------------------------------------------"

if (-not (Test-Path $TargetFolder)) {
    New-Item -ItemType Directory -Path $TargetFolder | Out-Null
}

$extensions = @("pdf", "xlsx", "docx", "pptx", "txt", "jpg", "png", "mp4", "mp3", "zip", "rar", "exe", "dll", "json", "xml", "html", "css", "js", "py", "cs")

$filesCreated = 0

for ($i = 1; $i -le $FileCount; $i++) {
    $ext = $extensions | Get-Random
    $fileName = "测试文件_$i.$ext"
    $filePath = Join-Path -Path $TargetFolder -ChildPath $fileName
    
    try {
        $content = "This is test file $i with extension .$ext"
        $content | Out-File -FilePath $filePath -Encoding utf8
        Write-Host "Created: $fileName" -ForegroundColor Green
        $filesCreated++
    }
    catch {
        Write-Host "Failed to create: $fileName - $_" -ForegroundColor Red
    }
}

Write-Host "--------------------------------------------------"
Write-Host "Complete! Created $filesCreated test files." -ForegroundColor Green
Write-Host ""
Write-Host "Summary by extension:" -ForegroundColor Cyan

$fileGroups = Get-ChildItem -Path $TargetFolder -File | Group-Object Extension
foreach ($group in $fileGroups) {
    $ext = $group.Name.TrimStart('.').ToLower()
    Write-Host "  .$ext : $($group.Count) files" -ForegroundColor Yellow
}
