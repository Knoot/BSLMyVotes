[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$GamePath,
    [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$GameVersion
)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
Push-Location $projectRoot
try {
    $gameRoot = (Resolve-Path -LiteralPath $GamePath).Path
    $project = [xml](Get-Content BSLMyVotes.csproj -Raw)
    $version = [string]$project.Project.PropertyGroup.Version
    $manifestPath = Join-Path $projectRoot "manifests/$GameVersion.json"
    $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    if ($manifest.version -ne $version -or $manifest.gameVersion -ne $GameVersion) {
        throw 'Manifest version/gameVersion does not match the requested build.'
    }
    $work = Join-Path $projectRoot "obj/package/$GameVersion"
    New-Item -ItemType Directory -Force -Path $work | Out-Null
    $output = Join-Path $projectRoot "bin/Release/$GameVersion"
    dotnet build BSLMyVotes.csproj -c Release "-p:GamePath=$gameRoot" "-p:GameVersion=$GameVersion" "-p:OutputPath=$output/" --no-incremental
    if ($LASTEXITCODE -ne 0) { throw 'Plugin build failed.' }
    $stage = Join-Path $work 'stage'
    New-Item -ItemType Directory -Force -Path "$stage/Plugins" | Out-Null
    Copy-Item -LiteralPath "$output/BSLMyVotes.dll" -Destination "$stage/Plugins/BSLMyVotes.dll" -Force
    Copy-Item -LiteralPath README.md -Destination "$stage/README.md" -Force
    New-Item -ItemType Directory -Force -Path dist | Out-Null
    $zip = Join-Path $projectRoot "dist/BSLMyVotes-$version-$GameVersion.zip"
    Compress-Archive -Path "$stage/Plugins", "$stage/README.md" -DestinationPath $zip -Force
    Write-Output $zip
}
finally { Pop-Location }
