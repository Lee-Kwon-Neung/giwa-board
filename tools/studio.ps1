# Run from PowerShell: ./tools/studio.ps1 [-Open]
param([switch]$Open)
$ErrorActionPreference='Stop'
$studio=Join-Path $env:USERPROFILE 'Documents/Codex/DuoStudio/Blender'
$blender=Join-Path $studio 'blender.exe'
if (!(Test-Path -LiteralPath $blender)) {throw 'DuoStudio Blender 4.5 is required.'}
$env:BLENDER_USER_RESOURCES=Join-Path $studio 'profile'
$env:BLENDER_USER_CONFIG=Join-Path $env:BLENDER_USER_RESOURCES 'config'
$env:BLENDER_USER_SCRIPTS=Join-Path $env:BLENDER_USER_RESOURCES 'scripts'
$addons=New-Item -Path (Join-Path $env:BLENDER_USER_SCRIPTS 'addons') -Force -ItemType Directory
$source=Join-Path $PSScriptRoot 'giwa_ink.py'
$installed=Join-Path $addons.FullName 'giwa_ink.py'
if (Test-Path -LiteralPath $installed) {
    if ((Get-FileHash $source).Hash -ne (Get-FileHash $installed).Hash) {
        Copy-Item -LiteralPath $installed -Destination ($installed+'.'+[DateTime]::UtcNow.Ticks+'.bak')
    }
}
Copy-Item -LiteralPath $source -Destination $installed -Force
$folder=New-Item -ItemType Directory -Force -Path (Join-Path $studio 'GiwaInk')
$model=Join-Path $folder.FullName 'Thunder.blend'
$enable="import bpy; bpy.ops.preferences.addon_enable(module='rigify'); bpy.ops.preferences.addon_enable(module='giwa_ink'); assert 'giwa_ink' in bpy.context.preferences.addons and 'rigify' in bpy.context.preferences.addons"
if ($Open) {
    if (!(Test-Path $model)) {throw 'Build once before opening.'}
    & $blender $model --python-expr $enable
} else {
    if (Test-Path $model) {Copy-Item -LiteralPath $model -Destination ($model+'.'+[DateTime]::UtcNow.Ticks+'.bak')}
    & $blender --background --factory-startup --python-exit-code 1 --python-expr $enable -P (Join-Path $PSScriptRoot 'thunder.py') -- $model
    if ($LASTEXITCODE -ne 0) {throw 'Giwa Ink export failed.'}
}