$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$temporary = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $temporary | Out-Null
try {
    $bundlePath = Join-Path $temporary 'fixture.aab'
    foreach ($scenario in @('complete', 'missing', 'empty', 'invalid')) {
        $bundle = [IO.Compression.ZipFile]::Open($bundlePath, 'Create')
        try {
            foreach ($abi in @('armeabi-v7a', 'arm64-v8a', 'x86_64')) {
                foreach ($library in @('libflutter.so', 'libapp.so')) {
                    $hasFault = $abi -eq 'arm64-v8a' -and $library -eq 'libflutter.so'
                    if ($hasFault -and $scenario -eq 'missing') { continue }
                    $entry = $bundle.CreateEntry("base/lib/$abi/$library")
                    $stream = $entry.Open()
                    try {
                        if ($hasFault -and $scenario -eq 'empty') { continue }
                        $header = [byte[]]@(0x7F, 0x45, 0x4C, 0x46)
                        if ($hasFault -and $scenario -eq 'invalid') { $header[0] = 0 }
                        $stream.Write($header, 0, $header.Length)
                    } finally { $stream.Dispose() }
                }
            }
        } finally { $bundle.Dispose() }

        $hasRejected = $false
        try { & "$PSScriptRoot/verify_android_native_libraries.ps1" -BundlePath $bundlePath }
        catch { $hasRejected = $true }
        if ($hasRejected -ne ($scenario -ne 'complete')) {
            throw "Unexpected verification result for $scenario"
        }
        Write-Output "PASS: $scenario"
        Remove-Item $bundlePath
    }
} finally { Remove-Item $temporary -Recurse -Force }
