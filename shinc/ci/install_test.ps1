# SHINC-Remote install test on a GitHub-hosted Windows runner.
# Installs the built MSI through shinc/installer/client_setup.ps1 (POS mode, then viewer mode)
# and records what a POS would end up with. Uses a random password, never the real one.
$ErrorActionPreference = 'Continue'
New-Item -ItemType Directory -Force -Path .\t | Out-Null
Copy-Item shinc\installer\*.ps1 .\t\
$pw = -join ((65..90) + (97..122) + (48..57) | Get-Random -Count 12 | ForEach-Object { [char]$_ })
$cfg = "SERVER=121.163.207.28`r`nKEY=bGY+kk0p3R1dz33YGpUpIWdbOBP53a+BQDQavzaxCPI=`r`nPASSWORD=$pw`r`n"
[IO.File]::WriteAllText("$PWD\t\shinc.cfg", $cfg, (New-Object System.Text.UTF8Encoding($true)))

$global:rep = @()
function Rec($k, $v) { $global:rep += "$k = $v"; Write-Host "$k = $v" }
$exe = 'C:\Program Files\SHINC-Remote\SHINC-Remote.exe'
function Cli([string[]]$a) {
  $o = [IO.Path]::GetTempFileName()
  $p = Start-Process -FilePath $exe -ArgumentList $a -NoNewWindow -RedirectStandardOutput $o -PassThru
  if (!$p.WaitForExit(30000)) { try { $p.Kill() } catch {} }
  $v = Get-Content $o -Raw -ErrorAction SilentlyContinue
  Remove-Item $o -Force -ErrorAction SilentlyContinue
  if ($v) { return $v.Trim() } else { return '' }
}

if ($env:PREINSTALL_RUSTDESK -eq '1') {
  Invoke-WebRequest -Uri https://github.com/rustdesk/rustdesk/releases/download/1.5.5/rustdesk-1.5.5-x86_64.msi -OutFile rd.msi
  $p = Start-Process msiexec.exe -ArgumentList @('/i', "$PWD\rd.msi", '/qn', '/norestart') -PassThru; [void]$p.WaitForExit(300000)
  Rec 'pre_rustdesk_service' $(if (Get-Service -Name 'RustDesk' -ErrorAction SilentlyContinue) { 'present' } else { 'missing' })
}
$sw = [Diagnostics.Stopwatch]::StartNew()
& powershell -NoProfile -ExecutionPolicy Bypass -File .\t\client_setup.ps1 -Mode pos -ConfigFile .\t\shinc.cfg *>&1 | Tee-Object -FilePath pos_output.txt
Rec 'pos_exit' $LASTEXITCODE
Rec 'pos_seconds' ([int]$sw.Elapsed.TotalSeconds)
Rec 'exe_exists' (Test-Path $exe)
$svc = Get-Service -Name 'SHINC-Remote' -ErrorAction SilentlyContinue
Rec 'service' $(if ($svc) { $svc.Status } else { 'missing' })
if (Test-Path $exe) {
  Rec 'opt_custom_rendezvous' (Cli @('--option', 'custom-rendezvous-server'))
  Rec 'opt_verification_method' (Cli @('--option', 'verification-method'))
  Rec 'opt_approve_mode' (Cli @('--option', 'approve-mode'))
  Rec 'opt_enable_check_update' (Cli @('--option', 'enable-check-update'))
  $id = (Cli @('--get-id')) -replace '\s', ''
  Rec 'id_ok' ($id -match '^\d{8,12}$')
  Rec 'version' (Cli @('--version'))
}
& powershell -NoProfile -ExecutionPolicy Bypass -File .\t\client_setup.ps1 -Mode viewer -ConfigFile .\t\shinc.cfg *>&1 | Tee-Object -FilePath viewer_output.txt
Rec 'viewer_exit' $LASTEXITCODE
Rec 'desktop_lnk' ((Get-ChildItem ([Environment]::GetFolderPath('CommonDesktopDirectory')) -Filter '*.lnk' | ForEach-Object { $_.Name }) -join ', ')
Rec 'rustdesk_service_after' $(if (Get-Service -Name 'RustDesk' -ErrorAction SilentlyContinue) { 'present' } else { 'removed' })
Rec 'url_protocol' (Test-Path 'Registry::HKEY_CLASSES_ROOT\shinc-remote')
Rec 'program_files' ((Get-ChildItem 'C:\Program Files' -Directory | Where-Object { $_.Name -match 'SHINC|RustDesk' } | ForEach-Object { $_.Name }) -join ', ')

$global:rep | Set-Content -Path test_report.txt -Encoding UTF8
'----- pos output -----' | Out-File -Append -FilePath test_report.txt -Encoding UTF8
Get-Content pos_output.txt | Out-File -Append -FilePath test_report.txt -Encoding UTF8
'----- viewer output -----' | Out-File -Append -FilePath test_report.txt -Encoding UTF8
Get-Content viewer_output.txt | Out-File -Append -FilePath test_report.txt -Encoding UTF8
