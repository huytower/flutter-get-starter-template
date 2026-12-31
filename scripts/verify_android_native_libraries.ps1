param(
    [Parameter(Mandatory = $true)]
    [string]$BundlePath
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$bundle = [IO.Compression.ZipFile]::OpenRead((Resolve-Path $BundlePath).Path)
try {
    foreach ($abi in @('armeabi-v7a', 'arm64-v8a', 'x86_64')) {
        foreach ($library in @('libflutter.so', 'libapp.so')) {
            $path = "base/lib/$abi/$library"
            $entry = $bundle.GetEntry($path)
            if ($null -eq $entry -or $entry.Length -eq 0) {
                throw "Android bundle is missing a nonempty $path"
            }
            $stream = $entry.Open()
            try {
                $header = New-Object byte[] 4
                $count = $stream.Read($header, 0, 4)
                if ($count -ne 4 -or [BitConverter]::ToString($header) -ne '7F-45-4C-46') {
                    throw "Android bundle contains an invalid ELF library: $path"
                }
            } finally {
                $stream.Dispose()
            }
        }
    }
    Write-Output 'Verified Flutter engine and Dart AOT libraries for all three release ABIs.'
} finally {
    $bundle.Dispose()
}
