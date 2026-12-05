#requires -Version 5.1
<#
.SYNOPSIS
    Выгружает расширение 1С в файлы (XML + BSL).

.EXAMPLE
    .\dump-extension.ps1 -Base "D:\bases\ut" -Extension "МоеРасширение"

.EXAMPLE
    .\dump-extension.ps1 -Base "srv01\ut" -User "admin" -Password "***" -Extension "МоеРасширение"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Base,

    [string]$User = '',

    [string]$Password = '',

    [Parameter(Mandatory = $true)]
    [string]$Extension,

    [string]$Out = (Join-Path $PSScriptRoot '..\src'),

    [string]$Platform = 'C:\Program Files\1cv8\8.3.27.1936\bin\1cv8.exe'
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $Platform)) {
    throw "Не найден 1cv8.exe: $Platform"
}

$Out = [IO.Path]::GetFullPath($Out)
$logDir = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\build\logs'))
New-Item -ItemType Directory -Force -Path $Out, $logDir | Out-Null

$log = Join-Path $logDir ('dump-extension-{0}.log' -f (Get-Date -Format 'yyyyMMdd-HHmmss'))

$cliArgs = @('DESIGNER')
if ($Base -match '^[A-Za-z]:' -or $Base -match '^\\\\' -or $Base -match '^/') {
    $cliArgs += '/F', $Base
} else {
    $cliArgs += '/S', $Base
}
if ($User) { $cliArgs += '/N', $User }
if ($Password) { $cliArgs += '/P', $Password }
$cliArgs += '/DumpConfigToFiles', $Out, '-Extension', $Extension
$cliArgs += '/Out', $log
$cliArgs += '/DisableStartupDialogs', '/DisableStartupMessages'

Write-Host ("Выгрузка расширения '{0}' в {1}" -f $Extension, $Out)
& $Platform @cliArgs
$code = $LASTEXITCODE

if (Test-Path $log) {
    Get-Content $log -Tail 60
}

if ($code -ne 0) {
    throw "1cv8 DESIGNER завершился с кодом $code. Лог: $log"
}

Write-Host ("Готово. Лог: {0}" -f $log)
