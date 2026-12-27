@echo off
setlocal
if not defined VIVADO_BIN set "VIVADO_BIN=C:\Vivado\2025.1\Vivado\bin"
pushd "%~dp0"
if not exist build mkdir build
call "%VIVADO_BIN%\vivado.bat" -mode batch -source project.tcl -log build/project.log -journal build/project.jou
set "STATUS=%ERRORLEVEL%"
popd
exit /b %STATUS%
