# Install the cpp-linter release binary for this runner (Windows).
#
# The version and the SHA-256 of every binary are pinned in cpp-linter.sha256.
# The binary goes to $env:RUNNER_TEMP/cpp-linter-action/bin/<version>.
$ErrorActionPreference = 'Stop'

$sums = Join-Path $env:GITHUB_ACTION_PATH 'cpp-linter.sha256'
$version = (Select-String -Path $sums -Pattern '^# cpp-linter (\S+)').Matches[0].Groups[1].Value
$dest = Join-Path $env:RUNNER_TEMP "cpp-linter-action/bin/$version"
$exe = Join-Path $dest 'cpp-linter.exe'

if (-not (Test-Path $exe)) {
    switch ($env:RUNNER_ARCH) {
        'X64' { $target = 'x86_64-pc-windows-msvc' }
        'ARM64' { $target = 'aarch64-pc-windows-msvc' }
        default {
            Write-Output "::error title=Unsupported runner::cpp-linter has no binary for Windows on $env:RUNNER_ARCH"
            exit 1
        }
    }
    $asset = "cpp-linter-$target.zip"
    $url = "https://github.com/cpp-linter/cpp-linter-rs/releases/download/cpp-linter/v$version/$asset"
    Write-Output "Downloading $url"
    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ([System.IO.Path]::GetRandomFileName())
    New-Item -ItemType Directory -Path $tmp | Out-Null
    $zip = Join-Path $tmp $asset
    Invoke-WebRequest -Uri $url -OutFile $zip -MaximumRetryCount 3

    $expected = Get-Content $sums |
        Where-Object { ($_ -split '\s+')[1] -eq $asset } |
        ForEach-Object { ($_ -split '\s+')[0] }
    $actual = (Get-FileHash $zip -Algorithm SHA256).Hash.ToLower()
    if (-not $expected -or $actual -ne $expected) {
        Write-Output "::error title=Checksum mismatch::$asset has SHA-256 $actual, expected $expected"
        exit 1
    }

    Expand-Archive -Path $zip -DestinationPath $tmp
    New-Item -ItemType Directory -Path $dest -Force | Out-Null
    Move-Item -Path (Join-Path $tmp 'cpp-linter.exe') -Destination $exe
    Remove-Item -Recurse -Force $tmp
}

& $exe version
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
# The cache directory must exist, or actions/cache/save warns when cpp-linter
# downloaded nothing (the clang tools were already installed).
New-Item -ItemType Directory -Path $env:CPP_LINTER_CACHE -Force | Out-Null
# A cache key cannot contain commas, which a version requirement can.
$clangVersion = "$env:CLANG_VERSION" -replace ',', ';'
$key = "cpp-linter-action-tools_$($env:RUNNER_OS)-$($env:RUNNER_ARCH)_$($version)_clang-$clangVersion"
"bin=$exe", "version=$version", "cache-key=$key" | Out-File -FilePath $env:GITHUB_OUTPUT -Append -Encoding utf8
