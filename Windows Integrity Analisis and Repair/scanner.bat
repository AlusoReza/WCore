@echo off
title REPARACION Y LIMPIEZA PROFUNDA DEL SISTEMA
:: Forzar ejecución como Administrador
net session >nul 2>&1 || (echo DEBES EJECUTAR COMO ADMINISTRADOR & pause & exit)

cd /d "%~dp0"

:: 1. CONFIGURACIÓN DE CARPETA Y NOMBRE DE LOG POR FECHA
set "subcarpeta=Resultados_Reparacion"
if not exist "%subcarpeta%" mkdir "%subcarpeta%"

for /f "tokens=*" %%a in ('powershell -Command "Get-Date -Format 'yyyyMMdd_HHmm'"') do set "dt=%%a"
set "log=%subcarpeta%\Resultado_%dt%.txt"

:: DETECCIÓN DINÁMICA RÁPIDA DE WINDOWS DEFENDER (Versión Optimizada)
set "defender_path=%ProgramFiles%\Windows Defender\MpCmdRun.exe"
if not exist "%defender_path%" (
    for /f "delims=" %%i in ('dir /b /ad "C:\ProgramData\Microsoft\Windows Defender\Platform\*" ^| sort /r') do (
        if exist "C:\ProgramData\Microsoft\Windows Defender\Platform\%%i\MpCmdRun.exe" (
            set "defender_path=C:\ProgramData\Microsoft\Windows Defender\Platform\%%i\MpCmdRun.exe"
            goto :defender_found
        )
    )
)
:defender_found

echo ================================================= > "%log%"
echo    INFORME DE REPARACION - %DATE% %TIME% >> "%log%"
echo ================================================= >> "%log%"

:: 0. SEGURIDAD Y SALUD FÍSICA
echo [+] 0/15: Creando punto de restauracion y verificando S.M.A.R.T...
echo. >> "%log%"
echo [ SECCION 0: SEGURIDAD Y SMART ] >> "%log%"
powershell.exe -ExecutionPolicy Bypass -Command "Checkpoint-Computer -Description 'MantenimientoPro' -RestorePointType 'MODIFY_SETTINGS'" >> "%log%" 2>&1
powershell -Command "Get-PhysicalDisk | Select-Object DeviceId, MediaType, OperationalStatus, HealthStatus | Format-Table" >> "%log%" 2>&1

:: 1. ELIMINACIÓN DE MALWARE
echo [+] 1/15: Buscando y eliminando malware (Incluye BootSector)...
echo. >> "%log%"
echo [ SECCION 1: MALWARE SCAN ] >> "%log%"
if exist "%defender_path%" (
    "%defender_path%" -Scan -ScanType 1 -BootSectorScan >> "%log%" 2>&1
) else (
    echo [!] No se encontro el motor de escaneo de Defender. >> "%log%"
)

:: 2. REPARACIÓN DE LA IMAGEN DEL SISTEMA (DISM)
echo [+] 2/15: Reparando base de datos de Windows (DISM)...
echo. >> "%log%"
echo [ SECCION 2: REPARACION DISM ] >> "%log%"
dism /online /cleanup-image /restorehealth >> "%log%" 2>&1

:: 3. REPARACIÓN DE ARCHIVOS DEL SISTEMA (SFC)
echo [+] 3/15: Corrigiendo archivos corruptos (SFC)...
echo. >> "%log%"
echo [ SECCION 3: REPARACION SFC ] >> "%log%"
sfc /scannow >> "%log%" 2>&1

:: 4. ENTORNO DE RECUPERACIÓN Y APPS
echo [+] 4/15: Reparando Microsoft Store y entorno WinRE...
echo. >> "%log%"
echo [ SECCION 4: STORE Y WINRE ] >> "%log%"
wsreset -i >> "%log%" 2>&1
reagentc /enable >> "%log%" 2>&1
powershell -ExecutionPolicy Unrestricted Add-AppxPackage -DisableDevelopmentMode -Register "$Env:SystemRoot\WinStore\AppxManifest.xml" >> "%log%" 2>&1

:: 5. LIMPIEZA DE CACHÉ DNS (Sin resetear configuración de red)
echo [+] 5/15: Limpiando cache DNS y Branchcache...
echo. >> "%log%"
echo [ SECCION 5: CACHE RED Y DNS ] >> "%log%"
ipconfig /flushdns >> "%log%" 2>&1
netsh branchcache flush >> "%log%" 2>&1

:: 6. MANTENIMIENTO DE WINDOWS UPDATE Y WINSXS
echo [+] 6/15: Limpiando cache de actualizaciones y componentes WinSxS...
echo. >> "%log%"
echo [ SECCION 6: UPDATE Y WINSXS ] >> "%log%"
net stop wuauserv >> "%log%" 2>&1
del /f /s /q "%windir%\SoftwareDistribution\*.*" >> "%log%" 2>&1
net start wuauserv >> "%log%" 2>&1
dism /online /cleanup-image /startcomponentcleanup >> "%log%" 2>&1

:: 7. LIMPIEZA DE BASURA PROFUNDA
echo [+] 7/15: Limpiando carpetas temporales y Prefetch...
echo. >> "%log%"
echo [ SECCION 7: LIMPIEZA DE TEMPORALES ] >> "%log%"
del /s /f /q "%temp%\*.*" >> "%log%" 2>&1
del /s /f /q "%windir%\Temp\*.*" >> "%log%" 2>&1
del /s /f /q "%windir%\Prefetch\*.*" >> "%log%" 2>&1

:: 8. RECONSTRUCCIÓN DE CACHÉS VISUALES Y GPU
echo [+] 8/15: Reconstruyendo caches de Iconos, Fuentes, Miniaturas y GPU...
echo. >> "%log%"
echo [ SECCION 8: CACHES VISUALES Y GPU ] >> "%log%"
taskkill /f /im explorer.exe >> "%log%" 2>&1
del /f /q "%localappdata%\IconCache.db" >> "%log%" 2>&1
del /f /s /q "%LocalAppData%\Microsoft\Windows\Explorer\thumbcache_*.db" >> "%log%" 2>&1
net stop FontCache >> "%log%" 2>&1
del /f /s /q "%windir%\ServiceProfiles\LocalService\AppData\Local\FontCache\*.*" >> "%log%" 2>&1
net start FontCache >> "%log%" 2>&1
del /q /s /f "%LocalAppData%\NVIDIA\DXCache\*.*" >> "%log%" 2>&1
del /q /s /f "%LocalAppData%\AMD\DXCache\*.*" >> "%log%" 2>&1
del /q /s /f "%LocalAppData%\D3DSCache\*.*" >> "%log%" 2>&1
start explorer.exe

:: 9. VACIADO DE COLAS Y BASURA DE USUARIO
echo [+] 9/15: Vaciando papelera y cola de impresion...
echo. >> "%log%"
echo [ SECCION 9: PAPELERA E IMPRESION ] >> "%log%"
net stop spooler >> "%log%" 2>&1
del /q /s /f "%systemroot%\system32\spool\PRINTERS\*.*" >> "%log%" 2>&1
net start spooler >> "%log%" 2>&1
powershell.exe -Command "Clear-RecycleBin -Force -ErrorAction SilentlyContinue" >> "%log%" 2>&1

:: 10. PRIVACIDAD E HISTORIAL RECIENTE
echo [+] 10/15: Limpiando historial reciente...
echo. >> "%log%"
echo [ SECCION 10: PRIVACIDAD ] >> "%log%"
del /f /q "%appdata%\Microsoft\Windows\Recent\*.*" >> "%log%" 2>&1

:: 11. REPARACIÓN DE INFRAESTRUCTURA (WMI)
echo [+] 11/15: Reparando repositorio WMI y contadores de rendimiento...
echo. >> "%log%"
echo [ SECCION 11: REPARACION WMI ] >> "%log%"
winmgmt /salvagerepository >> "%log%" 2>&1
lodctr /r >> "%log%" 2>&1

:: 12. OPTIMIZACIÓN DE DRIVERS
echo [+] 12/15: Analizando DriverStore...
echo. >> "%log%"
echo [ SECCION 12: ANALISIS DRIVERS ] >> "%log%"
pnputil /enum-drivers >> "%log%" 2>&1

:: 13. OPTIMIZACIÓN DE UNIDADES (TRIM/DEFRAG)
echo [+] 13/15: Optimizando unidades de almacenamiento...
echo. >> "%log%"
echo [ SECCION 13: DESFRAGMENTAR Y TRIM ] >> "%log%"
defrag C: /O >> "%log%" 2>&1

:: SECCIONES OPCIONALES
echo.
echo =================================================
echo            OPCIONES MANUALES (S/N)
echo =================================================
choice /t 5 /d n /m "[?] Quieres limpiar la cache de Edge y Chrome?"
if %errorlevel%==1 (
    echo. >> "%log%"
    echo [ SECCION OPCIONAL: CACHE NAVEGADORES ] >> "%log%"
    taskkill /F /IM "msedge.exe" /T >nul 2>&1 & taskkill /F /IM "chrome.exe" /T >nul 2>&1
    del /q /s /f "%LocalAppData%\Microsoft\Edge\User Data\Default\Cache\*.*" >> "%log%" 2>&1
    del /q /s /f "%LocalAppData%\Google\Chrome\User Data\Default\Cache\*.*" >> "%log%" 2>&1
)

echo.
echo [INFO] Esto borrara informacion de errores del sistema (pantallazos azules).
choice /t 5 /d n /m "[?] Quieres borrar LOGS, Minidumps y reportes de error?"
set "optLogs=%errorlevel%"
if %optLogs%==1 (
    echo. >> "%log%"
    echo [ SECCION OPCIONAL: BORRADO DE LOGS, DUMPS Y WER ] >> "%log%"
    echo Guardando dumps antes de eliminarlos... >> "%log%"
    if exist "%systemroot%\Minidump\*.*" (
        mkdir "%subcarpeta%\Backup_Dumps_%dt%" >nul 2>&1
        copy "%systemroot%\Minidump\*.*" "%subcarpeta%\Backup_Dumps_%dt%\" >> "%log%" 2>&1
    )
    for /f "tokens=*" %%a in ('wevtutil.exe el') do (wevtutil.exe cl "%%a") >> "%log%" 2>&1
    del /f /s /q "%systemroot%\Minidump\*.*" >> "%log%" 2>&1
    del /f /q "%systemroot%\MEMORY.DMP" >> "%log%" 2>&1
    del /f /s /q "%ProgramData%\Microsoft\Windows\WER\*.*" >> "%log%" 2>&1
)

choice /t 5 /d n /m "[?] Quieres restablecer el FIREWALL a fabrica?"
if %errorlevel%==1 (
    echo. >> "%log%"
    echo [ SECCION OPCIONAL: FIREWALL RESET ] >> "%log%"
    netsh advfirewall reset >> "%log%" 2>&1
)

choice /t 5 /d n /m "[?] Quieres restablecer los PLANES DE ENERGIA?"
if %errorlevel%==1 (
    echo. >> "%log%"
    echo [ SECCION OPCIONAL: PLANES ENERGIA ] >> "%log%"
    powercfg -restoredefaultschemes >> "%log%" 2>&1
)

:: 14. PROGRAMAR REPARACIÓN DE DISCO
echo.
echo [+] 14/15: Programando chkdsk...
echo. >> "%log%"
echo [ SECCION 14: CHKDSK PROGRAMADO ] >> "%log%"
echo S | chkdsk C: /f >> "%log%" 2>&1

:: 15. RESUMEN FINAL Y CIERRE
echo [+] 15/15: Generando resumen de fallos detectados...
echo. >> "%log%"
echo ================================================= >> "%log%"
echo    RESUMEN DE POSIBLES ERRORES ENCONTRADOS >> "%log%"
echo ================================================= >> "%log%"
findstr /i "error failed corrupt denegado" "%log%" >> "%log%"
echo REPARACION FINALIZADA CON EXITO >> "%log%"

echo.
echo [+] PROCESO TERMINADO.
echo [!] IMPORTANTE: Reinicia tu PC para completar la reparacion.
start notepad "%log%"
pause
