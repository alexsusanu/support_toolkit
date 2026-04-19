@echo off
echo ========================================
echo NETWORK OVERVIEW
echo ========================================
echo.

echo IP ADDRESSES:
ipconfig | findstr "IPv4"
echo.

echo GATEWAYS AND ROUTES:
route print | findstr "0.0.0.0 192.168"
echo.

echo WIFI NETWORK:
netsh wlan show interfaces | findstr SSID
echo.

echo DNS SERVERS:
ipconfig /all | findstr "DNS"
echo.

echo WIFI:
netsh interface ip show config "Wi-Fi"
echo.

pause