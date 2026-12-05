#requires -Version 5.1
<#
.SYNOPSIS
    Загружает расширение 1С из файлов в базу и обновляет конфигурацию БД.

.DESCRIPTION
    В базе должно уже существовать расширение с указанным именем.
    Для первой загрузки создайте пустое расширение в конфигураторе.

.EXAMPLE
    .\load-extension.ps1 -Base "D:\bases\ut" -Extension "МоеРасширение"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Base,

    [string]$User = '',

    [string]$Password = '',

    [Parameter(Mandatory = $true)]
    [string]$Extension,

    [string]$Src = (Join-Path $PSScriptRoot '..\src'),

    [string]$Platform = 'C:\Program Files\1cv8\8.3.27.1936\bin\1cv8.exe',

    [switch]$NoDbUpdate
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $Platform)) {
    throw "Не найден 1cv8.exe: $Platform"
}

$Src = [IO.Path]::GetFullPath($Src)
if (-not (Test-Path $Src)) {
    throw "Не найдена папка исходников: $Src"
}

$logDir = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\build\logs'))
New-Item -ItemType Directory -Force -Path $logDir | Out-Null

$log = Join-Path $logDir ('load-extension-{0}.log' -f (Get-Date -Format 'yyyyMMdd-HHmmss'))

$cliArgs = @('DESIGNER')
if ($Base -match '^[A-Za-z]:' -or $Base -match '^\\\\' -or $Base -match '^/') {
    $cliArgs += '/F', $Base
} else {
    $cliArgs += '/S', $Base
}
if ($User) { $cliArgs += '/N', $User }
if ($Password) { $cliArgs += '/P', $Password }
$cliArgs += '/LoadConfigFromFiles', $Src, '-Extension', $Extension
if (-not $NoDbUpdate) {
    $cliArgs += '/UpdateDBCfg'
}
$cliArgs += '/Out', $log
$cliArgs += '/DisableStartupDialogs', '/DisableStartupMessages'

Write-Host ("Загрузка расширения '{0}' из {1}" -f $Extension, $Src)
& $Platform @cliArgs
$code = $LASTEXITCODE

if (Test-Path $log) {
    Get-Content $log -Tail 60
}

if ($code -ne 0) {
    throw "1cv8 DESIGNER завершился с кодом $code. Лог: $log"
}

Write-Host ("Готово. Лог: {0}" -f $log)
