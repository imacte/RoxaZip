@echo off

IF "%~1" == "-no-init" (
  shift
) else (
  set ROOT=%cd%\7zip
  set OUTDIR=%APPVEYOR_BUILD_FOLDER%\bin-%VC%-%PLATFORM%
  set ERRFILE=%APPVEYOR_BUILD_FOLDER%\bin-%VC%-%PLATFORM%.log
  set LFLAGS=/SUBSYSTEM:WINDOWS,%SUBSYS%
  IF "%ZIP7_DARKMODE%" == "" set ZIP7_DARKMODE=1
  set > %APPVEYOR_BUILD_FOLDER%\env-%VC%-%PLATFORM%.txt
)
set BUILD_EXTR=0
IF "%~1" == "-with-sfx-setup" (
  set BUILD_EXTR=1
  shift
)
IF "%~1" == "-all" (
  set BUILD_EXTR=2
  shift
)
set BUILD_TYPE=%~1
if "%SUBSYS%" == "" (
  echo ERROR: Variable SUBSYS is not set.
  exit /b 1
)
if "%STOP_ON_ERROR%" == "" (
  set STOP_ON_ERROR=0
)
echo ** Build %PLATFORM% to %OUTDIR% ...
IF not exist %OUTDIR% mkdir %OUTDIR%

set ERR_COUNT=0

call :build Bundles\Format7zExtract     RoxaZipXA.dll                           || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build Bundles\Format7z            RoxaZipA.dll                            || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build Bundles\Format7zF           RoxaZip.dll                             || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build UI\FileManager              RoxaZipFM.exe                           || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build UI\GUI                      RoxaZipG.exe                            || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build UI\Explorer                 RoxaZipShell.dll                          || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build Bundles\SFXWin              RoxaZip.sfx                             || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build Bundles\Codec_brotli        brotli.dll                         || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build Bundles\Codec_lizard        lizard.dll                         || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build Bundles\Codec_lz4           lz4.dll                            || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build Bundles\Codec_lz5           lz5.dll                            || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build Bundles\Codec_zstd          zstd.dll                           || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build Bundles\Codec_flzma2        flzma2.dll                         || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build ..\..\C\Util\7zipInstall    7zipInstall.exe    Install.exe     || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build ..\..\C\Util\7zipUninstall  7zipUninstall.exe  Uninstall.exe   || (IF %STOP_ON_ERROR% NEQ 0 goto ende)

IF %BUILD_EXTR% GEQ 2 (
  call :build Bundles\Format7zR         RoxaZipRA.dll                      || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
  call :build UI\Far                    7-ZipFar.dll                       || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
  call :build Bundles\Fm                RoxaZipFM.exe    RoxaZipFMa.exe    || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
)

IF %BUILD_EXTR% GEQ 1 (
  del /s /q %ROOT%\Bundles\SFXSetup\%PLATFORM% > NUL:
  call :build Bundles\SFXSetup          RoxaZipS.sfx                            || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
  set MY_DYNAMIC_LINK=1
  set LFLAGS=%LFLAGS% /LTCG /NODEFAULTLIB:libucrt.lib ucrt.lib
  del /s /q %ROOT%\Bundles\SFXSetup\%PLATFORM% > NUL:
  call :build Bundles\SFXSetup          RoxaZipS.sfx            RoxaZipSD.sfx        || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
  set "MY_DYNAMIC_LINK="
)

set LFLAGS=/SUBSYSTEM:CONSOLE,%SUBSYS%

call :build UI\Console                  RoxaZip.exe                             || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build Bundles\SFXCon              RoxaZipCon.sfx                          || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build Bundles\Alone               RoxaZipA.exe                            || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
call :build Bundles\Alone2              RoxaZipZ.exe                            || (IF %STOP_ON_ERROR% NEQ 0 goto ende)

IF %BUILD_EXTR% GEQ 2 (
  call :build UI\Client7z               7zcl.exe                           || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
  call :build Bundles\Alone7z           RoxaZipR.exe                       || (IF %STOP_ON_ERROR% NEQ 0 goto ende)
)

:ende
cd %ROOT%\..
if %ERR_COUNT% NEQ 0 (
  echo !! ERROR: Build fails with %ERR_COUNT% errors. 
  exit /b 1
)
echo ** Build is OK.
exit /b 0

@rem build function ...
:build
set out=%~3
if "%out%" == "" set out=%~2
IF "%BUILD_TYPE%" == "clean" (
  echo   == Clean %out% ^(%~1^) ==
  del /s /q %ROOT%\%~1\%PLATFORM% > NUL:
  goto :eof
)
cd %ROOT%\%~1
echo   == Build %out% ^(%~1^) ==
nmake /NOLOGO %OPTS%
IF %errorlevel% NEQ 0 (
  echo   !! ERROR: Build %out% ^(%~1^) fails with error code: %errorlevel%.
  IF not "%ERRFILE%" == "" (echo "Error @ %out%" >> "%ERRFILE%")
  set /A ERR_COUNT=ERR_COUNT+1
  exit /b 1
)
copy %PLATFORM%\%~2 %OUTDIR%\%out%
IF %errorlevel% NEQ 0 (
  set /A ERR_COUNT=ERR_COUNT+1
  exit /b 1
)
goto :eof
