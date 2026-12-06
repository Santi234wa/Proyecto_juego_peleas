$ErrorActionPreference = 'Stop'
$projectRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
$desktopRoot = [Environment]::GetFolderPath('Desktop')
$godotCandidates = @(
    (Join-Path $desktopRoot 'Godot/Godot_v4.7.2-stable_win64.exe'),
    (Join-Path $desktopRoot 'Godot_v4.7.2-stable_win64.exe')
)
$godotExe = $godotCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
if (!$godotExe) {
    throw 'No se encuentra Godot. Revisa la carpeta Godot del escritorio.'
}
$identity = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$dataRoot = Join-Path $env:APPDATA 'Godot/app_userdata/peleas'
$accessFile = Join-Path $dataRoot 'admin_access.cfg'
if (!(Test-Path -LiteralPath $accessFile)) {
    throw 'Falta autorizar esta cuenta. Ejecuta la instalación local del panel.'
}
$expected = Get-Content -LiteralPath $accessFile -Raw
if ($expected -notmatch [regex]::Escape($identity)) {
    throw 'Esta cuenta de Windows no está autorizada.'
}
Start-Process -FilePath $godotExe -ArgumentList @('--path', ('"' + $projectRoot + '"'), '--rendering-method', 'gl_compatibility', '--resolution', '1152x648', 'res://scenes/ui/sqlite_admin.tscn', '--', '--ecos-manager')

