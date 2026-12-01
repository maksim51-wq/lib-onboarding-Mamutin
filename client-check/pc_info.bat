@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

set "REPORT=%~dp0pc_report.txt"
set "APPS_LIST=%TEMP%\apps_list.txt"

echo Старт скрипта...
pause

echo Шаг 1: инициализация отчёта
>"%REPORT%" echo «Диагностика компьютера»
>>"%REPORT%" echo.
call :log "«Операционная система»"
pause

echo Шаг 2: ОС
set "os_caption="
set "os_version="
for /f "tokens=1,2 delims==" %%A in ('wmic os get Caption,Version /format:list 2^>nul ^| findstr "="') do (
    if /i "%%A"=="Caption" set "os_caption=%%B"
    if /i "%%A"=="Version" set "os_version=%%B"
)
if not defined os_caption (
    call :log "  Не удалось получить сведения об ОС."
) else (
    call :log "  !os_caption! (версия !os_version!)"
)
>>"%REPORT%" echo.
pause

echo Шаг 3: процессор
set "cpu_name="
for /f "tokens=1,2 delims==" %%A in ('wmic cpu get name /format:list 2^>nul ^| findstr "="') do (
    if /i "%%A"=="Name" set "cpu_name=%%B"
)
if not defined cpu_name (
    call :log "  Не удалось получить сведения о процессоре."
) else (
    call :log "  !cpu_name!"
)
>>"%REPORT%" echo.
pause

echo Шаг 4: память
set "total_mem="
set "free_mem="
for /f "tokens=1,2 delims==" %%A in ('wmic OS get TotalVisibleMemorySize /format:list 2^>nul ^| findstr "="') do (
    if not "%%B"=="" set /a total_mem=%%B/1048576
)
for /f "tokens=1,2 delims==" %%A in ('wmic OS get FreePhysicalMemory /format:list 2^>nul ^| findstr "="') do (
    if not "%%B"=="" set /a free_mem=%%B/1048576
)
if not defined total_mem (
    call :log "  Не удалось получить объём оперативной памяти."
) else (
    call :log "  Всего памяти: !total_mem! ГБ"
    call :log "  Свободно памяти: !free_mem! ГБ"
)
>>"%REPORT%" echo.
pause

echo Шаг 5: диск C
set "total_disk="
set "free_disk="
for /f %%A in ('powershell -NoProfile -Command "[math]::Floor((Get-PSDrive C).Used/1GB)" 2^>nul') do set "total_disk=%%A"
for /f %%A in ('powershell -NoProfile -Command "[math]::Floor((Get-PSDrive C).Free/1GB)" 2^>nul') do set "free_disk=%%A"
if not defined total_disk (
    call :log "  Не удалось получить сведения о диске C."
) else (
    call :log "  Общий размер: !total_disk! ГБ"
    call :log "  Свободно: !free_disk! ГБ"
)
>>"%REPORT%" echo.
pause

echo Шаг 6: список программ
call :log "«Установленные программы»"
call :log "Идёт поиск программ, это может занять несколько минут..."

>"%APPS_LIST%" (
    for /f "tokens=2* delims= " %%A in ('reg query "HKLM\Software\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName 2^>nul ^| findstr /i "DisplayName"') do (
        echo %%B
    )
    for /f "tokens=2* delims= " %%A in ('reg query "HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall" /s /v DisplayName 2^>nul ^| findstr /i "DisplayName"') do (
        echo %%B
    )
)
sort "%APPS_LIST%" /O "%APPS_LIST%" >nul
powershell -NoProfile -Command "Get-Content '%APPS_LIST%' | Sort-Object -Unique | Set-Content '%APPS_LIST%'"
>>"%REPORT%" type "%APPS_LIST%"
>>"%REPORT%" echo.
pause

echo Шаг 7: проверка базового ПО
call :log "«Проверка базового набора ПО»"

call :check_present "Офисный пакет" "Office LibreOffice OpenOffice МойОфис"
call :check_present "Браузер" "Chrome Firefox Edge Яндекс"
call :check_present "Программа для чтения PDF" "Acrobat Foxit SumatraPDF"
call :check_present "Архиватор" "7-Zip WinRAR WinZip"
call :check_present "Антивирус" "Defender Kaspersky ESET Dr.Web"
>>"%REPORT%" echo.
pause

echo Шаг 8: проверка излишнего ПО
call :log "«Проверка излишнего ПО»"

call :check_excess "Игровое ПО и игровые платформы" "Steam Epic Games GOG Origin Ubisoft Connect Battle.net Riot game gaming"
call :check_excess "Торрент-клиенты и файлообменники" "torrent uTorrent BitTorrent qBittorrent Vuze"
call :check_excess "Мессенджеры личного общения" "Discord Telegram WhatsApp Viber Skype"
call :check_excess "Развлечения и оформление" "Wallpaper Engine OBS Soundpad VLC MediaPlayer"
pause

echo Шаг 9: финальные оговорки
>>"%REPORT%" echo.
>>"%REPORT%" echo ВАЖНО: вывод скрипта является рекомендацией к проверке, а не указанием к удалению.
>>"%REPORT%" echo Часть программ может быть установлена по согласованию с руководством или использоваться для специфических задач.
>>"%REPORT%" echo Решение принимает человек, скрипт только сужает область для просмотра.
>>"%REPORT%" echo.

call :log "Отчёт сохранён: %REPORT%"
echo.
echo Скрипт завершён. Нажмите любую клавишу...
pause >nul
exit /b

:log
set "msg=%~1"
if not defined msg (
    echo.
    >>"%REPORT%" echo.
) else (
    echo %msg%
    >>"%REPORT%" echo %msg%
)
exit /b

:check_present
setlocal enabledelayedexpansion
set "cat=%~1"
set "keywords=%~2"
set "found="
for %%K in (%keywords%) do (
    for /f "usebackq delims=" %%L in (`findstr /i /c:"%%K" "%APPS_LIST%" 2^>nul`) do (
        if not defined found set "found=%%L"
    )
)
if defined found (
    call :log "  [OK] !cat!: !found!"
) else (
    call :rec_missing "!cat!"
)
endlocal
exit /b

:rec_missing
setlocal
set "cat=%~1"
if /i "!cat!"=="Офисный пакет" set "rec=Не обнаружен офисный пакет. Рекомендуется установить Microsoft Office, LibreOffice или МойОфис."
if /i "!cat!"=="Браузер" set "rec=Не обнаружен браузер. Рекомендуется установить Google Chrome или Firefox."
if /i "!cat!"=="Программа для чтения PDF" set "rec=Не обнаружена программа для чтения PDF. Рекомендуется установить Adobe Acrobat Reader или Foxit Reader."
if /i "!cat!"=="Архиватор" set "rec=Не обнаружен архиватор. Для работы с вложениями в почте рекомендуется установить 7-Zip или WinRAR."
if /i "!cat!"=="Антивирус" set "rec=Не обнаружен антивирус. Рекомендуется установить корпоративный антивирус (Kaspersky, ESET, Dr.Web)."
call :log "  [!cat!] !rec!"
endlocal
exit /b

:check_excess
setlocal enabledelayedexpansion
set "group=%~1"
set "keywords=%~2"
call :log "  Группа: !group!"
set "any="
for %%K in (%keywords%) do (
    for /f "usebackq delims=" %%L in (`findstr /i /c:"%%K" "%APPS_LIST%" 2^>nul`) do (
        call :log "    - %%L"
        set "any=1"
    )
)
if not defined any call :log "    ничего не найдено — проверка выполнена."
endlocal
exit /b
