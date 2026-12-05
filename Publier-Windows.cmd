@echo off
setlocal
cd /d "%~dp0"
where dotnet >nul 2>&1
if errorlevel 1 (
  echo Installez le SDK .NET 10 x64 pour construire le projet.
  echo https://dotnet.microsoft.com/download/dotnet/10.0
  pause
  exit /b 1
)
dotnet publish "Desktop\Sesame.Desktop.csproj" -c Release -r win-x64 --self-contained true -p:PublishProfile=Windows-x64 -o publication
if errorlevel 1 (
  echo Echec de publication. Consultez le message ci-dessus.
  pause
  exit /b 1
)
echo Application disponible dans publication\Sesame.exe
pause
