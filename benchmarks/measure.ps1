param(
    [string] $Before = "$PSScriptRoot/../build/perf/iwmeiui-before.exe",
    [string] $After = "$PSScriptRoot/../build/iwmeiui-demo.exe",
    [string] $WinUI = "$PSScriptRoot/../build/perf/dotnet/bin/WinUI3Bench/release_win-x64/WinUI3Bench.exe",
    [ValidateRange(1, 40)] [int] $Runs = 11,
    [string] $Output = "$PSScriptRoot/../build/perf/results.json"
)

$ErrorActionPreference = 'Stop'
Add-Type @'
using System;
using System.Runtime.InteropServices;

public static class GalleryProbe {
    public struct Point { public int X, Y; }
    public struct Rect { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    public struct BitmapInfo {
        public uint Size;
        public int Width, Height;
        public ushort Planes, Bits;
        public uint Encoding, ImageSize;
        public int XResolution, YResolution;
        public uint ColorsUsed, ColorsImportant;
    }
    public struct Memory {
        public uint Size, Faults;
        public UIntPtr PeakWs, Ws, PeakPaged, Paged, PeakNonPaged, NonPaged;
        public UIntPtr Commit, PeakCommit, PrivateCommit, PrivateWs;
        public ulong SharedCommit;
    }

    [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
    [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr hwnd, out Rect rect);
    [DllImport("user32.dll")] static extern bool PrintWindow(IntPtr hwnd, IntPtr dc, uint flags);
    [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern IntPtr CreateDIBSection(IntPtr dc, ref BitmapInfo info, uint usage, out IntPtr bits, IntPtr section, uint offset);
    [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr dc, IntPtr bitmap);
    [DllImport("gdi32.dll")] static extern bool GdiFlush();
    [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr bitmap);
    [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr dc);
    [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr hwnd, uint message, IntPtr w, IntPtr l);
    [DllImport("kernel32.dll")] public static extern bool K32GetProcessMemoryInfo(IntPtr process, ref Memory data, uint size);

    // Capture target client pixels into a reusable bitmap.
    public sealed class Frame : IDisposable {
        const uint ClientOnly = 1, RenderFullContent = 2;
        readonly IntPtr dc, bitmap, previous, pixels;
        readonly int width, height;

        // Allocate the capture bitmap for the trial's client size.
        public Frame(int width, int height) {
            this.width = width;
            this.height = height;
            var info = new BitmapInfo { Size = 40, Width = width, Height = -height, Planes = 1, Bits = 32 };
            dc = CreateCompatibleDC(IntPtr.Zero);
            bitmap = CreateDIBSection(dc, ref info, 0, out pixels, IntPtr.Zero, 0);
            previous = SelectObject(dc, bitmap);
            if (previous == IntPtr.Zero || previous == new IntPtr(-1)) {
                Dispose();
                throw new InvalidOperationException("Cannot allocate the gallery bitmap.");
            }
        }

        // Synchronize the drawing batch before reading the bitmap.
        public bool Capture(IntPtr hwnd) => PrintWindow(hwnd, dc, ClientOnly | RenderFullContent) && GdiFlush();

        // Read a pixel in RGB order.
        public int Pixel(int x, int y) => Marshal.ReadInt32(pixels, (x + width * y) * 4) & 0xffffff;

        // Find the interior of a flat color in the gallery's content pane.
        public Point FindColor(int color, double top, double bottom, double right) {
            for (int y = (int)(height * top); y < height * bottom; y += 12)
                for (int x = (int)(width * .235); x < width * right; x += 12)
                    if (Pixel(x, y) == color && Pixel(x - 4, y) == color && Pixel(x + 4, y) == color)
                        return new Point { X = x, Y = y };
            throw new InvalidOperationException("The gallery color marker was not found in the window capture.");
        }

        // Release the trial's GDI resources.
        public void Dispose() {
            if (previous != IntPtr.Zero && previous != new IntPtr(-1)) SelectObject(dc, previous);
            if (bitmap != IntPtr.Zero) DeleteObject(bitmap);
            if (dc != IntPtr.Zero) DeleteDC(dc);
        }
    }

    // Send the same client button messages as a regular click.
    public static bool Click(IntPtr hwnd, int x, int y) {
        IntPtr pos = (IntPtr)((y << 16) | (x & 0xffff));
        return PostMessageW(hwnd, 0x0201, (IntPtr)1, pos) && PostMessageW(hwnd, 0x0202, IntPtr.Zero, pos);
    }
}
'@

$ivory = 0xf1ebe5
$night = 0x0a2534
$cyan = 0x00b5d4
$info = 0xd7f5f9
$warning = 0xffe2d2
$targets = @(
    @{ Name = 'iwmeiUI before'; Path = (Resolve-Path -LiteralPath $Before).Path; Native = $true },
    @{ Name = 'iwmeiUI after'; Path = (Resolve-Path -LiteralPath $After).Path; Native = $true },
    @{ Name = 'C# WinUI 3'; Path = (Resolve-Path -LiteralPath $WinUI).Path; Native = $false }
)
$oldDpi = [GalleryProbe]::SetThreadDpiAwarenessContext([intptr](-4))

# Time a single launch, memory snapshot and native reminder interaction.
function Measure-Gallery($target) {
    $start = [Diagnostics.ProcessStartInfo]::new($target.Path)
    $start.WorkingDirectory = Split-Path -Parent $target.Path
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $app = [Diagnostics.Process]::Start($start)
    $frame = $null
    try {
        do {
            if ($app.HasExited -or $timer.Elapsed.TotalSeconds -gt 15) {
                throw "$($target.Name) did not present the gallery. Exit or timeout after $($timer.ElapsedMilliseconds) ms."
            }
            $app.Refresh()
            $hwnd = $app.MainWindowHandle
            $bounds = [GalleryProbe+Rect]::new()
            if ($hwnd -ne [intptr]::Zero -and [GalleryProbe]::GetClientRect($hwnd, [ref]$bounds)) {
                $dpi = [GalleryProbe]::GetDpiForWindow($hwnd)
                if ($dpi -ne 0 -and [math]::Abs($bounds.Right * 96 / $dpi - 1080) -lt 1 -and
                    [math]::Abs($bounds.Bottom * 96 / $dpi - 620) -lt 1) {
                    if ($null -eq $frame) {
                        $frameSize = $bounds
                        $frame = [GalleryProbe+Frame]::new($bounds.Right, $bounds.Bottom)
                    } elseif ($bounds.Right -ne $frameSize.Right -or $bounds.Bottom -ne $frameSize.Bottom) {
                        throw "The gallery size changed for $($target.Name)."
                    }
                    if ($frame.Capture($hwnd) -and $frame.Pixel(20, ($bounds.Bottom - 40)) -eq $night -and
                        $frame.Pixel(($bounds.Right - 20), ($bounds.Bottom - 40)) -eq $ivory) { break }
                }
            }
            [Threading.Thread]::Sleep(2)
        } while ($true)
        $first = $timer.Elapsed.TotalMilliseconds
        [Threading.Thread]::Sleep(1200)
        if (-not [GalleryProbe]::GetClientRect($hwnd, [ref]$bounds) -or [GalleryProbe]::GetDpiForWindow($hwnd) -ne $dpi -or
            $bounds.Right -ne $frameSize.Right -or $bounds.Bottom -ne $frameSize.Bottom) {
            throw "The gallery display changed for $($target.Name)."
        }
        $memory = [GalleryProbe+Memory]::new()
        $memory.Size = [Runtime.InteropServices.Marshal]::SizeOf($memory)
        if (-not [GalleryProbe]::K32GetProcessMemoryInfo($app.Handle, [ref]$memory, $memory.Size)) {
            throw "Cannot read memory counters for $($target.Name)."
        }

        $clicks = @()
        if ($target.Native) {
            if (-not $frame.Capture($hwnd)) { throw "Cannot capture $($target.Name)." }
            $action = $frame.FindColor($cyan, 0.20, 0.68, 0.66)
            $status = $frame.FindColor($info, 0.255, 0.93, 0.94)
            $x = $action.X
            $y = $action.Y
            $reset = $x + [int](120 * $dpi / 96)
            $clicks = @(for ($i = 0; $i -lt 3; $i++) {
                $timer.Restart()
                if (-not [GalleryProbe]::Click($hwnd, $x, $y)) { throw 'Cannot click the reminder button.' }
                while (-not $frame.Capture($hwnd) -or $frame.Pixel($status.X, $status.Y) -ne $warning) {
                    if ($timer.ElapsedMilliseconds -gt 1500) { throw "Reminder did not render for $($target.Name)." }
                    [Threading.Thread]::Sleep(1)
                }
                $timer.Elapsed.TotalMilliseconds
                if (-not [GalleryProbe]::Click($hwnd, $reset, $y)) { throw 'Cannot click the reset button.' }
                $timer.Restart()
                while (-not $frame.Capture($hwnd) -or $frame.Pixel($status.X, $status.Y) -ne $info) {
                    if ($timer.ElapsedMilliseconds -gt 1500) { throw "Reset did not render for $($target.Name)." }
                    [Threading.Thread]::Sleep(1)
                }
            })
        }
        [pscustomobject]@{
            App = $target.Name
            Dpi = $dpi
            WidthDip = $bounds.Right * 96 / $dpi
            HeightDip = $bounds.Bottom * 96 / $dpi
            FirstFrameMs = $first
            PrivateCommitMiB = $memory.PrivateCommit.ToUInt64() / 1MB
            PrivateWorkingSetMiB = $memory.PrivateWs.ToUInt64() / 1MB
            WorkingSetMiB = $memory.Ws.ToUInt64() / 1MB
            ClickMs = $clicks
        }
    } finally {
        if ($null -ne $frame) { $frame.Dispose() }
        if (-not $app.HasExited) {
            if (-not $app.CloseMainWindow() -or -not $app.WaitForExit(3000)) { $app.Kill(); $app.WaitForExit() }
        }
        $app.Dispose()
    }
}

# Use nearest-rank quantiles for launch and interaction samples.
function Get-Quantile([double[]] $values, [double] $rank) {
    if (-not $values.Count) { return $null }
    $ordered = @($values | Sort-Object)
    [math]::Round($ordered[[int][math]::Ceiling($rank * $ordered.Count) - 1], 2)
}

try {
    foreach ($target in $targets) { $null = Measure-Gallery $target }
    $samples = @(for ($run = 0; $run -lt $Runs; $run++) {
        for ($i = 0; $i -lt $targets.Count; $i++) {
            Measure-Gallery $targets[($run + $i) % $targets.Count]
        }
    })
    if (@($samples.Dpi | Sort-Object -Unique).Count -ne 1) { throw 'All trials must use the same display scaling.' }
    $summary = @($samples | Group-Object App | ForEach-Object {
        [pscustomobject]@{
            App = $_.Name
            Runs = $_.Count
            FirstFrameMedianMs = Get-Quantile $_.Group.FirstFrameMs .5
            FirstFrameP95Ms = Get-Quantile $_.Group.FirstFrameMs .95
            PrivateCommitMedianMiB = Get-Quantile $_.Group.PrivateCommitMiB .5
            PrivateWorkingSetMedianMiB = Get-Quantile $_.Group.PrivateWorkingSetMiB .5
            WorkingSetMedianMiB = Get-Quantile $_.Group.WorkingSetMiB .5
            ReminderP95Ms = Get-Quantile @($_.Group | ForEach-Object { $_.ClickMs }) .95
        }
    })
    @{ Summary = $summary; Samples = $samples } | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $Output -Encoding utf8
    $summary | Format-Table -AutoSize
} finally {
    [void][GalleryProbe]::SetThreadDpiAwarenessContext($oldDpi)
}
