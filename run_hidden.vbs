' run_hidden.vbs <exe> <script> <logfile>
'
' Launches a command in a FULLY hidden console (window style 0) and redirects
' stdout/stderr into <logfile>. Used by 启动Minihunt.bat so the long-running
' web service does not leave a console window on the taskbar.
'
' Run it with wscript.exe (a GUI host) rather than cscript.exe, otherwise the
' cscript console itself flashes a window.

Option Explicit

Dim sh, cmd
Set sh = CreateObject("WScript.Shell")

cmd = "cmd /c " & WScript.Arguments(0) & " " & WScript.Arguments(1) _
    & " > " & WScript.Arguments(2) & " 2>&1"

' 0 = hidden window, False = do not wait
sh.Run cmd, 0, False
