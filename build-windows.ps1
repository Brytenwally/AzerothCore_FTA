param(
    [string]$BuildDirectory,
    [string]$InstallDirectory,
    [string]$Generator = 'Visual Studio 17 2022',
    [string]$BoostRoot,
    [string]$MySQLRoot,
    [string]$OpenSSLRoot,
    [int]$Jobs = 2
)
$ErrorActionPreference = 'Stop'
if (-not $BuildDirectory) { $BuildDirectory = Join-Path $PSScriptRoot '..\build-acore-windows' }
if (-not $InstallDirectory) { $InstallDirectory = Join-Path $PSScriptRoot '..\server-windows' }
$configure = @('-S', $PSScriptRoot, '-B', $BuildDirectory, '-G', $Generator, '-A', 'x64',
    '-DWITHOUT_GIT=ON', '-DSCRIPTS=static', '-DMODULES=static', '-DTOOLS_BUILD=none',
    '-DBUILD_TESTING=OFF', '-DCMAKE_BUILD_TYPE=Release', '-DCMAKE_CONFIGURATION_TYPES=Release',
    "-DCMAKE_INSTALL_PREFIX=$InstallDirectory")
if ($BoostRoot) { $configure += "-DBoost_ROOT=$BoostRoot" }
if ($MySQLRoot) { $configure += "-DMYSQL_ROOT_DIR=$MySQLRoot" }
if ($OpenSSLRoot) { $configure += "-DOPENSSL_ROOT_DIR=$OpenSSLRoot" }
& cmake @configure
if ($LASTEXITCODE -ne 0) { throw 'CMake configuration failed.' }
& cmake --build $BuildDirectory --config Release --target worldserver authserver --parallel $Jobs
if ($LASTEXITCODE -ne 0) { throw 'Compilation failed.' }
Write-Host "Build complete. Binaries remain in $BuildDirectory\bin; nothing was installed or started."
