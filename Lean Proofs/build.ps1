# Build and audit the combined-theory proofs. Sources live here (OneDrive); the Lean project lives outside OneDrive at
# C:\anon-local\combined-theory\lean\CTProofs and shares the already-built Mathlib of the geometric-coupling project
# through a directory junction (.lake\packages), so nothing is downloaded.
#   powershell -ExecutionPolicy Bypass -File build.ps1
$env:PATH = "$env:USERPROFILE\.elan\bin;" + $env:PATH
$src = $PSScriptRoot
$proj = 'C:\anon-local\combined-theory\lean\CTProofs'
Copy-Item -Force (Join-Path $src 'GCProofs.lean'), (Join-Path $src 'CTProofs.lean') $proj
Copy-Item -Force (Join-Path $src 'GCProofs\*.lean') (Join-Path $proj 'GCProofs')
Copy-Item -Force (Join-Path $src 'CTProofs\*.lean') (Join-Path $proj 'CTProofs')
Push-Location $proj
$b = & lake build GCProofs CTProofs 2>&1
$rc = $LASTEXITCODE
$a = & lake env lean CTProofs\Audit.lean 2>&1
Pop-Location
$b | Out-File -Encoding utf8 (Join-Path $src 'build.log')
$a | Out-File -Encoding utf8 (Join-Path $src 'audit.log')
"build exit $rc"
$a
if ($a -match 'sorryAx') { 'WARNING: a proof uses sorry' }
