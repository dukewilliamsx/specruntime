param(
  [string]$Version = $env:SPECRUNTIME_VERSION
)

$ErrorActionPreference = "Stop"

$Repo = "dukewilliamsx/specruntime"
$ArchEnum = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture
switch ($ArchEnum.ToString()) {
  "Arm64" { $Arch = "arm64" }
  "X64"   { $Arch = "amd64" }
  default {
    if ($env:PROCESSOR_ARCHITECTURE -eq "ARM64") {
      $Arch = "arm64"
    } elseif ([Environment]::Is64BitOperatingSystem) {
      $Arch = "amd64"
    } else {
      throw "Unsupported Windows architecture: $ArchEnum ($env:PROCESSOR_ARCHITECTURE)"
    }
  }
}

if ($Version) {
  if (-not $Version.StartsWith("v")) {
    $Version = "v$Version"
  }
  $BaseUrl = "https://github.com/$Repo/releases/download/$Version"
} else {
  $BaseUrl = "https://github.com/$Repo/releases/latest/download"
}

$ArchiveName = "specruntime_windows_${Arch}.zip"
$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("specruntime-install-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null

try {
  $ArchivePath = Join-Path $TmpDir $ArchiveName
  $ChecksumsPath = Join-Path $TmpDir "checksums.txt"

  Write-Host "Downloading $ArchiveName..."
  Invoke-WebRequest -Uri "$BaseUrl/$ArchiveName" -OutFile $ArchivePath -UseBasicParsing
  Invoke-WebRequest -Uri "$BaseUrl/checksums.txt" -OutFile $ChecksumsPath -UseBasicParsing

  $ExpectedLine = Get-Content $ChecksumsPath | Where-Object { $_ -match "\s$([regex]::Escape($ArchiveName))$" } | Select-Object -First 1
  if (-not $ExpectedLine) {
    throw "Checksum not found for $ArchiveName in checksums.txt"
  }
  $ExpectedHash = ($ExpectedLine -split "\s+")[0].ToLowerInvariant()
  $ActualHash = (Get-FileHash -Path $ArchivePath -Algorithm SHA256).Hash.ToLowerInvariant()

  if ($ExpectedHash -ne $ActualHash) {
    throw "SHA-256 verification failed for $ArchiveName (expected $ExpectedHash, got $ActualHash)"
  }

  $ExtractDir = Join-Path $TmpDir "extracted"
  Expand-Archive -Path $ArchivePath -DestinationPath $ExtractDir -Force

  $SourceBin = Join-Path $ExtractDir "specruntime.exe"
  if (-not (Test-Path $SourceBin)) {
    throw "specruntime.exe not found inside $ArchiveName"
  }

  $InstallDir = Join-Path $env:LOCALAPPDATA "specruntime\bin"
  New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
  $DestBin = Join-Path $InstallDir "specruntime.exe"
  Copy-Item -Path $SourceBin -Destination $DestBin -Force

  $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")
  $PathEntries = @()
  if ($UserPath) {
    $PathEntries = $UserPath -split ";" | Where-Object { $_ -ne "" }
  }
  if ($PathEntries -notcontains $InstallDir) {
    $NewUserPath = if ($UserPath) { "$UserPath;$InstallDir" } else { $InstallDir }
    [Environment]::SetEnvironmentVariable("Path", $NewUserPath, "User")
    $env:Path = "$env:Path;$InstallDir"
    Write-Host "Added $InstallDir to your User PATH."
  }

  Write-Host "Installed specruntime to $DestBin"
  Write-Host "Run 'specruntime version' in a new terminal to verify."
} finally {
  if (Test-Path $TmpDir) {
    Remove-Item -Path $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
  }
}