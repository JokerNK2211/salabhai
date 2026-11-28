# สลับให้ — ถอนการติดตั้ง
$name = 'สลับให้'
$dest = Join-Path $env:LOCALAPPDATA 'Salabhai'

Write-Host ''
Write-Host '  กำลังถอนการติดตั้ง สลับให้...' -ForegroundColor Cyan

Get-CimInstance Win32_Process -Filter "Name LIKE 'AutoHotkey%'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -like '*Salabhai*' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 500

foreach ($folder in [Environment]::GetFolderPath('Programs'), [Environment]::GetFolderPath('Startup')) {
    Remove-Item (Join-Path $folder "$name.lnk") -Force -ErrorAction SilentlyContinue
}
Remove-Item $dest -Recurse -Force -ErrorAction SilentlyContinue

Write-Host '  เรียบร้อย ลบแอปและทางลัดแล้ว' -ForegroundColor Green
Write-Host '  (AutoHotkey ยังอยู่ ถ้าไม่ใช้แล้ว ลบได้ที่ Settings > Apps)' -ForegroundColor Gray
Write-Host ''
