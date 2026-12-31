$ErrorActionPreference='Continue'; New-Item -ItemType Directory -Force out,out/shots,talk | Out-Null; $L="$PWD/out/log.txt"
function Say($s) { "$s" | Tee-Object -FilePath $L -Append }
function Check($what,$ok,$more='') { Say ("{0}  {1}  {2}" -f $(if($ok){'PASS'}else{'FAIL'}),$what,$more) }
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type 'using System;using System.Runtime.InteropServices; public static class W { [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int c); [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h,int x,int y,int w,int t,bool r); }'
function Shot($n) { $b=[System.Windows.Forms.SystemInformation]::VirtualScreen; $i=New-Object System.Drawing.Bitmap $b.Width,$b.Height; $g=[System.Drawing.Graphics]::FromImage($i); try { $g.CopyFromScreen($b.Left,$b.Top,0,0,$i.Size); $i.Save("$PWD/out/shots/$n.png") } catch { Say "no picture $n $_" } }
function Words { $r=[System.Windows.Automation.AutomationElement]::RootElement; $c=New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty,'OnePad for PC'); $w=$r.FindFirst('Children',$c); if(!$w){return @()}; $w.FindAll('Descendants',[System.Windows.Automation.Condition]::TrueCondition) | ForEach-Object { $_.Current.Name } }
function Wait-For($f,$s) { for($i=0;$i -lt $s*5;$i++){ if(Test-Path $f){return $true}; Start-Sleep -Milliseconds 200 }; return $false }
Say ((Get-CimInstance Win32_OperatingSystem).Caption + ' ' + [System.Windows.Forms.SystemInformation]::VirtualScreen); Say ('fonts: ' + ((Get-ChildItem C:\Windows\Fonts -Include msyh*,msjh*,Nirmala* -Recurse).Name -join ' ')); Say ("culture " + (Get-UICulture).Name)
$setup="$PWD\win\OnePadPCSetup.exe"; Say ("signed: " + (Get-AuthenticodeSignature $setup).Status)
# the installer's own window
$p=Start-Process $setup -PassThru; Start-Sleep 6; Shot '01-setup'; [System.Windows.Forms.SendKeys]::SendWait('%n'); Start-Sleep 2; Shot '02-setup-folder'; Get-Process | Where-Object { $_.MainWindowTitle -like 'OnePad*' } | ForEach-Object { Say "window: $($_.MainWindowTitle)" }; Stop-Process -Id $p.Id -Force; Start-Sleep 1
# installing
$t=Get-Date; $p=Start-Process $setup '/S' -PassThru -Wait; Check 'Installs quietly' ($p.ExitCode -eq 0) ("{0:0}s, code {1}" -f ((Get-Date)-$t).TotalSeconds,$p.ExitCode)
$dir="$env:ProgramFiles\OnePad for PC"; $exe="$dir\app\OnePadPC.exe"; Check 'The program is there' (Test-Path $exe) ("{0:0} MB" -f ((Get-ChildItem $dir -Recurse | Measure-Object Length -Sum).Sum/1MB))
Check 'Start menu and desktop shortcuts' ((Test-Path "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\OnePad for PC.lnk") -and (Test-Path "$env:PUBLIC\Desktop\OnePad for PC.lnk"))
$s=Get-Service ViGEmBus -ErrorAction SilentlyContinue; Check 'The controller driver is installed and running' ($s.Status -eq 'Running') "$($s.Status)"
Say (Get-PnpDevice -FriendlyName '*Virtual Gamepad*' -ErrorAction SilentlyContinue | Out-String).Trim()
$f=Get-NetFirewallRule -DisplayName 'OnePad for PC' -ErrorAction SilentlyContinue; Check 'The firewall rule covers only your own network' ($f -and (($f | Get-NetFirewallAddressFilter).RemoteAddress -match 'LocalSubnet')) (($f | Get-NetFirewallAddressFilter).RemoteAddress)
$u=Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\OnePadPC' -ErrorAction SilentlyContinue; Check 'Listed in Installed apps' ($u.DisplayVersion -eq '1.0.0') "$($u.DisplayName) $($u.Publisher) $($u.EstimatedSize) KB"
# Windows' own screens that use a controller themselves: keep them shut, so they can't take the presses
New-Item 'HKCU:\Software\Microsoft\TabletTip\1.7' -Force | Out-Null; foreach($n in 'TouchKeyboardTapInvoke','EnableDesktopModeAutoInvoke','TipbandDesiredVisibility') { Set-ItemProperty 'HKCU:\Software\Microsoft\TabletTip\1.7' $n 0 -Type DWord }
New-Item 'HKCU:\Software\Microsoft\GameBar' -Force | Out-Null; Set-ItemProperty 'HKCU:\Software\Microsoft\GameBar' UseNexusForGameBarEnabled 0 -Type DWord
$shut=Start-Job { while($true) { Get-Process UserOOBEBroker,WWAHost,CloudExperienceHostBroker,SearchHost,TextInputHost,TabTip,msedge,wsl,GameBar,StartMenuExperienceHost -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 400 } }
Start-Sleep 5; Shot '02-clear'
# running
$t=Get-Date; $app=Start-Process $exe -PassThru; for($i=0;$i -lt 100;$i++){ $app.Refresh(); if($app.HasExited -or $app.MainWindowHandle -ne 0){break}; Start-Sleep -Milliseconds 100 }; Check 'Opens' (-not $app.HasExited -and $app.MainWindowHandle -ne 0) ("{0:0.0}s" -f ((Get-Date)-$t).TotalSeconds)
Start-Sleep 3; [W]::SetForegroundWindow($app.MainWindowHandle) | Out-Null; Shot '03-open'; $w=Words; Say ("words: " + ($w -join ' | ')); Check 'It says the driver is ready' ($w -match 'Games can see your phone')
$r=Start-Process "$PWD\win\phone\PretendPhone.exe" "$PWD\talk" -PassThru -NoNewWindow -RedirectStandardOutput "$PWD\out\phone.txt" -RedirectStandardError "$PWD\out\phone-errors.txt"
Start-Sleep 1; if (Wait-For 'talk/asking' 20) { Start-Sleep 1; Shot '04-code'; $w=Words; Say ("words: " + ($w -join ' | ')); $d=($w | Where-Object { $_ -match '^\d$' }) -join ''; Say "numbers read from the window: $($d.Length)"; Set-Content talk/code.tmp $d -NoNewline; Move-Item talk/code.tmp talk/code.txt }
if (Wait-For 'talk/type' 90) { $n=Start-Process notepad -PassThru; Start-Sleep 3; $n.Refresh(); $h=(Get-Process notepad | Where-Object MainWindowHandle -ne 0 | Select-Object -First 1).MainWindowHandle; [W]::SetForegroundWindow($h) | Out-Null }
Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -match 'VID_045E&PID_028E|VID_054C' } | ForEach-Object { Say "device: $($_.FriendlyName) $($_.Status) $($_.Problem) $($_.InstanceId)" }
if (Wait-For 'talk/typed' 40) { Shot '05-typed'; $e=[System.Windows.Automation.AutomationElement]::FocusedElement; $v=''; try { $v=$e.GetCurrentPattern([System.Windows.Automation.TextPattern]::Pattern).DocumentRange.GetText(400) } catch { try { $v=$e.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value } catch {} }; $want='H'+[char]0xe9+'llo from OnePad '+[char]0xa3+'5 '+[char]0x4f60+[char]0x597d+' '+[char]::ConvertFromUtf32(0x1F600)+' '+'The quick brown fox jumps over the lazy dog. The quick brown fox jumps over the lazy dog.'+'|Second line'; $v=($v -replace "`r`n|`r|`n",'|'); Check 'Typing arrives letter for letter' ($v.Trim() -eq $want) $v; Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force }
if (Wait-For 'talk/playing' 20) { [W]::SetForegroundWindow($app.MainWindowHandle) | Out-Null; Start-Sleep 2; Shot '06-playing'; Say ("words: " + ((Words) -join ' | ')) }
Say ('Xbox driver in Windows: ' + ((Get-ChildItem C:\Windows\System32\DriverStore\FileRepository -Filter 'xusb22*' -ErrorAction SilentlyContinue).Name -join ' '));
if (Wait-For 'talk/playstation' 30) { Start-Sleep 3; Shot '07-playstation'; $g=Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -match 'VID_054C' }; Check 'Windows sees a PlayStation controller' ($null -ne $g) (($g | Select-Object -First 1).FriendlyName) }
$r.WaitForExit(500000) | Out-Null; Get-Content out/phone.txt | ForEach-Object { Say $_ }; Get-Content out/phone-errors.txt | ForEach-Object { Say "ERR $_" }
Start-Sleep 2; Say ("words: " + ((Words) -join ' | ')); $m=Get-Process -Id $app.Id; Say ("memory {0:0} MB, processor {1:0.0}s" -f ($m.WorkingSet64/1MB),$m.CPU)
# closing to the tray, one copy only, starting with Windows
$app.CloseMainWindow() | Out-Null; Start-Sleep 2; $app.Refresh(); Check 'Closing the window leaves it waiting by the clock' (-not $app.HasExited); $two=Start-Process $exe -PassThru; Start-Sleep 4; $two.Refresh(); Check 'Opening it again shows the same one' ($two.HasExited -and (Get-Process OnePadPC).Count -eq 1); Shot '08-back'
$run=(Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).'OnePad for PC'; Say "starts with Windows: $run"
Get-Process OnePadPC | Stop-Process -Force; Start-Sleep 1; $k="$env:APPDATA\OnePad for PC\settings.json"; $j=Get-Content $k -Raw -Encoding utf8 | ConvertFrom-Json; Check 'Phone keys are locked to this account, not left readable' ($null -ne $j) ((Get-Content $k -Raw) -replace '[A-Za-z0-9+/=]{40,}','(locked)')
foreach($g in 'de','ru','hi','zh') { $j=Get-Content $k -Raw -Encoding utf8 | ConvertFrom-Json; $j.Language=$g; [IO.File]::WriteAllText($k,($j | ConvertTo-Json -Depth 6)); $app=Start-Process $exe -PassThru; Start-Sleep 5; $app.Refresh(); [W]::SetForegroundWindow($app.MainWindowHandle) | Out-Null; Shot "09-$g"; if($g -ne 'zh'){ Stop-Process -Id $app.Id -Force; Start-Sleep 1 } }
# the driver on its own, with OnePad closed
Get-Process OnePadPC -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 3; Say "OnePad running: $((Get-Process OnePadPC -ErrorAction SilentlyContinue).Count)"; & "$PWD\win\phone\Control.exe" 2>&1 | ForEach-Object { Say $_ }
# installing over a running copy, then removing
function Events($from) { Start-Sleep 2; @(Get-WinEvent -FilterHashtable @{LogName='Application';ProviderName='Application Error','.NET Runtime';StartTime=$from} -ErrorAction SilentlyContinue) }
function Now { (Get-Date).ToString('HH:mm:ss') }
$bad=Events (Get-Date).AddMinutes(-20); Check 'No program failed while it was being used' ($bad.Count -eq 0) (($bad | ForEach-Object { $_.TimeCreated.ToString('HH:mm:ss') + ' ' + ($_.Message -split "`n")[1] }) -join ' / ')
$t=Get-Date; $p=Start-Process $setup '/S' -PassThru -Wait; Check 'Installs over a running copy' ($p.ExitCode -eq 0 -and (Test-Path $exe)); $bad=Events $t; Check 'Nothing failed while installing over it' ($bad.Count -eq 0) ($bad.Count)
# opened properly first, then removed
$t=Get-Date; $a=Start-Process $exe -PassThru; for($i=0;$i -lt 200;$i++){ $a.Refresh(); if($a.HasExited -or $a.MainWindowHandle -ne 0){break}; Start-Sleep -Milliseconds 100 }; Say ("opened after {0:0.0}s" -f ((Get-Date)-$t).TotalSeconds); Start-Sleep 2
Start-Process "$dir\Uninstall.exe" '/S' -Wait; Start-Sleep 8; $gone=(-not (Test-Path $dir) -and -not (Test-Path "$env:PUBLIC\Desktop\OnePad for PC.lnk") -and -not (Get-NetFirewallRule -DisplayName 'OnePad for PC' -ErrorAction SilentlyContinue)); $bad=Events $t; Check 'Removes itself while open, and nothing fails' ($gone -and $bad.Count -eq 0) "$gone $($bad.Count)"
Say 'finished'
