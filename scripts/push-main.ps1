# Ask Windows for the route to the push URL, including any proxy bypass rules.
$pushUrl = git remote get-url --push origin
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$proxy = $null
if ($pushUrl -match '^https?://') {
  try {
    $target = [uri]$pushUrl
    $route = [Net.WebRequest]::GetSystemWebProxy().GetProxy($target)
    if ($route -and $route -ne $target) {
      $proxy = '{0}://{1}:{2}' -f $route.Scheme, $route.Host, $route.Port
    }
  } catch {
    Write-Warning 'Could not read the Windows proxy. Using the default Git connection.'
  }
}

if ($proxy) {
  Write-Host "Using Windows proxy for this push: $proxy"
  $connectionFailed = $false
  git -c "remote.origin.proxy=$proxy" push origin main 2>&1 | ForEach-Object {
    $line = $_.ToString()
    $line
    if ($line -match 'Failed to connect|Could not resolve proxy|Proxy CONNECT aborted|CONNECT tunnel failed, response 5\d\d|Connection (timed out|reset)|Operation timed out') {
      $connectionFailed = $true
    }
  }
  $result = $LASTEXITCODE
  if ($result -eq 0 -or -not $connectionFailed) { exit $result }
  Write-Warning 'Proxy connection failed. Retrying once with the default Git connection.'
}

git push origin main
exit $LASTEXITCODE
