; LibreWolf WinUpdater - https://librewolf.dev/librewolf/winupdater
;@Ahk2Exe-SetFileVersion 1.21.2
;@Ahk2Exe-SetProductVersion 1.21.2

;@Ahk2Exe-Base Unicode 32*
;@Ahk2Exe-SetCompanyName LibreWolf Community
;@Ahk2Exe-SetCopyright ltguillaume
;@Ahk2Exe-SetDescription LibreWolf WinUpdater
;@Ahk2Exe-SetMainIcon LibreWolf-WinUpdater.ico
;@Ahk2Exe-AddResource LibreWolf-WinUpdaterBlue.ico, 160
;@Ahk2Exe-SetOrigFilename LibreWolf-WinUpdater.exe
;@Ahk2Exe-SetProductName LibreWolf WinUpdater
;@Ahk2Exe-PostExec ResourceHacker.exe -open "%A_WorkFileName%" -save "%A_WorkFileName%" -action delete -mask ICONGROUP`,206`, ,,,,1
;@Ahk2Exe-PostExec ResourceHacker.exe -open "%A_WorkFileName%" -save "%A_WorkFileName%" -action delete -mask ICONGROUP`,207`, ,,,,1
;@Ahk2Exe-PostExec ResourceHacker.exe -open "%A_WorkFileName%" -save "%A_WorkFileName%" -action delete -mask ICONGROUP`,208`, ,,,,1
;@Ahk2Exe-UpdateManifest 0, WinUpdater

#NoEnv
#SingleInstance, Off

Global Args       := ""
, Browser         := "LibreWolf"
, BrowserExe      := "librewolf.exe"
, BrowserPortable := "LibreWolf\" BrowserExe
, ConnectCheckUrl := "https://codeberg.org/api/v1/version"
, ReleaseApiUrl   := "https://codeberg.org/api/v1/repos/librewolf/bsys6/releases/latest"
, UpdaterApiUrl   := "https://codeberg.org/api/v1/repos/librewolf/winupdater/releases/latest"
, SetupParams     := "/D={}"
, TaskCreateFile  := "ScheduledTask-Create.ps1"
, TaskRemoveFile  := "ScheduledTask-Remove.ps1"
, UpdaterFile     := Browser "-WinUpdater.exe"
, PortableExe     := Browser "-Portable.exe"
, IsPortable      := FileExist(A_ScriptDir "\" PortableExe)
, RunningPortable := A_Args[1] = "/Portable"
, Scheduled       := A_Args[1] = "/Scheduled"
, SettingTask     := A_Args[1] = "/CreateTask" Or A_Args[1] = "/RemoveTask"
, ChangesMade     := False
, Done            := False
, IniFile, Path, Folder, ProgramW6432, WorkDir, ExtractDir, Build, IgnoreCrlErrors, NoSigChecks, UpdateSelf, Task, CurrentDomain, CurrentUpdaterVersion
, ReleaseInfo, CurrentVersion, NewVersion, SetupFile, GuiHwnd, LogField, ProgField, VerField, TaskSetField, UpdateButton, Reinstalling, ShutdownBlocked, Died

; Strings
Global _Updater       := Browser " WinUpdater"
, _Title              := _Updater " {}"
, _Show               := "Show"
, _PortableHelp       := "Portable Help"
, _UpdaterHelp        := "WinUpdater Help"
, _Settings           := "Settings"
, _Exit               := "Exit"
, _IsRunningError     := _Updater " is already running."
, _IsElevated         := "To set up scheduled tasks properly, please do not run WinUpdater as administrator."
, _NoDefaultBrowser   := "Could not open your default browser."
, _SelfUpdating       := "Downloading new WinUpdater version..."
, _NoConnectionError  := "Could not connect to " SubStr(ConnectCheckUrl, 1, InStr(ConnectCheckUrl, "/",,, 3) - 1) "."
, _Checking           := "Checking for new version..."
, _SetTask            := "Schedule a task for automatic update checks while`nuser {} is logged on."
, _SettingTask        := (A_Args[1] = "/CreateTask" ? "Creating" : "Removing") " scheduled task..."
, _NoTaskScript       := "The script file {} does not exist."
, _Done               := " Done."
, _Failed             := " Failed."
, _GetPathError       := "Could not find the browser path.`nBrowse to {} in the following dialog."
, _SelectFileTitle    := _Title " - Select " BrowserExe "..."
, _Delayed            := "Update check delayed for {} seconds..."
, _WritePermError     := "Could not write to {}. Please check the current user account's write permissions for this folder."
, _CopyError          := "Could not copy {}"
, _32BitLW            := "LibreWolf does not provide a 32-bit build anymore."
, _32BitOS            := "Consider using a 64-bit Windows installation if possible, or switch to Firefox 32-bit."
, _SwitchTo64         := "Click Yes to switch to the 64-bit build or No to quit."
, _GetBuildError      := "Could not determine the build type of " Browser "."
, _GetVersionError    := "Could not determine the current version of`n{}"
, _CrlError           := "The server certificate revocation check for {} has failed. Right-click on WinUpdater's tray icon, then ""WinUpdater Help"" for more info.`nContinue anyway?"
, _DownloadJsonError  := "Could not download the {Task} releases file."
, _JsonVersionError   := "Could not get version info from the {Task} releases file."
, _FindUrlError       := "Could not find the URL to download {Task}."
, _Downloading        := "Downloading new version..."
, _DownloadSelfError  := "Could not download the new WinUpdater version."
, _DownloadSetupError := "Could not download the setup file."
, _Downloaded         := "New version downloaded."
, _CheckingHash       := "Checking file integrity..."
, _FindSumsUrlError   := "Could not find the URL to the checksum file."
, _FindChecksumError  := "Could not find the checksum for the downloaded file."
, _ChecksumMatchError := "The file checksum for {} did not match, so it's possible the download failed."
, _SignatureError     := "Could not verify that {} was correctly signed.`n`n1. Only click Yes to continue if this warning was expected.`n2. Make sure PowerShell has internet access to check the certificate. If so, the file may have been tampered with.`n3. Click No and try again by restarting WinUpdater.`n4. Check for known issues on the project website."
, _SignatureErrorExit := "Signature verification for {} has failed."
, _ChangesMade        := "However, new files were written to the target folder!"
, _NoChangesMade      := "No changes were made to your " Browser " folder."
, _Extracting         := "Extracting portable version..."
, _StartUpdate        := "  &Start update  "
, _Installing         := "Installing new version..."
, _UpdateError        := "Error while updating{}."
, _SilentUpdateError  := "Silent update did not complete.`nDo you want to run the interactive installer?"
, _NewVersionFound    := "New version available.`nClose " Browser " to continue..."
, _NoNewVersion       := "No new version."
, _Reinstall          := "<a>Reinstall</a> if issues occur."
, _ExtractionError    := "Could not extract the {Task} archive.`nMake sure " Browser " is not running and restart the updater."
, _MoveToTargetError  := "Could not move the following file into the target folder:`n{}"
, _IsUpdating         := "Update in progress..."
, _IsUpdated          := Browser " has been updated."
, _To                 := "to"
, _GoToWebsite        := "<a>Restart WinUpdater</a> or visit the <a>project page</a> for help."

CheckSettings()
Init()
If (Scheduled)
	Delay()
CheckArgs()
CheckPaths()
GetCurrentVersion()
If (ThisUpdaterRunning())
	Die(_IsRunningError,, !Scheduled)	; Show only if not scheduled
Unelevate()
CheckWriteAccess()
If (SettingTask Or !A_Args.Length())	; No arguments: when not running as portable or as a scheduled task
	GuiShow()
If (SettingTask)
	TaskSet()
If (UpdateSelf And A_IsCompiled)
	SelfUpdate()
SwitchTo64()
If (GetNewVersion())
	GetUpdate()
Exit()

CheckSettings() {
	SplitPath, A_ScriptFullPath,,,, BaseName
	IniFile := A_ScriptDir "\" BaseName ".ini"
	IniRead, IgnoreCrlErrors, %IniFile%, Settings, IgnoreCrlErrors, 0
	IniRead, NoSigChecks, %IniFile%, Settings, NoSigChecks, 0	; Using "False" in .ini causes If (NoSigChecks) to be True
	IniRead, UpdateSelf, %IniFile%, Settings, UpdateSelf, 1	; Using "False" in .ini causes If (UpdateSelf) to be True
	IniRead, WorkDir, %IniFile%, Settings, WorkDir, %A_Temp%
	IniWrite, %IgnoreCrlErrors%, %IniFile%, Settings, IgnoreCrlErrors
	IniWrite, %NoSigChecks%, %IniFile%, Settings, NoSigChecks
	IniWrite, %UpdateSelf%, %IniFile%, Settings, UpdateSelf
}

Init() {
	FileGetVersion, CurrentUpdaterVersion, %A_ScriptFullPath%
	CurrentUpdaterVersion := RegExReplace(CurrentUpdaterVersion, "(\.0)+$")
	_Title := StrReplace(_Title, "{}", CurrentUpdaterVersion)
	EnvGet, ProgramW6432, ProgramW6432
	If (ProgramW6432 = "")
		ProgramW6432 := "?"
	Menu, Tray, Tip, %_Title%
	Menu, Tray, NoStandard
	Menu, Tray, Add, %_Show%, Action
	Menu, Tray, Add, %_PortableHelp%, Action
	Menu, Tray, Add, %_UpdaterHelp%, Action
	Menu, Tray, Add, %_Settings%, Action
	Menu, Tray, Add, %_Exit%, Action
	Menu, Tray, Default, %_Show%

	; Set up GUI
	Gui, +HwndGuiHwnd -MaximizeBox
	Gui, Color, 23222B
	Gui, Add, Picture, x12 y10 w64 h64 Icon2, %A_ScriptFullPath%
	Gui, Font, c00ACFF s22 w700, Segoe UI
	Gui, Add, Text, x85 y4 BackgroundTrans, %Browser%
	Gui, Font, cFFFFFF s9 w700
	Gui, Add, Text, vVerField x86 y42 w222 BackgroundTrans
	Gui, Font, w400
	Gui, Add, Progress, vProgField w217 h20 c00ACFF, 10
	Gui, Add, Link, gReinstall vLogField w222
	Gui, Margin,, 15
	Gui, Show, Hide, %_Title%

	If (A_IsCompiled)
		CheckSignature(A_ScriptFullPath)

	If (SettingTask Or !A_Args.Length()) {	; No arguments: when not running as portable or as a scheduled task
		If (SettingTask Or (!IsPortable And FileExist(A_ScriptDir "\" TaskCreateFile) And FileExist(A_ScriptDir "\" TaskRemoveFile))) {	; No scheduled tasks for portable version
			Gui, Add, CheckBox, vTaskSetField gTaskSet x15 y+10 w290 cBCBCBC Center Check3 -Tabstop, % StrReplace(_SetTask, "{}", A_UserName)
			TaskCheck()
		}
	}

	HotKey, IfWinActive, ahk_id %GuiHwnd%
	HotKey, F1, Help
}

Help() {
	Action("WinUpdater", False, False)
}

Action(ItemName, GuiEvent, LinkIndex) {
	; Tray items
	Switch ItemName
	{
		Case _Show:
			If (!WinExist("ahk_id " GuiHwnd))
				GuiShow()
			WinWait, ahk_id %GuiHwnd%
			WinActivate
			Return
		Case _Settings:
			Run, %IniFile%
			Return
		Case _Exit:
			If (Died Or Done)
				GuiClose()
			Else
				Gui, Show, AutoSize
			Return
		Default:
			; Links in error dialog
			If (LinkIndex = 1)
				Return Restart()
			If (LinkIndex = 2)
				ItemName := "WinUpdater"

			Url := "https://librewolf.dev/librewolf/" StrReplace(ItemName, " Help") "#readme"
			Try Run, %Url%
			Catch {
				RegRead, DefBrowser, HKCR, .html
				RegRead, DefBrowser, HKCR, %DefBrowser%\Shell\Open\Command
				Run, % StrReplace(DefBrowser, "%1", Url)
				If (ErrorLevel)
					MsgBox, 48, %_Title%, %_NoDefaultBrowser%
			}
	}
}

CheckArgs() {
	Args := ""
	For i, Arg in A_Args
	{
		If (InStr(Arg, A_Space))
			Arg := """" Arg """"
		Args .= " " Arg
	}
}

CheckPaths() {
	If (IsPortable)
		Path := A_ScriptDir "\" BrowserPortable
	Else {
		IniRead, Path, %IniFile%, Settings, Path, 0	; Need to use 0, because False would become a string
		If (!Path) {
			RegRead, Path, HKLM\SOFTWARE\Clients\StartMenuInternet\%Browser%\shell\open\command
			If (ErrorLevel Or !InStr(Path, BrowserExe))
				Path := ProgramW6432 "\" Browser "\" BrowserExe
		}
		Path := Trim(Path, """")	; FileExist chokes on double quotes
	}

	If (FileExist(Path ".wubak")) {
;MsgBox, Previous update may have been interrupted, restoring %BrowserExe%.wubak
		FileMove, %Path%.wubak, %Path%, 1
		If (ErrorLevel And !A_IsAdmin And !Portable)
			RunElevated()
	}

;MsgBox, Path = %Path%`nSetupParams = %SetupParams%
	Folder := StrReplace(Path, "\" BrowserExe)
	Menu, Tray, Tip, %_Title%`n%Folder%

	If (SubStr(WorkDir, 1, 1) = ".")
		WorkDir := A_ScriptDir . SubStr(WorkDir, 2)
	If (WorkDir <> "" And !FileExist(WorkDir))
		FileCreateDir, %WorkDir%
	If (WorkDir = "" Or !InStr(FileExist(WorkDir), "D"))
		WorkDir := A_Temp
	ExtractDir := WorkDir "\" Browser "-Extracted"
;MsgBox, %WorkDir% | %ExtractDir%
	SetWorkingDir, %WorkDir%

	CheckPath:
	If (!FileExist(Path)) {
		MsgBox, 48, %_Title%, % StrReplace(_GetPathError, "{}", BrowserExe)
		FileSelectFile, Path, 3, %Path%, %_SelectFileTitle%, %BrowserExe%
		If (ErrorLevel)
			ExitApp
		Else {
			IniWrite, %Path%, %IniFile%, Settings, Path
			Goto, CheckPath
		}
	}
}

Delay() {	; Add random delay if the request is on the hour (the old scheduled task config), which is flooding Codeberg
	FormatTime, Minute,, m
	If (Minute <> 0)
		Return
	Random, Delay, 0, 120

DelayStep:
	If (Delay < 1)
		Return
	Msg := StrReplace(_Delayed, "{}", Round(Delay))
	GuiControl,, LogField, %Msg%
	Menu, Tray, Tip, %_Title%`n%Msg%
	Sleep, 1000
	Delay--
	Goto, DelayStep
}

ThisUpdaterRunning() {
	CurrentProcess := DllCall("GetCurrentProcessId")
	Query := "Select ProcessId from Win32_Process where ProcessId!=" CurrentProcess " and ExecutablePath=""" StrReplace(A_ScriptFullPath, "\", "\\") """"	; ExecutablePath from elevated processes can only be read if A_IsAdmin

	Detect:
	For Process in ComObjGet("winmgmts:").ExecQuery(Query) {
		Sleep, 1000
		For Process in ComObjGet("winmgmts:").ExecQuery(Query)
			Return True
		Break
	}

	If (A_IsAdmin) {	; Make sure unelevated instances can know this instance is running
		IniWrite, 1, %IniFile%, Log, RunningAsAdmin
		OnExit("AdminExit")
		Return False
	}

	IniRead, RunningAsAdmin, %IniFile%, Log, RunningAsAdmin, 0
	If (RunningAsAdmin) {
		Query := "Select ProcessId from Win32_Process where ProcessId!=" CurrentProcess	; Detect elevated processes when unelevated
		Goto, Detect
	}
}

CheckWriteAccess() {
	If (!FileExist(A_ScriptDir "\" BrowserExe)) {
		FileAppend,, %IniFile%
		If (!ErrorLevel) {
			If (WorkDir <> A_Temp) {
				FileCreateDir, %ExtractDir%
				If (ErrorLevel)
					Die(_WritePermError, WorkDir)
			}
			Return
		}
	}

	AppData := A_AppData "\" Browser "\WinUpdater"

	If (IsPortable Or A_ScriptDir = AppData)
		Die(_WritePermError, A_ScriptDir)

	FileCreateDir, %AppData%
	If (ErrorLevel)
		Die(_WritePermError, AppData)

	Files := [ A_ScriptName, TaskCreateFile, TaskRemoveFile ]
	For Index, File in Files {
		If (!FileExist(AppData "\" File))
			FileCopy, %A_ScriptDir%\%File%, %AppData%
		If (ErrorLevel)
			Die(_CopyError, File " " _To "`n" AppData)
	}

	Run, %AppData%\%A_ScriptName% %Args%
	ExitApp
}

GetCurrentVersion() {
	; FileVersion() by SKAN https://www.autohotkey.com/boards/viewtopic.php?t=4282
	If (Sz := DllCall("Version\GetFileVersionInfoSizeW", "WStr", Path, "Int", 0))
		If (DllCall("Version\GetFileVersionInfoW", "WStr", Path, "Int", 0, "UInt", VarSetCapacity(V, Sz), "Str", V))
			If (DllCall("Version\VerQueryValueW", "Str", V, "WStr", "\StringFileInfo\000004B0\ProductVersion", "PtrP", pInfo, "Int", 0))
				CurrentVersion := StrGet(pInfo, "UTF-16")

	If (!CurrentVersion)
		Die(_GetVersionError, Path)

	Build := GetCurrentBuild()

	GuiControl,, VerField, %CurrentVersion% (%Build%)
}

GetCurrentBuild() {
	; by RaptorX https://www.autohotkey.com/boards/viewtopic.php?t=132434
	Try {
		File := FileOpen(Path, "r")
		If (File) {
			File.Seek(0x3C, 0)	; MS-DOS header
			Offset := File.ReadUInt()
			File.Seek(Offset, 0)	; PE signature
			If (File.ReadUInt() = 0x4550) {	; "PE\0\0"
				File.Seek(Offset + 4, 0)	; Machine field from COFF header
				Machine := File.ReadUShort()
			}
			File.Close()

			Switch Machine {
				Case 0x8664:
					Return "x86_64"
				Case 0x014C:
					Return "i686"
				Case 0xAA64:
					Return "arm64"
			}
		}
		Die(_GetBuildError)
	} Catch e
		Die(_GetBuildError ": " e.Message)
}

SelfUpdate() {
	Task := _Updater
;MsgBox, % GetLatestVersion() " > " CurrentUpdaterVersion
	If (!VerCompare(GetLatestVersion(), ">" CurrentUpdaterVersion))
		Return

	RegExMatch(ReleaseInfo, "i)""name"":\s*""(" Browser "-WinUpdater.{1,15}\.zip)"".*?""browser_download_url"":\s*""(.+?)""", DownloadInfo)
	If (!DownloadInfo1 Or !DownloadInfo2)
		Return Log("SelfUpdate", _FindUrlError, True)

	Progress(_SelfUpdating)
	PreventShutdown()

;MsgBox, %DownloadInfo1%`n%DownloadInfo2%
	SelfUpdateZip := DownloadInfo1
	DownloadUrl := DownloadInfo2
	Try UrlDownloadToFile, %DownloadUrl%, %SelfUpdateZip%
	Catch e
		ErrorLevel := e.What ": " e.Message (e.Extra ? " [" e.Extra "]" : "") "."
	If (ErrorLevel Or !FileExist(SelfUpdateZip))
		Return Log("SelfUpdate", _DownloadSelfError " " ErrorLevel, True)
;MsgBox, Extracting %SelfUpdateZip%
	Verify(SelfUpdateZip)

	FileMove, %A_ScriptFullPath%, %A_ScriptFullPath%.wubak, 1
	If (!Extract(WorkDir "\" SelfUpdateZip, A_ScriptDir))
		Return Log("SelfUpdate", _ExtractionError, True)

	FileDelete, %SelfUpdateZip%
	If (IsPortable) {
		FileDelete, %A_ScriptDir%\%TaskCreateFile%
		FileDelete, %A_ScriptDir%\%TaskRemoveFile%
	}

	If (!FileExist(A_ScriptDir "\" UpdaterFile))
		Die(_ExtractionError)
	CheckSignature(A_ScriptDir "\" UpdaterFile)

	If (A_ScriptName <> UpdaterFile)
		FileMove, %A_ScriptDir%\%UpdaterFile%, %A_ScriptFullPath%

	Run, %A_ScriptFullPath% %Args%
	ExitApp
}

SwitchTo64() {
	If (Build <> "i686")
		Return
	If (!A_Is64bitOS)
		Die(_32BitLW " " _32BitOS)

	MsgBox, 52, %_Title%, %_32BitLW% %_SwitchTo64%
	IfMsgBox, No
		Die(_32BitLW)

	Build := "x86_64"
}

GetNewVersion(Waited = False) {
	If (!Waited)
		Progress(_Checking)
	Task := Browser
	NewVersion := GetLatestVersion()
;MsgBox, ReleaseInfo = %ReleaseInfo%`nCurrentVersion = %CurrentVersion%`nNewVersion = %NewVersion%
	IniRead, LastUpdateTo, %IniFile%, Log, LastUpdateTo, False
	If (!VerCompare(NewVersion, ">" CurrentVersion)) {
		Log("LastResult", _NoNewVersion)
		Progress(_NoNewVersion " " _Reinstall, True)
		Return False
	}
	Return NewVersion
}

Reinstall() {
	Reinstalling := True
	GuiControl,, ProgField, 30
	GetUpdate()
}

GetUpdate() {
	GuiControl,, VerField, %CurrentVersion% %_To% %NewVersion% (%Build%)
	If (Portable Or !Scheduled)
		GuiShow()

	Download:
	DownloadUpdate()
	Verify(SetupFile)
	Waited := BrowserWaitClose()

	If (Waited And !Reinstalling) {
		If (VerCompare(GetNewVersion(True), ">" NewVersion)) {	; Check for newer version since download
			FileDelete, %SetupFile%
			Goto, Download
		} Else
			Verify(SetupFile, False)	; Verify hash (no signature) to make sure the setup file hasn't been tampered with since download
	}

	RunUpdate()
}

DownloadUpdate() {
	; Get setup file URL
	FilenameEnd := Build (IsPortable ? "-portable\.zip" : "-setup\.exe")
	RegExMatch(ReleaseInfo, "i)""name"":\s*""(" Browser "-.{1,30}?" FilenameEnd ")"".*?""browser_download_url"":\s*""(.+?)""", DownloadInfo)

;MsgBox, Downloading`n%DownloadInfo2%`nto`n%DownloadInfo1%
	If (!DownloadInfo1 Or !DownloadInfo2)
		Die(_FindUrlError)

	SetupFile := DownloadInfo1
	DownloadUrl := DownloadInfo2

	; Skip if already downloaded
	If (FileExist(SetupFile))
		Return

	; Download setup file
	Progress(_Downloading)
	RunWait, curl.exe -A WinUpdater -o "%SetupFile%" "%DownloadUrl%",, Hide UseErrorLevel
	If (ErrorLevel) {
		CurlError := ErrorLevel
		Try UrlDownloadToFile, %DownloadUrl%, %SetupFile%
		Catch e
			ErrorLevel := "cURL: " CurlError ", " e.What ": " e.Message (e.Extra ? " [" e.Extra "]" : "") "."
	}
	If (ErrorLevel Or !FileExist(SetupFile))
		Die(_DownloadSetupError " " ErrorLevel)
}

BrowserWaitClose() {
	; Notify and wait if browser is running
	BrowserWait:
	For Proc in ComObjGet("winmgmts:").ExecQuery("Select ProcessId from Win32_Process where ExecutablePath=""" StrReplace(Path, "\", "\\") """") {
		If (!Notified) {
			Progress(_NewVersionFound)
			Notify(_NewVersionFound)
			Notified := True
		}
		ProcessWaitClose(Proc.ProcessId)
		Goto, BrowserWait
	}

	Return Notified
}

ProcessWaitClose(ProcessId) {
	ReleaseMem()
	ProcessWait:
	Process, Exist, %ProcessId%
	If (ErrorLevel = ProcessId) {
		Sleep, 2000
		Goto, ProcessWait
	}
}

ReleaseMem() {
	Proc := DllCall("OpenProcess", "UInt", 0x001F0FFF, "Int", 0, "Int", DllCall("GetCurrentProcessId"))
	DllCall("SetProcessWorkingSetSize", "UInt", Proc, "Int", -1, "Int", -1)
	DllCall("CloseHandle", "Int", Proc)
}

Verify(File, Signature = True) {
	; Get checksum file
	RegEx := "i)""name"":\s*""" (Task = _Updater ? Browser "-WinUpdater.+?\.sha256" : "sha256sums\.txt") """.*?""browser_download_url"":\s*""(.+?)"""
	RegExMatch(ReleaseInfo, RegEx, ChecksumUrl)
	If (!ChecksumUrl1)
		Die(_FindSumsUrlError)
	Checksum := Download(ChecksumUrl1)

	; Get checksum for downloaded file
	RegExMatch(Checksum, "i)(\S+?)\s+\*?\Q" File "\E", Checksum)
	If (!Checksum1)
		Die(_FindChecksumError)

	; Compare checksum with downloaded file
	If (Task = Browser)
		Progress(_CheckingHash)
	If (Checksum1 <> Hash(File))
		Die(_ChecksumMatchError, File)

	If (Signature And SubStr(File, -3) = ".exe")
		CheckSignature(File)
}

CheckSignature(File) {
	If (NoSigChecks Or ShutdownBlocked)	; During a blocked shutdown, the signature checks will always fail
		Return
	; Check if the file is correctly signed by the the right signer
	Cmd = $sig = Get-AuthenticodeSignature """%File%""" | Where-Object { $_.Status -eq """Valid""" -and $_.SignerCertificate.Subject -like """CN=*(Scheibling Consulting AB)*L=Uppsala*""" } `; exit -not $sig
	RunWait, powershell.exe -NoProfile -Command %Cmd%,, Hide
;MsgBox, Signature for:`n%File%`nWrong signature = %ErrorLevel%
	If (ErrorLevel) {
		If (Focus()) {
			MsgBox, 276, %_Title%, % StrReplace(_SignatureError, "{}", File)
			IfMsgBox, Yes
				Return
		}
		If (File = A_ScriptDir "\" UpdaterFile)
			FileDelete, %File%
		Die(_SignatureErrorExit, File)
	}
;	Else MsgBox, Signature for %File% OK.
}

RunUpdate() {
	PreventShutdown()
	If (IsPortable)
		ExtractPortable()
	Else {
		If (A_IsAdmin)
			Install()
		Else {
			Progress(_Downloaded)
			GuiControl, Move, TaskSetField, y146
			Gui, Add, Button, vUpdateButton gInstall w148 x86 y110 Default, %_StartUpdate%
			GuiShow(True)	; Wait for user action
		}
	}
}

ExtractPortable() {
	BrowserWaitClose()
	PreventRunningWhileUpdating()
; Extract archive of portable version
	Progress(_Extracting)
	If (!Extract(WorkDir "\" SetupFile, ExtractDir))
		Die(_ExtractionError)

	SetupExtracted := ExtractDir
	Loop, Files, %ExtractDir%\*, D
		If (FileExist(A_LoopFilePath "\" BrowserPortable)) {
			SetupExtracted := A_LoopFilePath	;	Get the folder with LibreWolf
			Break
		}

	CheckSignature(SetupExtracted "\" PortableExe)
	CheckSignature(SetupExtracted "\" BrowserPortable)

	; Move files not present in the new version to a backup folder
	SetWorkingDir, %A_ScriptDir%\%Browser%
	Loop, Files, *, R
	{
		If (!FileExist(SetupExtracted "\" Browser "\" A_LoopFilePath) And A_LoopFileName <> BrowserExe ".wubak") {
			FileCreateDir, %Folder%.wubak\%A_LoopFileDir%
			FileMove, %A_LoopFilePath%, %Folder%.wubak\%A_LoopFilePath%, 1
		}
	}

;MsgBox, Traversing %A_LoopFilePath%
	SetWorkingDir, %SetupExtracted%
	Loop, Files, *, R
	{
		If (A_LoopFileName = BrowserExe Or A_LoopFileName = UpdaterFile)
			Continue
		FileGetSize, CurrentFileSize, %A_ScriptDir%\%A_LoopFilePath%
;MsgBox, % A_LoopFilePath "`n" A_LoopFileSize "`n" CurrentFileSize "`n" Hash(A_LoopFilePath) "`n" Hash(A_ScriptDir "\" A_LoopFilePath)
		If (!FileExist(A_ScriptDir "\" A_LoopFileDir))
			FileCreateDir, %A_ScriptDir%\%A_LoopFileDir%
		If (!FileExist(A_ScriptDir "\" A_LoopFilePath) Or A_LoopFileSize <> CurrentFileSize Or Hash(A_LoopFilePath) <> Hash(A_ScriptDir "\" A_LoopFilePath)) {
;MsgBox, Moving %A_LoopFilePath%
			FileMove, %A_LoopFilePath%, %A_ScriptDir%\%A_LoopFilePath%, 1
			If (ErrorLevel)
				Die(_MoveToTargetError, A_LoopFilePath)
			ChangesMade := True
		}
	}

	FileMove, %Browser%\%BrowserExe%, %Path%, 1
	If (ErrorLevel)
		Die(_MoveToTargetError, BrowserExe)

	SetWorkingDir, %WorkDir%
	WriteReport()
}

Install() {
	GuiControl, Disable, UpdateButton
	BrowserWaitClose()
	PreventRunningWhileUpdating()
	Progress(_Installing)
	If (Scheduled)
		Notify(_Installing, CurrentVersion " " _To " v" NewVersion, 3000)
	SetupParams := StrReplace(SetupParams, "{}", Folder)
;MsgBox, %SetupFile% %SetupParams%
	; Run silent setup
	RunWait, %SetupFile% /S %SetupParams%,, UseErrorLevel
	If (!ErrorLevel)
		WriteReport()
	Else {
		MsgBox, 52, %_Title%, %_SilentUpdateError%
		IfMsgBox, No
			Progress(StrReplace(_UpdateError, "{}"), True)
		Else {
			RunWait, %SetupFile% %SetupParams%,, UseErrorLevel
			If (ErrorLevel)
				Die(StrReplace(_UpdateError, "{}", " (" A_LastError ")"))
			Else
				WriteReport()
		}
	}
}

PreventRunningWhileUpdating() {
	If (A_IsAdmin Or IsPortable)
		FileMove, %Path%, %Path%.wubak, 1
}

WriteReport() {
	; Report update if completed
	Log("LastUpdate", "(" Build ")", True)
	Log("LastUpdateFrom", CurrentVersion)
	Log("LastUpdateTo", NewVersion)
	Log("LastResult", _IsUpdated)
	Progress(_IsUpdated, True)
	Notify(_IsUpdated, CurrentVersion " " _To " v" NewVersion, Scheduled And !ShutdownBlocked ? 60000 : 0)

	Exit()
}

Restart() {
	Return Exit(True)
}

Exit(Restart = False) {
; Wait for close
	If (!Restart And !ShutdownBlocked And !A_Args.Length() And WinExist("ahk_id " GuiHwnd))
		GuiWaitClose()
	Else
		Gui, Destroy

; Clean up
	Log("LastRun",, True)
	SetWorkingDir, %WorkDir%
	If (SetupFile And (Died = _DownloadSetupError Or Died = _ChecksumMatchError Or Died = _SignatureErrorExit Or Died = _ExtractionError Or Done)) {
		Sleep, 2000
		FileDelete, %SetupFile%
	}
	If (IsPortable)
		FileRemoveDir, %ExtractDir%, 1
	If (FileExist(A_ScriptFullPath ".wubak") And !FileExist(A_ScriptFullPath))
		FileMove, %A_ScriptFullPath%.wubak, %A_ScriptFullPath%
	Else
		FileDelete, %A_ScriptFullPath%.wubak

	If (FileExist(Path ".wubak")) {
		If (FileExist(Path))
			FileDelete, %Path%.wubak
		Else
			FileMove, %Path%.wubak, %Path%
	}

	If (Restart)
		Run, % A_ScriptFullPath StrReplace(Args, "/Scheduled")
	Else If (IsPortable And RunningPortable) {
		A_Args.RemoveAt(1)	; Remove "/Portable" from array
		CheckArgs()
;MsgBox, %A_ScriptDir%\%PortableExe% %Args%
		Run, %A_ScriptDir%\%PortableExe% %Args%
	}

	ExitApp
}

AdminExit() {
	IniDelete, %IniFile%, Log, RunningAsAdmin
}

; Helper functions

Die(Error, Var = False, Show = True) {
	Msg := Error
	If (Var)
		Msg := StrReplace(Msg, "{}", Var)
	Msg := StrReplace(Msg, "{Task}", Task)
	Log("LastResult", Msg)
	GuiControl, Hide, ProgField
	GuiControl, Hide, LogField
	GuiControl, Disable, TaskSetField
	GuiControl, Hide, TaskSetField
	GuiControl, Hide, UpdateButton
	Gui, Font, s38
	Gui, Add, Text, x264 y-2 cYellow, % Chr("0x26A0")
	Gui, Font, s9
	Msg := Msg " " (ChangesMade ? _ChangesMade : _NoChangesMade) "`n`n" _GoToWebsite
	Gui, Add, Link, gAction x15 y81 w290 cCCCCCC, %Msg%

	Died := Error
	If (Show)
		GuiShow(True)	; Wait for user action
	Else
		Exit()
}

Download(URL) {
	CurrentDomain := SubStr(URL, 1, InStr(URL, "/",,, 3) - 1)
	SetTimer, CrlCheck
	Try {
		Object := ComObjCreate("Msxml2.XMLHTTP")
		Object.open("GET", URL, false)
		Object.setRequestHeader("If-Modified-Since", "Sat, 01 Jan 2000 00:00:00 GMT")
		Object.setRequestHeader("User-Agent", "WinUpdater")
		Object.send()
		Result := Object.responseText
;MsgBox, %Result%
	} Catch {
;MsgBox, Download aborted: %URL%
		Result := False
	}
	SetTimer, CrlCheck, Delete
	CurrentDomain := ""
	Return Result
}

CrlCheck() {
	If (WinExist("ahk_exe " UpdaterFile " ahk_class #32770",, Browser)) {
		If (!IgnoreCrlErrors) {
			Msg := StrReplace(_CrlError, "{}", CurrentDomain)
			MsgBox, 52, %_Title%, %Msg%
			IfMsgBox, No
			{
				ControlClick, Button2	; Abort
				Return
			}
		}
		ControlClick, Button1	; Continue
	}
}

PreventShutdown() {
; https://www.autohotkey.com/docs/v1/lib/OnMessage.htm#shutdown
	DllCall("kernel32.dll\SetProcessShutdownParameters", "UInt", 0x4FF, "UInt", 0)
	OnMessage(0x0011, "BlockShutdown")
}

BlockShutdown(wParam, lParam) {
	DllCall("ShutdownBlockReasonCreate", "Ptr", GuiHwnd, "WStr", _IsUpdating)
	ShutdownBlocked := True
	OnExit("AllowShutdown")
	GuiShow()
	Return False
}

AllowShutdown() {
	DllCall("ShutdownBlockReasonDestroy", "Ptr", A_ScriptHwnd)
	OnExit(A_ThisFunc, 0)
}

Extract(From, To) {
;MsgBox, %From% to %To%
	FileRemoveDir, %ExtractDir%, 1
	FileCopyDir, %From%, %To%, 1
	Error := ErrorLevel
	If (Error) {	; PowerShell fallback
;MsgBox, Trying PowerShell fallback
		FileRemoveDir, %ExtractDir%, 1
		FileCreateDir, %ExtractDir%
		SetWorkingDir, %To%
		RunWait, powershell.exe -NoProfile -Command "Expand-Archive """%From%""" . -Force" -ErrorAction Stop,, Hide
		Error := ErrorLevel
		SetWorkingDir, %WorkDir%
	}
;MsgBox, Extract(%From%, %To%) ErrorLevel = %Error%

	Return !(Error <> 0)
}

GetLatestVersion() {
	ReleaseUrl := (Task = _Updater ? UpdaterApiUrl : ReleaseApiUrl)
	ReleaseInfo := Download(ReleaseUrl)
	If (!ReleaseInfo Or InStr(ReleaseInfo, "{") <> 1) {	; If payload is not JSON (e.g. error page)) {
		If (Task = _Updater)
			Return CurrentUpdaterVersion
		Else If (CheckConnection())
			Die(_DownloadJsonError)
	}

	RegExMatch(ReleaseInfo, "i)tag_name"":\s*""v?(.+?)""", Release)
	LatestVersion := Release1
	If (!LatestVersion) {
		If (Task = _Updater)
			Return CurrentUpdaterVersion
		Else
			Die(_JsonVersionError)
	}

	Return LatestVersion
}

CheckConnection() {
	Connected := Download(ConnectCheckUrl)
;MsgBox, %Connected%
	If (!Connected Or !InStr(Connected, """version"":")) {
		RegExMatch(Connected, "i)<title>(.+?)</title>", Title)
		Title := Title1 ? "`n" Title1 "." : ""
;MsgBox, %Title%
		Die(_NoConnectionError Title,, !Scheduled)	; Show only if not scheduled
	}
	Return True
}

GuiClose() {
	Try Gui, Destroy
	Exit()
}

GuiEscape:
	If (Died Or Done)	; Only when error or done
		GuiClose()
Return

GuiShow(Wait = False) {
	NoFocus := WinExist("ahk_id " GuiHwnd) ? "NA" : "Minimize"
	Gui, Show, % "AutoSize " (Focus() ? "" : NoFocus)
	If (!Focus())
		Gui, Flash
	If (Died)
		ControlFocus, SysLink2
	If (Wait)
		GuiWaitClose()
}

GuiWaitClose() {
	ReleaseMem()
	WinWaitClose, ahk_id %GuiHwnd%
}

Focus() {
	Return WinActive("ahk_id " GuiHwnd) Or !Scheduled Or ShutdownBlocked
}

Hash(filePath, hashType = 4) {
; https://www.autohotkey.com/board/topic/66139-ahk-l-calculating-md5sha-checksum-from-file/
	PROV_RSA_AES := 24
	CRYPT_VERIFYCONTEXT := 0xF0000000
	BUFF_SIZE := 1024 * 1024	; 1MB
	HP_HASHVAL := 0x0002
	HP_HASHSIZE := 0x0004

	HASH_ALG := hashType = 1 ? (CALG_MD2 := 32769) : HASH_ALG
	HASH_ALG := hashType = 2 ? (CALG_MD5 := 32771) : HASH_ALG
	HASH_ALG := hashType = 3 ? (CALG_SHA := 32772) : HASH_ALG
	HASH_ALG := hashType = 4 ? (CALG_SHA_256 := 32780) : HASH_ALG
	HASH_ALG := hashType = 5 ? (CALG_SHA_384 := 32781) : HASH_ALG
	HASH_ALG := hashType = 6 ? (CALG_SHA_512 := 32782) : HASH_ALG

	f := FileOpen(filePath, "r", "CP0")
	If (!IsObject(f))
		Return 0

	If (!hModule := DllCall("GetModuleHandleW", "Str", "Advapi32.dll", "Ptr"))
		hModule := DllCall("LoadLibraryW", "Str", "Advapi32.dll", "Ptr")

	If (!DllCall("Advapi32\CryptAcquireContextW"
			,"Ptr*", hCryptProv
			,"UInt", 0
			,"UInt", 0
			,"UInt", PROV_RSA_AES
			,"UInt", CRYPT_VERIFYCONTEXT))
		Goto, FreeHandles

	If (!DllCall("Advapi32\CryptCreateHash"
			, "Ptr",  hCryptProv
			, "UInt", HASH_ALG
			, "UInt", 0
			, "UInt", 0
			, "Ptr*", hHash))
		Goto, FreeHandles

	VarSetCapacity(read_buf, BUFF_SIZE, 0)
	hCryptHashData := DllCall("GetProcAddress", "Ptr", hModule, "AStr", "CryptHashData", "Ptr")

	While (cbCount := f.RawRead(read_buf, BUFF_SIZE)) {
		If (cbCount = 0)
			Break

		If (!DllCall(hCryptHashData
				, "Ptr",  hHash
				, "Ptr",  &read_buf
				, "UInt", cbCount
				, "UInt", 0))
			Goto, FreeHandles
	}

	If (!DllCall("Advapi32\CryptGetHashParam"
			, "Ptr",   hHash
			, "UInt",  HP_HASHSIZE
			, "UInt*", HashLen
			, "UInt*", HashLenSize := 4
			, "UInt",  0))
		Goto, FreeHandles

	VarSetCapacity(pbHash, HashLen, 0)
	If (!DllCall("Advapi32\CryptGetHashParam"
			, "Ptr",   hHash
			, "UInt",  HP_HASHVAL
			, "Ptr",   &pbHash
			, "UInt*", HashLen
			, "UInt",  0))
		Goto, FreeHandles

	SetFormat, Integer, Hex
	Loop, %HashLen%
	{
		num := NumGet(pbHash, A_Index - 1, "UChar")
		hashVal .= SubStr((num >> 4), 0) . substr((num & 0xf), 0)
	}
	SetFormat, Integer, D

FreeHandles:
	f.Close()
	DllCall("FreeLibrary", "Ptr", hModule)
	DllCall("Advapi32\CryptDestroyHash", "Ptr", hHash)
	DllCall("Advapi32\CryptReleaseContext", "Ptr", hCryptProv, "UInt", 0)

;MsgBox, %filePath%`n%hashVal%
	Return hashVal
}

Log(Key, Msg = "", PrefixTime = False) {
	Msg := StrReplace(Msg, "{Task}", Task)
	If (PrefixTime) {
		FormatTime, CurrentTime
		Msg := CurrentTime (Msg ? " " Msg : "")
	}
	Msg := StrReplace(Msg, "`n", " ")
	IniWrite, %Msg%, %IniFile%, Log, %Key%
}

Notify(Msg, Ver = 0, Delay = 0) {
	If (!Ver)
		Ver := NewVersion
	Menu, Tray, Tip, %_Title%`n%Folder%`n`n%Msg%
	If (Scheduled Or Delay) {
		TrayTip, %Msg%, v%Ver%,, 16
		Sleep, %Delay%
	}
}

Progress(Msg, End = False) {
	GuiControl,, LogField, % SubStr(Msg, InStr(Msg, "`n") + 1)
	If (End)
		GuiControl,, ProgField, 100
	Else If (Msg <> _NewVersionFound)
		GuiControl,, ProgField, +15

	Menu, Tray, Tip, %_Title%`n%Folder%`n`n%Msg%
	Done := End
}

TaskCheck() {
	RunWait schtasks.exe /query /tn "%_Updater% (%A_UserName%)",, Hide
	GuiControl,, TaskSetField, % ErrorLevel = 0
	Gui, Submit, NoHide
	Return Result
}

TaskSet() {
	If (SettingTask) {
		Progress(_SettingTask)
		Goal := A_Args[1] = "/CreateTask" ? 1 : 0
		If (Goal = 0 And TaskSetField = 0)
			Return Exit()
		Sleep, 1500
	} Else
		Goal := !TaskSetField

	Script := A_ScriptDir "\" (Goal = 1 ? TaskCreateFile : TaskRemoveFile)
	If (!FileExist(Script))
		Die(_NoTaskScript, Script)
	GuiControl,, TaskSetField, -1
	RunWait, powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File "%Script%"
	WinWaitActive, ahk_id %GuiHwnd%
	Sleep, 500
	WinWaitActive
	TaskCheck()

	If (SettingTask) {
		SettingTask := 0
		Result := TaskSetField = Goal ? _Done : _Failed
		Progress(_SettingTask Result, True)
		If (Result = _Done)
			Exit()
		Else
			GuiShow(True)	; Don't start updating, just wait for close
	}
}

RunElevated() {
;MsgBox, Running elevated (args = "%Args%")
	Try Run *RunAs "%A_ScriptFullPath%" %Args% /Restart
	ExitApp
}

Unelevate(Forced = False) {
	If (!A_IsAdmin Or IsPortable Or (Scheduled And !Forced) Or RegExMatch(DllCall("GetCommandLine", "Str"), " /Restart(?!\S)"))
		Return

	If (RunUnelevated(A_ScriptFullPath, "/Restart " Args, A_ScriptDir))
		ExitApp
	Else
		Die(_IsElevated)
}

RunUnelevated(Prms*) {
	; ShellRun(Prms*) from AutoHotkey's Installer.ahk
	Try {
		ShellWindows := ComObjCreate("Shell.Application").Windows
		VarSetCapacity(_Hwnd, 4, 0)
		Desktop := ShellWindows.FindWindowSW(0, "", 8, ComObj(0x4003, &_Hwnd), 1)
		If Ptlb := ComObjQuery(Desktop
				, "{4C96BE40-915C-11CF-99D3-00AA004AE837}"	; SID_STopLevelBrowser
				, "{000214E2-0000-0000-C000-000000000046}")	; IID_IShellBrowser
		{
				If DllCall(NumGet(NumGet(Ptlb + 0) + 15 * A_PtrSize), "Ptr", Ptlb, "Ptr*", Psv := 0) = 0
				{
						VarSetCapacity(IID_IDispatch, 16)
						NumPut(0x46000000000000C0, NumPut(0x20400, IID_IDispatch, "Int64"), "Int64")
						DllCall(NumGet(NumGet(psv+0)+15*A_PtrSize), "Ptr", Psv
							, "UInt", 0, "Ptr", &IID_IDispatch, "Ptr*", Pdisp := 0)
						Shell := ComObj(9, Pdisp, 1).Application
						Shell.ShellExecute(Prms*)
						ObjRelease(Psv)
				}
				ObjRelease(Ptlb)
		}
		Return True
	} Catch e
		Return False
}