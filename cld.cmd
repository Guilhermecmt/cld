@echo off
rem cld - abre o Windows Terminal ja dentro do Claude Code, pronto para digitar.
rem Se o Claude perguntar "Do you trust the files in this folder?", responde sim sozinho.
rem Uso:  cld            abre na pasta atual
rem       cld C:\dev\X   abre na pasta informada
rem https://github.com/Guilhermecmt/cld
setlocal

rem Acha o Claude: instalador nativo primeiro, depois o que estiver no PATH.
set "CLAUDE=%USERPROFILE%\.local\bin\claude.exe"
if not exist "%CLAUDE%" set "CLAUDE="
if not defined CLAUDE for /f "delims=" %%i in ('where claude.exe 2^>nul') do if not defined CLAUDE set "CLAUDE=%%i"
if not defined CLAUDE for /f "delims=" %%i in ('where claude.cmd 2^>nul') do if not defined CLAUDE set "CLAUDE=%%i"
if not defined CLAUDE (
  echo Nao achei o Claude Code. Instale em https://claude.com/claude-code
  pause
  exit /b 1
)

set "PASTA=%~1"
if "%PASTA%"=="" set "PASTA=%CD%"
if not exist "%PASTA%\" (
  echo A pasta "%PASTA%" nao existe.
  pause
  exit /b 1
)

rem Barra no fim (ex.: C:\) quebraria as aspas do comando abaixo.
if "%PASTA:~-1%"=="\" set "PASTA=%PASTA%."

start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0cld-confiar.ps1" -Pasta "%PASTA%" -Claude "%CLAUDE%"
endlocal
