$ErrorActionPreference='Continue'; New-Item -ItemType Directory -Force out,out/shots | Out-Null; $L="$PWD/out/log.txt"
function Say($s) { "$s" | Tee-Object -FilePath $L -Append }
function Check($what,$ok,$more='') { Say ("{0}  {1}  {2}" -f $(if($ok){'PASS'}else{'FAIL'}),$what,$more) }
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type 'using System;using System.Runtime.InteropServices; public static class W { [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); }'
function Shot($n) { $b=[System.Windows.Forms.SystemInformation]::VirtualScreen; $i=New-Object System.Drawing.Bitmap $b.Width,$b.Height; $g=[System.Drawing.Graphics]::FromImage($i); try { $g.CopyFromScreen($b.Left,$b.Top,0,0,$i.Size); $i.Save("$PWD/out/shots/$n.png") } catch { Say "no picture $n $_" } }
function Events($from) { Start-Sleep 2; @(Get-WinEvent -FilterHashtable @{LogName='Application';ProviderName='Application Error','.NET Runtime';StartTime=$from} -ErrorAction SilentlyContinue) }
Say (Get-Date); Say (Get-CimInstance Win32_OperatingSystem).Caption
New-Item 'HKCU:\Software\Microsoft\TabletTip\1.7' -Force | Out-Null; foreach($n in 'TouchKeyboardTapInvoke','EnableDesktopModeAutoInvoke','TipbandDesiredVisibility') { Set-ItemProperty 'HKCU:\Software\Microsoft\TabletTip\1.7' $n 0 -Type DWord }
New-Item 'HKCU:\Software\Microsoft\GameBar' -Force | Out-Null; Set-ItemProperty 'HKCU:\Software\Microsoft\GameBar' UseNexusForGameBarEnabled 0 -Type DWord
$shut=Start-Job { while($true) { Get-Process UserOOBEBroker,WWAHost,CloudExperienceHostBroker,SearchHost,msedge,wsl,GameBar,StartMenuExperienceHost -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 400 } }
$cfg="$env:APPDATA\GyroPad Desk"; New-Item -ItemType Directory -Force $cfg | Out-Null
[IO.File]::WriteAllText("$cfg\settings.json",'{"DeskId":"testdesk","Phones":{"test-phone":{"Name":"Test","Token":"0123456789abcdef0123456789abcdef"}},"StartWithWindows":true,"CloseToTray":true,"StartMinimised":false,"Telemetry":true}')
$dir="$env:ProgramFiles\GyroPad Desk"; $exe="$dir\GyroPadDesk.exe"
foreach($v in 'Old','New') {
  Say "==== $v"; $t0=Get-Date; $p=Start-Process "$PWD\win\Gyro$v.exe" '/S' -PassThru -Wait; Check "$v installs" ($p.ExitCode -eq 0 -and (Test-Path $exe)) (Get-Item $exe).VersionInfo.FileVersion
  Say "driver: $((Get-Service ViGEmBus -ErrorAction SilentlyContinue).Status)"
  $app=Start-Process $exe -PassThru; for($i=0;$i -lt 300;$i++){ $app.Refresh(); if($app.HasExited -or $app.MainWindowHandle -ne 0){break}; Start-Sleep -Milliseconds 100 }; Check "$v opens" (-not $app.HasExited); Start-Sleep 3; [W]::SetForegroundWindow($app.MainWindowHandle) | Out-Null; Shot "$v-open"
  $r=Start-Process "$PWD\win\phone\GyroPhone.exe" -PassThru -NoNewWindow -RedirectStandardOutput "$PWD\out\$v.txt" -RedirectStandardError "$PWD\out\$v-errors.txt"; Start-Sleep 20; Shot "$v-playing"; $r.WaitForExit(240000) | Out-Null; if(-not $r.HasExited){ Say 'took too long'; $r.Kill() }
  Get-Content "out/$v.txt","out/$v-errors.txt" | ForEach-Object { Say $_ }
  $app.Refresh(); Check "$v is still running" (-not $app.HasExited) ("processor {0:0.0}s, memory {1:0} MB" -f $app.CPU,($app.WorkingSet64/1MB)); if($v -eq 'Old'){ Stop-Process -Id $app.Id -Force; Start-Sleep 2 }
  $bad=Events $t0; Check "$v had no failures" ($bad.Count -eq 0) (($bad | ForEach-Object { ($_.Message -split "`n")[0..3] -join ' ' }) -join ' / ')
}
$run=(Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).'GyroPad Desk'; Say "starts with Windows: $run"; Say ("settings kept: " + ((Get-Content "$cfg\settings.json" -Raw) -match 'test-phone'))
$t0=Get-Date; $p=Start-Process "$PWD\win\GyroNew.exe" '/S' -PassThru -Wait; Check 'Installs over a running copy' ($p.ExitCode -eq 0); Start-Process "$dir\Uninstall.exe" '/S' -Wait; Start-Sleep 6; Check 'Removes itself' (-not (Test-Path $exe)); $bad=Events $t0; Check 'and nothing fails' ($bad.Count -eq 0) $bad.Count
Say 'finished'
