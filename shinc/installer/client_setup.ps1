# 신화아이엔씨 원격지원 - 포스 / 직원PC 설치
param([ValidateSet('pos','viewer','remove')][string]$Mode = 'pos', [string]$AppName = 'SHINC-Remote', [string]$ConfigFile = '')
$ErrorActionPreference = 'Stop'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$PF64 = [Environment]::GetEnvironmentVariable('ProgramW6432'); if (!$PF64) { $PF64 = $env:ProgramFiles }
$Exe  = Join-Path $PF64 "$AppName\$AppName.exe"
function FindExe {
  foreach ($c in @((Join-Path $PF64 "$AppName\$AppName.exe"), "C:\Program Files\$AppName\$AppName.exe")) { if (Test-Path $c) { return $c } }
  try {
    $ip = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$AppName" -ErrorAction Stop).ImagePath
    if ($ip -match '"([^"]+\.exe)"' -or $ip -match '^(\S+\.exe)') { if (Test-Path $Matches[1]) { return $Matches[1] } }
  } catch {}
  return $null
}
$found = FindExe; if ($found) { $Exe = $found }
$Home2 = 'C:\ShinhwaRemote'

function Title($t) { Write-Host ''; Write-Host "==== $t ====" -ForegroundColor Cyan }
function Ok($t)    { Write-Host "  [OK] $t" -ForegroundColor Green }
function Warn($t)  { Write-Host "  [확인] $t" -ForegroundColor Yellow }
function Fail($t)  { Write-Host "  [실패] $t" -ForegroundColor Red }

function Invoke-Desk([string[]]$a) {
  $o = [IO.Path]::GetTempFileName()
  try {
    $p = Start-Process -FilePath $Exe -ArgumentList $a -NoNewWindow -RedirectStandardOutput $o -PassThru
    if (!$p.WaitForExit(30000)) { try { $p.Kill() } catch {} }
    $t = Get-Content $o -Raw -ErrorAction SilentlyContinue
    if ($t) { return $t.Trim() } else { return '' }
  } finally { Remove-Item $o -Force -ErrorAction SilentlyContinue }
}

function WaitService([int]$sec) {
  for ($i = 0; $i -lt $sec; $i += 2) {
    $s = Get-Service -Name $AppName -ErrorAction SilentlyContinue
    $f = FindExe; if ($f) { $script:Exe = $f }
    if ($s -and $s.Status -eq 'Running' -and (Test-Path $script:Exe)) { return $true }
    if ($s -and $s.Status -eq 'Stopped') { try { Start-Service $AppName } catch {} }
    Start-Sleep 2
  }
  return $false
}

if ($Mode -eq 'remove') {
  Write-Host '이 PC에서 원격 프로그램을 삭제합니다.' -ForegroundColor Yellow
  $a = Read-Host '진행하려면 Y 입력'
  if ($a -ne 'Y' -and $a -ne 'y') { Write-Host '취소했습니다.'; exit 0 }
  if (Test-Path $Exe) { $p = Start-Process -FilePath $Exe -ArgumentList '--uninstall' -PassThru; [void]$p.WaitForExit(120000); Ok '삭제 요청 완료' } else { Warn '설치되어 있지 않습니다.' }
  exit 0
}

# ---- 설정 읽기
$cfgFile = if ($ConfigFile) { (Resolve-Path $ConfigFile).Path } else { Join-Path $Here '원격설정.txt' }
if (!(Test-Path $cfgFile)) { Fail '원격설정.txt 가 없습니다. 자리 PC에서 서버설치를 먼저 하고, 이 폴더를 다시 복사해 오세요.'; exit 1 }
$cfg = @{}
Get-Content $cfgFile -Encoding UTF8 | ForEach-Object { if ($_ -match '^\s*([A-Z]+)\s*=\s*(.*)$') { $cfg[$Matches[1]] = $Matches[2].Trim() } }
$Server = $cfg['SERVER']; $Key = $cfg['KEY']; $Pw = $cfg['PASSWORD']
if (!$Server -or !$Key) { Fail '원격설정.txt 에 SERVER 또는 KEY 가 비어 있습니다.'; exit 1 }
if (!$Pw) { $Pw = '1234' }

$label = if ($Mode -eq 'pos') { '포스 설치 (무인 접속)' } else { '직원 PC 설치 (접속하는 쪽)' }
Write-Host "신화아이엔씨 원격지원 - $label" -ForegroundColor White
$store = ''

Title '0. 예전 RustDesk 정리'
$old = @(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -eq 'RustDesk' })
if ($old.Count -eq 0) { Ok '없음' }
foreach ($o in $old) {
  if ($o.PSChildName -match '^\{[0-9A-Fa-f-]+\}$') {
    $p = Start-Process -FilePath 'msiexec.exe' -ArgumentList @('/x', $o.PSChildName, '/qn', '/norestart') -PassThru
    [void]$p.WaitForExit(180000)
  } else {
    $rd = Join-Path $PF64 'RustDesk\rustdesk.exe'
    if (Test-Path $rd) { $p = Start-Process -FilePath $rd -ArgumentList '--uninstall' -PassThru; [void]$p.WaitForExit(120000) }
  }
  Ok '예전 RustDesk 삭제'
}

Title '1. 원격 프로그램 설치'
if (Test-Path $Exe) {
  Ok '이미 설치되어 있음 → 설정만 바꿉니다'
} else {
  New-Item -ItemType Directory -Force -Path $Home2 | Out-Null
  $msi = Get-ChildItem $Here -Filter '*.msi' | Sort-Object Name -Descending | Select-Object -First 1
  $setup = Get-ChildItem $Here -Filter '*-setup.exe' | Sort-Object Name -Descending | Select-Object -First 1
  Write-Host '  설치 중... (최대 3분)'
  if ($msi) {
    Unblock-File $msi.FullName -ErrorAction SilentlyContinue
    $p = Start-Process -FilePath 'msiexec.exe' -ArgumentList @('/i', "`"$($msi.FullName)`"", '/qn', '/norestart', '/l*v', "`"$Home2\install_msi.log`"") -PassThru
    [void]$p.WaitForExit(180000)
  }
  if (!(Test-Path $Exe) -and $setup) {
    Unblock-File $setup.FullName -ErrorAction SilentlyContinue
    $p = Start-Process -FilePath $setup.FullName -ArgumentList '--silent-install' -PassThru
    [void]$p.WaitForExit(120000)
    for ($i = 0; $i -lt 30 -and !(Test-Path $Exe); $i++) { Start-Sleep 2 }
  }
}
$found = FindExe; if ($found) { $Exe = $found }
if ((Test-Path $Exe) -and !(Get-Service -Name $AppName -ErrorAction SilentlyContinue)) {
  Write-Host '  서비스 등록 중...'
  $p = Start-Process -FilePath $Exe -ArgumentList '--install-service' -PassThru
  [void]$p.WaitForExit(60000)
}
if (!(WaitService 120)) {
  $s = Get-Service -Name $AppName -ErrorAction SilentlyContinue
  Fail '원격 서비스가 시작되지 않았습니다.'
  Write-Host ("    프로그램 파일: {0}" -f $(if (Test-Path $Exe) { '있음' } else { '없음' }))
  Write-Host ("    서비스      : {0}" -f $(if ($s) { $s.Status } else { '없음' }))
  Write-Host '    이 화면을 사진으로 보내주세요.'
  exit 1
}
Ok '원격 서비스 실행 중'

Title '2. 우리 서버로 연결 설정'
Invoke-Desk @('--option', 'custom-rendezvous-server', $Server) | Out-Null
Invoke-Desk @('--option', 'relay-server', $Server) | Out-Null
Invoke-Desk @('--option', 'key', $Key) | Out-Null
Invoke-Desk @('--option', 'enable-check-update', 'N') | Out-Null
Invoke-Desk @('--option', 'allow-auto-update', 'N') | Out-Null
$chk = Invoke-Desk @('--option', 'custom-rendezvous-server')
if ($chk -ne $Server) { Fail "서버 설정이 적용되지 않았습니다 (현재: $chk)"; exit 1 }
Ok "서버: $Server"

if ($Mode -eq 'pos') {
  Title '3. 무인 접속 설정'
  Invoke-Desk @('--option', 'verification-method', 'use-permanent-password') | Out-Null
  Invoke-Desk @('--option', 'approve-mode', 'password') | Out-Null
  $done = $false
  for ($i = 0; $i -lt 5 -and !$done; $i++) {
    $r = Invoke-Desk @('--password', $Pw)
    if ($r -match 'Done') { $done = $true } else { Start-Sleep 3 }
  }
  if ($done) { Ok '고정 비밀번호 설정 (상대방 수락 없이 접속)' } else { Fail "비밀번호 설정 실패: $r"; exit 1 }
}

Title '4. 다시 시작'
try { Restart-Service -Name $AppName -Force } catch {}
WaitService 60 | Out-Null
Start-Sleep 5
$id = ''
for ($i = 0; $i -lt 10; $i++) { $id = ((Invoke-Desk @('--get-id')) -replace '\s', '').Trim(); if ($id) { break }; Start-Sleep 2 }
if (!$id) { Fail '원격 ID를 읽지 못했습니다.'; exit 1 }
$idShow = if ($id -match '^\d+$') { ($id -replace '(\d{3})(?=\d)', '$1 ').Trim() } else { $id }

if ($Mode -eq 'viewer') {
  Title '5. 바로 접속 아이콘 만들기'
  New-Item -ItemType Directory -Force -Path $Home2 | Out-Null
  Copy-Item (Join-Path $Here 'connect.ps1') (Join-Path $Home2 'connect.ps1') -Force
  Copy-Item $cfgFile (Join-Path $Home2 '원격설정.txt') -Force
  $desk = [Environment]::GetFolderPath('CommonDesktopDirectory')
  $ws = New-Object -ComObject WScript.Shell
  $tmpLnk = Join-Path $desk 'SHINC-Remote-connect.lnk'
  $finalLnk = Join-Path $desk 'SHINC 원격접속.lnk'
  $lnk = $ws.CreateShortcut($tmpLnk)
  $lnk.TargetPath = (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe')
  $lnk.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "C:\ShinhwaRemote\connect.ps1"'
  $lnk.IconLocation = "$Exe,0"
  $lnk.Save()
  Remove-Item -LiteralPath $finalLnk -Force -ErrorAction SilentlyContinue
  Rename-Item -LiteralPath $tmpLnk -NewName (Split-Path $finalLnk -Leaf)
  Ok '바탕화면에 [SHINC 원격접속] 아이콘'
}

Write-Host ''
Write-Host '==================================================' -ForegroundColor Cyan
Write-Host "  원격 ID : $idShow" -ForegroundColor White
if ($Mode -eq 'pos') {
  Write-Host "  비밀번호: $Pw"
  if ($store) { Write-Host "  가맹점  : $store" }
}
Write-Host '==================================================' -ForegroundColor Cyan
