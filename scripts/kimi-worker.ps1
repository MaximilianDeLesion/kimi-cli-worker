<#
.SYNOPSIS
    Обёртка Оркестратора для запуска Kimi Code CLI (kimi.exe) в изолированной директории.
.DESCRIPTION
    Запускает non-interactive прогон `kimi -p ...` в указанном -WorkDir с контролем
    UTF-8, таймаута и режима автоподтверждения (--auto по умолчанию, либо -y при -Yolo).
#>
[CmdletBinding()]
param(
    [string]$WorkDir = (Get-Location).Path,

    [string]$Prompt = "",

    [string]$PromptFile = "",

    [string]$Model = "",

    [ValidateSet("text", "stream-json")]
    [string]$OutputFormat = "text",

    [switch]$Yolo,

    [int]$TimeoutSec = 300
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

if ($PromptFile) {
    if (-not (Test-Path $PromptFile)) {
        throw "PromptFile не найден: $PromptFile"
    }
    $Prompt = Get-Content -Path $PromptFile -Raw -Encoding UTF8
}
if ([string]::IsNullOrWhiteSpace($Prompt)) {
    throw "Укажите -Prompt или -PromptFile."
}
if (-not (Test-Path $WorkDir)) {
    throw "Рабочая директория не найдена: $WorkDir"
}

$kimiExe = (Get-Command kimi -ErrorAction SilentlyContinue).Source
if (-not $kimiExe) {
    $fallback = "$env:USERPROFILE\.kimi-code\bin\kimi.exe"
    if (Test-Path $fallback) { $kimiExe = $fallback }
}
if (-not $kimiExe -or -not (Test-Path $kimiExe)) {
    throw "Не найден kimi.exe (проверен PATH и $env:USERPROFILE\.kimi-code\bin\kimi.exe)."
}

$argsList = @("-p", $Prompt, "--output-format", $OutputFormat)
if ($Yolo) {
    $argsList += "-y"
} else {
    $argsList += "--auto"
}
if (-not [string]::IsNullOrWhiteSpace($Model)) {
    $argsList += @("-m", $Model)
}

Write-Host "[kimi-worker] Запуск Kimi CLI: dir=$WorkDir, mode=$(if ($Yolo) { '-y' } else { '--auto' })"
Push-Location $WorkDir
try {
    $job = Start-Job -ScriptBlock {
        param($exe, $dir, $cliArgs)
        [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
        $OutputEncoding = [System.Text.Encoding]::UTF8
        Set-Location $dir
        & $exe @cliArgs 2>&1
        return $LASTEXITCODE
    } -ArgumentList $kimiExe, $WorkDir, $argsList

    $finished = Wait-Job $job -Timeout $TimeoutSec
    if (-not $finished) {
        Stop-Job $job
        $partial = Receive-Job $job
        Remove-Job $job -Force
        if ($partial) { $partial | ForEach-Object { Write-Host $_ } }
        throw "kimi.exe превысил таймаут $TimeoutSec сек."
    }

    $output = Receive-Job $job
    Remove-Job $job -Force

    $exitCode = 0
    if ($output -and ($output[-1] -is [int])) {
        $exitCode = [int]$output[-1]
        if ($output.Count -gt 1) {
            $lines = $output[0..($output.Count - 2)]
        } else {
            $lines = @()
        }
    } else {
        $lines = $output
    }

    $lines | ForEach-Object { Write-Host $_ }
    exit $exitCode
} finally {
    Pop-Location
}
