@echo off
echo ========================================
echo MORNING NETWORK SETUP
echo ========================================
echo.

netsh interface ip show config "Wi-Fi" | findstr "DHCP enabled: Yes" >nul
if %errorlevel%==0 (
    echo WiFi already on DHCP - getting current IP...
) else (
    echo WiFi on static - switching to DHCP...
    netsh interface ip set address "Wi-Fi" dhcp
    netsh interface ip set dns "Wi-Fi" dhcp
    echo Waiting for DHCP...
    timeout /t 15 /nobreak
)
echo.

echo Getting current settings...
for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /c:"IPv4" ^| findstr "192.168"') do set DHCP_IP=%%a
for /f "tokens=3" %%g in ('route print ^| findstr "\<0.0.0.0\>"') do set GATEWAY=%%g
for /f "tokens=2 delims=:" %%d in ('ipconfig /all ^| findstr /c:"DNS Servers"') do set DNS=%%d

set DHCP_IP=%DHCP_IP: =%
set GATEWAY=%GATEWAY: =%
set DNS=%DNS: =%

echo IP: %DHCP_IP%
echo Gateway: %GATEWAY%
echo DNS: %DNS%
echo.

echo Converting to static...
netsh interface ip set address "Wi-Fi" static %DHCP_IP% 255.255.255.0 %GATEWAY%
netsh interface ip set dns "Wi-Fi" static %DNS%
echo.

echo Final configuration:
netsh interface ip show config "Wi-Fi"
echo.

pause