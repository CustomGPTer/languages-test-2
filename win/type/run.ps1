$ErrorActionPreference='Continue'; New-Item -ItemType Directory -Force out,out/shots | Out-Null; $L="$PWD/out/log.txt"; [Console]::OutputEncoding=[Text.Encoding]::UTF8
function Say($s) { $n="{0:HH:mm:ss}  {1}" -f (Get-Date),$s; Add-Content $L $n -Encoding utf8; Write-Host $n }
Add-Type -AssemblyName System.Windows.Forms,System.Drawing,UIAutomationClient,UIAutomationTypes
Add-Type 'using System;using System.Runtime.InteropServices; public static class W { [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h); [DllImport("user32.dll")] public static extern void keybd_event(byte v, byte s, uint f, UIntPtr e); }'
$shut=Start-Job { while($true) { Get-Process UserOOBEBroker,WWAHost,CloudExperienceHostBroker,SearchHost,msedge,wsl,GameBar,StartMenuExperienceHost -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 400 } }
$want='H'+[char]0xe9+'llo from OnePad '+[char]0xa3+'5 '+[char]0x4f60+[char]0x597d+' '+[char]::ConvertFromUtf32(0x1F600)+' '+'The quick brown fox jumps over the lazy dog. The quick brown fox jumps over the lazy dog.'+'|Second line'
function Caps($on) { if([System.Windows.Forms.Control]::IsKeyLocked(20) -ne $on){ [W]::keybd_event(0x14,0x3A,0,[UIntPtr]::Zero); [W]::keybd_event(0x14,0x3A,2,[UIntPtr]::Zero); Start-Sleep -Milliseconds 400 } }
function Front { $sh=New-Object -ComObject WScript.Shell; for($i=0;$i -lt 40;$i++){ Start-Sleep -Milliseconds 400; $np=Get-Process notepad -ErrorAction SilentlyContinue | Where-Object MainWindowHandle -ne 0 | Select-Object -First 1; if($np){ $sh.AppActivate($np.Id) | Out-Null; [W]::SetForegroundWindow($np.MainWindowHandle) | Out-Null; Start-Sleep -Milliseconds 400; try { $f=[System.Windows.Automation.AutomationElement]::FocusedElement; if((Get-Process -Id $f.Current.ProcessId).Name -like 'notepad*'){ return $true } } catch {} } }; return $false }
function Read-It { $e=[System.Windows.Automation.AutomationElement]::FocusedElement; $v=''; try { $v=$e.GetCurrentPattern([System.Windows.Automation.TextPattern]::Pattern).DocumentRange.GetText(600) } catch { try { $v=$e.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).Current.Value } catch {} }; return (($v -replace "`r`n|`r|`n",'|').Trim()) }
Say (Get-CimInstance Win32_OperatingSystem).Caption
$score=@{}
for($turn=1;$turn -le 6;$turn++) { foreach($caps in $true,$false) {
  Caps $false; Start-Process notepad; $ok=Front; [System.Windows.Forms.SendKeys]::SendWait('^a{DEL}'); Start-Sleep 2; Caps $caps
  $said=& "$PWD\win\phone\TypeTest.exe" note 2>&1; $t=[Diagnostics.Stopwatch]::StartNew(); $v=''; $at=-1; while($t.ElapsedMilliseconds -lt 6000){ $n=Read-It; if($n -ne $v){ $v=$n; $at=$t.ElapsedMilliseconds }; Start-Sleep -Milliseconds 150 }
  $right=$v -ceq $want; $k="caps $caps"; if(-not $score[$k]){ $score[$k]=@(0,0) }; $score[$k][1]++; if($right){ $score[$k][0]++ }
  Say "turn $turn, $k, front ${ok}: $(if($right){'RIGHT'}else{'wrong'}), $said, still changing $at ms after, caps back $([System.Windows.Forms.Control]::IsKeyLocked(20) -eq $caps)"; if(-not $right){ Say "   $v" }
  Get-Process notepad -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Milliseconds 700
} }
Caps $false
foreach($how in 'conhost.exe cmd.exe','wt.exe -d . cmd.exe') { foreach($i in 1..2) { $dir="$env:TEMP\t$(Get-Random)"; New-Item -ItemType Directory $dir | Out-Null; $a=$how -split ' ',2; try { Start-Process $a[0] $a[1].Replace('-d .',"-d `"$dir`"") -WorkingDirectory $dir } catch { Say "no $how"; continue }; Start-Sleep 6
  $sh=New-Object -ComObject WScript.Shell; $w=Get-Process cmd,WindowsTerminal,conhost -ErrorAction SilentlyContinue | Where-Object MainWindowHandle -ne 0 | Sort-Object StartTime -Descending | Select-Object -First 1; if($w){ [W]::SetForegroundWindow($w.MainWindowHandle) | Out-Null }; Start-Sleep 1
  $said=& "$PWD\win\phone\TypeTest.exe" cmd 2>&1; Start-Sleep 3; $got=Get-Content "$dir\typed.txt" -ErrorAction SilentlyContinue; Say "$how ($($w.Name)): $(if("$got".Trim() -ceq 'The Quick Brown Fox 12345'){'RIGHT'}else{"wrong '$got'"}), $said"; Get-Process cmd,WindowsTerminal -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $PID } | Stop-Process -Force -ErrorAction SilentlyContinue } }
foreach($k in $score.Keys) { Say "$k : $($score[$k][0]) of $($score[$k][1])" }; Say 'finished'
