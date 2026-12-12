# Instalador do cld - https://github.com/Guilhermecmt/cld
#
# Uso (PowerShell):
#   irm https://raw.githubusercontent.com/Guilhermecmt/cld/main/install.ps1 | iex
# Com atalho "Claude Code" na Area de Trabalho:
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/Guilhermecmt/cld/main/install.ps1))) -Atalho
param([switch]$Atalho)

$ErrorActionPreference = 'Stop'
$base = 'https://raw.githubusercontent.com/Guilhermecmt/cld/main'
$destino = Join-Path $env:USERPROFILE '.local\bin'

New-Item -ItemType Directory -Force -Path $destino | Out-Null
foreach ($arquivo in 'cld.cmd', 'cld-confiar.ps1') {
  $texto = (Invoke-WebRequest -UseBasicParsing -Uri "$base/$arquivo").Content
  # O GitHub entrega com fim de linha LF; o cmd.exe prefere CRLF.
  $texto = $texto -replace "`r?`n", "`r`n"
  [IO.File]::WriteAllText((Join-Path $destino $arquivo), $texto, (New-Object Text.UTF8Encoding $false))
}
Write-Host "cld instalado em $destino" -ForegroundColor Green

# Poe a pasta no PATH do usuario, se ainda nao estiver.
$pathUsuario = [Environment]::GetEnvironmentVariable('Path', 'User')
$partes = @($pathUsuario -split ';' | Where-Object { $_ } | ForEach-Object { $_.TrimEnd('\') })
if ($partes -notcontains $destino.TrimEnd('\')) {
  $novo = if ($pathUsuario) { $pathUsuario.TrimEnd(';') + ';' + $destino } else { $destino }
  [Environment]::SetEnvironmentVariable('Path', $novo, 'User')
  Write-Host "Pasta adicionada ao PATH. Abra um terminal novo para usar o comando cld." -ForegroundColor Yellow
}

if ($Atalho) {
  $lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Claude Code.lnk'
  $s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
  $s.TargetPath = Join-Path $destino 'cld.cmd'
  $s.WorkingDirectory = $env:USERPROFILE
  $s.WindowStyle = 7  # minimizado: o cmd intermediario nao pisca na tela
  $claudeExe = Join-Path $destino 'claude.exe'
  if (Test-Path $claudeExe) { $s.IconLocation = "$claudeExe,0" }
  $s.Description = 'Abre o Claude Code no Windows Terminal'
  $s.Save()
  Write-Host "Atalho criado: $lnk" -ForegroundColor Green
}

if (-not (Get-Command claude -ErrorAction SilentlyContinue) -and -not (Test-Path (Join-Path $destino 'claude.exe'))) {
  Write-Host "Aviso: o Claude Code nao foi encontrado. Instale em https://claude.com/claude-code" -ForegroundColor Yellow
}
Write-Host "Pronto. Digite cld em qualquer pasta."
