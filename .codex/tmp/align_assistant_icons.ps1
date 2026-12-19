Add-Type -AssemblyName System.Drawing
$ErrorActionPreference='Stop'
$path='C:/Users/Admin/repository/flutter-get-starter-template/assets/lottie/assistant_income_guide.json'
$guide=Get-Content $path -Raw|ConvertFrom-Json
function Fill($color,$x,$y,$w,$h){$b=New-Object Drawing.SolidBrush([Drawing.ColorTranslator]::FromHtml($color));$g.FillRectangle($b,[single]$x,[single]$y,[single]$w,[single]$h);$b.Dispose()}
function Circle($color,$x,$y,$d){$b=New-Object Drawing.SolidBrush([Drawing.ColorTranslator]::FromHtml($color));$g.FillEllipse($b,[single]$x,[single]$y,[single]$d,[single]$d);$b.Dispose()}
function Line($x1,$y1,$x2,$y2){$g.DrawLine($pen,[single]$x1,[single]$y1,[single]$x2,[single]$y2)}
for($i=0;$i -lt $guide.assets.Count;$i++){
 $asset=$guide.assets[$i];$stream=New-Object IO.MemoryStream(,[Convert]::FromBase64String(($asset.p -split ',')[1]))
 $source=[Drawing.Image]::FromStream($stream);$bitmap=New-Object Drawing.Bitmap($source);$g=[Drawing.Graphics]::FromImage($bitmap)
 $g.ScaleTransform(2,2);$g.SmoothingMode=[Drawing.Drawing2D.SmoothingMode]::AntiAlias
 Fill '#E2F2F1' 12 72 30 34;Circle '#00958C' 14 78 24
 Fill '#E2F2F1' 390 74 31 34;Circle '#48B5EB' 393 78 25
 $pen=New-Object Drawing.Pen([Drawing.Color]::White,2.4);$pen.StartCap='Round';$pen.EndCap='Round'
 Line 28.5 84 22.5 90;Line 22.5 90 28.5 96
 Circle '#FFFFFF' 404 83 3;Line 405.5 89 405.5 97
 if($i -gt 0 -and $i -lt 6){
  $top=738;if($i -eq 4 -or $i -eq 5){$top=716}
  $fill='#7B899B';if($i -eq 5){$fill='#BBC3CE'}
  Fill '#FFFFFF' 352 ($top+76) 24 24;Circle $fill 354 ($top+78) 19
  Line 360 ($top+84) 367 ($top+91);Line 367 ($top+84) 360 ($top+91)
  Fill '#FFFFFF' 389 ($top+76) 24 24;Circle $fill 391 ($top+78) 19
  $pen.Width=1.2
  $g.DrawRectangle($pen,398,[single]($top+85),6,7);Line 396 ($top+83) 402 ($top+83);Line 396 ($top+83) 396 ($top+89)
 }
 if($i -eq 6){
  Fill '#FFFFFF' 343 280 26 31;Circle '#8490A0' 346 286 20;$pen.Width=2.4
  Line 353.5 291.5 358.5 296;Line 358.5 296 353.5 300.5
 }
 $pen.Dispose();$g.Dispose()
 $out=New-Object IO.MemoryStream;$bitmap.Save($out,[Drawing.Imaging.ImageFormat]::Png)
 $asset.p='data:image/png;base64,'+[Convert]::ToBase64String($out.ToArray())
 if($i -eq 4){$bitmap.Save('C:/Users/Admin/repository/flutter-get-starter-template/.codex/tmp/aligned_icons.png',[Drawing.Imaging.ImageFormat]::Png)}
 $bitmap.Dispose();$source.Dispose();$stream.Dispose();$out.Dispose()
}
[IO.File]::WriteAllText($path,($guide|ConvertTo-Json -Depth 80 -Compress),(New-Object Text.UTF8Encoding($false)))
