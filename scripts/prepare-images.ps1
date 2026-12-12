$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$contentRoot = Join-Path $root "content"
$staticRoot = Join-Path $root "static"
$imagesRoot = Join-Path $staticRoot "images\posts"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$currentProtocols = [System.Net.ServicePointManager]::SecurityProtocol
[System.Net.ServicePointManager]::SecurityProtocol = $currentProtocols -bor [System.Net.SecurityProtocolType]::Tls12
$pattern = '!\[(?<alt>[^\]]*)\]\((?<destination><[^>]+>|[^)\s]+)(?<title>\s+[^)]*)?\)'

function Get-ArticleFolderName([System.IO.FileInfo]$file) {
  $name = $file.BaseName
  if ($name -ieq "index") { $name = $file.Directory.Name }
  $name = [regex]::Replace($name, '[^\p{L}\p{Nd}-]+', '-')
  $name = $name.Trim('-')
  if ([string]::IsNullOrWhiteSpace($name)) { return "article" }
  return $name
}

function Resolve-ImageSource([string]$source, [string]$markdownDirectory) {
  $clean = [uri]::UnescapeDataString($source).Replace('/', [System.IO.Path]::DirectorySeparatorChar)
  if ($source.StartsWith('/')) {
    $candidate = Join-Path $staticRoot $source.TrimStart([char[]]@([char]47, [char]92))
    if (Test-Path -LiteralPath $candidate -PathType Leaf) { return (Resolve-Path -LiteralPath $candidate).Path }
    return $null
  }
  $candidate = Join-Path $markdownDirectory $clean
  if (Test-Path -LiteralPath $candidate -PathType Leaf) { return (Resolve-Path -LiteralPath $candidate).Path }
  $candidate = Join-Path $root $clean
  if (Test-Path -LiteralPath $candidate -PathType Leaf) { return (Resolve-Path -LiteralPath $candidate).Path }
  return $null
}

function Get-RemoteImage([string]$url) {
  $request = [System.Net.HttpWebRequest]::Create($url)
  $request.Method = "GET"
  $request.UserAgent = "Mozilla/5.0 (compatible; HugoImagePrep/1.0)"
  $request.Timeout = 30000
  $request.ReadWriteTimeout = 30000
  $request.AllowAutoRedirect = $true
  $request.MaximumAutomaticRedirections = 5

  $response = $null
  $stream = $null
  $memory = New-Object System.IO.MemoryStream
  try {
    $response = $request.GetResponse()
    $contentType = ($response.ContentType -split ';')[0].Trim().ToLowerInvariant()
    if ($contentType -and -not ($contentType.StartsWith('image/') -or $contentType -eq 'application/octet-stream')) {
      throw "The server returned a non-image content type: $contentType"
    }
    if ($response.ContentLength -gt 52428800) {
      throw "The image is larger than the 50 MB limit."
    }

    $stream = $response.GetResponseStream()
    $buffer = New-Object byte[] 65536
    $totalBytes = 0
    while (($read = $stream.Read($buffer, 0, $buffer.Length)) -gt 0) {
      $totalBytes += $read
      if ($totalBytes -gt 52428800) {
        throw "The image is larger than the 50 MB limit."
      }
      $memory.Write($buffer, 0, $read)
    }
    if ($totalBytes -eq 0) { throw "The server returned an empty image." }

    return @{
      Bytes = $memory.ToArray()
      ContentType = $contentType
    }
  }
  finally {
    if ($stream) { $stream.Dispose() }
    if ($response) { $response.Dispose() }
    $memory.Dispose()
  }
}

function Get-RemoteImageFileName([string]$url, [string]$contentType) {
  $uri = [System.Uri]$url
  $leaf = [System.Uri]::UnescapeDataString(($uri.AbsolutePath -split '/')[-1])
  $leaf = [regex]::Replace($leaf, '[<>:"/\\|?*\x00-\x1F]', '_').Trim(' ', '.')

  $allowedExtensions = @('.avif', '.bmp', '.gif', '.ico', '.jpeg', '.jpg', '.png', '.svg', '.tif', '.tiff', '.webp')
  $extension = [System.IO.Path]::GetExtension($leaf).ToLowerInvariant()
  if ($allowedExtensions -notcontains $extension) {
    $extensionsByType = @{
      'image/avif' = '.avif'
      'image/bmp' = '.bmp'
      'image/gif' = '.gif'
      'image/vnd.microsoft.icon' = '.ico'
      'image/x-icon' = '.ico'
      'image/jpeg' = '.jpg'
      'image/png' = '.png'
      'image/svg+xml' = '.svg'
      'image/tiff' = '.tif'
      'image/webp' = '.webp'
    }
    if (-not $extensionsByType.ContainsKey($contentType)) {
      throw "Could not determine an image file extension from the URL or Content-Type."
    }
    $extension = $extensionsByType[$contentType]
    $leaf = [System.IO.Path]::GetFileNameWithoutExtension($leaf) + $extension
  }

  $stem = [System.IO.Path]::GetFileNameWithoutExtension($leaf).Trim(' ', '.')
  if ([string]::IsNullOrWhiteSpace($stem)) { $stem = 'image' }
  if ($stem.Length -gt 120) { $stem = $stem.Substring(0, 120) }
  if ($stem -match '^(?i:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$') { $stem = "_$stem" }
  return $stem + $extension
}

if (-not (Test-Path -LiteralPath $contentRoot)) {
  Write-Host "No content directory found; nothing to do."
  exit 0
}

$markdownFiles = @(Get-ChildItem -LiteralPath $contentRoot -Filter '*.md' -File -Recurse)
$changedFiles = 0
$copiedImages = 0

foreach ($file in $markdownFiles) {
  $text = [System.IO.File]::ReadAllText($file.FullName, [System.Text.Encoding]::UTF8)
  $lines = [regex]::Split($text, '(?<=\n)')
  $insideFence = $false
  $articleName = Get-ArticleFolderName $file
  $articleImageDir = Join-Path $imagesRoot $articleName
  $sourceMap = @{}
  $fileChanged = $false

  for ($lineIndex = 0; $lineIndex -lt $lines.Length; $lineIndex++) {
    $line = $lines[$lineIndex]
    if ($line -match '^\s{0,3}(`{3,}|~{3,})') {
      $insideFence = -not $insideFence
      continue
    }
    if ($insideFence) { continue }

    $imageMatches = [regex]::Matches($line, $pattern)
    for ($matchIndex = $imageMatches.Count - 1; $matchIndex -ge 0; $matchIndex--) {
      $match = $imageMatches[$matchIndex]
      $destinationGroup = $match.Groups['destination']
      $destination = $destinationGroup.Value
      if ($destination.StartsWith('<') -and $destination.EndsWith('>')) {
        $destination = $destination.Substring(1, $destination.Length - 2)
      }
      if ($destination -match '(?i)^(data:|blob:|mailto:|#)') { continue }
      $isRemote = $destination -match '(?i)^https?://'

      $newUrl = $sourceMap[$destination]
      if (-not $newUrl) {
        if ($isRemote) {
          try {
            $remoteImage = Get-RemoteImage $destination
            $leaf = Get-RemoteImageFileName $destination $remoteImage.ContentType
          }
          catch {
            Write-Warning ("Remote image could not be downloaded; left unchanged: {0} ({1})" -f $destination, $_.Exception.Message)
            continue
          }

          if (-not (Test-Path -LiteralPath $articleImageDir)) {
            New-Item -ItemType Directory -Path $articleImageDir -Force | Out-Null
          }
          $stem = [System.IO.Path]::GetFileNameWithoutExtension($leaf)
          $extension = [System.IO.Path]::GetExtension($leaf)
          $target = Join-Path $articleImageDir $leaf
          $hasher = [System.Security.Cryptography.SHA256]::Create()
          try {
            $remoteHash = [System.BitConverter]::ToString($hasher.ComputeHash($remoteImage.Bytes)).Replace('-', '')
          }
          finally {
            $hasher.Dispose()
          }
          $suffix = 2
          while (Test-Path -LiteralPath $target) {
            if ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -eq $remoteHash) { break }
            $target = Join-Path $articleImageDir ("{0}-{1}{2}" -f $stem, $suffix, $extension)
            $suffix++
          }
          if (-not (Test-Path -LiteralPath $target)) {
            [System.IO.File]::WriteAllBytes($target, $remoteImage.Bytes)
            $copiedImages++
          }
        }
        else {
          $sourceFile = Resolve-ImageSource $destination $file.DirectoryName
          if (-not $sourceFile) {
            Write-Warning "Image not found; left unchanged: $($file.FullName) -> $destination"
            continue
          }

          if (-not (Test-Path -LiteralPath $articleImageDir)) {
            New-Item -ItemType Directory -Path $articleImageDir -Force | Out-Null
          }
          $leaf = [System.IO.Path]::GetFileName($sourceFile)
          $stem = [System.IO.Path]::GetFileNameWithoutExtension($leaf)
          $extension = [System.IO.Path]::GetExtension($leaf)
          $target = Join-Path $articleImageDir $leaf
          $suffix = 2
          while ((Test-Path -LiteralPath $target) -and ((Resolve-Path -LiteralPath $target).Path -ne $sourceFile) -and ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $sourceFile -Algorithm SHA256).Hash)) {
            $target = Join-Path $articleImageDir ("{0}-{1}{2}" -f $stem, $suffix, $extension)
            $suffix++
          }
          if ((Resolve-Path -LiteralPath $sourceFile).Path -ne [System.IO.Path]::GetFullPath($target)) {
            if (-not (Test-Path -LiteralPath $target)) {
              Copy-Item -LiteralPath $sourceFile -Destination $target
              $copiedImages++
            }
          }
        }
        $newUrl = "/images/posts/$articleName/$([System.IO.Path]::GetFileName($target))"
        $sourceMap[$destination] = $newUrl
      }

      if ($destinationGroup.Value -ne $newUrl) {
        $line = $line.Remove($destinationGroup.Index, $destinationGroup.Length).Insert($destinationGroup.Index, $newUrl)
        $fileChanged = $true
      }
    }
    $lines[$lineIndex] = $line
  }

  if ($fileChanged) {
    [System.IO.File]::WriteAllText($file.FullName, ($lines -join ''), $utf8NoBom)
    $changedFiles++
    Write-Host "Updated image paths: $($file.FullName)"
  }
}

Write-Host "Image preparation complete. Copied: $copiedImages; Markdown files updated: $changedFiles."
