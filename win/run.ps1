$ErrorActionPreference='Continue'; New-Item -ItemType Directory -Force out,out/shots | Out-Null; $L="$PWD/out/log.txt"
function Say($s) { $n="{0:HH:mm:ss}  {1}" -f (Get-Date),$s; Add-Content $L $n -Encoding utf8; Write-Host $n }
function Check($what,$ok,$more='') { Say ("{0}  {1}  {2}" -f $(if($ok){'PASS'}else{'FAIL'}),$what,$more) }
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type 'using System;using System.Runtime.InteropServices; public static class W { [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); }'
function Shot($n) { $b=[System.Windows.Forms.SystemInformation]::VirtualScreen; $i=New-Object System.Drawing.Bitmap $b.Width,$b.Height; $g=[System.Drawing.Graphics]::FromImage($i); try { $g.CopyFromScreen($b.Left,$b.Top,0,0,$i.Size); $i.Save("$PWD/out/shots/$n.png") } catch { Say "no picture $n $_" } }
function Events($from) { Start-Sleep 2; @(Get-WinEvent -FilterHashtable @{LogName='Application';ProviderName='Application Error','.NET Runtime';StartTime=$from} -ErrorAction SilentlyContinue) }
function Do-It($file,$arg,$secs) { $p=Start-Process $file $arg -PassThru; if(-not $p.WaitForExit($secs*1000)){ Say "STUCK: $file $arg"; Shot 'stuck'; return -1 }; Start-Sleep 1; return $p.ExitCode }
Say (Get-CimInstance Win32_OperatingSystem).Caption
$shut=Start-Job { while($true) { Get-Process UserOOBEBroker,WWAHost,CloudExperienceHostBroker,SearchHost,msedge,GameBar,StartMenuExperienceHost -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 400 } }
$exe=$null
foreach($v in 'Old','New') {
  $t0=Get-Date; $code=Do-It "$PWD\win\$v.exe" '/S' 200; $exe=@(Get-ChildItem "$env:ProgramFiles","$env:LOCALAPPDATA\Programs" -Recurse -Filter OnePadPC.exe -ErrorAction SilentlyContinue)[0].FullName; Check "$v installs" ($code -eq 0 -and $exe) ("$exe "+(Get-Item $exe).VersionInfo.FileVersion)
  $app=Start-Process $exe -PassThru; for($i=0;$i -lt 300;$i++){ $app.Refresh(); if($app.HasExited -or $app.MainWindowHandle -ne 0){break}; Start-Sleep -Milliseconds 100 }; Check "$v opens" (-not $app.HasExited) $app.MainWindowTitle; Start-Sleep 5; [W]::SetForegroundWindow($app.MainWindowHandle) | Out-Null; Start-Sleep 1; Shot "$v-open"; if($v -eq 'Old'){ (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 3; Shot 'Old-desktop' }
  $u=New-Object System.Net.Sockets.UdpClient; $app.Refresh(); Check "$v is still running" (-not $app.HasExited) ("memory {0:0} MB" -f ($app.WorkingSet64/1MB)); $bad=Events $t0; Check "$v had no failures" ($bad.Count -eq 0) (($bad | ForEach-Object { ($_.Message -split "`n")[0..3] -join ' ' }) -join ' / ')
}
$i=[System.Drawing.Icon]::ExtractAssociatedIcon($exe); $i.ToBitmap().Save("$PWD/out/shots/exe-icon.png")
(New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep 3; Shot 'desktop'
Get-ChildItem (Split-Path (Split-Path $exe)) -Filter *.ico | ForEach-Object { Say "icon file $($_.Name)" }
Get-ChildItem "$env:ProgramData\Microsoft\Windows\Start Menu\Programs","$env:APPDATA\Microsoft\Windows\Start Menu\Programs","$env:PUBLIC\Desktop","$env:USERPROFILE\Desktop" -Recurse -Filter '*OnePad*' -ErrorAction SilentlyContinue | ForEach-Object { Say "shortcut $($_.FullName)" }
$w=Start-Process "$PWD\win\New.exe" -PassThru; Start-Sleep 6; Shot 'installer'; Stop-Process -Id $w.Id -Force; Start-Sleep 1
$t0=Get-Date; $code=Do-It (Join-Path (Split-Path $exe) 'Uninstall.exe') '/S' 60; if($code -ne 0){ $code=Do-It (Join-Path (Split-Path (Split-Path $exe)) 'Uninstall.exe') '/S' 60 }; Start-Sleep 6; Check 'Removes itself' (-not (Test-Path (Split-Path (Split-Path $exe)))); $bad=Events $t0; Check 'and nothing fails' ($bad.Count -eq 0) $bad.Count
Say 'finished'
