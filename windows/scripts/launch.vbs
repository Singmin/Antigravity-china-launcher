Option Explicit

Dim shell, fileSystem, powershellExe, scriptPath, launchCommand

Set shell = CreateObject("WScript.Shell")
Set fileSystem = CreateObject("Scripting.FileSystemObject")

powershellExe = shell.ExpandEnvironmentStrings("%WINDIR%") & "\System32\WindowsPowerShell\v1.0\powershell.exe"
scriptPath = fileSystem.BuildPath(fileSystem.GetParentFolderName(WScript.ScriptFullName), "launch.ps1")

If Not fileSystem.FileExists(scriptPath) Then
  MsgBox "Launcher script not found: " & scriptPath, vbCritical, "Antigravity China Launcher"
  WScript.Quit 2
End If

launchCommand = Chr(34) & powershellExe & Chr(34) & _
  " -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File " & _
  Chr(34) & scriptPath & Chr(34)

shell.Run launchCommand, 0, False

Set fileSystem = Nothing
Set shell = Nothing
