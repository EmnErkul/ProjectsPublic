@echo off
setlocal
if not defined VIVADO_BIN set "VIVADO_BIN=C:\Vivado\2025.1\Vivado\bin"
pushd "%~dp0"
if not exist build\sim mkdir build\sim
cd build\sim
type nul > simulation.log
call "%VIVADO_BIN%\xvhdl.bat" --2008 ..\..\rtl\pn16.vhd ..\..\rtl\acf_scan.vhd ..\..\rtl\pynq_top.vhd ..\..\tb\tb_pn16.vhd
if errorlevel 1 goto fail
findstr /C:"ERROR:" xvhdl.log >nul && goto fail
call "%VIVADO_BIN%\xelab.bat" work.tb_pn16 -s test_pn
if errorlevel 1 goto fail
findstr /C:"ERROR:" xelab.log >nul && goto fail
call "%VIVADO_BIN%\xsim.bat" test_pn -runall -log simulation.log
if errorlevel 1 goto fail
findstr /C:"PN16_SIM_PASS" simulation.log >nul || goto fail
findstr /C:"PASS" simulation.log > ..\..\results\simulation.txt
popd
exit /b 0
:fail
popd
exit /b 1
