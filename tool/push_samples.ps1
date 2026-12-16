# 等 flutter test 装好包、外部目录可写之后，把 18 张样图和 batch.txt 推进去，
# 最后放一个 ready.txt 通知测试开跑。
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File tool\push_samples.ps1 -Batch "n05,n10,t5" -Seconds 240
#
# 为什么不用「先装再 push」：flutter test 每次都先卸载旧包，外部目录会一起没了，
# 所以只能在测试已经起来、但还在等 ready.txt 的那个窗口里推进去。
#
# 顺带负责点掉华为的安装弹窗（「继续安装」→「完成」）——单独起一个 watcher
# 进程在后台任务里不可靠（嵌套 Start-Job 的子进程会静默失败），而这个循环本来
# 就每 2 秒醒一次，放在这里最稳。
param(
  [string]$Adb = 'E:\dev\android-sdk\platform-tools\adb.exe',
  [string]$Batch = '',
  [int]$Seconds = 240
)

$dst = '/sdcard/Android/data/cn.pcxx.student_overview/files/tt'
$samples = 'C:\Users\lijie\Desktop\课表'
$tSeries = 'E:\dev\_samples\timetables'

$nExt = @{ 1 = 'jpg'; 2 = 'jpg'; 3 = 'jpg'; 4 = 'jpg'; 5 = 'png'; 6 = 'jpg'; 7 = 'jpg'; 8 = 'jpg'; 9 = 'png'; 10 = 'jpg' }

function Click-Installer($Adb) {
  $focus = (& $Adb shell "dumpsys window | grep -E 'mCurrentFocus'" 2>&1) -join ' '
  if ($focus -notmatch 'packageinstaller|appmarket|synergy') { return $false }
  & $Adb shell "uiautomator dump /sdcard/pi.xml" 2>&1 | Out-Null
  $xml = (& $Adb shell "cat /sdcard/pi.xml" 2>&1) -join ''
  foreach ($label in '继续安装', '安装', '完成', '知道了') {
    $m = [regex]::Match($xml, 'text="' + $label + '"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"')
    if ($m.Success) {
      $x = [int](([int]$m.Groups[1].Value + [int]$m.Groups[3].Value) / 2)
      $y = [int](([int]$m.Groups[2].Value + [int]$m.Groups[4].Value) / 2)
      Write-Output "  click $label @ $x,$y"
      & $Adb shell "input tap $x $y" 2>&1 | Out-Null
      return $true
    }
  }
  return $false
}

$deadline = (Get-Date).AddSeconds($Seconds)
$pushed = $false
while ((Get-Date) -lt $deadline) {
  if (Click-Installer $Adb) { Start-Sleep -Seconds 2; continue }
  & $Adb shell "mkdir -p $dst" 2>&1 | Out-Null
  'ok' | Out-File -FilePath "$env:TEMP\ready.txt" -Encoding ascii
  & $Adb push "$env:TEMP\ready.txt" "$dst/.probe" 2>&1 | Out-Null
  if ($LASTEXITCODE -eq 0) {
    for ($i = 1; $i -le 8; $i++) {
      & $Adb push (Join-Path $tSeries "t$i.jpg") "$dst/t$i.jpg" 2>&1 | Out-Null
    }
    for ($i = 1; $i -le 10; $i++) {
      $k = $i.ToString('00')
      $e = $nExt[$i]
      & $Adb push (Join-Path $samples "n$k.$e") "$dst/n$k.$e" 2>&1 | Out-Null
    }
    if ($Batch -ne '') {
      $lines = $Batch -split ','
      $lines | Out-File -FilePath "$env:TEMP\batch.txt" -Encoding ascii
      & $Adb push "$env:TEMP\batch.txt" "$dst/batch.txt" 2>&1 | Out-Null
    }
    & $Adb push "$env:TEMP\ready.txt" "$dst/ready.txt" 2>&1 | Out-Null
    $pushed = $true
    break
  }
  Start-Sleep -Seconds 2
}

if ($pushed) {
  'samples pushed'
} else {
  'TIMEOUT: 没等到可写的 tt 目录'
  exit 1
}
