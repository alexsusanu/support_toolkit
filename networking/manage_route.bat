@echo off
for /f "tokens=3" %%g in ('route print ^| findstr "\<0.0.0.0\>"') do set GATEWAY=%%g

echo ========================================
echo MANAGE ROUTE
echo ========================================
echo Gateway: %GATEWAY%
echo.
echo CURRENT ROUTES:
route print | findstr "192.168"
echo.
echo ========================================
echo.

echo Delete old route? (y/n):
set /p DELETE=
if /i "%DELETE%"=="y" (
    echo Which subnet to delete? 4, 5, or 6:
    set /p DEL_SUBNET=
    route delete 192.168.%DEL_SUBNET%.0
    echo Deleted.
    echo.
)

echo Target subnet to ADD (4, 5, or 6):
set /p TARGET_SUBNET=
route add 192.168.%TARGET_SUBNET%.0 mask 255.255.255.0 %GATEWAY%
echo Done.

pause