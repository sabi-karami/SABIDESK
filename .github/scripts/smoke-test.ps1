param([Parameter(Mandatory)][string]$Exe)
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force smoke | Out-Null
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
try { Set-DisplayResolution -Width 1440 -Height 900 -Force } catch { Write-Host "Resolution unchanged: $_" }

function Shot($name) {
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
  $bmp.Save((Join-Path (Resolve-Path smoke) "$name.png"))
  $g.Dispose(); $bmp.Dispose()
}
function Wait-For($what, [scriptblock]$test, $seconds) {
  $end = (Get-Date).AddSeconds($seconds)
  while ((Get-Date) -lt $end) { if (& $test) { Write-Host "OK: $what"; return }; Start-Sleep 1 }
  Shot 'failure'
  throw "Not within ${seconds}s: $what"
}
function Set-Language($lang) {
  $dir = "$env:APPDATA\SABIDESK\config"
  New-Item -ItemType Directory -Force $dir | Out-Null
  Set-Content "$dir\SABIDESK_local.toml" "[options]`nlang = '$lang'"
}

(New-Object -ComObject Shell.Application).MinimizeAll()

# Portable
Set-Language 'fa'
Start-Process $Exe
Wait-For 'the portable app opens a window' { Get-Process SABIDESK -ErrorAction SilentlyContinue | Where-Object MainWindowTitle } 90
Start-Sleep 12
Shot 'portable-fa'
Get-Process SABIDESK -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep 3

# Install
Start-Process $Exe -ArgumentList '--silent-install'
$installed = "$env:ProgramFiles\SABIDESK\SABIDESK.exe"
Wait-For 'the service runs after installing' { (Get-Service SABIDESK -ErrorAction SilentlyContinue).Status -eq 'Running' } 180
$svc = Get-CimInstance Win32_Service -Filter "Name='SABIDESK'"
$svc | Format-List Name, State, StartMode, PathName
if ($svc.StartMode -ne 'Auto') { throw "The service starts as $($svc.StartMode), not Auto" }
if (-not (Test-Path $installed)) { throw "$installed is missing" }
$startup = "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Startup\SABIDESK Tray.lnk"
Wait-For 'the tray starts with Windows' { Test-Path $startup } 30
sc.exe qfailure SABIDESK

# A crashed service has to come back by itself
$old = (Get-CimInstance Win32_Service -Filter "Name='SABIDESK'").ProcessId
Stop-Process -Id $old -Force
Wait-For 'Windows restarts a crashed service' {
  $s = Get-CimInstance Win32_Service -Filter "Name='SABIDESK'"
  $s.State -eq 'Running' -and $s.ProcessId -ne 0 -and $s.ProcessId -ne $old
} 60

# Installed app
Set-Language 'fa'
Start-Process $installed
Wait-For 'the installed app opens a window' { Get-Process SABIDESK -ErrorAction SilentlyContinue | Where-Object MainWindowTitle } 90
Start-Sleep 15
Shot 'installed-fa'
Get-Process SABIDESK | Where-Object MainWindowTitle | Stop-Process -Force
Start-Sleep 2
Set-Language 'en'
Start-Process $installed
Start-Sleep 20
Shot 'installed-en'
