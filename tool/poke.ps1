# 真机跑 integration_test 时替人点掉华为的安装弹窗，然后把样图推进去。
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File tool\poke.ps1 -Batch "t1,t2,t3" -Seconds 600
#
# 时序（踩过两次坑才定下来）：
#   1. flutter test 会先卸载旧包，外部目录 Android/data/<pkg>/files/tt 一起消失；
#   2. 装包时华为必弹「风险提示→继续安装」，装完还有「安装成功→完成」；
#   3. 只有等 App 的 MainActivity 真的到前台（说明弹窗都点完、测试已经在等
#      ready.txt 了），此刻 push 进去的图才不会被卸载清掉。
# 所以这里**只点** 继续安装 / 完成 / 知道了 / 打开，绝不点「安装」——装完那页
# 底下是应用市场的推荐位，误点会把别人的 App 装上。
param(
  [string]$Adb = 'E:\dev\android-sdk\platform-tools\adb.exe',
  [string]$Batch = '',
  [string]$Pdf = '',
  [int]$Seconds = 600
)

$dst = '/sdcard/Android/data/cn.pcxx.student_overview/files/tt'
$samples = 'C:\Users\lijie\Desktop\课表'
$tSeries = 'E:\dev\_samples\timetables'
$nExt = @{ 1 = 'jpg'; 2 = 'jpg'; 3 = 'jpg'; 4 = 'jpg'; 5 = 'png'; 6 = 'jpg'; 7 = 'jpg'; 8 = 'jpg'; 9 = 'png'; 10 = 'jpg' }

$want = @('继续安装', '完成', '知道了')
$deadline = (Get-Date).AddSeconds($Seconds)
$clicks = 0

while ((Get-Date) -lt $deadline) {
  $focus = (& $Adb shell "dumpsys window | grep -E 'mCurrentFocus'" 2>&1) -join ' '
  if ($focus -match 'cn\.pcxx\.student_overview') {
    & $Adb shell "mkdir -p $dst" 2>&1 | Out-Null
    for ($i = 1; $i -le 8; $i++) {
      & $Adb push (Join-Path $tSeries "t$i.jpg") "$dst/t$i.jpg" 2>&1 | Out-Null
    }
    for ($i = 1; $i -le 10; $i++) {
      $k = $i.ToString('00')
      & $Adb push (Join-Path $samples ("n$k." + $nExt[$i])) ("$dst/n$k." + $nExt[$i]) 2>&1 | Out-Null
    }
    if ($Pdf -ne '') {
      & $Adb push $Pdf "$dst/course.pdf" 2>&1 | Out-Null
    }
    if ($Batch -ne '') {
      ($Batch -split ',') | Out-File -FilePath "$env:TEMP\batch.txt" -Encoding ascii
      & $Adb push "$env:TEMP\batch.txt" "$dst/batch.txt" 2>&1 | Out-Null
    }
    'ok' | Out-File -FilePath "$env:TEMP\ready.txt" -Encoding ascii
    & $Adb push "$env:TEMP\ready.txt" "$dst/ready.txt" 2>&1 | Out-Null
    "pushed batch=$Batch clicks=$clicks"
    exit 0
  }
  if ($focus -match 'PackageInstallerActivity|InstallSuccessActivity') {
    & $Adb shell "uiautomator dump /sdcard/pi.xml" 2>&1 | Out-Null
    $xml = (& $Adb shell "cat /sdcard/pi.xml" 2>&1) -join ''
    foreach ($label in $want) {
      $m = [regex]::Match($xml, 'text="' + $label + '"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"')
      if ($m.Success) {
        $x = [int](([int]$m.Groups[1].Value + [int]$m.Groups[3].Value) / 2)
        $y = [int](([int]$m.Groups[2].Value + [int]$m.Groups[4].Value) / 2)
        & $Adb shell "input tap $x $y" 2>&1 | Out-Null
        $clicks++
        Start-Sleep -Milliseconds 1200
        break
      }
    }
    Start-Sleep -Seconds 1
    continue
  }
  Start-Sleep -Seconds 2
}

'TIMEOUT: 没等到 App 前台'
exit 1
