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
    [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr hwnd, ref Point point);
    [DllImport("user32.dll")] public static extern IntPtr GetDC(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern int ReleaseDC(IntPtr hwnd, IntPtr dc);
    [DllImport("gdi32.dll")] public static extern uint GetPixel(IntPtr dc, int x, int y);
    [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern IntPtr CreateDIBSection(IntPtr dc, ref BitmapInfo info, uint usage, out IntPtr bits, IntPtr section, uint offset);
    [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr dc, IntPtr bitmap);
    [DllImport("gdi32.dll")] static extern bool BitBlt(IntPtr dst, int x, int y, int w, int h, IntPtr src, int sx, int sy, uint mode);
    [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr bitmap);
    [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr dc);
    [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr hwnd, uint message, IntPtr w, IntPtr l);
    [DllImport("kernel32.dll")] public static extern bool K32GetProcessMemoryInfo(IntPtr process, ref Memory data, uint size);

    // Read client geometry in physical screen coordinates.
    public static Rect Bounds(IntPtr hwnd) {
        if (!GetClientRect(hwnd, out Rect r)) return default;
        Point p = default;
        if (!ClientToScreen(hwnd, ref p)) return default;
        return new Rect { Left = p.X, Top = p.Y, Right = p.X + r.Right, Bottom = p.Y + r.Bottom };
    }

    // Find the interior of a flat color in the gallery's content pane.
    public static Point FindColor(IntPtr dc, Rect r, uint color, double top, double bottom, double right) {
        int width = r.Right - r.Left, height = r.Bottom - r.Top;
        var info = new BitmapInfo { Size = 40, Width = width, Height = -height, Planes = 1, Bits = 32 };
        IntPtr image = CreateDIBSection(dc, ref info, 0, out IntPtr pixels, IntPtr.Zero, 0);
        IntPtr capture = CreateCompatibleDC(dc);
        IntPtr previous = SelectObject(capture, image);
        try {
            if (!BitBlt(capture, 0, 0, width, height, dc, r.Left, r.Top, 0x00cc0020))
                throw new InvalidOperationException("Cannot capture the gallery.");
            int rgb = (int)(((color & 255) << 16) | (color & 0xff00) | (color >> 16));
            for (int y = (int)(height * top); y < height * bottom; y += 12)
                for (int x = (int)(width * .235); x < width * right; x += 12) {
                    int offset = (x + width * y) * 4;
                    if ((Marshal.ReadInt32(pixels, offset) & 0xffffff) == rgb &&
                        (Marshal.ReadInt32(pixels, offset - 16) & 0xffffff) == rgb &&
                        (Marshal.ReadInt32(pixels, offset + 16) & 0xffffff) == rgb)
                        return new Point { X = x + r.Left, Y = y + r.Top };
                }
        } finally {
            SelectObject(capture, previous);
            DeleteObject(image);
            DeleteDC(capture);
        }
        throw new InvalidOperationException("The gallery color marker was not found on screen.");
    }

    // Send the same client button messages as a regular click.
    public static bool Click(IntPtr hwnd, int x, int y) {
        IntPtr pos = (IntPtr)((y << 16) | (x & 0xffff));
        return PostMessageW(hwnd, 0x0201, (IntPtr)1, pos) && PostMessageW(hwnd, 0x0202, IntPtr.Zero, pos);
    }
}
'@

$ivory = 0xe5ebf1
$night = 0x34250a
$cyan = 0xd4b500
$info = 0xf9f5d7
$warning = 0xd2e2ff
$targets = @(
    @{ Name = 'iwmeiUI before'; Path = (Resolve-Path -LiteralPath $Before).Path; Native = $true },
    @{ Name = 'iwmeiUI after'; Path = (Resolve-Path -LiteralPath $After).Path; Native = $true },
    @{ Name = 'C# WinUI 3'; Path = (Resolve-Path -LiteralPath $WinUI).Path; Native = $false }
)
$oldDpi = [GalleryProbe]::SetThreadDpiAwarenessContext([intptr](-4))
$dc = [GalleryProbe]::GetDC([intptr]::Zero)
if ($dc -eq [intptr]::Zero) { throw 'The interactive desktop is unavailable.' }

# Time a single foreground launch, memory snapshot and native reminder interaction.
function Measure-Gallery($target) {
    $start = [Diagnostics.ProcessStartInfo]::new($target.Path)
    $start.WorkingDirectory = Split-Path -Parent $target.Path
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $app = [Diagnostics.Process]::Start($start)
    try {
        do {
            if ($app.HasExited -or $timer.Elapsed.TotalSeconds -gt 15) {
                throw "$($target.Name) did not present the gallery. Exit or timeout after $($timer.ElapsedMilliseconds) ms."
            }
            $app.Refresh()
            $hwnd = $app.MainWindowHandle
            if ($hwnd -ne [intptr]::Zero) {
                $bounds = [GalleryProbe]::Bounds($hwnd)
                $dpi = [GalleryProbe]::GetDpiForWindow($hwnd)
                $width = ($bounds.Right - $bounds.Left) * 96 / $dpi
                $height = ($bounds.Bottom - $bounds.Top) * 96 / $dpi
                if ([math]::Abs($width - 1080) -lt 1 -and [math]::Abs($height - 620) -lt 1 -and
                    [GalleryProbe]::GetPixel($dc, ($bounds.Left + 20), ($bounds.Bottom - 40)) -eq $night -and
                    [GalleryProbe]::GetPixel($dc, ($bounds.Right - 20), ($bounds.Bottom - 40)) -eq $ivory) { break }
            }
            [Threading.Thread]::Sleep(2)
        } while ($true)
        $first = $timer.Elapsed.TotalMilliseconds
        [Threading.Thread]::Sleep(1200)
        $bounds = [GalleryProbe]::Bounds($hwnd)
        $dpi = [GalleryProbe]::GetDpiForWindow($hwnd)
        $memory = [GalleryProbe+Memory]::new()
        $memory.Size = [Runtime.InteropServices.Marshal]::SizeOf($memory)
        if (-not [GalleryProbe]::K32GetProcessMemoryInfo($app.Handle, [ref]$memory, $memory.Size)) {
            throw "Cannot read memory counters for $($target.Name)."
        }

        $clicks = @()
        if ($target.Native) {
            $action = [GalleryProbe]::FindColor($dc, $bounds, $cyan, 0.20, 0.68, 0.66)
            $status = [GalleryProbe]::FindColor($dc, $bounds, $info, 0.255, 0.93, 0.94)
            $x = $action.X - $bounds.Left
            $y = $action.Y - $bounds.Top
            $reset = $x + [int](120 * $dpi / 96)
            $clicks = @(for ($i = 0; $i -lt 3; $i++) {
                $timer.Restart()
                if (-not [GalleryProbe]::Click($hwnd, $x, $y)) { throw 'Cannot click the reminder button.' }
                while ([GalleryProbe]::GetPixel($dc, $status.X, $status.Y) -ne $warning) {
                    if ($timer.ElapsedMilliseconds -gt 1500) { throw "Reminder did not render for $($target.Name)." }
                    [Threading.Thread]::Sleep(1)
                }
                $timer.Elapsed.TotalMilliseconds
                if (-not [GalleryProbe]::Click($hwnd, $reset, $y)) { throw 'Cannot click the reset button.' }
                $timer.Restart()
                while ([GalleryProbe]::GetPixel($dc, $status.X, $status.Y) -ne $info) {
                    if ($timer.ElapsedMilliseconds -gt 1500) { throw "Reset did not render for $($target.Name)." }
                    [Threading.Thread]::Sleep(1)
                }
            })
        }
        [pscustomobject]@{
            App = $target.Name
            Dpi = $dpi
            WidthDip = ($bounds.Right - $bounds.Left) * 96 / $dpi
            HeightDip = ($bounds.Bottom - $bounds.Top) * 96 / $dpi
            FirstFrameMs = $first
            PrivateCommitMiB = $memory.PrivateCommit.ToUInt64() / 1MB
            PrivateWorkingSetMiB = $memory.PrivateWs.ToUInt64() / 1MB
            WorkingSetMiB = $memory.Ws.ToUInt64() / 1MB
            ClickMs = $clicks
        }
    } finally {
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
    [void][GalleryProbe]::ReleaseDC([intptr]::Zero, $dc)
    [void][GalleryProbe]::SetThreadDpiAwarenessContext($oldDpi)
}
