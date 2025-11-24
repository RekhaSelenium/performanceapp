@echo off
echo ==========================================
echo AWS CLI Installer
echo ==========================================
echo.

echo Downloading AWS CLI v2 installer...
curl "https://awscli.amazonaws.com/AWSCLIV2.msi" -o "AWSCLIV2.msi"

echo.
echo Installing AWS CLI...
msiexec.exe /i AWSCLIV2.msi /qn

echo.
echo Cleaning up...
del AWSCLIV2.msi

echo.
echo ==========================================
echo Installation Complete!
echo ==========================================
echo.
echo Please close and reopen your terminal, then run:
echo   aws --version
echo   aws configure
echo.

pause

