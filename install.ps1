# สลับให้ — ตัวติดตั้ง
$ErrorActionPreference = 'Stop'
$Host.UI.RawUI.WindowTitle = 'ติดตั้ง สลับให้'
$src  = Split-Path -Parent $MyInvocation.MyCommand.Path
$name = 'สลับให้'
$dest = Join-Path $env:LOCALAPPDATA 'Salabhai'

function Say($msg, $color = 'Gray') { Write-Host $msg -ForegroundColor $color }

function Find-Ahk {
    $dirs = @()
    foreach ($key in 'HKLM:\SOFTWARE\AutoHotkey', 'HKCU:\SOFTWARE\AutoHotkey', 'HKLM:\SOFTWARE\WOW6432Node\AutoHotkey') {
        try { $d = (Get-ItemProperty $key -ErrorAction Stop).InstallDir; if ($d) { $dirs += $d } } catch {}
    }
    $dirs += "$env:ProgramFiles\AutoHotkey", "$env:LOCALAPPDATA\Programs\AutoHotkey", "${env:ProgramFiles(x86)}\AutoHotkey"
    foreach ($d in $dirs) {
        foreach ($exe in 'v2\AutoHotkey64.exe', 'v2\AutoHotkey32.exe') {
            $p = Join-Path $d $exe
            if (Test-Path $p) { return $p }
        }
    }
    return $null
}

try {
    Say ''
    Say '  สลับให้ — ตรวจจับการลืมเปลี่ยนภาษา' 'Cyan'
    Say '  ----------------------------------' 'Cyan'
    Say ''

    $scriptSrc = Join-Path $src "$name.ahk"
    if (-not (Test-Path $scriptSrc)) { throw "ไม่พบไฟล์ $name.ahk ในโฟลเดอร์เดียวกับตัวติดตั้ง" }

    # 1) AutoHotkey v2
    Say '[1/3] ตรวจหา AutoHotkey v2...'
    $ahk = Find-Ahk
    if (-not $ahk) {
        Say '      ยังไม่มี กำลังติดตั้งให้ (อาจมีหน้าต่างขออนุญาตเด้งขึ้น ให้กด Yes)' 'Yellow'
        if (Get-Command winget -ErrorAction SilentlyContinue) {
            & winget install --id AutoHotkey.AutoHotkey -e --silent --accept-source-agreements --accept-package-agreements | Out-Host
            $ahk = Find-Ahk
        }
        if (-not $ahk) {
            Say '      ดาวน์โหลดจาก autohotkey.com...'
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $tmp = Join-Path $env:TEMP 'ahk-v2-setup.exe'
            Invoke-WebRequest 'https://www.autohotkey.com/download/ahk-v2.exe' -OutFile $tmp -UseBasicParsing
            Start-Process $tmp -ArgumentList '/silent' -Wait
            $ahk = Find-Ahk
        }
        if (-not $ahk) {
            Start-Process 'https://www.autohotkey.com'
            throw 'ติดตั้ง AutoHotkey อัตโนมัติไม่สำเร็จ — เปิดเว็บไว้ให้แล้ว ติดตั้ง v2.0 เองแล้วรันตัวติดตั้งนี้อีกครั้ง'
        }
    }
    Say "      พบแล้ว: $ahk" 'Green'

    # 2) คัดลอกแอป
    Say '[2/3] คัดลอกแอปลงเครื่อง...'
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    Copy-Item $scriptSrc (Join-Path $dest "$name.ahk") -Force
    foreach ($f in 'uninstall.ps1', 'วิธีติดตั้ง.txt', 'NotoSansThai.ttf', 'NotoSansThai-OFL.txt', 'salabhai.ico', 'donate-qr.png') {
        $p = Join-Path $src $f
        if (Test-Path $p) { Copy-Item $p (Join-Path $dest $f) -Force }
    }
    $target = Join-Path $dest "$name.ahk"

    # 3) ทางลัด
    Say '[3/3] สร้างทางลัด (Start menu + เปิดพร้อม Windows)...'
    $ws = New-Object -ComObject WScript.Shell
    foreach ($folder in [Environment]::GetFolderPath('Programs'), [Environment]::GetFolderPath('Startup')) {
        $lnk = $ws.CreateShortcut((Join-Path $folder "$name.lnk"))
        $lnk.TargetPath = $ahk
        $lnk.Arguments = "`"$target`""
        $lnk.WorkingDirectory = $dest
        $lnk.Description = 'ตรวจจับการลืมเปลี่ยนภาษา'
        $ico = Join-Path $dest 'salabhai.ico'
        if (Test-Path $ico) { $lnk.IconLocation = "$ico,0" }
        $lnk.Save()
    }

    Start-Process $ahk -ArgumentList "`"$target`"" -WorkingDirectory $dest
    Say ''
    Say '  ติดตั้งเสร็จแล้ว! ไอคอนอยู่ที่มุมขวาล่างของ taskbar' 'Green'
    Say '  พิมพ์ผิดภาษาเมื่อไหร่ กด Ctrl + Space เพื่อเปลี่ยน' 'Green'
    Say ''
}
catch {
    Say ''
    Say "  ติดตั้งไม่สำเร็จ: $($_.Exception.Message)" 'Red'
    Say ''
}
