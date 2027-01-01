$ErrorActionPreference = 'Stop'

$projectRoot = (Get-Location).Path
$workDir = Join-Path $projectRoot '.quarto\pdf-only'
$studentDir = Join-Path $workDir 'student'
$instructorDir = Join-Path $workDir 'instructor'
$stagingDir = Join-Path $workDir 'staged'
$backupDir = Join-Path $workDir 'previous-output'
$outputDir = Join-Path $projectRoot 'output-pdf'
$preserveWorkDir = $false

function Invoke-Quarto {
    param(
        [Parameter(Mandatory)]
        [string[]] $Arguments,
        [Parameter(Mandatory)]
        [string] $Description
    )

    $previousProfile = [Environment]::GetEnvironmentVariable('QUARTO_PROFILE', 'Process')
    try {
        [Environment]::SetEnvironmentVariable('QUARTO_PROFILE', $null, 'Process')
        & quarto @Arguments
        if ($LASTEXITCODE -ne 0) {
            throw "$Description に失敗しました。終了コード: $LASTEXITCODE"
        }
    }
    finally {
        [Environment]::SetEnvironmentVariable('QUARTO_PROFILE', $previousProfile, 'Process')
    }
}

function Get-RelativePathSet {
    param(
        [Parameter(Mandatory)]
        [string] $Root
    )

    $files = @(Get-ChildItem -LiteralPath $Root -Recurse -File -Filter '*.pdf')
    if ($files.Count -eq 0) {
        throw "PDF が生成されませんでした: $Root"
    }

    return @(
        $files | ForEach-Object {
            [System.IO.Path]::GetRelativePath($Root, $_.FullName)
        } | Sort-Object
    )
}

function Copy-OutputPdf {
    param(
        [Parameter(Mandatory)]
        [string] $SourceRoot,
        [Parameter(Mandatory)]
        [string] $RelativePath,
        [Parameter(Mandatory)]
        [string] $DestinationSuffix
    )

    $relativeBase = $RelativePath -replace '(?i)\.pdf$', ''
    $destinationRelative = "${relativeBase}${DestinationSuffix}.pdf"
    $source = Join-Path $SourceRoot $RelativePath
    $destination = Join-Path $stagingDir $destinationRelative
    $destinationParent = Split-Path -Path $destination -Parent

    if (-not (Test-Path -LiteralPath $destinationParent -PathType Container)) {
        New-Item -ItemType Directory -Path $destinationParent -Force | Out-Null
    }

    Copy-Item -LiteralPath $source -Destination $destination
}

try {
    if (Test-Path -LiteralPath $backupDir) {
        throw "前回の失敗時に残ったバックアップがあります。復旧後に再実行してください: $backupDir"
    }

    if (Test-Path -LiteralPath $workDir) {
        Remove-Item -LiteralPath $workDir -Recurse -Force
    }
    New-Item -ItemType Directory -Path $studentDir, $instructorDir, $stagingDir -Force | Out-Null

    Write-Host '受講者向け PDF を生成しています...'
    Invoke-Quarto -Arguments @(
        'render',
        '--to', 'pdf',
        '--output-dir', [System.IO.Path]::GetRelativePath($projectRoot, $studentDir)
    ) -Description '受講者向け PDF の生成'

    Write-Host '指導員向け PDF を生成しています...'
    Invoke-Quarto -Arguments @(
        'render',
        '--profile', 'instructor',
        '--to', 'pdf',
        '--output-dir', [System.IO.Path]::GetRelativePath($projectRoot, $instructorDir)
    ) -Description '指導員向け PDF の生成'

    $studentPaths = @(Get-RelativePathSet -Root $studentDir)
    $instructorPaths = @(Get-RelativePathSet -Root $instructorDir)
    $differences = @(Compare-Object -ReferenceObject $studentPaths -DifferenceObject $instructorPaths)
    if ($differences.Count -ne 0) {
        $differenceText = $differences | ForEach-Object {
            "$($_.SideIndicator) $($_.InputObject)"
        }
        throw "受講者用と指導員用の PDF 一覧が一致しません。`n$($differenceText -join "`n")"
    }

    foreach ($relativePath in $studentPaths) {
        Copy-OutputPdf -SourceRoot $studentDir -RelativePath $relativePath -DestinationSuffix '_output'
        Copy-OutputPdf -SourceRoot $instructorDir -RelativePath $relativePath -DestinationSuffix '_output-instructor'
    }

    $hadPreviousOutput = Test-Path -LiteralPath $outputDir
    if ($hadPreviousOutput) {
        Move-Item -LiteralPath $outputDir -Destination $backupDir
    }

    try {
        Move-Item -LiteralPath $stagingDir -Destination $outputDir
    }
    catch {
        if ($hadPreviousOutput -and (Test-Path -LiteralPath $backupDir)) {
            try {
                Move-Item -LiteralPath $backupDir -Destination $outputDir
            }
            catch {
                $preserveWorkDir = $true
                throw "出力の復元に失敗しました。バックアップを確認してください: $backupDir"
            }
        }
        throw
    }

    Write-Host "PDF 一括出力を作成しました: $outputDir"
}
finally {
    if (-not $preserveWorkDir -and (Test-Path -LiteralPath $workDir)) {
        Remove-Item -LiteralPath $workDir -Recurse -Force
    }
}
