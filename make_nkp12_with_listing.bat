nasm -o default.xbe xboxapp.asm -l list_nkp12.txt
xbedump default.xbe -habibi
del default.xbe
rename out.xbe default.xbe
pause
