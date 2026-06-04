;------------------------------------------------------------------------------
;-- NAME                            : Prefer__build.ahk
;-- CREATOR                         : Yasuyuki Takahashi
;-- DATE MODIFIED                   : 2025-10-13 09:32:14
;-- DEPENDS ON                      : none
;-- SUPPORTED AUTOHOTKEY VERSION    : Version 2.x
;------------------------------------------------------------------------------

#Requires AutoHotkey v2.0
#SingleInstance Force

appName := "Prefer21"
scriptPath := A_ScriptDir "\get_resolve_preference_021.ahk"
iconPath := A_ScriptDir "\Prefer_ICON.ico"
outputPath := A_ScriptDir "\" appName ".exe"
basePath := "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe"
compilerPath := "C:\Program Files\AutoHotkey\Compiler\Ahk2Exe.exe"

; コンパイルコマンド
RunWait Format('"{1}" /in "{2}" /out "{3}" /base "{4}" /icon "{5}"', 
    compilerPath, scriptPath, outputPath, basePath, iconPath)

;------------------------------------------------------------------------------
; -- END
;------------------------------------------------------------------------------