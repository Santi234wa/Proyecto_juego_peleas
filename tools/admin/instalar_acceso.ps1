$ErrorActionPreference = 'Stop'
$dataRoot = Join-Path $env:APPDATA 'Godot/app_userdata/peleas'
New-Item -ItemType Directory -Path $dataRoot -Force | Out-Null
$accessFile = Join-Path $dataRoot 'admin_access.cfg'
$identity = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
if (Test-Path -LiteralPath $accessFile) {
    throw 'La cuenta propietaria ya está configurada.'
}
[IO.File]::WriteAllLines($accessFile, @('[owner]',('sid="' + $identity + '"')), (New-Object Text.UTF8Encoding $false))
& icacls.exe $accessFile /inheritance:r /grant:r ("*" + $identity + ':(F)') '*S-1-5-18:(F)' | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'No se pudieron configurar los permisos del archivo.' }
Write-Output 'Cuenta Windows autorizada para el panel local.'
