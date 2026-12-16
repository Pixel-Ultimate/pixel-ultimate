#Requires -Version 5.1
[CmdletBinding()]
param(
    [string]$Repository = 'pelandro/pixel-ultimate',
    [string]$SideloadlyPath
)

$ErrorActionPreference = 'Stop'
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    throw 'Installa GitHub CLI e accedi con gh auth login prima di riprovare.'
}

$workflow = 'ios-build.yml'
$artifact = 'ios-ipa-demo'
$listArgs = @('run', 'list', '--repo', $Repository, '--workflow', $workflow,
    '--event', 'workflow_dispatch', '--limit', '1', '--json', 'databaseId,status,conclusion,url')
$json = & gh @listArgs
if ($LASTEXITCODE -ne 0) {
    throw "Impossibile leggere le esecuzioni. Verifica gh auth status e l'accesso al repository."
}
$run = ($json -join [Environment]::NewLine) | ConvertFrom-Json
if (-not $run) {
    throw 'Il workflow iOS non ha ancora esecuzioni manuali.'
}
if ($run.status -ne 'completed') {
    throw "L'ultima build è ancora in corso ($($run.status)). $($run.url)"
}
if ($run.conclusion -ne 'success') {
    throw "L'ultima build non è riuscita ($($run.conclusion)). $($run.url)"
}

$uniqueName = "PixelUltimate-iOS-$($run.databaseId)-$([IO.Path]::GetRandomFileName())"
$download = Join-Path ([IO.Path]::GetTempPath()) $uniqueName
New-Item -ItemType Directory -Force -Path $download | Out-Null
& gh run download $run.databaseId --repo $Repository --name $artifact --dir $download
if ($LASTEXITCODE -ne 0) {
    throw "Impossibile scaricare l'artefatto. Potrebbe mancare, essere scaduto o non essere accessibile. $($run.url)"
}

$ipa = Get-Item -LiteralPath (Join-Path $download 'PixelUltimate-demo.ipa') -ErrorAction SilentlyContinue
if (-not $ipa -or $ipa.PSIsContainer -or $ipa.Length -eq 0) {
    throw "L'artefatto non contiene un'IPA valida. $($run.url)"
}
Write-Host "IPA demo scaricata in $($ipa.FullName)"
Write-Host "Verifica l'identificativo e completa la firma e l'installazione in Sideloadly."

# Apre l'IPA direttamente quando Windows l'ha associata a Sideloadly.
$choicePath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.ipa\UserChoice'
$choice = Get-ItemProperty -LiteralPath $choicePath -Name ProgId -ErrorAction SilentlyContinue
$classes = 'Registry::HKEY_CLASSES_ROOT'
$extensionKey = Get-Item -LiteralPath "$classes\.ipa" -ErrorAction SilentlyContinue
$progId = if ($choice.ProgId) { $choice.ProgId } elseif ($extensionKey) { $extensionKey.GetValue('') }
if ($extensionKey) { $extensionKey.Dispose() }
$commandKey = if ($progId) {
    Get-Item -LiteralPath "$classes\$progId\shell\open\command" -ErrorAction SilentlyContinue
}
$openCommand = if ($commandKey) { $commandKey.GetValue('') }
if ($commandKey) { $commandKey.Dispose() }

if ($openCommand -match '^\s*(?:"[^"]*\\Sideloadly\.exe"|[^"]*\\Sideloadly\.exe)(?:\s|$)') {
    Start-Process -FilePath $ipa.FullName
} else {
    if ($SideloadlyPath) {
        Start-Process -FilePath (Resolve-Path -LiteralPath $SideloadlyPath).ProviderPath
    }
    Start-Process -FilePath explorer.exe -ArgumentList ('/select,"{0}"' -f $ipa.FullName)
    Write-Host "Trascina l'IPA da Esplora file nella finestra di Sideloadly."
}
