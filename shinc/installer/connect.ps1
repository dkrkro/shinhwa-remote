# 신화아이엔씨 원격지원 - 바로 접속
$cfgFile = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) '원격설정.txt'
$Pw = '1234'
if (Test-Path $cfgFile) {
  Get-Content $cfgFile -Encoding UTF8 | ForEach-Object { if ($_ -match '^\s*PASSWORD\s*=\s*(.+)$') { $Pw = $Matches[1].Trim() } }
}
$Host.UI.RawUI.WindowTitle = '신화 원격접속'
while ($true) {
  Write-Host ''
  $in = Read-Host '접속할 원격 ID 입력 (끝내려면 엔터)'
  $id = ($in -replace '\s', '').Trim()
  if (!$id) { break }
  Start-Process ("shinc-remote://{0}?password={1}" -f $id, [uri]::EscapeDataString($Pw))
  Write-Host "  → $id 접속 중..." -ForegroundColor Green
}
