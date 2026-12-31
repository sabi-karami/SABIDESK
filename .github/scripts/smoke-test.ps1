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
Add-Type @'
using System; using System.Runtime.InteropServices;
public static class Win {
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Rt, B; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, uint d, UIntPtr e);
}
'@
# Negative offsets count from the right or the bottom edge.
function Click($x, $y) {
  $w = Get-Process SABIDESK | Where-Object MainWindowTitle | Select-Object -First 1
  $r = New-Object Win+R
  [Win]::GetWindowRect($w.MainWindowHandle, [ref]$r) | Out-Null
  [Win]::SetForegroundWindow($w.MainWindowHandle) | Out-Null
  $px = if ($x -lt 0) { $r.Rt + $x } else { $r.L + $x }
  $py = if ($y -lt 0) { $r.B + $y } else { $r.T + $y }
  [Win]::SetCursorPos($px, $py) | Out-Null
  Start-Sleep -Milliseconds 400
  [Win]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 80
  [Win]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep 4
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

# Setup page
$setup = Join-Path $env:TEMP 'SABIDESK-install.exe'
Copy-Item $Exe $setup
Start-Process $setup
Start-Sleep 20
Shot 'setup-fa'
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
Click 52 -25
Shot 'signin-fa'
[System.Windows.Forms.SendKeys]::SendWait('{ESC}')
Start-Sleep 2
Click -34 337
Shot 'settings-fa'
Get-Process SABIDESK | Where-Object MainWindowTitle | Stop-Process -Force
Start-Sleep 2
Set-Language 'en'
Start-Process $installed
Start-Sleep 20
Shot 'installed-en'
Click 33 229
Shot 'security-en'
