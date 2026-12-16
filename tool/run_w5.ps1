# W5 全量回归驱动：18 张分 6 批（一次 6 张会被 Impeller 崩），每批重装一次包。
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File tool\run_w5.ps1
#
# 每批：Start-Process 起 flutter test（原样落盘，避免 GBK 把中文课名弄成乱码）
#       → tool\poke.ps1 同步跑（点安装弹窗 + 等 MainActivity 前台 + 推图 + ready.txt）
#       → 等这一批进程退出。
param(
  [string]$Flutter = 'E:\dev\flutter\bin\flutter.bat',
  [string]$Adb = 'E:\dev\android-sdk\platform-tools\adb.exe',
  [string]$Device = 'HBDYD21705202585',
  [string]$Out = 'E:\dev\_samples',
  [string]$Prefix = 'probe_w5',
  [string[]]$Batches = @(
    't1,t2,t3',
    't4,t5,t6',
    't7,t8,n01',
    'n02,n03,n04',
    'n05,n06,n07',
    'n08,n09,n10'
  )
)

$repo = 'E:\dev\student_overview'

# 命令行用 -Batches 'a,b;c,d' 传多批时（会被当成一个字符串）拆开。
if ($Batches.Count -eq 1 -and $Batches[0] -match ';') {
  $Batches = $Batches[0].Split(';')
}

$i = 0
foreach ($b in $Batches) {
  $i++
  $log = Join-Path $Out ($Prefix + "_" + $i + ".txt")
  $err = Join-Path $Out ($Prefix + "_" + $i + ".err.txt")
  Write-Output "=== batch $i : $b ==="
  $proc = Start-Process -FilePath $Flutter `
    -ArgumentList @('test', 'integration_test/rail_probe_test.dart', '-d', $Device, '--reporter', 'expanded') `
    -WorkingDirectory $repo -RedirectStandardOutput $log -RedirectStandardError $err `
    -PassThru -NoNewWindow

  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repo 'tool\poke.ps1') -Adb $Adb -Batch $b -Seconds 600

  try {
    $proc | Wait-Process -Timeout 900 -ErrorAction Stop
  } catch {
    Write-Output 'batch timeout'
    try { $proc.Kill() } catch { }
  }
  Start-Sleep -Seconds 2
}
Write-Output 'W5 ALL BATCHES DONE'
