$ErrorActionPreference = 'Stop'

$projectRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
$outputRoot = Join-Path $projectRoot '.validation'
$studentHtml = Join-Path $outputRoot 'student'
$instructorHtml = Join-Path $outputRoot 'instructor'
$pdfOutput = Join-Path $outputRoot 'pdf'

if (Test-Path -LiteralPath $outputRoot) {
  Remove-Item -LiteralPath $outputRoot -Recurse -Force
}
New-Item -ItemType Directory -Path $outputRoot -Force | Out-Null

Push-Location $projectRoot
try {
  quarto render example.qmd --to html --output-dir $studentHtml
}
finally {
  Pop-Location
}
if ($LASTEXITCODE -ne 0) {
  throw "受講者版HTMLの生成に失敗しました"
}

Push-Location $projectRoot
try {
  quarto render example.qmd --profile instructor --to html --output-dir $instructorHtml
}
finally {
  Pop-Location
}
if ($LASTEXITCODE -ne 0) {
  throw "指導員版HTMLの生成に失敗しました"
}

$studentFile = Get-ChildItem -LiteralPath $studentHtml -Filter 'example.html' -Recurse -File |
  Select-Object -First 1
$instructorFile = Get-ChildItem -LiteralPath $instructorHtml -Filter 'example.html' -Recurse -File |
  Select-Object -First 1
if (-not $studentFile -or -not $instructorFile) {
  throw "検証用HTMLが見つかりません"
}

$studentText = [IO.File]::ReadAllText($studentFile.FullName)
$instructorText = [IO.File]::ReadAllText($instructorFile.FullName)
if ($studentText.Contains('通常版では表示されず')) {
  throw "受講者版に指導員向けコールアウトが残っています"
}
if (-not $instructorText.Contains('通常版では表示されず')) {
  throw "指導員版に指導員向けコールアウトがありません"
}

Push-Location $projectRoot
try {
  quarto render example.qmd --to pdf --pdf-engine-opt=-no-pdf --output-dir $pdfOutput
  $quartoExitCode = $LASTEXITCODE
}
finally {
  Pop-Location
}
$logFile = Get-ChildItem -LiteralPath $projectRoot -Filter 'example.log' -Recurse -File |
  Select-Object -First 1
if (-not $logFile) {
  throw "XeTeXログが見つかりません。終了コード: $quartoExitCode"
}
$logText = [IO.File]::ReadAllText($logFile.FullName)
if ($logText -notmatch 'Output written on .+\.xdv') {
  throw "XeTeX組版が完了していません"
}

$texFile = Get-ChildItem -LiteralPath $projectRoot -Filter 'example.tex' -Recurse -File |
  Select-Object -First 1
if (-not $texFile) {
  throw "生成されたLaTeXが見つかりません"
}
$texText = [IO.File]::ReadAllText($texFile.FullName)
if (-not $texText.Contains('UDEVGothic_HS_v2.2.0')) {
  throw "UDEV Gothicの参照がLaTeXにありません"
}
if (-not $texText.Contains('example.qmd')) {
  throw "表紙のソースパスがLaTeXにありません"
}

Write-Host '拡張機能の検証が完了しました。'
exit 0
