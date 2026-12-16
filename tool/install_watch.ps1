# 华为/荣耀（EMUI）安装第三方 APK 时，系统会强制弹「风险提示」+「安装成功」两页，
# `adb install` 本身返回 Success，但这两页会把界面挡住、也可能挡住后续输入。
# 这个脚本只做一件事：盯着当前焦点窗口，看到安装器界面就按文字找到按钮点掉。
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File tool\install_watch.ps1 -Seconds 900
#
# 与 tool\install_phone.ps1 的区别：这个不负责安装，只负责点弹窗，
# 所以可以在 `flutter test integration_test/...` 自己触发安装时同时跑。
param(
  [int]$Seconds = 600,
  [string]$Adb = 'E:\dev\android-sdk\platform-tools\adb.exe'
)

$deadline = (Get-Date).AddSeconds($Seconds)
$tapped = 0

while ((Get-Date) -lt $deadline) {
  $focus = (& $Adb shell "dumpsys window | grep -E 'mCurrentFocus'" 2>&1) -join ' '
  # 只在安装器 / 安装成功页上动手：应用市场的详情页也有「安装」按钮，绝不能当弹窗点。
  if ($focus -match 'PackageInstallerActivity|InstallSuccessActivity') {
    & $Adb shell "uiautomator dump /sdcard/w.xml" 2>&1 | Out-Null
    $xml = (& $Adb shell "cat /sdcard/w.xml" 2>&1) -join ''
    # 只处理我们自己这个包的安装页，避免误触别的安装界面。
    if ($xml -notmatch 'student_overview') {
      Start-Sleep -Seconds 2
      continue
    }
    $hit = $null
    # 绝不点「安装」：安装成功页底下是应用市场的推荐位，误点会把别人的 App 装上。
    foreach ($label in '继续安装', '完成', '知道了') {
      $m = [regex]::Match($xml, 'text="' + $label + '"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"')
      if ($m.Success) { $hit = $m; break }
    }
    if ($hit -ne $null) {
      $x = [int](([int]$hit.Groups[1].Value + [int]$hit.Groups[3].Value) / 2)
      $y = [int](([int]$hit.Groups[2].Value + [int]$hit.Groups[4].Value) / 2)
      & $Adb shell "input tap $x $y" 2>&1 | Out-Null
      $tapped++
      Write-Output "tapped at $x,$y"
      Start-Sleep -Milliseconds 700
      continue
    }
  }
  Start-Sleep -Seconds 2
}
Write-Output "watcher done, tapped=$tapped"
