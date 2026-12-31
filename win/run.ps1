$ErrorActionPreference='Continue'; New-Item -ItemType Directory -Force out,out/shots,live | Out-Null; Push-Location live; git init -q; git config user.name 'Jonathan Jackson'; git config user.email '215191807+CustomGPTer@users.noreply.github.com'; Pop-Location; $L="$PWD/out/log.txt"
function Say($s) { $n="{0:HH:mm:ss}  {1}" -f (Get-Date),$s; Add-Content $L $n -Encoding utf8; Write-Host $n; if($env:LIVE){ Copy-Item $L live/log.txt; Push-Location live; git add . 2>&1 | Out-Null; git commit -qm l 2>&1 | Out-Null; git push -qf $env:LIVE "HEAD:refs/heads/results-onepad-live-$env:NAME" 2>&1 | Out-Null; Pop-Location } }
function Check($what,$ok,$more='') { Say ("{0}  {1}  {2}" -f $(if($ok){'PASS'}else{'FAIL'}),$what,$more) }
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type 'using System;using System.Runtime.InteropServices; public static class W { [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); }'
function Shot($n) { $b=[System.Windows.Forms.SystemInformation]::VirtualScreen; $i=New-Object System.Drawing.Bitmap $b.Width,$b.Height; $g=[System.Drawing.Graphics]::FromImage($i); try { $g.CopyFromScreen($b.Left,$b.Top,0,0,$i.Size); $i.Save("$PWD/out/shots/$n.png") } catch { Say "no picture $n $_" } }
function Events($from) { Start-Sleep 2; @(Get-WinEvent -FilterHashtable @{LogName='Application';ProviderName='Application Error','.NET Runtime';StartTime=$from} -ErrorAction SilentlyContinue) }
function Do-It($file,$arg,$secs) { $p=Start-Process $file $arg -PassThru; if(-not $p.WaitForExit($secs*1000)){ Say "STUCK: $file $arg"; Get-CimInstance Win32_Process | Where-Object { $_.CreationDate -gt (Get-Date).AddSeconds(-$secs-5) } | ForEach-Object { Say "  $($_.ProcessId) <- $($_.ParentProcessId) $($_.Name) $($_.CommandLine)" }; Shot ('stuck-'+(Get-Date -Format HHmmss)); return -1 }; Start-Sleep 1; return $p.ExitCode }
Say (Get-Date); Say (Get-CimInstance Win32_OperatingSystem).Caption
New-Item 'HKCU:\Software\Microsoft\TabletTip\1.7' -Force | Out-Null; foreach($n in 'TouchKeyboardTapInvoke','EnableDesktopModeAutoInvoke','TipbandDesiredVisibility') { Set-ItemProperty 'HKCU:\Software\Microsoft\TabletTip\1.7' $n 0 -Type DWord }
New-Item 'HKCU:\Software\Microsoft\GameBar' -Force | Out-Null; Set-ItemProperty 'HKCU:\Software\Microsoft\GameBar' UseNexusForGameBarEnabled 0 -Type DWord
$shut=Start-Job { while($true) { Get-Process UserOOBEBroker,WWAHost,CloudExperienceHostBroker,SearchHost,msedge,wsl,GameBar,StartMenuExperienceHost -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 400 } }
$cfg="$env:APPDATA\GyroPad Desk"; New-Item -ItemType Directory -Force $cfg | Out-Null
[IO.File]::WriteAllText("$cfg\settings.json",'{"DeskId":"testdesk","Phones":{"test-phone":{"Name":"Test","Token":"0123456789abcdef0123456789abcdef"}},"StartWithWindows":true,"CloseToTray":true,"StartMinimised":false,"Telemetry":true}')
$dir="$env:ProgramFiles\GyroPad Desk"; $exe="$dir\GyroPadDesk.exe"
foreach($v in ($env:WHICH -split ',')) {
  Say "==== $v"; $t0=Get-Date; $code=Do-It "$PWD\win\Gyro$v.exe" '/S' 150; Check "$v installs" ($code -eq 0 -and (Test-Path $exe)) (Get-Item $exe).VersionInfo.FileVersion
  Say "driver: $((Get-Service ViGEmBus -ErrorAction SilentlyContinue).Status)"
  $app=Start-Process $exe -PassThru; for($i=0;$i -lt 300;$i++){ $app.Refresh(); if($app.HasExited -or $app.MainWindowHandle -ne 0){break}; Start-Sleep -Milliseconds 100 }; Check "$v opens" (-not $app.HasExited); Start-Sleep 3; [W]::SetForegroundWindow($app.MainWindowHandle) | Out-Null; Shot "$v-open"
  $r=Start-Process "$PWD\win\phone\GyroPhone.exe" -PassThru -NoNewWindow -RedirectStandardOutput "$PWD\out\$v.txt" -RedirectStandardError "$PWD\out\$v-errors.txt"; Start-Sleep 20; Shot "$v-playing"; for($i=0;$i -lt 28 -and -not $r.HasExited;$i++){ $r.WaitForExit(10000) | Out-Null; Say ("  so far: " + ((Get-Content "out/$v.txt" -Tail 1))) }; if(-not $r.HasExited){ Say 'took too long'; $r.Kill() }
  Get-Content "out/$v.txt","out/$v-errors.txt" | ForEach-Object { Say $_ }
  $app.Refresh(); Check "$v is still running" (-not $app.HasExited) ("processor {0:0.0}s, memory {1:0} MB" -f $app.CPU,($app.WorkingSet64/1MB)); if($v -eq 'Old'){ Stop-Process -Id $app.Id -Force; Start-Sleep 2 }
  $bad=Events $t0; Check "$v had no failures" ($bad.Count -eq 0) (($bad | ForEach-Object { ($_.Message -split "`n")[0..3] -join ' ' }) -join ' / ')
}
$run=(Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).'GyroPad Desk'; Say "starts with Windows: $run"; Say ("settings kept: " + ((Get-Content "$cfg\settings.json" -Raw) -match 'test-phone'))
$t0=Get-Date; $code=Do-It "$PWD\win\GyroNew.exe" '/S' 150; Check 'Installs over a running copy' ($code -eq 0); $code=Do-It "$dir\Uninstall.exe" '/S' 60; Start-Sleep 6; Check 'Removes itself' (-not (Test-Path $exe)); $bad=Events $t0; Check 'and nothing fails' ($bad.Count -eq 0) $bad.Count
Say 'finished'
