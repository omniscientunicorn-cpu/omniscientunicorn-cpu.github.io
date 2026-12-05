$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$contentRoot = Join-Path $root "content"
$staticRoot = Join-Path $root "static"
$imagesRoot = Join-Path $staticRoot "images\posts"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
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
      if ($destination -match '(?i)^(https?:|data:|blob:|mailto:|#)') { continue }

      $newUrl = $sourceMap[$destination]
      if (-not $newUrl) {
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
        $newUrl = "/images/posts/$articleName/$([System.IO.Path]::GetFileName($target))"
        $sourceMap[$destination] = $newUrl
      }

      $line = $line.Remove($destinationGroup.Index, $destinationGroup.Length).Insert($destinationGroup.Index, $newUrl)
      $fileChanged = $true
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