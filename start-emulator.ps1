# Starts the Android emulator, connects it to the local backend, and moves its
# window fully onto the screen (it tends to open above the top edge).
# Safe to run again while the emulator is already open.

$sdk = "$env:LOCALAPPDATA\Android\Sdk"
$adb = "$sdk\platform-tools\adb.exe"
$avd = 'Medium_Phone_API_37.0'

Add-Type -AssemblyName System.Windows.Forms
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices;
public class EmuWindow {
  delegate bool Callback(IntPtr h, IntPtr l);
  public struct Rect { public int Left, Top, Right, Bottom; }
  [DllImport("user32.dll")] static extern bool EnumWindows(Callback c, IntPtr l);
  [DllImport("user32.dll")] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out Rect r);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int t, uint f);
  public static void Restore(IntPtr h) { ShowWindow(h, 9); }
  public static IntPtr Find() {
    IntPtr found = IntPtr.Zero;
    EnumWindows((h, l) => {
      var s = new StringBuilder(256); GetWindowText(h, s, 256);
      if (IsWindowVisible(h) && s.ToString().StartsWith("Android Emulator")) { found = h; return false; }
      return true;
    }, IntPtr.Zero);
    return found;
  }
}
"@

if ([EmuWindow]::Find() -eq [IntPtr]::Zero) {
    Write-Host 'Starting the emulator...'
    Start-Process "$sdk\emulator\emulator.exe" -ArgumentList "-avd $avd -no-snapshot-load"
}

$booted = $false
foreach ($i in 1..60) {
    if ("$(& $adb shell getprop sys.boot_completed 2>$null)".Trim() -eq '1') { $booted = $true; break }
    Start-Sleep 3
}
if (-not $booted) { Write-Host 'The emulator did not finish starting.'; exit 1 }

# The app reaches the API (8000) and realtime (8080) through these.
foreach ($port in 8000, 8080) { & $adb reverse "tcp:$port" "tcp:$port" | Out-Null }

$window = [EmuWindow]::Find()
if ($window -ne [IntPtr]::Zero) {
    [EmuWindow]::Restore($window)
    $rect = New-Object EmuWindow+Rect
    [void][EmuWindow]::GetWindowRect($window, [ref]$rect)
    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $height = $area.Height - 80
    $width = [int](($rect.Right - $rect.Left) * $height / ($rect.Bottom - $rect.Top))
    # 0x14 = keep z-order, do not steal focus.
    [void][EmuWindow]::SetWindowPos($window, [IntPtr]::Zero, $area.Right - $width - 120, $area.Top + 40, $width, $height, 0x14)
}
Write-Host 'Ready. Open Room Play from the app list.'
