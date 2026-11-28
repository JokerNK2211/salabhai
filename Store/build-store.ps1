# สลับให้ — สร้างไฟล์ .msix สำหรับส่งขึ้น Microsoft Store
#   .\build-store.ps1          สร้าง Salabhai.msix
#   .\build-store.ps1 -Test    สร้าง แล้วติดตั้งลองบนเครื่องนี้ (ต้องเปิด Developer Mode)
param([switch]$Test)
$ErrorActionPreference = 'Stop'
$here  = Split-Path -Parent $MyInvocation.MyCommand.Path
$root  = Split-Path -Parent $here                      # โฟลเดอร์ "สลับให้"
$build = Join-Path $here 'build'
$stage = Join-Path $build 'pkg'
$tools = Join-Path $build 'tools'
$data  = Join-Path $env:LOCALAPPDATA 'Salabhai'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
function Say($m, $c = 'Gray') { Write-Host $m -ForegroundColor $c }

function Find-Ahk {
    $dirs = @()
    foreach ($key in 'HKLM:\SOFTWARE\AutoHotkey', 'HKCU:\SOFTWARE\AutoHotkey') {
        try { $d = (Get-ItemProperty $key -ErrorAction Stop).InstallDir; if ($d) { $dirs += $d } } catch {}
    }
    $dirs += "$env:ProgramFiles\AutoHotkey", "$env:LOCALAPPDATA\Programs\AutoHotkey"
    foreach ($d in $dirs) { $p = Join-Path $d 'v2\AutoHotkey64.exe'; if (Test-Path $p) { return $p } }
    return $null
}

function Get-File($name, $urls) {
    # หาไฟล์ที่มีอยู่แล้วก่อน แล้วค่อยดาวน์โหลด
    foreach ($p in (Join-Path $root $name), (Join-Path $data $name)) {
        if (Test-Path $p) { Copy-Item $p (Join-Path $stage $name) -Force; return }
    }
    foreach ($u in $urls) {
        try { Invoke-WebRequest $u -OutFile (Join-Path $stage $name) -UseBasicParsing; return } catch {}
    }
    throw "ดาวน์โหลด $name ไม่สำเร็จ"
}

function Find-MakeAppx {
    $kits = "${env:ProgramFiles(x86)}\Windows Kits\10\bin"
    if (Test-Path $kits) {
        $m = Get-ChildItem $kits -Recurse -Filter makeappx.exe -ErrorAction SilentlyContinue | Where-Object { $_.FullName -like '*\x64\*' } | Sort-Object FullName -Descending | Select-Object -First 1
        if ($m) { return $m.FullName }
    }
    $m = Get-ChildItem $tools -Recurse -Filter makeappx.exe -ErrorAction SilentlyContinue | Where-Object { $_.FullName -like '*\x64\*' } | Select-Object -First 1
    if ($m) { return $m.FullName }
    Say '      ดาวน์โหลดเครื่องมือ MakeAppx จาก NuGet (Microsoft.Windows.SDK.BuildTools)...'
    New-Item -ItemType Directory -Force $tools | Out-Null
    $zip = Join-Path $tools 'buildtools.zip'
    Invoke-WebRequest 'https://www.nuget.org/api/v2/package/Microsoft.Windows.SDK.BuildTools' -OutFile $zip -UseBasicParsing
    Expand-Archive $zip -DestinationPath (Join-Path $tools 'sdk') -Force
    $m = Get-ChildItem $tools -Recurse -Filter makeappx.exe | Where-Object { $_.FullName -like '*\x64\*' } | Select-Object -First 1
    if (-not $m) { throw 'หา makeappx.exe ไม่เจอ' }
    return $m.FullName
}

try {
    Say ''
    Say '  สร้างแพ็กเกจ สลับให้ สำหรับ Microsoft Store' 'Cyan'
    Say ''

    # ---- 1) ข้อมูลจาก Partner Center ----
    $idFile = Join-Path $here 'identity.json'
    if (Test-Path $idFile) {
        $id = Get-Content $idFile -Raw -Encoding UTF8 | ConvertFrom-Json
    } else {
        Say 'เปิด Partner Center > แอปของคุณ > Product management > Product identity แล้วคัดลอกค่ามาวาง' 'Yellow'
        $id = [pscustomobject]@{
            Name             = Read-Host '  Package/Identity/Name                 '
            Publisher        = Read-Host '  Package/Identity/Publisher (CN=...)   '
            PublisherDisplay = Read-Host '  Package/Properties/PublisherDisplayName'
            Version          = '1.0.0.0'
        }
        $id | ConvertTo-Json | Set-Content $idFile -Encoding UTF8
    }
    Say "[1/5] แพ็กเกจ $($id.Name)  เวอร์ชัน $($id.Version)"

    # ---- 2) เตรียมไฟล์ ----
    Say '[2/5] เตรียมไฟล์แอป...'
    if (Test-Path $build\pkg) { Remove-Item $build\pkg -Recurse -Force }
    New-Item -ItemType Directory -Force $stage | Out-Null
    $ahk = Find-Ahk
    if (-not $ahk) { throw 'ไม่พบ AutoHotkey v2 — รัน ติดตั้ง.bat ก่อนหนึ่งครั้ง' }
    Copy-Item $ahk (Join-Path $stage 'Salabhai.exe')             # AutoHotkey จะรัน Salabhai.ahk ที่ชื่อตรงกันเอง
    Copy-Item (Join-Path $root 'สลับให้.ahk') (Join-Path $stage 'Salabhai.ahk')
    Copy-Item (Join-Path $root 'salabhai.ico') $stage
    $qr = Join-Path $root 'donate-qr.png'
    if (Test-Path $qr) { Copy-Item $qr $stage } else { Say '      (ไม่พบ donate-qr.png — เมนูสนับสนุนจะไม่แสดง)' 'Yellow' }
    Copy-Item (Join-Path $here 'Assets') (Join-Path $stage 'Assets') -Recurse
    Copy-Item (Join-Path $here 'NOTICE.txt') $stage
    $lic = Join-Path (Split-Path (Split-Path $ahk)) 'license.txt'
    if (Test-Path $lic) { Copy-Item $lic (Join-Path $stage 'AutoHotkey-license.txt') }

    # ---- 3) ฟอนต์และคลังคำ (ใส่มากับแอป ไม่ต้องดาวน์โหลดตอนใช้งาน) ----
    Say '[3/5] ฟอนต์ Noto Sans Thai และคลังคำไทย...'
    Get-File 'NotoSansThai.ttf' @('https://raw.githubusercontent.com/google/fonts/main/ofl/notosansthai/NotoSansThai%5Bwdth,wght%5D.ttf')
    Get-File 'NotoSansThai-OFL.txt' @('https://raw.githubusercontent.com/google/fonts/main/ofl/notosansthai/OFL.txt')
    Get-File 'words_th.txt' @('https://raw.githubusercontent.com/PyThaiNLP/pythainlp/dev/pythainlp/corpus/words_th.txt',
                               'https://raw.githubusercontent.com/PyThaiNLP/pythainlp/main/pythainlp/corpus/words_th.txt')

    # ---- 4) manifest ----
    Say '[4/5] เขียน AppxManifest.xml...'
    $xml = Get-Content (Join-Path $here 'AppxManifest.template.xml') -Raw -Encoding UTF8
    $xml = $xml.Replace('__NAME__', $id.Name).Replace('__PUBLISHER__', [Security.SecurityElement]::Escape($id.Publisher)).
                Replace('__PUBLISHER_DISPLAY__', [Security.SecurityElement]::Escape($id.PublisherDisplay)).Replace('__VERSION__', $id.Version)
    [IO.File]::WriteAllText((Join-Path $stage 'AppxManifest.xml'), $xml, (New-Object Text.UTF8Encoding $false))

    # ---- 5) แพ็ก ----
    Say '[5/5] สร้าง Salabhai.msix...'
    $makeappx = Find-MakeAppx
    $out = Join-Path $here 'Salabhai.msix'
    & $makeappx pack /d $stage /p $out /o | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "MakeAppx ล้มเหลว (code $LASTEXITCODE)" }

    Say ''
    Say "  เสร็จแล้ว: $out" 'Green'
    Say '  อัปโหลดไฟล์นี้ใน Partner Center > Packages (ไม่ต้องเซ็นเอง Store เซ็นให้)' 'Green'

    if ($Test) {
        Say ''
        Say '  ติดตั้งลองบนเครื่องนี้ (Developer Mode)...' 'Cyan'
        Get-Process Salabhai -ErrorAction SilentlyContinue | Stop-Process -Force
        Add-AppxPackage -Register (Join-Path $stage 'AppxManifest.xml') -ForceApplicationShutdown
        Say '  ติดตั้งแล้ว — หา "สลับให้" ใน Start menu' 'Green'
        Say '  (ปิดตัวที่ติดตั้งจาก ติดตั้ง.bat ก่อน จะได้ไม่ทำงานซ้อนกัน)' 'Gray'
    }
}
catch {
    Say ''
    Say "  ไม่สำเร็จ: $($_.Exception.Message)" 'Red'
    if ($Test -and $_.Exception.Message -match '0x80073CFF|developer') {
        Say '  เปิด Developer Mode ก่อน: Settings > System > For developers > Developer Mode' 'Yellow'
    }
}
Say ''
