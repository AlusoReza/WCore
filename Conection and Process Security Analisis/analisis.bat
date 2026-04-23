@echo off
:: Establece codificación UTF-8
chcp 65001 >nul
title ANALISIS DE SEGURIDAD Y PROCESOS EN WINDOWS
setlocal enabledelayedexpansion

:: 1. CONFIGURACIÓN DE CARPETA Y FECHA
cd /d "%~dp0"
set "carpeta=Analisis_Seguridad"
if not exist "%carpeta%" mkdir "%carpeta%"

:: Usamos PowerShell para obtener una fecha limpia para el nombre del archivo
for /f "tokens=*" %%a in ('powershell -Command "Get-Date -Format 'yyyyMMdd_HHmm'"') do set "dt=%%a"
set "archivo=%carpeta%\Reporte_%dt%.txt"

:: 2. CABECERA
echo [+] Iniciando analisis profundo...
echo ================================================= > "%archivo%"
echo   REPORTE INTEGRAL DE SEGURIDAD - %DATE% %TIME% >> "%archivo%"
echo ================================================= >> "%archivo%"

:: 3. ANALISIS DE USUARIOS
echo [+] Analizando cuentas de usuario...
echo [ USUARIOS DEL SISTEMA ] >> "%archivo%"
net user >> "%archivo%"
echo. >> "%archivo%"

:: 4. ANALISIS DE RED
echo [+] Analizando conexiones de red...
echo [ CONEXIONES ACTIVAS Y PROCESOS ] >> "%archivo%"
netstat -abno >> "%archivo%"
echo. >> "%archivo%"

:: 5. ANALISIS DE PROCESOS Y SERVICIOS
echo [+] Analizando procesos y servicios...
echo [ LISTA DE SERVICIOS POR PROCESO ] >> "%archivo%"
tasklist /svc >> "%archivo%"
echo. >> "%archivo%"

:: 6. ANALISIS DE PERSISTENCIA
echo [+] Analizando tareas programadas...
echo [ TAREAS PROGRAMADAS ] >> "%archivo%"
schtasks /query /fo TABLE /nh >> "%archivo%"
echo. >> "%archivo%"

:: 7. EXCLUSIONES DE WINDOWS DEFENDER
echo [+] Buscando exclusiones en el antivirus...
echo. >> "%archivo%"
echo [ EXCLUSIONES DE ANTIVIRUS ] >> "%archivo%"
powershell -Command "Get-MpPreference | Select-Object -ExpandProperty ExclusionPath" >> "%archivo%" 2>&1

:: 8. ESCANEO RAPIDO DE WINDOWS DEFENDER
echo [+] Ejecutando escaneo rapido de Windows Defender...
echo [ RESULTADO WINDOWS DEFENDER ] >> "%archivo%"
"C:\Program Files\Windows Defender\MpCmdRun.exe" -Scan -ScanType 1 >> "%archivo%"

:: 9. VERIFICACIÓN DE RED Y DNS
echo [+] Analizando configuracion DNS...
echo [ CONFIGURACION IP / DNS ] >> "%archivo%"
ipconfig /all >> "%archivo%" 2>&1

:: 10. VERIFICACIÓN DEL ARCHIVO HOSTS
echo [+] Analizando archivo HOSTS...
echo. >> "%archivo%"
echo [ CONTENIDO ARCHIVO HOSTS ] >> "%archivo%"
type C:\Windows\System32\drivers\etc\hosts >> "%archivo%" 2>&1

:: 11. ESTADO DEL FIREWALL
echo [+] Verificando estado del Firewall...
echo. >> "%archivo%"
echo [ ESTADO DEL FIREWALL ] >> "%archivo%"
netsh advfirewall show allprofiles >> "%archivo%" 2>&1

:: 12. ANALISIS DE DRIVERS
echo [+] Analizando drivers cargados...
echo. >> "%archivo%"
echo [ DRIVERS DEL SISTEMA ] >> "%archivo%"
driverquery /v >> "%archivo%" 2>&1

:: 13. INTEGRIDAD DE CERTIFICADOS (TECNICA ANTI-CRASH)
echo [+] Verificando almacen de certificados raiz...
echo. >> "%archivo%"
echo [ CERTIFICADOS RAIZ DEL SISTEMA ] >> "%archivo%"

:: PowerShell escribe en un archivo temporal totalmente independiente
powershell -Command "Get-ChildItem -Path Cert:\LocalMachine\Root | Select-Object Subject, Thumbprint | Format-Table -AutoSize | Out-File -FilePath '%carpeta%\temp_cert.txt' -Encoding utf8"

:: Esperamos a que el proceso de PowerShell muera del todo y libere la RAM
timeout /t 3 /nobreak >nul

:: Batch lee el archivo temporal y lo añade al reporte (esto es ultra estable)
if exist "%carpeta%\temp_cert.txt" (
    type "%carpeta%\temp_cert.txt" >> "%archivo%"
    del "%carpeta%\temp_cert.txt"
) else (
    echo [!] No se pudo generar la lista de certificados >> "%archivo%"
)

:: Otro pequeño respiro antes de entrar a Sigcheck/Autoruns
timeout /t 1 /nobreak >nul

:::: 14. SIGCHECK (VERSION ANTI-CIERRE)
::if exist "sigcheck64.exe" (
::    echo [+] Analizando firmas (Paso aislado)...
::    echo. >> "%archivo%"
::    echo [ ANALISIS DE FIRMAS DIGITALES ] >> "%archivo%"
::    
::    :: Ejecutamos en una instancia separada. Si esta "peta", no arrastra al script.
::    cmd /c "sigcheck64.exe -accepteula -u -e c:\windows\system32" >> "%archivo%" 2>&1
::    
::    if %ERRORLEVEL% NEQ 0 echo [!] Sigcheck devolvio un error o fue bloqueado. >> "%archivo%"
::    echo. >> "%archivo%"
::)

:: 15. AUTORUNS (FILTRO ANTINUL REFORZADO)
if exist "autorunsc64.exe" (
    echo [+] Analizando persistencia con Autoruns...
    echo. >> "%archivo%"
    echo [ ANALISIS DE PERSISTENCIA - AUTORUNS ] >> "%archivo%"
    
    :: 1. Generamos el archivo con Autoruns
    autorunsc64.exe -accepteula -a * -m -c -vt > "%carpeta%\temp_aut.txt" 2>&1
    
    :: 2. IMPORTANTE: PowerShell lee el temporal sucio y lo añade al reporte limpio en UTF8
    powershell -Command "Get-Content '%carpeta%\temp_aut.txt' | Out-File -FilePath '%archivo%' -Append -Encoding utf8"
    
    del "%carpeta%\temp_aut.txt"
)

:: 16. INTEGRIDAD SFC (FILTRO ANTINUL REFORZADO)
echo [+] Verificando integridad SFC (Lento)...
echo. >> "%archivo%"
echo [ VERIFICACION SFC ] >> "%archivo%"

:: 1. Generamos el archivo con SFC
sfc /verifyonly > "%carpeta%\temp_sfc.txt" 2>&1

:: 2. PowerShell limpia la salida de SFC y la añade al reporte
powershell -Command "Get-Content '%carpeta%\temp_sfc.txt' | Out-File -FilePath '%archivo%' -Append -Encoding utf8"

del "%carpeta%\temp_sfc.txt"



echo. >> "%archivo%"
echo ================================================= >> "%archivo%"
echo   FIN DEL REPORTE EXPERTO >> "%archivo%"
echo ================================================= >> "%archivo%"

echo.
echo ¡ANALISIS COMPLETADO!
start notepad "%archivo%"
pause
