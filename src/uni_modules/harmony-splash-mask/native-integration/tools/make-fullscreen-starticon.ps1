# 生成满屏 startIcon：按宽铺满、垂直居中，顶/底延伸区"边缘逐列颜色平铺 + 纵向暗渐变"无缝衔接
# 用法: powershell -NoProfile -ExecutionPolicy Bypass -File make-fullscreen-starticon.ps1 `
#         -SrcPath 设计图.png -Output startIcon.png -Width 1256 -Height 2760
# 尺寸用设备物理分辨率（hilog 里 splash image size / window size 可见）
param(
  [Parameter(Mandatory = $true)][string]$SrcPath,
  [Parameter(Mandatory = $true)][string]$Output,
  [int]$Width = 0,
  [int]$Height = 0,
  # 渐变暗角强度（0-255），0 = 不做暗渐变，只做边缘平铺
  [int]$TopShade = 120,
  [int]$BottomShade = 140
)
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Image]::FromFile((Resolve-Path $SrcPath).Path)
$CW = if ($Width -gt 0) { $Width } else { $src.Width }
$CH = if ($Height -gt 0) { $Height } else { $src.Height }
$offY = [math]::Max(0, [int](($CH - $src.Height) / 2))

$bmp = New-Object System.Drawing.Bitmap($CW, $CH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
# 平铺薄带用 Bilinear：bicubic 对 1px 源会振铃出竖向条纹
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBilinear
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$sw = $src.Width; $sh = $src.Height

if ($offY -gt 0) {
  # 顶区：原图第 0 行逐列颜色竖向平铺（接缝处颜色完全一致）
  $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, $CW, ($offY + 2))), (New-Object System.Drawing.Rectangle(0, 0, $sw, 1)), [System.Drawing.GraphicsUnit]::Pixel)
  # 底区：原图最后一行逐列平铺
  $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, ($CH - $offY - 2), $CW, ($offY + 2))), (New-Object System.Drawing.Rectangle(0, ($sh - 1), $sw, 1)), [System.Drawing.GraphicsUnit]::Pixel)
} else {
  # 图比屏高（按比例不符）：整体等比缩放到满屏（可能上下裁切）
  $ratio = [math]::Max($CW / $sw, $CH / $sh)
  $dw = [int]($sw * $ratio); $dh = [int]($sh * $ratio)
  $g.DrawImage($src, (New-Object System.Drawing.Rectangle([int](($CW - $dw) / 2), [int](($CH - $dh) / 2), $dw, $dh)), 0, 0, $sw, $sh, [System.Drawing.GraphicsUnit]::Pixel)
}

# 叠加纵向暗渐变（顶 alpha TopShade→0、底 0→BottomShade），模拟"渐变背景延伸"
$gradH = [math]::Max(1, [int]($offY * 1.5))
if ($TopShade -gt 0 -and $offY -gt 0) {
  $rect = New-Object System.Drawing.Rectangle(0, 0, $CW, $gradH)
  $br = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, [System.Drawing.Color]::FromArgb($TopShade, 0, 0, 0), [System.Drawing.Color]::FromArgb(0, 0, 0, 0), [System.Drawing.Drawing2D.LinearGradientMode]::Vertical)
  $g.FillRectangle($br, $rect); $br.Dispose()
}
if ($BottomShade -gt 0 -and $offY -gt 0) {
  $rect = New-Object System.Drawing.Rectangle(0, ($CH - $gradH), $CW, $gradH)
  $br = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, [System.Drawing.Color]::FromArgb(0, 0, 0, 0), [System.Drawing.Color]::FromArgb($BottomShade, 0, 0, 0), [System.Drawing.Drawing2D.LinearGradientMode]::Vertical)
  $g.FillRectangle($br, $rect); $br.Dispose()
}

# 主图最后画：盖住渐变带与 2px 重叠缝，设计区完全不被调暗
if ($offY -gt 0) {
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.DrawImage($src, 0, $offY, $sw, $sh)
}

$g.Dispose(); $src.Dispose()
$bmp.Save($Output, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Host ("saved {0} {1}x{2}" -f $Output, $CW, $CH)
