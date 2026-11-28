@echo off
chcp 65001 >nul
cd /d "%~dp0"
set DM=/opt/dmdbms/bin
if exist "D:\¥Ô√Œ\ruanjian\bin\dmfldr.exe" set DM=D:\¥Ô√Œ\ruanjian\bin
for %%T in (store product sales return purchase) do (
  echo LOAD %%T
  "%DM%\dmfldr.exe" SYSDBA/<YOUR_PASSWORD>@localhost:5236 control="sql\fldr\%%T.ctl" log="logs\%%T.log" badfile="logs\%%T.bad"
)
pause
