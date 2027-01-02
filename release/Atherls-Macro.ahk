#Requires AutoHotkey v2.0
#SingleInstance Force
KeyHistory(0)
macroVersion := "1.06"
buildLabel := "1.06"
releaseRepo := "atherls/Atherls-Macro"
updateJob := 0
gameView := 0

; Atherls Macro | Dashboard edition
; Display controls the click-through status overlay and optional second screen.
; The first run uses one monitor. The Dashboard never resizes Roblox.
; Embedded logo and offline scene are data only. No files are extracted.

; Public links on the About page. Paste full https links between the quotes.
; Leave a social link empty to keep its "Coming soon" placeholder.
youtubeURL := "https://www.youtube.com/@Atherls"
tiktokURL := ""
communityURL := "https://discord.gg/3GA23RjUKz"

; Webhooks saves the destination and can send the current session without a capture.
; Reports include a PNG of the visible rewards. Keep one verified PNG per mode.
; Webhooks > Full-screen alerts is opt-in. This sends the entire Roblox monitor
; to the saved channel on a run failure. Keep this off on a shared desktop.
; Automatic recovery shares the Modes rejoin link. Background updates are silent.
; Keep Auto Retry off. Only recognized final amounts count toward totals.
; Atherls Macro   /   Anime Dimensions | 1920x1080 preferred | Auto Retry OFF
; The Dimensions page records inputs. Tests runs individual checks from buttons.
; Modes > Infinite or Dimensions selects the filler for F1. Tests can run Infinite once.
; For Dimensions choose a map, difficulty and slot, use Join and record, and move only after REC.
; Record gameplay only. Results end the recording. F2 also saves. Use Tests to replay once.
; Leave Auto Retry off for both modes. Disable Auto Play for Dimensions.
; F1 uses Retry for consecutive Dimensions and Infinite runs, then Leave to switch.
; Infinite finishes at :57 or :59. A running Speed Raid always finishes.
; Dimensions finishes the current run before switching. At :55/:57/:59,
; At raid cutoff, rejoin from rewards via Modes > Raid rejoin, or Leave if Off.
; A Speed Raid becomes due 30 minutes after its last result. If raid preparation
; and Speed Raid overlap, keep the pending Speed Raid for after the hourly raid.
; Speed Raid tries the lowest available portrait with three hover clicks.
; If Start leaves the picker open, try the nearest unused portrait next.
; Dimensions and Speed Raids post separate, verified reward screenshots.
; Loadouts uses the three rows in the in-game Bag, even after renaming.
; Verify the scheduled loadout before PLAY. Live readiness checks still use the mode menu.
; Find the dropdown at either HUD height and verify ACTIVE before leaving.
; Current skips switching. The daily challenge follows Raid unless assigned its own row.
; Loadouts > Restore main + assists repairs the Speed Raid row before changing rows.
; A new reward day begins at midnight UTC (7 PM EST). Hourly raids still go first.
; In-battle hotkeys, Retry and Speed Raid character selection do not open the Bag.
; Every lobby uses the same priority: hourly Raid, Speed Raid, daily challenge, filler.
; A due Speed Raid waits for the current battle to finish. Recheck before voting Retry.
; The next mode equips its chosen row. Restore previous is a fallback for unassigned modes.
; Leave Shift Lock off and do not move the mouse during selection.
; F1 checks the current screen before choosing the next action.
; At :00:00 through :09:59 F1 requests a raid now. Automatic cycles skip a used hour.
; An existing Infinite fight needs a live, increasing timer before any reset.
; F3 pauses or resumes a rotation. Change Roblox client size
; while paused, then focus the same Roblox window and press F3.
; F7 finishes Infinite early. F2 stop. Ctrl+F12 exit.
; Group Finder -> selected Easy raid. The game handles the return after a raid.
; Modes > Raid rejoin cycles App / Browser / Off. Test it in the lobby before F1.
; After 125 seconds in a stalled hourly queue, rejoin only from a verified
; lobby or Group Finder. Max two link requests per raid hour in this process.
; A link may require approval or return to the same server.
; A different button layout or UI scale may require new samples.
CoordMode "Mouse", "Client"
CoordMode "Pixel", "Client"
CoordMode "ToolTip", "Screen"
SendMode "Event"
SetKeyDelay 35, 45
SetMouseDelay 25

infiniteMinute := 57
dimensionMinute := 55
cutoff := infiniteMinute
resetGap := 30000             ; Start-to-start spacing, no catch-up bursts.
afkGap := 300000              ; Five-minute Anti-AFK interval for all active modes.
antiAfk := true
nextAfk := 0
activityHeld := false
settingsDir := A_AppData "\AnimeDimensions"
journal := {folder:settingsDir "\Logs",path:"",pending:"",failed:false,part:0,
    prefix:"Atherls-" A_Now "-" A_MSec "-" A_ScriptHwnd "-"}
OnExit(FlushJournal)
settingsFile := settingsDir "\Macro.ini"
; Save by name so reordering the picker won't change an existing selection.
raidNames := ["First Easy", "Christmas 2026", "Christmas 2021", "Divine Guardian", "Blue Devil", "Sora Sun God", "Avenger", "Sun Gomi", "Tiger", "Dual Wielder", "Monke"]
raidChoice := 1
try {
    savedRaid := IniRead(settingsFile,"Raid","HourlyTarget","First Easy")
    for raidIndex, raidLabel in raidNames {
        if raidLabel = savedRaid
            raidChoice := raidIndex
    }
}
rescue := RecoverySettings()
raidLink := "App"
raidLinkHour := ""
raidLinkCount := 0
try {
    savedLink := IniRead(settingsFile,"Raid","Rejoin","App")
    if savedLink = "App" || savedLink = "Browser" || savedLink = "Off"
        raidLink := savedLink
}
dailyEnabled := false
dailyLast := ""
dailyHold := 0
dailyChecked := ""
try dailyEnabled := IniRead(settingsFile,"DailyChallenge","Enabled","0") = "1"
try dailyLast := IniRead(settingsFile,"DailyChallenge","LastStartUTC","")
speedEnabled := true
restoreMain := true  ; Older setting: return to the previous loadout row.
repairSpeedMain := true
speedBlock := 0
presetModes := ["Raid","Daily Challenge","Infinite","Dimensions","Speed Raid"]
presets := Map()
for presetMode in presetModes {
    presets[presetMode] := 0
    try {
        presetValue := IniRead(settingsFile,"BagLoadouts",presetMode,"0")
        if RegExMatch(presetValue,"^[0-3]$")
            presets[presetMode] := Integer(presetValue)
    }
}
try speedEnabled := IniRead(settingsFile,"SpeedRaid","Enabled","1") = "1"
try restoreMain := IniRead(settingsFile,"SpeedRaid","RestoreMain","1") = "1"
try repairSpeedMain := IniRead(settingsFile,"SpeedRaid","RepairMain","1") = "1"
try antiAfk := IniRead(settingsFile,"Activity","AntiAFK","1") = "1"
try {
    savedSeconds := IniRead(settingsFile,"Infinite","ResetSeconds","30")
    if RegExMatch(savedSeconds,"^[0-9]{1,9}$") && Integer(savedSeconds) > 0
        resetGap := Integer(savedSeconds)*1000
}
runNote := ""
burstSize := 5                ; Maximum clicks per attempt.
clickLimit := 12              ; Per retry batch, only while the source is visible.
rotation := 0                 ; A live run owns its phase and timer.
holdRun := false
rescan := false
raidReturnLimit := 11 * 60000 ; Eight-minute raid plus loading time.
running := false
cancelled := false
finishNow := false
inInfinite := false
raidHour := ""
gameWindow := 0
scale := 1
patterns := Samples()
; Keep this credential name stable when publishing future updates.
webhookTarget := "AnimeDimensions/DiscordWebhook"
hookURL := ""
hookReadFailed := false
try {
    hookURL := ReadSavedWebhook()
} catch {
    hookReadFailed := true
}
resultFolder := EnvGet("LOCALAPPDATA") "\AnimeDimensions\Results"
postIssue := ""
totals := NewTotals()
dungeonNames := ["Giant","Demon","Curse","Villain","Sword","Ghoul","Fate","Gel","Devil","Pirate","Alien","Level","Death","Christmas"]
dungeonList := []
for mapIndex, mapName in dungeonNames
    dungeonList.Push(mapName = "Giant" ? "Giant Dimension (Titan)" : (mapName = "Christmas" ? "Christmas 2026 Dimension" : mapName " Dimension"))
dungeonName := "Death"
routeSlot := 1
routeDir := A_AppData "\AnimeDimensions\Routes"
useHard := true
friendsOnly := false
filler := "Infinite"
sessionRoute := 0
speedExpected := SpLoadDeadline()
LoadFillerSettings()
dimDifficulty := DimReadDifficulty()
dimVerified := 0
capturing := false
finishRoute := false
recCard := 0
heldGameKeys := Map()
; Reserve event 1 for older recordings. Never renumber the other keys.
gameKeys := ["RButton","LButton","w","a","s","d","Space","LShift","1","2","3","4","5","q","e","r","z","x"]
OnExit(ReleaseGameKeys)
OnExit(ReleaseActivityW)
try {
    shortcuts := ShortcutSettings()
    MakeDashboard()
    LoadShortcuts()
    SetTimer AutoReleaseCheck,-3500
} catch as startupErr {
    MsgBox "Could not open the control panel. Line " startupErr.Line "`n" startupErr.Message, "Atherls Macro"
    ExitApp()
}

return

ShortcutSettings() {
    defaults := ["F1","F2","F3","F4","F7","F5","^F10","^F12"]
    filters := []
    loop defaults.Length
        filters.Push(ShortcutAllowed.Bind(A_Index))
    return {defaults:defaults, keys:defaults.Clone(), filters:filters, fields:[], enabled:false,
        names:["Start macro","Stop or save","Pause or resume","Record here","Finish Infinite","Restart macro","Edit webhook","Exit macro"]}
}

ShortcutAllowed(id,*) {
    if !shortcuts.enabled
        return false
    panel := WinActive("ahk_id " desk.Hwnd)
    if panel && selectedPage = "Keybinds" && !running {
        field := desk.FocusedCtrl
        if field && field.Type = "Hotkey"
            return false
    }
    game := WinActive("ahk_exe RobloxPlayerBeta.exe")
    switch id {
        case 1,4: return game && !running && !uiBusy
        case 2: return running
        case 3,5: return game && IsObject(rotation)
        case 6: return (game || panel) && !running && !uiBusy
        case 7: return !running && !uiBusy
        case 8: return true
    }
}

ShortcutBase(id) => RegExReplace(shortcuts.keys[id],"^[+^!]+")
ShortcutLabel(id) {
    key := shortcuts.keys[id]
    return (InStr(key,"^") ? "Ctrl+" : "") (InStr(key,"!") ? "Alt+" : "") (InStr(key,"+") ? "Shift+" : "") ShortcutBase(id)
}

ShortcutAction(id,*) {
    switch id {
        case 1: RunLoop(true)
        case 2: RouteStop()
        case 3: ToggleRun()
        case 4:
            if !KeyWait(ShortcutBase(id),"T3")
                return
            for mod in ["Ctrl","Alt","Shift"]
                if !KeyWait(mod,"T3")
                    return
            if WinActive("ahk_exe RobloxPlayerBeta.exe")
                DungeonTask("rec",false)
        case 5: FinishEarly()
        case 6: RestartPanel()
        case 7: EditDiscord()
        case 8: ExitApp()
    }
}

CheckShortcuts(keys) {
    if keys.Length != shortcuts.defaults.Length
        throw Error("Incomplete shortcut list.")
    used := Map()
    for i,key in keys {
        name := shortcuts.names[i]
        if !RegExMatch(key,"^([+!^]{0,3})([a-zA-Z0-9]+|[.,;/='\[\]\\-])$",&m)
            throw Error(name " needs a valid keyboard shortcut.")
        base := m[2], vk := GetKeyVK(base)
        if !vk || vk <= 6 || RegExMatch(base,"i)^(vk[0-9a-f]|sc[0-9]|Joy|Wheel|LWin|RWin|AppsKey|Escape|Esc$|Enter|Return|Tab$|[LR]?(Control|Ctrl|Shift|Alt)$)")
            throw Error(name " needs a different key.")
        mods := (InStr(m[1],"^") ? "^" : "") (InStr(m[1],"!") ? "!" : "") (InStr(m[1],"+") ? "+" : "")
        if StrLen(mods) != StrLen(m[1]) || vk = 0xBF || (vk = 0x73 && InStr(mods,"!"))
            throw Error(name " uses a reserved shortcut.")
        for j,gameKey in gameKeys
            if j > 2 && vk = GetKeyVK(RouteKey(j))
                throw Error(base " is used in gameplay. Choose another key.")
        token := mods ":" vk
        if used.Has(token)
            throw Error(name " conflicts with " used[token] ".")
        used[token] := name
        keys[i] := mods (StrLen(base) = 1 ? StrUpper(base) : base)
    }
}

; Keep the same HotIf objects across swaps. Only this macro's variants are changed.
RegisterShortcuts(keys,on) {
    try {
        for i,key in keys {
            HotIf shortcuts.filters[i]
            if on
                Hotkey "$" key, ShortcutAction.Bind(i), "On"
            else
                try Hotkey "$" key, "Off"
        }
    } finally {
        HotIf
    }
}

ApplyShortcuts(keys,save) {
    CheckShortcuts(keys)
    old := shortcuts.keys, active := shortcuts.enabled
    shortcuts.enabled := false
    try {
        if active
            RegisterShortcuts(old,false)
        RegisterShortcuts(keys,true)
        if save {
            line := ""
            for i,key in keys
                line .= (i=1 ? "" : "|") key
            DirCreate(settingsDir)
            IniWrite(line,settingsFile,"Keybinds","Actions")
        }
        shortcuts.keys := keys
        shortcuts.enabled := true
    } catch as err {
        RegisterShortcuts(keys,false)
        if active
            RegisterShortcuts(old,true)
        shortcuts.enabled := active
        throw err
    }
}

LoadShortcuts() {
    line := IniRead(settingsFile,"Keybinds","Actions","")
    try ApplyShortcuts(line = "" ? shortcuts.defaults.Clone() : StrSplit(line,"|"),false)
    catch {
        ApplyShortcuts(shortcuts.defaults.Clone(),false)
        WriteLog("Could not load keybinds. Defaults active.")
    }
    ShowShortcuts()
}

ShowShortcuts() {
    for i,field in shortcuts.fields
        field.Value := shortcuts.keys[i]
    controls["exitKey"].Text := "Exit / " ShortcutLabel(8)
    controls["hookKey"].Text := "Edit webhook / " ShortcutLabel(7)
    controls["restartKey"].Text := "Restart macro / " ShortcutLabel(6)
    SetActionArea()
}

SaveShortcuts(reset,*) {
    if running || uiBusy {
        WriteLog("Stop the run before changing keybinds.")
        return
    }
    keys := []
    for i,field in shortcuts.fields
        keys.Push(reset ? shortcuts.defaults[i] : field.Value)
    try ApplyShortcuts(keys,true)
    catch as err {
        controls["keyNote"].Text := err.Message
        WriteLog("Shortcuts unchanged  |  " err.Message)
        return
    }
    ShowShortcuts()
    controls["details"].Focus()
    controls["keyNote"].Text := reset ? "Default shortcuts restored." : "Shortcuts saved and active."
}

StopLoop() {
    global cancelled
    cancelled := true
    EndSession()
    SyncPanel()
}

FinishEarly() {
    global finishNow
    if !inInfinite || holdRun || !IsObject(rotation) || !WinActive("ahk_id " gameWindow) {
        WriteLog("Start or resume Infinite before finishing it early.")
        return
    }
    if rotation.finishing && rotation.resets < 3 {
        WriteLog("Timed resets are already running.")
        return
    }
    finishNow := true
    if rotation.resets >= 3 {
        ; A manual retry is also possible if the game no longer shows its HUD.
        rotation.resets := 0
        Status("Repeating resets every " (resetGap//1000) " seconds")
    }
}

Status(msg) {
    global runNote
    runNote := msg
    WriteLog(msg)
    SyncPanel()
    ; The status overlay is painted on the UI timer, outside the input path.
}

Guard() {
    if cancelled
        throw Error("Run stopped.")
    if IsObject(rotation) && (holdRun || rescan)
        throw Error("Rechecking the current run.")
    if !gameWindow || !WinActive("ahk_id " gameWindow)
        throw Error("Roblox lost focus. Stopped.")
    WinGetClientPos(,, &w, &h, "ahk_id " gameWindow)
    if !gameView || w != gameView.w || h != gameView.h
        throw Error("Roblox window size changed. Stopped.")
    GuardNetwork(w,h)
    if cancelled || (IsObject(rotation) && (holdRun || rescan)) || !WinActive("ahk_id " gameWindow)
        throw Error("Input interrupted.")
}

WaitMs(ms) {
    untilTick := A_TickCount + ms
    loop {
        Guard()
        left := untilTick - A_TickCount
        if left <= 0
            return
        Sleep Min(100, left)
    }
}

Px(n) => Floor((n + 0.5) * scale)
ClientX(n) => gameView.x+Px(n)
ClientY(n) => gameView.y+Px(n)
SpX(n) => gameView.x+SpPx(n)
SpY(n) => gameView.y+SpPx(n)
EdgeX(n) => gameView.w-gameView.cw+Px(n)
EdgeY(n) => gameView.h-gameView.ch+Px(n)

; Alternatives use | and simultaneous checks use +. Only named UI states can match.
MenuState(spec, y) {
    if spec = ""
        return ""
    for choice in StrSplit(spec, "|") {
        ok := true
        for marker in StrSplit(choice, "+") {
            switch marker {
                case "Options":
                    panel := InfinitePanel()
                    ok := panel && panel.page = "Options"
                case "Private","Public":
                    if InStr(choice,"Options+") = 1 {
                        panel := InfinitePanel()
                        ok := panel && panel.page = "Options" && panel.access = marker
                    } else
                        ok := Seen(marker)
                case "@MainSlots":
                    ok := SpMainSlots()
                case "@MainDetail":
                    ok := SpCharacters() && SpEquipVisible()
                case "@MainRoster":
                    ok := SpCharacters() && !SpEquipVisible()
                case "@BagSlot":
                    ok := SpHaveBag() && Seen("BagSlotDialog")
                case "@Bag":
                    ok := SpHaveBag()
                case "@BagClosed":
                    ok := BagSelection() = 0
                case "@BagOpen":
                    ok := BagSelection() > 0
                case "@BagRow1","@BagRow2","@BagRow3":
                    ok := BagSelection() = Integer(SubStr(marker,-1))
                case "@List":
                    ok := Seen("Tabs") && !Seen("Finder") && !Seen("DungeonSetup") && !Seen("DungeonParty") && FindMap("") > 0
                case "@Difficulty":
                    ok := DimCheckDifficulty()
                case "@Map":
                    ok := Seen("Tabs") && FindMap(dungeonName) = y
                case "Play":
                    ok := Seen("Play") && !Seen("DungeonHUD") && !Seen("Auto") && !Seen("On")
                default:
                    ok := Seen(marker)
            }
            if !ok
                break
        }
        if ok
            return choice
    }
    return ""
}

ButtonReady(source, target, y) {
    if target = "Easy|Finder" && Seen("Finder")
        return false
    if IsObject(rotation) && inInfinite && FinishDue(rotation)
        && source = "@Auto"
        return false
    if source = "@Auto"
        return (!IsObject(rotation) || (!rotation.autoReady && RouteClock() >= rotation.autoAfter))
            && AutoHUD() && AutoState() = "Off" && !Seen("Rewards") && !RaidPanel() && !LobbyVisible()
    if IsObject(rotation) {
        if rotation.stage = "setup" && rotation.sentAt
            && (LiveHUD() || !Seen(rotation.raid ? "Easy" : "Party"))
            return false
        if source = "Play" && RouteClock() < rotation.playAfter
            return false
        if target = "Easy|Finder" && (RouteClock() < rotation.finderAfter || !CanEnterRaid(A_Now))
            return false
        if (source = "Play" || target = "Easy|Finder") && LiveHUD()
            return false
    }
    return MenuState(target,y) = "" && MenuState(source,y) != ""
}

BlockedPointer(tx,ty,mx,my) {
    global holdRun, rescan
    Guard()
    WriteLog("Cursor blocked  |  target " tx "," ty "  |  cursor " mx "," my)
    if IsObject(rotation) {
        SetSessionPause(true), rescan := true
        Status("Paused  |  Release mouse, turn off Shift Lock, then press " ShortcutLabel(3) " in Roblox.")
    }
    throw Error("Cursor blocked. Disable Shift Lock and release the mouse before continuing.")
}

PointerReady(tx, ty, tolerance := 2) {
    Guard()
    MouseGetPos &mx, &my
    if Abs(mx-tx) > tolerance || Abs(my-ty) > tolerance {
        ; A locked pointer snaps back after MouseMove. Confirm before pausing.
        WaitMs(140)
        MouseGetPos &mx, &my
        if Abs(mx-tx) > tolerance || Abs(my-ty) > tolerance {
            if Abs(mx-tx)+Abs(my-ty) > Max(12,Px(4)) {
                WaitMs(130)
                MouseGetPos &mx, &my
                if Abs(mx-tx)+Abs(my-ty) > Max(12,Px(4))
                    BlockedPointer(tx,ty,mx,my)
            }
            return false
        }
    }
    return Abs(mx-tx) <= tolerance && Abs(my-ty) <= tolerance
        && !GetKeyState("LButton","P") && !GetKeyState("RButton","P") && !GetKeyState("MButton","P")
}

; Generate a fresh hover on every click, even when the last burst ended here.
RefreshHover(tx, ty, step) {
    if tx < Px(2) || tx >= gameView.w-Px(2) || !PointerReady(tx,ty,Px(2))
        return false
    offset := Round(scale*1.5) * (Mod(step,2) ? 1 : -1)
    side := tx+offset
    MouseMove side, ty, 0
    WaitMs(32)
    if !PointerReady(side,ty)
        return false
    MouseMove tx, ty, 0
    WaitMs(48)
    return PointerReady(tx,ty)
}

; One attempt is a burst. Leave the cursor where it is when a burst ends.
ClickBurst(label, x, y, source, target, attempt, maxAttempts := 0) {
    Guard()
    if !AimPoint(source,x,y,false,&tx,&ty)
        return 0
    autoButton := source = "@Auto"
    finderButton := target = "Easy|Finder"
    launchButton := source = "Easy" || source = "Party"
    ; A double press can close PLAY, refresh a list or switch Auto back off.
    singlePress := source = "Infinite" || InStr(source,"Options+") = 1 || autoButton || source = "Play" || finderButton || launchButton || label = "Raid lobby"
        || label = "Create tab" || label = "Create Dimension party" || source = "@Map" || source = "DungeonParty"
    toggle := InStr(source,"+Public") || InStr(source,"+Private")
        || InStr(source,"+HardNo") || InStr(source,"+HardYes")
    if GetKeyState("LButton","P") || GetKeyState("RButton","P") || GetKeyState("MButton","P")
        return 0
    MouseGetPos &mx,&my
    if mx != tx || my != ty
        MouseMove tx, ty, 0
    WaitMs(label = "Create tab" ? 180 : (attempt = 1 && !autoButton && !toggle && !launchButton ? 55 : 120))
    clicks := 0
    loop burstSize {
        Guard()
        if !ButtonReady(source,target,y)
            break
        if !RefreshHover(tx,ty,A_Index+attempt-1) {
            Status(label "  |  cursor blocked. Release the mouse and turn off Shift Lock.")
            break
        }
        ; A previous click may have taken effect during the hover.
        if !ButtonReady(source,target,y) || !AimStable(source,x,y,false,tx,ty) || !PointerReady(tx,ty)
            break
        if label = "Create tab" {
            ; Re-center on each fresh reading. Try either side of the label
            ; only within a measured tab, never outside the middle button.
            tabs := ReadLayout("Tabs")
            if !tabs
                break
            offset := attempt = 1 ? 0 : (attempt = 2 ? -1 : 1)*Round(14*gameView.cw/960)
            if offset && tabs.HasOwnProp("tabY") {
                MouseMove tx+offset,ty,0
                WaitMs(130)
                if !ButtonReady(source,target,y) || !AimStable(source,x,y,false,tx,ty) || !PointerReady(tx+offset,ty)
                    break
                tx += offset
            }
            WriteLog("Create tab  |  " tabs.kind "  |  client point " tx "," ty)
        }
        Guard()
        stamp := A_Now
        if (source = "Easy" || finderButton) && !CanEnterRaid(stamp)
            return clicks
        if IsObject(rotation) {
            ; Keep these deadlines across F3 and retry recovery.
            if source = "Play"
                rotation.playAfter := RouteClock()+3000
            if finderButton
                rotation.finderAfter := RouteClock()+4000
            if autoButton
                rotation.autoAfter := RouteClock()+4000
        }
        if IsObject(rotation) && rotation.stage = "dim" && source = "@Map"
            rotation.dim.mapped := true
        if IsObject(rotation) && launchButton {
            rotation.stage := "launch"
            rotation.raid := source = "Easy"
            rotation.joined := SubStr(stamp,1,10)
            rotation.sentAt := RouteClock()
            if rotation.hourly && rotation.raid && !rotation.queueStart
                rotation.queueStart := rotation.sentAt
            if source = "Party" && rotation.due = ""
                rotation.due := rotation.joined Format("{:02}",infiniteMinute) "00"
        }
        try {
            Click "Left Down"
            WaitMs(label = "Create tab" ? 155 : 85)
        } finally {
            Click "Left Up"
        }
        clicks += 1
        if label = "Create tab" {
            WaitMs(170)
            if PointerReady(tx,ty)
                MouseMove ClientX(285),ClientY(54),0
            gameView.frames.Clear()
        }
        if singlePress
            break
        ; Give toggles extra time to change before deciding whether to click again.
        WaitMs(toggle ? 330 : 140)
    }
    WriteLog(label "  |  attempt " attempt "/" (maxAttempts ? maxAttempts : clickLimit) "  |  clicks sent " clicks)
    return clicks
}


; Confirm the new page twice. During a teleport we instead wait for the old
; controls to disappear, then the caller verifies the lobby or battle.
MenuClick(label, x, y, source, target := "", gap := 2000) {
    global holdRun, rescan
    HideGamePanels()
    browserStep := target = "Infinite|Options|Party" || target = "Easy|Finder" || target = "@List"
        || source = "Infinite" || (source = "Options+Private" && target = "Party")
    limit := browserStep ? Min(3,clickLimit) : clickLimit
    deadline := RouteClock() + Max(source = "Play" && !IsObject(rotation) ? 180000 : 12000, limit*(gap+burstSize*800+800) + 4000)
    tries := 0, sent := 0, nextTry := 0, missingSince := -1, listReset := false
    watchPage := source = "Play" || target = "Easy|Finder" || label = "Create tab"
    stableSince := -1
    while RouteClock() < deadline {
        Guard()
        if DismissJoinEvent() {
            stableSince := -1, missingSince := -1
            continue
        }
        if IsObject(rotation) && LateLaunch(rotation)
            return "Battle"
        if (target = "Easy|Finder" || source = "Easy") && !CanEnterRaid(A_Now)
            return "Closed"
        reached := MenuState(target,y)
        if reached != "" {
            WaitMs(95)
            ; Accept a later page too, e.g. a loading Finder becoming Easy.
            confirmed := MenuState(target,y)
            if confirmed = reached || (watchPage && confirmed != "") {
                if watchPage
                    WriteLog(label "  |  advanced to " confirmed)
                return confirmed
            }
            stableSince := -1
            continue
        }
        ; A scrolled Create list is already on the right tab. Re-clicking
        ; Create cannot expose Infinite. Require two distinct verified maps.
        if target = "Infinite|Options|Party" && !listReset && MenuState("@List",0) != "" {
            MouseMove ClientX(320),ClientY(192),0
            WaitMs(150)
            if PointerReady(ClientX(320),ClientY(192)) && MenuState("@List",0) != ""
                && !InfinitePanel() && PointerReady(ClientX(320),ClientY(192)) {
                Guard()
                Click "WheelUp 15"
                listReset := true
                WriteLog("Create list verified  |  returned to top to find Infinite")
                Expect("Infinite",650,false)
                continue
            }
        }
        ; During click cooldown only the destination can advance the action.
        if target != "" && !watchPage && RouteClock() < nextTry {
            WaitMs(180)
            continue
        }
        if MenuState(source,y) = "" {
            stableSince := -1
            if missingSince < 0
                missingSince := RouteClock()
            if target = "" && sent && RouteClock()-missingSince >= 450
                return "Closed"
            if RouteClock()-missingSince >= (source = "Play" && !sent && !IsObject(rotation) ? 180000 : 5500)
                break
            WaitMs(140)
            continue
        }
        missingSince := -1
        if stableSince < 0
            stableSince := RouteClock()
        if watchPage && sent && RouteClock()-stableSince < 800 {
            WaitMs(120)
            continue
        }
        if tries >= limit && RouteClock() >= nextTry
            break
        if RouteClock() < nextTry {
            WaitMs(140)
            continue
        }
        WaitMs(tries ? 140 : 90)
        if MenuState(target,y) != "" || MenuState(source,y) = ""
            continue
        count := ClickBurst(label,x,y,source,target,tries+1,limit)
        if count {
            tries += 1
            sent += count
            stableSince := -1
            ; LaunchStep owns matchmaking immediately, even while PLAY is visible.
            if IsObject(rotation) && rotation.stage = "launch"
                return "Sent"
        }
        nextTry := RouteClock()+gap
        WaitMs(count && target != "" ? 95 : 200)
    }
    if browserStep && IsObject(rotation) && (tries >= limit || RouteClock() >= deadline) {
        SetSessionPause(true), rescan := true
        Status("Paused  |  Cannot confirm " label ". Keep the list visible and resume.")
        return ""
    }
    throw Error(label " unconfirmed after " tries " attempts, " sent " clicks. Rechecking.")
}

OpenPlayMenu() {
    return MenuClick("PLAY",525,274,"Play","Modes|DimensionMenu|Tabs|Party|Options|Infinite",3000)
}

Press(keys) {
    Guard()
    SendEvent keys
}

; Client geometry. Gameplay panels use a centered, uniformly scaled canvas.
; Edge-anchored HUD controls and recorded mouse events use the real client edges.
BindGameSize(w,h) {
    global scale, gameView
    scale := Min(w/576,h/324)
    cw := Round(576*scale), ch := Round(324*scale)
    gameView := {w:w,h:h,cw:cw,ch:ch,x:(w-cw)//2,y:(h-ch)//2,frames:Map()}
}

; Small, short-lived local images. Reuse the capture across checks of one page.
; Never reuse the frame from before a hover for the final press.
GameImage(edge := false) {
    v := gameView
    ; Center-bottom controls stay centered horizontally in wide windows.
    if edge = 2 && v.h = v.ch
        edge := false
    if v.w = v.cw && v.h = v.ch
        edge := false
    if v.frames.Has(edge) {
        f := v.frames[edge]
        if f.hwnd = gameWindow && RouteClock()-f.stamp < 70
            return f
    }
    Guard()
    x := edge = 1 ? v.w-v.cw : v.x, y := edge ? v.h-v.ch : v.y
    buf := CounterPixels(x,y,v.cw,v.ch,false,false,960,540)
    Guard()
    f := {buf:buf,x:x,y:y,hwnd:gameWindow,stamp:RouteClock(),matches:Map()}
    v.frames[edge] := f
    return f
}

ImageRGB(f,x,y) {
    if x < 0 || y < 0 || x >= 960 || y >= 540
        return 0
    return NumGet(f.buf,(y*960+x)*4,"UInt") & 0xFFFFFF
}

; Four samples per cell suppress thin outlines, lighting and compression artifacts.
CellError(f,x,y,d,goal) {
    r := 0, g := 0, b := 0
    for j in [y-d,y+d] {
        for i in [x-d,x+d] {
            c := ImageRGB(f,i,j)
            r += c>>16, g += (c>>8)&255, b += c&255
        }
    }
    return (Abs(r-4*(goal>>16))+Abs(g-4*((goal>>8)&255))+Abs(b-4*(goal&255)))/12
}

; Color thumbnails from the three mode illustrations and the PLAY gamepad.
; No background, usernames, reward values or countdowns form part of the reference.
VisualTemplates(which) {
    static tiles := [
        0x42071E,0x310A13,0x380913,0x4D0A18,0x940929,0xE50C54,0xBC0126,0xD60A36,
        0x730832,0xA30C64,0x48060A,0x93202D,0x420002,0x991D29,0xD41E54,0xC70C24,
        0xC4216E,0xF994C3,0xEB90C0,0xCC7EAF,0xC8313B,0xDC4E4D,0xF6A4D6,0xD95579,
        0xDF3F7E,0xDBA2D4,0xBD3F46,0x541D3B,0x92525C,0xFBBCE7,0xF9B8E5,0xAF5969,
        0xF2C2D6,0xF8D3E8,0xF9BBE5,0xFAB2E0,0xF9B4E0,0xDC71AE,0xCC909E,0xE49FCA,
        0x964EA3,0xDD80B4,0xF3C7E0,0xEBD8EF,0xE597D2,0xFAA8D8,0xEE8ABE,0x771B39,
        0x770438,0x2E0016,0x3A0015,0x2E041D,0x310122,0x24000E,0x32000E,0x7C0833,
        0x87023F,0x830A4C,0x5C0028,0x260015,0x16030A,0x260409,0xE64F72,0xF8B4E1,
        0x6A0028,0x54001F,0x4D0020,0x4E0220,0x822E4C,0x670735,0xF0495E,0xF46F96,
        0x2A000F,0x21000D,0x2C0010,0x782538,0xA82754,0xA00B23,0xBA0823,0x89091E,
        0xF3F8A6,0xF6FAC2,0xF8FACE,0xF8FADF,0xF9FAD6,0xF8FACA,0xF5F8AE,0xF0F894,
        0xF6FAB8,0xF7FACA,0xF8F9D2,0xF5F6C4,0xFAF8CC,0xF8FACE,0xE7DAA0,0xECE986,
        0xF5F4B9,0xF5F9C3,0xF4F0B3,0xEDE5A3,0xF2E69E,0xEFE48A,0xB78A46,0xBC7A3F,
        0x84714B,0xF4F3BA,0xF6F7BE,0xB9A682,0xE8808D,0xD5C68B,0xE2D477,0x9E592A,
        0xC6B984,0xDBDAAA,0x0E0303,0xECEAB6,0xF6F9C0,0xF6FAC2,0xF4F9AF,0xEDE27E,
        0x020000,0x020102,0x0B0302,0xF1E0A2,0xF7F6C1,0xE7E6A6,0xAAA064,0xCE863F,
        0x614F30,0x3F3924,0x2E2815,0x010000,0x040000,0xECD683,0x010000,0x050001,
        0xFBFBEC,0x755331,0x020001,0xCC924A,0x262210,0x7B6F4A,0x080001,0x4B3C26,
        0xF0E68A,0xD2B062,0x040000,0x030101,0x000000,0x745831,0x887147,0x5A4647,
        0xECE376,0xBB9954,0x9A644E,0x882A30,0x7B121D,0x8C6E38,0x66431E,0x020000,
        0xCEB0C6,0xFBF1FB,0xEEDAED,0xDCC6D7,0x9E7AA0,0xBBA2CE,0xB29ACD,0x9B8EB4,
        0xBD709F,0xF0B8E0,0xFAEBFA,0xFCFCFC,0xFDF7FC,0xFBFAFC,0xF3F2F5,0xF0EAFB,
        0xD190B8,0xAC4A8D,0xF1DFEE,0xD8D2D7,0xEBE5EA,0xE3DBE5,0xCFCAD5,0xBEAFD9,
        0xA7367B,0xBE7CAE,0xD2BFD1,0xE0D0E0,0xE0D8E0,0xD9CBE0,0x826B96,0x9C89B7,
        0x57183B,0x75465D,0x3A2E36,0x776878,0xA2879D,0xFAF6FE,0xCFD2E3,0x9E88BA,
        0x7D4262,0xF2DDEA,0xFBF8FA,0xF8F2F6,0xDCCCD9,0xFAF8FA,0xFBF9FA,0xF3ECF6,
        0x351524,0x361A26,0x170D14,0x1A1018,0xD1CACF,0xF0EAF0,0x92859F,0x4C3F62,
        0x44313A,0xF0E6EC,0xF0EAED,0x998D96,0x938394,0xBCB2BE,0xB0AAB4,0xCCC4D4,
        0xA5959E,0xA4959D,0xA799A1,0x837780,0x8E848E,0xB5ADB6,0xB0A7B4,0xACA2B2,
        0x988E92,0x9C9498,0xA29B9E,0x746A6E,0x7C7175,0xAAA4A9,0xAAA3A9,0xA69FA7]
    static pad := [
        0x495257,0xA6636B,0x503C3E,0x3E3236,0x614042,0xF86C81,0xF47987,0xF1647C,0x7D4951,0x3C2E30,0x462E31,0x874A59,0x434E56,
        0xD46C73,0x3D3534,0x4A3F40,0x483C3E,0x3E3234,0x5C4246,0x71414A,0x673A42,0x3C302E,0x37282C,0x674420,0x3E2C2D,0xAA5F72,
        0xA46B6B,0x3C3533,0x4E4445,0x625456,0x463C3D,0x302626,0x3D3136,0x2C2023,0x362C30,0x2E3857,0x3E252B,0x581B28,0x7C454E,
        0x513938,0x3D3634,0x4E4344,0x423638,0x3D3133,0x43393A,0x3D3133,0x463A3C,0x403234,0x3E3234,0x2F4431,0x3E2E30,0x382B2B,
        0x3D3234,0x3D3736,0x3E3637,0x474040,0x1F1818,0x3E3434,0x3C3233,0x423537,0x705A5F,0x3B2E30,0x3D3032,0x3E2F30,0x3C2E2F,
        0x3E3536,0x3D3837,0x3E3738,0x3E3737,0x413A3A,0x4A4041,0x3C3434,0x4B4041,0x403436,0x413335,0x3D3032,0x3E2F31,0x3D2F31,
        0x40383C,0x3C3A3B,0x3E383A,0x3A3234,0x372C2C,0x372C2B,0x372A2A,0x362929,0x342828,0x372A2A,0x3C3032,0x3E3032,0x3E3032,
        0x40383C,0x3C3A3B,0x373434,0x9C5256,0xCF666C,0xC4585F,0xC6585F,0xC4565E,0xC2545C,0xB5485A,0x342929,0x3E3234,0x3E3032,
        0x4E3632,0x353034,0xA6565A,0xC0585C,0xBF575B,0xC05662,0xC0525A,0xBF515A,0xCA5E68,0xC85664,0xAF4853,0x302822,0x38292A,
        0xB45E5A,0xB45A59,0xBA5659,0xBA5659,0xB85456,0xC35F66,0xCB666A,0xC85E66,0xC45962,0xB74C55,0xB84853,0xB64756,0xB74453,
        0x74252E,0x90353C,0xA1424A,0x98313C,0x9B303E,0xB04D55,0xBE5C62,0xB04A51,0xAE3240,0xB23646,0xB23E48,0xB93444,0xBA3244,
        0xFEFEFE,0xFEFDFB,0xA25763,0xFEFCF8,0xC88E92,0xAA4A52,0xAD4E54,0xAA3641,0xFEFEFC,0xFFFBFF,0xB52E3D,0xE4ABAE,0xFDFBF5,
        0x761528,0xFEFDFC,0xCA929C,0xFEFDF8,0xCC8E94,0xA1494E,0xCC7274,0xD16D7F,0xFFFDFD,0xFCF6F7,0xE0909B,0xB73444,0xFEFEFD]
    return which = "Play" ? pad : tiles
}

; Locate the three contiguous gradient strips above the artwork. Their spacing
; measures UI scale independently of the game resolution and top bar inset.
StripInk(f,x,y) {
    c := ImageRGB(f,x,y)
    return Max(c>>16,(c>>8)&255,c&255) > 138
}

StripRange(f,x,y) {
    if !StripInk(f,x,y)
        return 0
    l := x, r := x
    while l > 0 && x-l < 185 && StripInk(f,l-1,y)
        l -= 1
    while r < 959 && r-x < 185 && StripInk(f,r+1,y)
        r += 1
    return {l:l,r:r,c:(l+r)/2,w:r-l+1}
}

ModeArt(f) {
    ; Find a pair of equal bars at the same height. Infer the third even
    ; when the overlay or chat covers it. Verify identity from the artwork.
    for offset in ScanOrder(110,2) {
        row := 93+offset
        if row < 14 || row > 205
            continue
        for probe in [359,513,205,414,302,570] {
            if !StripInk(f,probe,row) || StripInk(f,probe,row-11) || StripInk(f,probe,row+11)
                continue
            bar := StripRange(f,probe,row)
            if !bar || bar.w < 72 || bar.w > 201
                continue
            top := row, bottom := row
            while top > row-11 && StripInk(f,probe,top-1)
                top -= 1
            while bottom < row+11 && StripInk(f,probe,bottom+1)
                bottom += 1
            if bottom-top < 2 || bottom-top > 12
                continue
            cy := (top+bottom)/2
            for side in [1,-1] {
                other := StripRange(f,Round(bar.c+side*bar.w*1.05),row)
                if !other || Abs(other.w-bar.w) > Max(7,bar.w*0.065)
                    continue
                pitch := Abs(other.c-bar.c)
                if pitch < bar.w || pitch > bar.w*1.15
                    continue
                k := pitch/153.5
                ; The mode panel is centered. Its middle bar is left of
                ; screen center by about 121 reference pixels.
                left := Min(other.c,bar.c), expected := 480-121*k
                cx := Abs(left-expected) < Abs(left+pitch-expected) ? left : left+pitch
                if Abs(cx-expected) > 40 || cy+386*k >= 540 || cx-224*k < 0 || cx+390*k >= 960
                    continue
                score := ModeArtworkCost(f,cx,cy,k)
                if score >= 0
                    return {x:cx,y:cy,k:k,kind:"Mode tiles",cost:score}
            }
        }
    }
    return 0
}

ModeArtworkCost(f,cx,cy,k) {
    tiles := VisualTemplates("Modes")
    votes := 0, total := 0
    loop 3 {
        tile := A_Index-1, errSum := 0
        loop 80 {
            n := A_Index-1
            x := Round(cx+(-214+153*tile+17*Mod(n,8))*k)
            y := Round(cy+(30+36*(n//8))*k)
            errSum += CellError(f,x,y,Max(1,Round(3*k)),tiles[80*tile+n+1])
            if errSum > 80*52
                break
        }
        if errSum > 80*52
            return -1
        if errSum <= 80*32
            votes += 1
        total += errSum
    }
    return votes >= 2 && total <= 240*34 ? total/240 : -1
}

PadScore(f,x,y,k,limit) {
    ref := VisualTemplates("Play"), sumErr := 0
    loop 169 {
        n := A_Index-1
        sx := x+Round((Mod(n,13)*5-30)*k)
        sy := y+Round(((n//13)*5-30)*k)
        sumErr += CellError(f,sx,sy,1,ref[n+1])
        if sumErr > limit*169 || (n = 51 && sumErr > 52*45)
            return 999
    }
    return sumErr/169
}

PadCandidate(f,x,y,k) {
    c := ImageRGB(f,x,y)
    if (c>>16) > 104 || (c&255) > 108 || ((c>>8)&255) > 106
        return false
    for dy in [-34,15] {
        c := ImageRGB(f,x,y+Round(dy*k))
        if (c>>16) < 133 || (c>>16)-((c>>8)&255) < 40
            return false
    }
    for dx in [-21,21] {
        c := ImageRGB(f,x+Round(dx*k),y-Round(9*k))
        if (c>>16) > 115 || (c&255) > 115
            return false
    }
    return true
}

PlayArt(f) {
    best := 25, found := 0
    if PadCandidate(f,875,457,1) {
        score := PadScore(f,875,457,1,best)
        if score < 10
            return {x:875,y:457,k:1,kind:"PLAY image",cost:Round(score,1)}
    }
    for k in [1,0.90,1.10,0.80] {
        loop 29 {
            y := 457+3*(A_Index-15)
            loop 29 {
                x := 875+3*(A_Index-15)
                if !PadCandidate(f,x,y,k)
                    continue
                cost := PadScore(f,x,y,k,best)
                if cost < best {
                    best := cost, found := {x:x,y:y,k:k,kind:"PLAY image",cost:Round(cost,1)}
                    if best < 6
                        return found
                }
            }
        }
        if best < 15
            break
    }
    if !found
        return 0
    ox := found.x, oy := found.y, k := found.k
    loop 5 {
        y := oy+A_Index-3
        loop 5 {
            x := ox+A_Index-3
            cost := PadScore(f,x,y,k,best)
            if cost < best {
                best := cost, found := {x:x,y:y,k:k,kind:"PLAY image",cost:Round(cost,1)}
            }
        }
    }
    return found
}

CloseRGB(a,b,tol) {
    return Abs((a>>16)-(b>>16)) <= tol && Abs(((a>>8)&255)-((b>>8)&255)) <= tol
        && Abs((a&255)-(b&255)) <= tol
}

; Existing screen samples form masks. Search the whole mask as one object.
; A match of a single button or an orange patch cannot identify the browser.
MaskHits(f,pts,dx,dy,unit,tol,first := 1,rad := 1) {
    hits := 0
    loop pts.Length-first+1 {
        pt := pts[A_Index+first-1]
        x := Floor((pt[1]+0.5)*unit)+dx, y := Floor((pt[2]+0.5)*unit)+dy
        if CloseRGB(ImageRGB(f,x,y),pt[3],tol)
            hits += 1
        else if rad && (CloseRGB(ImageRGB(f,x-1,y),pt[3],tol)
            || CloseRGB(ImageRGB(f,x+1,y),pt[3],tol) || CloseRGB(ImageRGB(f,x,y-1),pt[3],tol)
            || CloseRGB(ImageRGB(f,x,y+1),pt[3],tol))
            hits += 1
    }
    return hits
}

PanelHits(f,name,dx,dy) {
    row := patterns[name]
    return MaskHits(f,row,dx,dy,5/3,row[2],3)
}

; Use the frame, title, row edges and the button from one capture. The first
; Easy row still needs the independent title or raid illustration.
; 1.02. Match the heading independently of live listings. Blue separates
; pale glyphs from both the dark header and the orange Easy background.
FinderError(f,ref,x,y,step,limit) {
    total := 0, n := 0
    for stripe in ref {
        sx := x
        for sample in stripe {
            total += Abs((ImageRGB(f,sx,y)&255)-sample)
            n += 1, sx += step
        }
        if n >= 70 && total > n*limit*1.6
            return 999
        y += step
    }
    return total/n
}

; Low-resolution color references, in picker order, excluding the Limited badge.
; Each cell uses the same four-sample average as the mode selector.
RaidThumbnails() {
    static art := [
        [0x06032F,0x2D2242,0x0F0C33,0x3E385D,0xD3C0D8,0x3F3564,0x292A51,0x2A2A42,0x161031,0x48364F,0x615474,0x69466F,0x20153B,0x121644,0x1E213F,0x2B2D3D,0x0F092C,0x4B3C56,0x494067,0x8E6C81,0x18123A,0x382E48,0x25243E,0x303044,0x38386A,0x453552,0x28224E,0x0D0A36,0x251D41,0x3C3956,0x3A3241,0x433E4B,0x8E7DA4,0x5E5283,0x615381,0x69608E,0x7C5F7B,0x685E85,0x3A3758,0x3E3A4E,0x6E649E,0x8D7FB9,0x9488CA,0x53549C,0x50549A,0x404474,0x414674,0x5A516A],
        [0x593892,0x734D9A,0x3F3A4A,0x281E34,0x3E346C,0x656280,0x5B4968,0x302936,0x613C94,0x6D58B5,0xA49EBF,0x000209,0x585A83,0xC6C3D0,0x52486F,0x403845,0xB3BFEF,0xB1BFEB,0xB6B4C2,0x9499B2,0x9697B9,0x7072AC,0x4C446F,0x363148,0x726DB4,0x6165B6,0x5B529C,0x919CDF,0xA39FD1,0x5A5888,0x5F6181,0x4F5465,0x3D4968,0x747EAF,0x9DAADC,0x8784B2,0x7579B4,0x3E3C72,0x525477,0x4A4B63,0xB8D2F6,0xA6C6F8,0xACCBF8,0xA8CCFB,0x8DCAC5,0x95A8C2,0x798595,0x666E78],
        [0x240000,0x721A00,0x841204,0xFA880B,0xEE8E00,0x770303,0x711E0C,0x472F25,0x390B0A,0x9E2000,0x930405,0x9D0C04,0xF2721C,0x860800,0x4D1E14,0x33231C,0x781C06,0x660B04,0xBC0403,0xAC090A,0x3E0101,0x160704,0x562718,0x44281F,0x0C0606,0x040000,0x181312,0x000000,0x000000,0x0F0C09,0x4D2216,0x2A2022,0x1D130C,0x050403,0x1A1612,0x000000,0x000000,0x0F0C0A,0x161615,0x201E1E,0x060000,0x140804,0x211005,0x000000,0x030202,0x0E0A0A,0x21140F,0x1E1F1E],
        [0x8E98E9,0x38449A,0x323F98,0x2F3B94,0x313E9B,0x0F1F70,0x111B4D,0x252E49,0x086ACC,0x243A94,0x22459F,0x122073,0x3955A5,0x1D276A,0x141A36,0x2A3049,0x1A6ECA,0x0353B2,0x4073C7,0x287AD0,0x153082,0x162A71,0x35457A,0x2F395E,0x014CAC,0x0C74C6,0x4094DE,0x1E347A,0x0F4AA8,0x3E67AA,0x264277,0x2E3C5F,0x314688,0x8CD3F3,0x054695,0x1C64BC,0x4088E2,0x3E74AC,0x30467D,0x2F3758,0x34478E,0x6279CA,0x081443,0x2E4893,0x2656B6,0x405499,0x223468,0x303C5E],
        [0x020328,0x00001A,0xFFCD44,0x0C21B2,0x000036,0x000030,0x121131,0x282C62,0x2628B0,0x1C209F,0x060635,0x2D40C6,0x000047,0x00002E,0x161536,0x1E2659,0x393CA7,0x1C1C78,0x09061C,0x2122A8,0x7674C8,0x42447C,0x424581,0x3C3F67,0x121081,0x000037,0x1E0729,0x2222A8,0x1B0D54,0x181A5F,0x412C50,0x2B2C56,0x2120AA,0x201EA6,0x0E052A,0x141056,0x766E98,0x1F1E76,0x2C2D7E,0x212347,0x201893,0x8068B4,0x503449,0x221A9F,0x211793,0x201F88,0x22216F,0x262559],
        [0x442C22,0x4E2928,0x4C2E25,0x563435,0x553535,0x4E2E2E,0x452222,0x412929,0x9E4B47,0x9F5B54,0x9C5850,0x92423E,0x924640,0xAB6C60,0x785851,0x604A46,0x9F4942,0xA34A44,0x83332D,0xA6645A,0xB57464,0xA26458,0x78534E,0x5C4540,0xC87F70,0xC77E70,0xB97364,0x80453B,0x783B32,0x915D52,0x78534C,0x5C443F,0xB66A5C,0xBA6F5E,0xB76C60,0xB56F60,0xB66F61,0x905C51,0x78524C,0x5C4440,0x97594E,0x6E342A,0x6E3830,0x501E1A,0x4D1D1A,0x45201C,0x3C1C1C,0x3D2D2C],
        [0x5A55E2,0x5746F6,0x6654F9,0x469BB5,0x2E63B5,0x1F5FBC,0x285992,0x1E4C6E,0x848FED,0x3A54C7,0x2A69BE,0x7094F9,0x2C6692,0x0961D0,0x1B417D,0x26465E,0x5B74E1,0x3467AC,0x1366C6,0x3487E5,0x4A667C,0x1667AC,0x4B6F8A,0x3F5A69,0x0261CC,0x4C88C2,0x7B84AC,0x66A4CC,0x84C9EA,0x6BB0C8,0x72959F,0x466777,0xB1C6D7,0x317DB4,0xBCD1E4,0x6ECEFA,0x8CDFF7,0x7CABC2,0x517C98,0x476479,0x84A4C4,0x97A2AF,0xCBD9E6,0xCBCCD5,0x70BEE1,0x5FA4C0,0x5E809C,0x4A647B],
        [0x6B5E53,0x342F30,0x473031,0x211817,0x201810,0x2D342F,0x403131,0x382F30,0x403024,0x362E2A,0x452C2F,0x845A56,0x37572C,0x4A503A,0x453736,0x3A3433,0x433E3A,0x524140,0x3C2A2E,0x7A5650,0x2C4D28,0x2D3A1D,0x342E2D,0x3A3432,0x4B4F46,0x8D8075,0x3B2F2E,0x73504B,0x5F6147,0x2D382B,0x38322E,0x363331,0x60634A,0xA58E68,0xA6885B,0x7A6754,0xA99054,0x5F4A28,0x5A462E,0x554B3E,0x62664C,0x616638,0x6D622B,0xDAB474,0xD2AC6E,0xB89E6E,0x8B7855,0x746952],
        [0x584175,0x1A0A29,0x662A8E,0x000000,0x0D081E,0x231740,0x261C3A,0x232428,0x544280,0x5D4F8F,0xA072C6,0x030217,0x050319,0x221845,0x29243E,0x24252A,0xB2A2CE,0xB46ED6,0x918AAC,0x303E54,0x343842,0x2C1D4C,0x2F2844,0x2D2D35,0x85648C,0xFEFCFE,0xE1F0F6,0x7B8090,0x60667D,0x3E3E58,0x9A98A4,0x5D6874,0x2A2344,0x403369,0x3A2C64,0xDEDEEE,0x7A8196,0x40405C,0x9E9CA8,0x52545A,0x1E2138,0x3A2C62,0xA29BD1,0xAAACBC,0x636882,0x4F3F74,0x4F446D,0x3A3D44],
        [0xB38C69,0xFEE4C4,0xDEB996,0xD2B292,0xFBE0BF,0xF9DBBB,0xAA9680,0x75675B,0xAC8E60,0xDBC3A0,0xB88D64,0xAE8B69,0xC09268,0xB88B62,0x7A624D,0x635748,0xA2714A,0xA88553,0xB89A67,0xB48F6A,0x9C7653,0x916C4A,0x6A5A48,0x4D4635,0x6C4E36,0x553C23,0x6D5630,0x7C7436,0x855C3D,0x6E583E,0x6B5C50,0x443C2F,0x8E6F56,0x4E341B,0x596C1D,0x44481A,0x3C3810,0x5F5044,0x66544E,0x372E28,0xA3836E,0x7A6046,0x7C704F,0x2C260A,0x4E4020,0x5F5040,0x807264,0x625950]]
    return art
}

ThumbnailCost(f,x,y,ref) {
    total := 0, n := 0
    loop 6 {
        sx := x
        loop 8 {
            n += 1
            total += CellError(f,sx,y,2,ref[n])
            sx += 14
        }
        y += 11
    }
    return total/48
}

; Measure the tab row in the centered game viewport. Require the two
; gutters, button edges and the white X. A solid grey panel is not a tab row.
TabCenter(f) {
    if !f.matches.Has("tabCenter")
        f.matches["tabCenter"] := MeasureTabs(f)
    return f.matches["tabCenter"]
}

; Measure three equal-width buttons along an uninterrupted margin.
; Long translated labels can cover nearly the full width at mid-height.
TabGeometry(f) {
    if !f.matches.Has("geometry")
        f.matches["geometry"] := FindTabEdges(f)
    return f.matches["geometry"]
}

FindTabEdges(f) {
    for offset in ScanOrder(42,2) {
        y := 115+offset, start := 0, count := 0, first := 0, middle := 0, last := 0, width := 0
        ; Reject unrelated HUD frames before scanning a complete row.
        if !CloseRGB(ImageRGB(f,461,y),0x312C2F,16) || !CloseRGB(ImageRGB(f,373,y),0x312C2F,16)
            continue
        loop 320 {
            x := 302+A_Index
            if CloseRGB(ImageRGB(f,x,y),0x312C2F,16) {
                if !start
                    start := x
                continue
            }
            if !start
                continue
            size := x-start, center := Floor((x+start)/2), start := 0
            if size < 58 || size > 96
                continue
            if !count {
                first := center, width := size
            } else if Abs(size-width) > 8
                break
            if count = 1
                middle := center
            if count = 2
                last := center
            count += 1
        }
        if count != 3 || Abs(middle-463) > 14 || Abs(last+first-2*middle) > 4
            continue
        pitch := last-middle
        if pitch < 71 || pitch > 103 || pitch-width < 3 || pitch-width > 19
            continue
        ; Use the whole row to find its top and bottom, bridging the text.
        top := y, bottom := y
        for sign in [-1,1] {
            misses := 0
            loop 49 {
                row := y+sign*A_Index, hits := 0
                for col in [first,middle,last] {
                    for side in [-1,1] {
                        if CloseRGB(ImageRGB(f,col+side*Floor(width*0.455),row),0x312C2F,19)
                            hits += 1
                    }
                }
                if hits >= 3 {
                    top := Min(top,row), bottom := Max(bottom,row), misses := 0
                } else {
                    misses += 1
                    if misses >= 13
                        break
                }
            }
        }
        if bottom-top < 24 || bottom-top > 45
            continue
        cy := Round((top+bottom)/2), cross := last+Round(pitch*0.87)
        for delta in ScanOrder(6,1) {
            if BagCross(f,cross+delta,cy-3) || BagCross(f,cross+delta,cy-2) || BagCross(f,cross+delta,cy-1) || BagCross(f,cross+delta,cy)
                return {cy:cy,create:middle,finder:last,close:cross+delta}
        }
    }
    return 0
}

MeasureTabs(f) {
    geo := TabGeometry(f)
    if geo
        return geo.cy
    start := 0
    loop 108 {
        y := 74+A_Index, edges := 0
        if !CloseRGB(ImageRGB(f,420,y),0x312C2F,13) && !CloseRGB(ImageRGB(f,505,y),0x312C2F,13) {
            for x in [350,405,433,489,518,577] {
                if CloseRGB(ImageRGB(f,x,y),0x312C2F,15)
                    edges += 1
            }
        }
        if edges >= 4 {
            if !start
                start := y
            continue
        }
        if !start
            continue
        h := y-start, cy := Floor((start+y)/2), start := 0
        if h < 25 || h > 41
            continue
        arms := 0
        for sign in [-1,1] {
            for side in [-1,1] {
                loop 11 {
                    px := 620+side*6+A_Index-6
                    if (ImageRGB(f,px,cy+sign*6)&255) > 155 {
                        arms += 1
                        break
                    }
                }
            }
        }
        if arms >= 3
            return cy
    }
    return 0
}

; The body shifts slightly less than the tabs when the menu changes size.
MenuShift(f) {
    cy := TabCenter(f)
    return cy ? Round((cy-126)*0.75) : 0
}

ChristmasPanel(f) {
    static scene := [0x8F72BE,0xA669CB,0x71619E,0x9471C0,0x5756BD,0x3A3577,0x625EB0,0x464387,0x6D4BAA,0xB36AC0,0x6A478B,0x7B6FC0,0x5D549E,0xAC84DE,0x615AA4,0x585290,0x484384,0x8363A8,0xC483D1,0x2E3990,0x483A94,0xF9D4FF,0x6467B5,0x5C589B,0x222547,0x212B5A,0x544C8A,0x2E327D,0x3E387D,0xFEE4FF,0x604E8D,0xAFCCF4,0x1B1D4A,0x413C72,0xFADFFC,0x302C69,0x28285F,0xCC97DE,0x292E71,0xA7CEE9,0x2C2958,0x2D3266,0x525293,0xA292CB,0x565080,0x49446C,0x4E5491,0x443187]
    if ThumbnailCost(f,379,185,scene) <= 20
        return true
    shift := MenuShift(f)
    for dy in ScanOrder(4,2) {
        for dx in ScanOrder(2,2) {
            if ThumbnailCost(f,379+dx,185+shift+dy,scene) <= 20
                return true
        }
    }
    return false
}

RaidPicture(f,x,y,wanted) {
    refs := RaidThumbnails()
    ; Anchor to the row button, then compare all raids at the same
    ; alignment. A near tie is never enough to choose a listing.
    score := 256, bx := x, by := y
    for dy in [0,3,-3] {
        for dx in [0,3,-3] {
            cost := ThumbnailCost(f,x-258+dx,y-42+dy,refs[wanted])
            if cost < score {
                score := cost, bx := x+dx, by := y+dy
            }
            if score <= 12
                break
        }
        if score <= 12
            break
    }
    if score > 21
        return false
    idx := 0
    for ref in refs {
        idx += 1
        if idx != wanted && ThumbnailCost(f,bx-258,by-42,ref) < score+9
            return false
    }
    return true
}

NamedRaid(f,hit,word,wanted) {
    ; Only scroll a list with the actual Group Finder heading. Locate the
    ; orange bands first so the same code works between scroll stops.
    hit.named := wanted
    ; The grey scrollbar reaches the bottom at the last listing.
    hit.atEnd := CloseRGB(ImageRGB(f,636+hit.x,446+hit.y),0x8C8B8E,30)
        && CloseRGB(ImageRGB(f,636+hit.x,457+hit.y),0x8C8B8E,30)
    x := 607+hit.x, top := 164+hit.y, bottom := 463+hit.y, start := 0
    loop 301 {
        line := top+A_Index-1
        if line <= bottom && CloseRGB(ImageRGB(f,x-22,line),0xFF6243,53)
            && CloseRGB(ImageRGB(f,x+22,line),0xFF9349,53) {
            if !start
                start := line
            continue
        }
        if !start
            continue
        h := line-start, y := Floor((line+start-1)/2), start := 0
        if h < 16 || h > 25 || y-44 < top || y+15 > bottom
            continue
        if !RaidPicture(f,x,y,wanted)
            continue
        for dy in ScanOrder(2,1) {
            for dx in ScanOrder(4,1) {
                if FinderError(f,word,x-18+dx,y-6+dy,1,42) < 42 {
                    hit.easy := true, hit.joinX := x+dx, hit.joinY := y+dy, hit.kind := "Easy raid"
                    return hit
                }
            }
        }
    }
    return hit
}

FinderImage(f) {
    static heading := [[145,167,168,14,106,35,34,34,32,35,38,91,34,34,34,34,34,34,34,34,34,34,35,34,35,35,35,35,35,34,34,34,34,34,34,34,34,34,38,6,32,34,34,34,34,34,34,34,34,160,14,34,34,34,34,34,35,34,34,34,34,34,34,162,37,8,32,173,21,34],
        [180,78,67,7,89,173,162,82,34,162,161,99,121,176,11,34,10,175,65,34,32,74,176,174,103,39,104,105,173,8,159,11,169,8,63,177,11,35,147,188,98,105,175,10,30,10,111,177,11,187,5,161,167,8,106,13,174,30,148,65,166,9,182,143,128,203,122,204,149,94],
        [180,199,208,10,103,201,5,206,143,95,58,95,203,5,22,32,78,45,207,22,13,205,16,206,124,109,6,167,11,172,189,2,198,2,126,16,142,30,10,156,2,167,11,175,30,8,159,7,185,181,3,48,144,71,206,86,99,30,15,97,146,63,146,172,3,208,18,198,3,204],
        [180,49,18,10,103,205,14,207,150,69,113,99,11,116,85,32,200,2,204,21,13,208,4,209,124,77,6,176,6,177,186,0,200,2,94,4,135,28,8,161,0,176,6,174,28,8,133,6,174,183,3,111,137,77,178,191,5,32,8,176,66,174,88,180,7,214,4,200,5,202],
        [119,38,32,11,70,133,27,135,16,133,59,63,112,133,23,34,81,127,131,29,35,31,91,210,79,54,32,94,133,27,62,135,126,2,137,132,28,34,32,123,84,92,133,28,35,8,152,134,27,121,5,137,88,52,10,168,31,35,31,134,14,129,38,117,28,111,106,129,19,136],
        [34,36,34,34,34,34,34,32,35,34,34,35,34,34,34,34,34,37,36,34,31,131,163,55,28,36,34,34,36,32,34,36,34,15,84,30,34,34,33,34,34,34,36,35,34,10,102,30,34,34,36,32,36,15,171,37,32,34,34,34,37,34,37,34,36,34,37,34,34,34]]
    static easyWord := [[73,74,73,62,63,64,65,64,65,67,72,73,74,72,74,73,74,74,75,74,75,75,77,76,76,75,75,76,76,75,77,77,78,77,77,76],
        [74,72,114,185,182,188,188,186,187,155,108,72,74,71,74,72,74,74,76,74,75,73,76,75,77,74,75,75,76,74,77,77,79,76,78,76],
        [71,69,153,240,240,244,244,242,242,202,107,73,74,72,74,73,74,74,75,74,75,73,73,76,76,75,75,76,76,75,77,77,78,77,77,76],
        [74,71,153,246,225,162,163,162,163,140,85,83,92,131,134,118,106,76,78,81,83,134,138,125,113,85,95,125,117,79,82,90,101,127,120,80],
        [73,72,153,246,197,67,79,78,79,80,80,125,181,218,219,207,154,69,77,90,160,216,218,208,181,78,158,207,161,77,82,99,169,200,140,80],
        [74,71,153,248,218,170,174,173,171,58,52,219,216,191,189,228,231,124,98,165,219,205,198,197,197,66,106,231,220,73,87,140,209,219,143,76],
        [71,72,153,248,248,242,242,240,235,39,63,135,135,87,78,176,231,177,88,181,219,160,95,111,114,77,64,220,231,104,83,164,212,201,132,76],
        [74,71,153,246,229,182,184,180,175,60,73,142,184,220,225,234,244,197,108,142,202,244,239,203,166,83,85,159,212,193,104,218,227,98,89,76],
        [73,72,153,246,198,76,87,85,87,74,94,223,220,185,185,209,244,196,111,98,136,213,244,242,240,96,87,133,208,207,148,227,206,78,90,76],
        [74,71,153,246,204,124,131,127,128,113,172,242,184,72,84,187,235,192,107,106,115,81,61,205,233,141,99,92,171,244,235,240,180,80,85,76],
        [71,72,153,246,242,223,223,219,220,188,147,242,232,174,181,235,235,192,90,187,198,177,173,224,233,103,100,86,140,248,248,233,158,84,84,76],
        [74,72,148,224,220,222,222,224,224,178,70,172,199,222,210,139,205,175,92,125,180,221,220,206,151,74,80,54,45,212,219,192,118,76,78,76],
        [73,78,89,127,127,130,130,132,132,106,93,91,112,138,117,104,118,111,99,86,96,140,141,122,110,80,79,38,26,195,219,148,115,77,77,76],
        [74,71,72,70,72,70,73,71,72,71,72,72,73,71,75,72,74,74,76,74,75,75,77,75,77,76,90,224,220,240,221,57,77,76,78,76],
        [71,71,72,71,71,71,73,72,72,72,72,73,74,72,74,73,74,75,75,74,75,75,77,76,76,77,83,231,231,214,153,75,76,77,77,76],
        [76,74,75,75,77,74,77,75,76,77,78,76,78,76,78,76,78,76,78,78,79,77,80,80,81,81,82,38,38,57,67,79,81,80,82,80]]
    best := 49, hit := 0
    ; A translated search over the title. Check the three tabs as well,
    ; without requiring the orange and pink border to land on exact pixels.
    for dy in ScanOrder(36,1) {
        for dx in ScanOrder(25,1) {
            if (ImageRGB(f,419+dx,159+dy)&255) < 105 || (ImageRGB(f,419+dx,153+dy)&255) > 102
                continue
            if (ImageRGB(f,518+dx,159+dy)&255) < 85 && (ImageRGB(f,517+dx,159+dy)&255) < 85
                continue
            if !CloseRGB(ImageRGB(f,347+dx,118+dy),0x312C2F,33)
                || !CloseRGB(ImageRGB(f,431+dx,118+dy),0x312C2F,33)
                || !CloseRGB(ImageRGB(f,515+dx,118+dy),0x312C2F,33)
                continue
            cost := FinderError(f,heading,419+dx,155+dy,2,best)
            if cost < best {
                best := cost, hit := {x:dx,y:dy+5,k:1,kind:"Group Finder",finder:true,easy:false}
                if best < 12
                    break
            }
        }
        if best < 12
            break
    }
    if !hit && raidChoice > 1 {
        ; The title may be translated or blurred. Only accept the fallback
        ; with the requested illustration, an Easy button and a tab frame.
        cy := TabCenter(f)
        if cy {
            trial := {x:0,y:cy-121,k:1,kind:"Group Finder",finder:true,easy:false}
            trial := NamedRaid(f,trial,easyWord,raidChoice-1)
            if trial.easy
                return trial
        }
    }
    if !hit
        return 0
    if raidChoice > 1
        return NamedRaid(f,hit,easyWord,raidChoice-1)
    ; Stay inside the top row. Never fall through to the next listing.
    best := 44
    for dy in ScanOrder(12,1) {
        for dx in ScanOrder(9,1) {
            x := 607+hit.x+dx, y := 228+hit.y+dy
            if !CloseRGB(ImageRGB(f,x-23,y),0xFF6941,53) || !CloseRGB(ImageRGB(f,x+23,y),0xFF9549,53)
                continue
            if !CloseRGB(ImageRGB(f,x-21,y-6),0xFF6941,58) || !CloseRGB(ImageRGB(f,x+21,y+6),0xFF9549,58)
                continue
            if (ImageRGB(f,x-15,y)&255) < 139 || (ImageRGB(f,x-15,y-4)&255) < 136
                continue
            cost := FinderError(f,easyWord,x-18,y-6,1,best)
            if cost < best {
                best := cost, hit.easy := true, hit.kind := "Easy raid"
                hit.joinX := x, hit.joinY := y
                if best < 12
                    return hit
            }
        }
    }
    return hit
}

BrowserArt(f) {
    live := FinderImage(f)
    if live
        return live
    ; A live Join listing can have the same title colors as Finder.
    ; Only FinderImage verifies the heading or the requested raid artwork.
    geo := TabGeometry(f)
    if geo
        return {x:geo.create-463,y:geo.cy-121,k:1,kind:"Browser tabs",finder:false,easy:false,geo:geo}
    ; Prefer the unshifted tabs and close icon over a displaced grey title mask.
    if PanelHits(f,"BrowserFrame",0,0) >= 8 && PanelHits(f,"Tabs",0,0) >= 5
        && (ImageRGB(f,620,124)&255) > 150 && (ImageRGB(f,615,118)&255) > 125
        && (ImageRGB(f,626,129)&255) > 125 && PanelHits(f,"FinderTitle",0,0) < 5
        return {x:0,y:5,k:1,kind:"Browser tabs",finder:false,easy:false}
    best := -1, found := 0
    for dy in ScanOrder(38,2) {
        for dx in ScanOrder(24,2) {
            if !CloseRGB(ImageRGB(f,307+dx,184+dy),0xFD864B,50)
                && !CloseRGB(ImageRGB(f,309+dx,150+dy),0xFD864B,47)
                && !CloseRGB(ImageRGB(f,312+dx,240+dy),0xFD834B,47)
                continue
            if !CloseRGB(ImageRGB(f,674+dx,187+dy),0xFF5767,52)
                && !CloseRGB(ImageRGB(f,667+dx,155+dy),0xFF5767,46)
                && !CloseRGB(ImageRGB(f,677+dx,250+dy),0xFF5767,46)
                continue
            frameHits := PanelHits(f,"BrowserFrame",dx,dy)
            tabs := PanelHits(f,"Tabs",dx,dy)
            if (frameHits < 8 && tabs < 5) || (dx || dy) && (frameHits < 7 || tabs < 4)
                continue
            titleHits := PanelHits(f,"FinderTitle",dx,dy)
            rowHits := PanelHits(f,"RowEdges",dx,dy)
            joinHits := PanelHits(f,"Easy",dx,dy)
            titleOk := titleHits >= 5
            easy := rowHits >= 3 && joinHits >= 5 && (titleOk || PanelHits(f,"RaidArt",dx,dy) >= 2)
            quality := frameHits+tabs+titleOk*3+easy*8-(Abs(dx)+Abs(dy))*0.045
            if quality > best {
                found := {x:dx,y:dy,k:1,kind:easy ? "Easy raid" : (titleOk ? "Group Finder" : "Browser tabs"),
                    easy:easy,finder:titleOk || easy}
                best := quality
            }
        }
    }
    return found
}

ScanOrder(limit,step) {
    static orders := Map()
    key := limit "/" step
    if !orders.Has(key) {
        seq := [0]
        loop limit//step
            seq.Push(A_Index*step,-A_Index*step)
        orders[key] := seq
    }
    return orders[key]
}

InventoryHeader(f) {
    ; A cropped or enlarged Bag can lose its X. Veto raid recognition
    ; when the loadout and mass-sell controls share the same baseline.
    loop 23 {
        y := 42+A_Index*4, orange := 0, green := 0
        loop 58 {
            x := 404+A_Index*6
            c := ImageRGB(f,x,y), r := c>>16, g := (c>>8)&255, b := c&255
            if x <= 630 && OrangeButton(c)
                orange += 1
            if x >= 563 && g > 104 && g-r > 30 && g-b > 12
                green += 1
        }
        if orange >= 12 && green >= 8
            return true
    }
    return false
}

; Confirm the orange reward heading in the same region used by MatchesPanel.
RaidHeading(f,dx,dy) {
    bands := 0, total := 0
    loop 8 {
        left := 675+dx+(A_Index-1)*10, count := 0
        loop 10 {
            row := 134+dy+2*(A_Index-1)
            for offset in [0,3,6,9] {
                c := ImageRGB(f,left+offset,row)
                r := c>>16, g := (c>>8)&255, b := c&255
                if r > 160 && r-g > 48 && r-b > 56
                    count += 1
            }
        }
        if count >= 2
            bands += 1
        total += count
    }
    return total >= 15 && bands >= 4
}

RaidResultArt(f) {
    static pts := [[333,269,0xF47E4F],[1814,440,0xFD456A],[318,394,0xF57F51],
        [590,130,0x282934],[600,209,0xF8FAF9],[900,310,0xD97145],[1471,303,0xFC5F47],
        [1321,322,0x1C1C29],[960,226,0x1E1E2C],[1040,980,0x161420],[425,200,0xF8F8F5]]
    best := 0, found := 0
    for dy in ScanOrder(36,3) {
        for dx in ScanOrder(18,3) {
            if !CloseRGB(ImageRGB(f,156+dx,126+dy),0xF47E4F,57)
                && !CloseRGB(ImageRGB(f,149+dx,184+dy),0xF57F51,57)
                continue
            if !CloseRGB(ImageRGB(f,850+dx,206+dy),0xFD456A,56)
                && !CloseRGB(ImageRGB(f,689+dx,142+dy),0xFC5F47,56)
                continue
            hits := MaskHits(f,pts,dx,dy,960/2048,48)
            score := hits-0.04*(Abs(dx)+Abs(dy))
            if hits >= 8 && score > best {
                found := {x:dx,y:dy,k:1,kind:"Raid rewards"}
                best := score
            }
        }
    }
    return found
}

; The in-battle raid stripe is a separate right-edge indicator. Require its
; red emblem, gradient and a horizontal orange band at the same displacement.
RaidBadgeArt(f) {
    for dy in ScanOrder(28,2) {
        for dx in ScanOrder(16,2) {
            if !CloseRGB(ImageRGB(f,853+dx,345+dy),0xEB3C2D,56)
                && !CloseRGB(ImageRGB(f,851+dx,352+dy),0xE14B3C,56)
                continue
            if PanelHits(f,"RaidBadge",dx,dy) < 8
                continue
            stripes := 0
            loop 10 {
                x := 870+dx+A_Index*5
                if CloseRGB(ImageRGB(f,x,345+dy),0xFF956D,46)
                    || CloseRGB(ImageRGB(f,x,346+dy),0xFF956D,46)
                    stripes += 1
            }
            if stripes >= 7
                return {x:dx,y:dy,k:1,kind:"Raid badge"}
        }
    }
    return 0
}

; Native-resolution checks retain thin details lost during reduction.
NativePattern(name,shiftY := 0) {
    row := patterns[name], need := row[1]
    hud := name = "RaidBadge" || name = "Play" || name = "Battle" || name = "DungeonHUD"
    bottom := name = "Auto" || name = "On" || name = "AutoGlow" || hud
    loop row.Length-2 {
        pt := row[A_Index+2]
        sx := hud && pt[1] > 450 ? EdgeX(pt[1]) : ClientX(pt[1])
        sy := bottom ? EdgeY(pt[2]) : ClientY(pt[2])
        if CloseRGB(PixelGetColor(sx,sy+shiftY),pt[3],row[2])
            need -= 1
        if !need
            return true
        if need > row.Length-2-A_Index
            return false
    }
    return false
}

; Require matching Infinite artwork and the action for the SAME page.
; Cache only within one capture. AimStable forces a fresh match before input.
InfinitePanel() {
    f := GameImage()
    if !f.matches.Has("infinitePanel") {
        m := ReadLayout("Tabs")
        panel := 0
        if m && (!m.finder || (IsObject(rotation) && rotation.dimension && !rotation.raid))
            panel := LocateInfinite(f,m.x,m.y)
        else if !m && IsObject(rotation) && rotation.dimension && !rotation.raid
            && (NativePattern("Options") || NativePattern("Party") || NativePattern("Infinite"))
            panel := LocateInfinite(f,0,0)
        f.matches["infinitePanel"] := panel
    }
    return f.matches["infinitePanel"]
}

; Match the actual illustration and the adjacent controls on the same frame.
; The list banner has a different crop from the party settings banner.
InfiniteBrowser(f) {
    static settings := [0x9F9098,0x6C0228,0x69123B,0xB06FA0,0x9E4892,0x8C4786,0xBE5AB3,0x804585,0x53024A,0x691340,0xE4B8E0,0xB46AB2,0xDC6EC8,0xCF74D2,0xCE78E0,0xAC75E2,0x48004C,0x915DAA,0x9344AD,0xB683E1,0xC185EA,0xAE8AF0,0xA78DF8,0xA0A6F8,0x5436A1,0xB29DE4,0x806FCD,0xA792F8,0xACA5FD,0xB1B8FC,0xAAB5F8,0xA4C0F6,0x875AEE,0xB18AFB,0x8D7CDE,0xADA3FA,0xB0C2FB,0xACD2FB,0xA2CBF3,0x9DCAEF,0x9971FB,0x9E82FE,0x919CE9,0x8CABE9,0xA7CAF4,0xB4E2F8,0xA2D1F0,0x9FC7EC]
    static listing := [0xC2B6B9,0x690329,0x651238,0xBB6CA7,0x953E8A,0x864080,0xB858B0,0x7D4689,0x440243,0x681340,0xDBAFD8,0xBC6EB8,0xD86EC7,0xCE74D2,0xD078DF,0xAA75E0,0x460048,0x9361A7,0x9A4CB0,0xBA82E0,0xC486EC,0xAC8AF0,0xA28CF4,0x9FA6F7,0x5F41AD,0xBBA9EA,0x8675D2,0xA993F8,0xADA6F9,0xAFB6FB,0xACB7FA,0xA0C0F5,0x845AED,0xBA9AFE,0x9486E4,0xAFA6F9,0xAFC4FB,0xABD3FA,0xA2CBF2,0x9ECAEF,0x9773FA,0x9C86FE,0x929DEF,0x90B1EE,0xA8CCF6,0xB4E2FA,0xA3D0EE,0xA0C6E8]
    cy := TabCenter(f)
    ; A verified native browser can lose tab edges under hover or localization.
    ; Require the same artwork and adjacent controls in either case.
    shift := cy ? Round((cy-126)*0.75) : 0
    for delta in ScanOrder(8,2) {
        dy := shift-5+delta
        list := InfiniteAction(f,341,372,172,0,dy+7)
            && (InfiniteAction(f,341,372,131,0,dy+7) || InfiniteAction(f,341,372,213,0,dy+7))
        setup := InfiniteAction(f,211,265,184,0,dy+3) && InfiniteAction(f,330,372,264,0,dy+3)
        party := !setup && InfiniteAction(f,328,369,222,0,dy+3)
            && MaskHits(f,patterns["DungeonParty"],0,dy+3,5/3,42,3) >= 5
        if !list && !setup && !party
            continue
        for dx in ScanOrder(4,2) {
            if party && ThumbnailCost(f,379+dx,190+dy,settings) <= 20
                return {page:"Party",x:dx,y:dy+3,access:""}
            if setup && ThumbnailCost(f,379+dx,190+dy,settings) <= 20 {
                green := MaskHits(f,patterns["Private"],0,dy+3,5/3,48,3)
                red := MaskHits(f,patterns["Public"],0,dy+3,5/3,48,3)
                access := green >= 2 && !red ? "Private" : (red >= 2 && !green ? "Public" : "")
                return {page:"Options",x:dx,y:dy+3,access:access}
            }
            if list && ThumbnailCost(f,379+dx,249+dy,listing) <= 20
                return {page:"Infinite",x:dx,y:dy+7,access:""}
        }
    }
    return 0
}

LocateInfinite(f,ox,oy) {
    match := InfiniteBrowser(f)
    if match
        return match
    static art := [[268,130,0xACC4FE],[221,140,0x3E0F98],[298,135,0x99CFF9],
        [209,121,0xDFB9FF],[276,117,0xAB8BE9]]
    best := -1, result := 0, seasonal := -1
    for sy in ScanOrder(16,2) {
        dy := Round(oy)+sy
        for sx in ScanOrder(10,2) {
            dx := Round(ox)+sx
            create := InfiniteAction(f,335,372,264,dx,dy)
            start := InfiniteAction(f,328,369,222,dx,dy)
            list := InfiniteAction(f,339,374,172,dx,dy)
            if !create && !start && !list
                continue
            page := "", access := "", score := 0
            if create || start {
                count := MaskHits(f,art,dx,dy,5/3,44,1,1)
                if count >= 3 && seasonal = -1
                    seasonal := ChristmasPanel(f)
                if count >= 3 && !seasonal {
                    if start && !create && MaskHits(f,patterns["Party"],dx,dy,5/3,52,3) >= 6 {
                        page := "Party", score := count+8
                    } else if create && !start && InfiniteAction(f,216,266,182,dx,dy) {
                        page := "Options", score := count+8
                        green := MaskHits(f,patterns["Private"],dx,dy,5/3,48,3)
                        red := MaskHits(f,patterns["Public"],dx,dy,5/3,48,3)
                        if green >= 2 && !red
                            access := "Private"
                        if red >= 2 && !green
                            access := "Public"
                        if access != ""
                            score += 1
                    }
                }
            }
            if page = "" && list {
                n := MaskHits(f,patterns["Infinite"],dx,dy,5/3,49,3)
                if n >= 6
                    page := "Infinite", score := n
            }
            score -= (Abs(dx-ox)+Abs(dy-oy))*0.06
            if page != "" && score > best {
                best := score
                result := {page:page,x:dx,y:dy,access:access}
            }
        }
    }
    return result
}

InfiniteAction(f,l,r,y,dx,dy) {
    row := Floor((y+0.5)*5/3)+dy
    for col in [l,r] {
        x := Floor((col+0.5)*5/3)+dx
        if !OrangeButton(ImageRGB(f,x,row)) && !OrangeButton(ImageRGB(f,x,row+2))
            return false
    }
    return true
}

NativeBrowser() {
    if !NativePattern("BrowserFrame") && !NativePattern("Tabs")
        return 0
    titleOk := NativePattern("FinderTitle")
    easy := NativePattern("RowEdges") && (titleOk || NativePattern("RaidArt")) && NativePattern("Easy")
    return {x:0,y:0,k:1,kind:easy ? "Easy raid" : (titleOk ? "Group Finder" : "Browser tabs"),
        easy:easy,finder:titleOk || easy}
}

ReadLayout(key) {
    f := GameImage(key = "Play" || key = "Badge")
    if f.matches.Has(key)
        return f.matches[key]
    switch key {
        case "Modes":
            m := ModeArt(f)
            if !m && (NativePattern("Modes") || NativePattern("DimensionMenu"))
                m := {kind:"Mode markers",x:359,y:93,k:1}
        case "Play":
            m := PlayArt(f)
            if !m && NativePattern("Play")
                m := {kind:"PLAY markers",x:875,y:457,k:1}
        case "Tabs":
            m := BrowserArt(f)
            if !m
                m := NativeBrowser()
            cy := TabCenter(f)
            if cy {
                if !m
                    m := {x:0,y:cy-121,k:1,kind:"Browser tabs",finder:false,easy:false}
                m.tabY := cy
                if TabGeometry(f)
                    m.geo := TabGeometry(f)
            }
            ; A generic button match can never substitute for a requested raid.
            if raidChoice > 1 && m && !m.HasOwnProp("named") {
                m.easy := false
                if m.finder
                    m.kind := "Group Finder"
            }
        case "Badge":
            m := RaidBadgeArt(f)
            if !m && NativePattern("RaidBadge")
                m := {kind:"Raid badge"}
            if m && (BagLocate(GameImage()) || InventoryHeader(GameImage()))
                m := 0
        case "Raid":
            m := RaidResultArt(f)
            if !m && NativeRaidPanel()
                m := {kind:"Raid rewards",x:0,y:0,k:1}
            if m && (!RaidHeading(f,m.x,m.y) || BagLocate(f) || InventoryHeader(f))
                m := 0
    }
    Guard()
    f.matches[key] := m
    return m
}

; Mode-art coordinates refer directly to the detected artwork. PLAY's other
; use opens the Bag, which is independently anchored above the gamepad.
AimPoint(source,x,y,small,&tx,&ty) {
    v := gameView, unit := v.cw/960
    tx := small ? SpX(x) : ClientX(x), ty := small ? SpY(y) : ClientY(y)
    if !small && source = "@Map" {
        if !y || FindMap(dungeonName,&centerX) != y
            return false
        tx := ClientX(centerX)
    } else if !small && (source = "Infinite" || source = "Party" || InStr(source,"Options+") = 1) {
        panel := InfinitePanel()
        if !panel || panel.page != StrSplit(source,"+")[1]
            return false
        tx += Round(panel.x*unit)
        ty += Round(panel.y*unit)
    } else if small && InStr(source,"@Bag") = 1 {
        BagAim(source,x,y,&tx,&ty)
    } else if source = "Modes|DimensionMenu" {
        m := ReadLayout("Modes")
        if !m
            return false
        if m.kind = "Mode tiles" {
            if !small && (x = 214 || x = 120)
                dx := x = 214 ? 0 : -153, dy := 270
            else if x = 689
                dx := 154, dy := 270
            else if x = 948
                dx := 330, dy := 139
            else if x = 1025
                dx := 401, dy := 5
            else
                return false
            tx := v.x+Round((m.x+dx*m.k)*unit), ty := v.y+Round((m.y+dy*m.k)*unit)
        }
    } else if source = "Play" {
        m := ReadLayout("Play")
        if !m
            return false
        if m.kind = "PLAY image" {
            tx := v.w-v.cw+Round((m.x+(small ? 52 : 0)*m.k)*unit)
            ty := v.h-v.ch+Round((m.y-(small ? 90 : 0)*m.k)*unit)
        } else {
            tx += v.w-v.cw-v.x, ty += v.h-v.ch-v.y
        }
    } else if source = "@Auto" {
        a := AutoPosition()
        if !a || a.state != "Off"
            return false
        tx += Round(a.x*unit)
        ty := EdgeY(y)+Round(a.y*unit)
    } else if source = "Tabs" || source = "Easy" {
        m := ReadLayout("Tabs")
        if source = "Tabs" && !small && x = 329 && m && m.finder
            return false
        if !m || (source = "Easy" && !m.easy)
            return false
        if source = "Easy" && raidChoice > 1 && (!m.HasOwnProp("named") || m.named != raidChoice-1 || !m.HasOwnProp("joinX"))
            return false
        if source = "Easy" && m.HasOwnProp("joinX") {
            tx := v.x+Round(m.joinX*unit), ty := v.y+Round(m.joinY*unit)
        } else if source = "Tabs" && ((small && x = 832) || (!small && x = 374)) && m.HasOwnProp("tabY") {
            tx := v.x+Round((m.HasOwnProp("geo") ? m.geo.close : 620)*unit), ty := v.y+Round((m.tabY-2)*unit)
        } else if source = "Tabs" && !small && (x = 329 || x = 277) && (m.HasOwnProp("tabY") || x = 277) {
            col := x = 329 ? 548 : 463
            if !m.HasOwnProp("tabY")
                col += m.x
            if m.HasOwnProp("geo")
                col := x = 329 ? m.geo.finder : m.geo.create
            tx := v.x+Round(col*unit)
            ty := v.y+Round((m.HasOwnProp("tabY") ? m.tabY : 121+m.y)*unit)
        } else
            tx += Round(m.x*unit), ty += Round(m.y*unit)
    }
    return tx >= 0 && ty >= 0 && tx < v.w && ty < v.h
}

AimStable(source,x,y,small,tx,ty) {
    if source != "@Map" && source != "Infinite" && source != "Party" && InStr(source,"Options+") != 1
        && source != "@Auto" && source != "Modes|DimensionMenu" && source != "Play" && source != "Tabs" && source != "Easy"
        && InStr(source,"@Bag") != 1
        return true
    gameView.frames.Clear()
    return AimPoint(source,x,y,small,&nx,&ny) && Abs(tx-nx) <= Max(3,2*scale)
        && Abs(ty-ny) <= Max(3,2*scale)
}

; Move a label's whole reading window with the measured menu.
ModeStrip(l,t,r,b) {
    m := ReadLayout("Modes")
    if !m
        throw Error("The mode menu moved. Rechecking.")
    if m.kind != "Mode tiles"
        return SpFrame(l,t,r,b)
    unit := gameView.cw/960
    factor := unit*m.k*0.75
    ox := gameView.x+(m.x-359*m.k)*unit, oy := gameView.y+(m.y-93*m.k)*unit
    x := Floor(ox+(l+0.5)*factor), y := Floor(oy+(t+0.5)*factor)
    w := Ceil((r-l)*factor)+1, h := Ceil((b-t)*factor)+1
    Guard()
    buf := CounterPixels(x,y,w,h)
    Guard()
    return {buf:buf,x:x,y:y,w:w,h:h,ox:ox,oy:oy,factor:factor}
}

ReadScreenTest(*) {
    global running, cancelled
    if running || uiBusy
        return
    running := true, cancelled := false, msg := ""
    try {
        FocusForPanelCheck()
        WaitMs(300)
        first := ScreenSummary()
        WaitMs(220)
        second := ScreenSummary()
        msg := gameView.w "x" gameView.h "  |  " (first = second ? second : "Screen changed. Try again.")
    } catch as err {
        msg := err.Message
    } finally {
        running := false
        RestoreDesk()
    }
    WriteLog("Screen check  |  " msg)
    desk.Opt("+OwnDialogs")
    MsgBox(msg "`n`nNo game clicks were sent.","Screen check","Iconi")
}

ScreenSummary() {
    panel := InfinitePanel()
    if panel
        return "Infinite  |  " panel.page "  " panel.access "  |  offset " panel.x ", " panel.y
    if SpHaveBag() {
        row := BagSelection()
        return row > 0 ? "Bag  |  Loadout " row " is ACTIVE" : (row = 0 ? "Bag  |  Loadout button detected" : "Bag  |  Cannot confirm ACTIVE row")
    }
    for key in ["Modes","Tabs","Raid","Play","Badge"] {
        m := ReadLayout(key)
        if !m
            continue
        if key = "Tabs" && m.finder {
            if m.easy && AimPoint("Easy",365,137,false,&x,&y)
                return "Group Finder  |  " raidNames[raidChoice] " target " x ", " y
            return "Group Finder  |  Waiting for " raidNames[raidChoice]
        }
        if key = "Modes" && AimPoint("Modes|DimensionMenu",214,247,false,&x,&y) {
            state := SpLabel()
            return m.kind "  |  Raid target " x ", " y "  |  Speed Raid " (state = "" ? "unclear" : state)
        }
        return m.kind
    }
    hud := CombatAnchor()
    if hud
        return "Battle HUD  |  timer offset " hud.x ", " hud.y " px  |  Auto " AutoState()
    return "No clear match. Show PLAY, the mode tiles, raid browser, battle or rewards."
}

; Dispatch each screen to its own image or color checks.
Seen(name) {
    Guard()
    if name = "Rewards"
        return Seen("ResultHeader")
    if name = "Options" || name = "Party" || name = "Infinite" {
        panel := InfinitePanel()
        return panel && panel.page = name
    }
    if name = "DungeonSetup" && (!Seen("Tabs") || Seen("Options"))
        return false
    if name = "RaidBadge"
        return IsObject(ReadLayout("Badge"))
    if name = "Modes" || name = "DimensionMenu"
        return IsObject(ReadLayout("Modes"))
    if name = "Play"
        return IsObject(ReadLayout("Play"))
    if name = "Tabs" || name = "Easy" || name = "Finder" {
        m := ReadLayout("Tabs")
        return IsObject(m) && (name = "Tabs" || (name = "Easy" ? m.easy : m.finder))
    }
    if NativePattern(name)
        return true
    ; Small reward buttons can put the exact reference row on text.
    if (name = "RetryButton" || name = "LeaveButton") && gameView.ch <= 800
        return NativePattern("ResultHeader") && NativePattern(name,-2)
    if name = "DungeonSetup" || name = "DungeonParty" || name = "HardNo" || name = "HardYes"
        || name = "Public" || name = "Private" {
        f := GameImage()
        if TabCenter(f) {
            shift := MenuShift(f)
            for offset in [0,-2,2] {
                if PanelHits(f,name,0,shift+offset) >= patterns[name][1]
                    return true
            }
        }
    }
    return false
}

Expect(names, timeout := 12000, required := true) {
    choices := StrSplit(names, "|")
    deadline := A_TickCount + timeout
    while A_TickCount < deadline {
        for name in choices {
            if Seen(name) {
                WaitMs(130)
                if Seen(name)
                    return name
            }
        }
        WaitMs(130)
    }
    if required
        throw Error("Could not recognize " names ".")
    return ""
}

ToggleRun() {
    global holdRun, rescan
    if !IsObject(rotation) || cancelled
        return
    if rotation.stage != "rejoin" && !WinActive("ahk_id " gameWindow)
        return
    if holdRun && !ApplyInterval(false)
        return
    SetSessionPause(!holdRun)
    if !holdRun && !vista.parked && WinGetMinMax("ahk_id " desk.Hwnd) != -1
        desk.Minimize()
    if !holdRun && vista.parked {
        if !vista.mirror
            HideBoard()
        else if selectedPage != "Dashboard" {
            vista.parked := false
            SelectPage("Dashboard")
            vista.parked := true
        }
    }
    rescan := true
    Status(holdRun ? "Paused by " ShortcutLabel(3) "  |  Press " ShortcutLabel(3) " to resume." : "Resuming  |  checking time and game")
    KeyWait ShortcutBase(3)
}

HourKey() => SubStr(A_Now, 1, 10)
; Use a single local timestamp for both the hour and its entry window.
RaidWindow(stamp) => Integer(SubStr(stamp,11,2)) < 10
CanEnterRaid(stamp) => RaidWindow(stamp) && raidHour != SubStr(stamp,1,10)
RaidDue() {
    stamp := A_Now
    return CanEnterRaid(stamp) || Integer(SubStr(stamp,11,2)) >= cutoff
}
FinishDue(s) => finishNow || s.finishing || (s.hourly && s.due != "" && A_Now >= s.due)
LobbyVisible() => MenuState("Play",0) != "" && !Seen("CounterPanel")
AutoHUD() => Seen("Battle") || Seen("DungeonHUD") || Seen("RaidBadge") || IsObject(CombatAnchor())
LiveHUD() => Seen("CounterPanel") || Seen("On") || (Seen("Battle") && Seen("DungeonHUD"))
    || (AutoHUD() && AutoState() != "")

NewCycle(hourly) {
    return {hourly:hourly, scan:0, speedRetried:false, equipped:"", loadout:0, replay:NewReplay(), dim:0, speedOnly:false, sp:0, stage:"lobby", raid:false, dimension:false, sentAt:0,
        queueStart:0, recovery:0, joined:"", due:"", playAfter:0, finderAfter:0, raidScroll:0, autoAfter:0, data:NewReading(), finishing:false, resets:0, part:0,
        tapping:false, nextKey:0, resetAt:0, lastTry:0, armed:false, tickError:"", autoReady:false, checkAgain:false}
}

; Unwind the interrupted action before waiting. This also releases held mouse buttons.
ReadyToRun(s) {
    global rescan, holdRun, scale
    target := "ahk_id " gameWindow
    while !cancelled {
        if !WinExist(target)
            throw Error("Roblox closed. Reopen the game and press Start.")
        if !WinActive(target) || WinGetMinMax(target) = -1 {
            if !holdRun {
                ReleaseGameKeys()
                ReleaseActivityW()
                rescan := true
                rescue.panelAt := 0
                ; Never send input during a focus change. Let a brief task switch
                ; settle and space repeated attempts against a competing overlay.
                if rescue.Refocus && !BoardBlocksFocus() {
                    untilFocus := Max(RouteClock()+220,rescue.focusAt)
                    while !cancelled && !holdRun && !WinActive(target) && RouteClock() < untilFocus
                        Sleep 50
                    if cancelled || holdRun || (WinActive(target) && WinGetMinMax(target) != -1)
                        continue
                    rescue.focusAt := RouteClock()+3000
                    if TryRobloxFocus(gameWindow)
                        continue
                }
                if !cancelled && !holdRun && rescue.Refocus && !BoardBlocksFocus()
                    FailureAlert("Roblox could not regain focus. The run is paused.")
                SetSessionPause(true)
                rescan := true
                Status("Paused  |  Roblox lost focus or was minimized. Return to Roblox and press " ShortcutLabel(3) ".")
            }
        } else if !holdRun {
            WinGetClientPos(,, &w, &h, target)
            ; Only rebind between actions on resume, never during an input burst.
            if SupportedSize(w,h) && (w != gameView.w || h != gameView.h) {
                ReleaseGameKeys()
                ReleaseActivityW()
                rescan := true
                Sleep 350
                if cancelled || holdRun || !WinActive(target) || WinGetMinMax(target) = -1
                    continue
                WinGetClientPos(,, &newW, &newH, target)
                if newW != w || newH != h
                    continue
                BindGameSize(w,h)
                WriteLog("Roblox resized to " w "x" h ". Rechecking the current run.")
            }
            if w = gameView.w && h = gameView.h {
                if rescan {
                    rescan := false
                    s.checkAgain := true
                    if s.HasOwnProp("unknownMenu")
                        s.DeleteProp("unknownMenu")
                    if IsObject(s.dim) && s.dim.HasOwnProp("unknownAt")
                        s.dim.DeleteProp("unknownAt")
                    if IsObject(s.scan) {
                        s.scan.changes := 0, s.scan.previous := -1, s.scan.candidate := -1
                    }
                    rescue.panelAt := 0, rescue.checkAt := 0
                    ; Re-read the active Bag row on resume.
                    if s.stage = "loadout" {
                        s.loadout := NewEquipJob(s.loadout.mode)
                    }
                    if s.stage = "speed" {
                        phase := s.sp.phase
                        if phase = "restore" || phase = "remember" || phase = "snapshot" || phase = "repairMain" || phase = "repairRow"
                            SpRecheckRow(s.sp)
                    }
                    Status(FormatTime(,"HH:mm:ss") "  |  rechecking " s.stage)
                }
                return true
            }
            FailureAlert("The game resolution changed. The run is paused.")
            SetSessionPause(true)
            rescan := true
            Status("Paused  |  Roblox resized from " gameView.w "x" gameView.h " to " w "x" h ". Use at least 960x540 and resume.")
        }
        Sleep 120
    }
    return false
}

; Read-only battle check for automatic pickup.
; The shared Auto icon and the enemies counter confirm combat, not the game mode.
MidCombat() {
    if Seen("CounterPanel") || Seen("Rewards") || (LobbyVisible() && !CombatAnchor())
        return false
    anchor := CombatAnchor()
    if !Seen("Battle") && !anchor
        return false
    state := AutoState()
    if state != "On" && state != "Off"
        return false
    ; Red header and a visible number on the ENEMIES LEFT diamond.
    dx := anchor ? Round(anchor.x*gameView.cw/960) : 0
    dy := anchor ? Round(anchor.y*gameView.ch/540) : 0
    ; The enemy count is a thin, dark red numeral. Require both red
    ; clusters on a verified clock panel even if no pixel is solid red.
    if anchor && EnemyInk(GameImage(true),anchor.x,anchor.y)
        return true
    return PixelSearch(&hx,&hy,EdgeX(551)+dx,EdgeY(253)+dy,Min(gameView.w-1,EdgeX(568)+dx),EdgeY(260)+dy,0xFF5946,55)
        && PixelSearch(&nx,&ny,EdgeX(554)+dx,EdgeY(261)+dy,Min(gameView.w-1,EdgeX(565)+dx),EdgeY(269)+dy,0xFF5946,55)
}

EnemyInk(f,dx,dy) {
    for box in [[920,423,26,10,10],[924,436,19,12,4]] {
        hits := 0
        loop box[4] {
            y := box[2]+dy+A_Index-1
            loop box[3] {
                c := ImageRGB(f,box[1]+dx+A_Index-1,y)
                r := c>>16
                if r >= 125 && r-Max((c>>8)&255,c&255) >= 52
                    hits += 1
            }
        }
        if hits < box[5]
            return false
    }
    return true
}

; Read the rightmost digit of the battle clock using the existing numeral templates.
; The ones digit rolls from 9 to 0 even across a minute boundary.
ClockUnits() {
    Guard()
    f := GameImage(true)
    anchor := CombatAnchor()
    if anchor {
        digit := TimerGlyph(f,anchor.x,anchor.y)
        if digit < 0 && (anchor.x || anchor.y)
            digit := TimerGlyph(f,0,0)
        if digit >= 0
            return digit
    }
    return LegacyClockUnits()
}

; Read the seconds digit from its right edge even when two glyphs touch.
; Each 7x9 reference stores four-bit brightness from the normalized game HUD.
TimerGlyph(f,dx,dy) {
    static glyphs := [
        "04774006DEEE60EE33EE0E9008E8E6005ECE8006ECEA00AE6CECCED01BDDA20",
        "7018885505EEE900007E900009E7E8008E8DC808E8EEC08E8E9208E8E7008E8",
        "02587402AEDEC719806EC00000EC0000BE6400CEA061DE8000CEDCAB0DDECCE",
        "17688742EEEEEA0000DC0000CC30008EEB130279DB64200EE9ECBDE94CDEDA1",
        "0007820007E90004EC0001CC6000AE60EA0EDBBEC9DDEDEED3333EA20000E90",
        "028888506EEEEB08E000009EBA3008DEEE942433CE54100AE0ECBCEC0BCDDB2",
        "004665119EEEE48EB0040DE08700DEEDED5DC837EACD003DD6EBBCD809EDC80",
        "68879989EDEEEECD207E95810DE40006EB0300AD70701EB00009E70003BB300",
        "00478410ADEEEB0EE00CE0DE00DE09DEDE94ED54CE9E9006E2ED99DE04BDDB6",
        "04874008EEED80ED00CE3E9008EADE98EEB4AEC9EB0000AE46BBCEA09DDC900",
        "02676100DEEEB1CE90AE8ED200ECEC000EEED000EDDD405EA7EDBEE407DDC60",
        "8844888EE88EEE00000DE90000CEEE700CE5ED00CE0EE00DECE900DEDA000CE",
        "05774109DEEEA19B11CE40000CD50006EC1009DC1006DA1008EEDBB7BDCEDE7",
        "05888880CEEEEE00007E90006E90001CDD780068DE93100AE2CCCBEE09CEDC6",
        "0004820000EC0000DD40008D90004EB0DE4CDCBEEBDCDEEEE3533DD60001AB2",
        "08878710EEEEE40E700002ECB7005EEEED20334BE722007E8BDCCEE58CDDC70",
        "002687305DEEE90ED5001AE65930BEEEEE9BEB22CE9E900AE0DEABEC02BEDB2",
        "7888885DEEEEEBDC00BE77603DD30007EA0000DE00007D90000CE40003CB100",
        "01687400CEEEE77E900EE3EB04DD0BEEEE68EA45DDCE5009E7EDAAEE08CDDB3",
        "03785105DEEEC2CE407E9DE201ED9EB9DEE09DD7EE00007E90CBBED38CEDC10"]
    cols := 0, right := 0
    loop 36 {
        x := 878+dx+A_Index, lit := 0
        loop 9 {
            c := ImageRGB(f,x,473+dy+A_Index)
            if Min(c>>16,(c>>8)&255,c&255) > 144
                lit += 1
        }
        if lit >= 2
            cols += 1, right := x
    }
    if cols < 11 || right-dx < 906
        return -1
    ink := []
    loop 9 {
        y := 473+dy+A_Index
        loop 7 {
            c := ImageRGB(f,right-7+A_Index,y)
            ink.Push(Max(0,Floor((Min(c>>16,(c>>8)&255,c&255)-48)/14)))
        }
    }
    scores := [999,999,999,999,999,999,999,999,999,999]
    for i,glyph in glyphs {
        cost := 0
        for j,v in ink {
            cost += Abs(v-Integer("0x" SubStr(glyph,j,1)))
            if cost >= 135
                break
        }
        slot := Mod(i-1,10)+1
        scores[slot] := Min(scores[slot],cost)
    }
    best := Min(scores*)
    if best >= 135
        return -1
    winner := -1
    for i,cost in scores {
        if cost <= best+26 {
            if winner >= 0
                return -1
            winner := i-1
        }
    }
    return winner
}

LegacyClockUnits() {
    Guard()
    factor := scale / 2
    x := Round(1049*factor), y := Round(566*factor)
    w := Round(1104*factor)-x, h := Round(581*factor)-y
    anchor := CombatAnchor()
    if anchor
        x += Round(anchor.x*gameView.cw/960), y += Round(anchor.y*gameView.ch/540)
    pixels := CounterPixels(x+gameView.w-gameView.cw,y+gameView.h-gameView.ch,w,h)
    mask := Buffer(w*h,0)
    left := -1, spans := 0
    loop w+1 {
        col := A_Index-1, lit := false
        if col < w {
            loop h {
                row := A_Index-1
                off := row*w+col
                rgb := NumGet(pixels,off*4,"UInt")
                if Min((rgb>>16)&255,(rgb>>8)&255,rgb&255) <= 200
                    continue
                if left < 0
                    left := col, top := row, bottom := row
                lit := true
                top := Min(top,row), bottom := Max(bottom,row)
                NumPut("UChar",1,mask,off)
            }
        }
        if !lit && left >= 0 {
            height := bottom-top+1
            if height >= 7.3*factor && height <= 12*factor {
                spans += 1
                bx := left, by := top, bw := col-left, bh := height
            }
            left := -1
        }
    }
    if spans < 3
        return -1
    if bw < 0.28*bh || bw > 1.12*bh || bx+bw < 39*factor || bx+bw > 51*factor
        return -1
    return MatchDigit(mask,w,bx,by,bw,bh)
}

; Only inspect uncommitted phases. An existing queue, route, reset or
; reward transaction retains its own state, including across F3.
MayPickUp(s) {
    return s.hourly && !s.speedOnly && !s.sentAt && !s.queueStart && !s.finishing
        && (s.stage = "lobby" || s.stage = "setup" || s.stage = "loadout")
}

PickupDeadline(stamp,existing) {
    if existing != ""
        return existing
    if CanEnterRaid(stamp)
        return stamp
    return SubStr(stamp,1,10) Format("{:02}",infiniteMinute) "00"
}

; Require two readings per digit and three consecutive forward ticks.
; A skipped number, obscured clock or countdown cannot authorize a reset.
AdvancePickup(p,digit,now) {
    if digit < 0 {
        p.candidate := -1
        return false
    }
    if digit != p.candidate {
        p.candidate := digit
        return false
    }
    if digit = p.previous
        return false
    elapsed := now-p.stamp
    if p.previous >= 0 && digit = Mod(p.previous+1,10) && elapsed >= 380 && elapsed <= 1750
        p.changes += 1
    else
        p.changes := 0
    p.previous := digit, p.stamp := now
    return p.changes >= 3
}

PickupNotice(msg) {
    if runNote != msg
        Status(msg)
}

ProbeInfinite(p) {
    ; Give the timer its own sampling window, independent of browser scans.
    p.candidate := -1, p.previous := -1, p.changes := 0, p.stamp := 0
    endAt := RouteClock()+8500, lastGood := RouteClock(), shown := -1
    while RouteClock() < endAt {
        Guard()
        gameView.frames.Clear()
        digit := ClockUnits()
        now := RouteClock()
        if digit >= 0
            lastGood := now
        if AdvancePickup(p,digit,now) {
            gameView.frames.Clear()
            return MidCombat() && !Seen("RaidBadge") && !RaidPanel() && !SpHaveBag()
        }
        if shown != p.changes {
            shown := p.changes
            PickupNotice("Checking Infinite  |  " shown "/3 forward ticks")
        }
        if now-lastGood > 2400 && !MidCombat()
            return false
        WaitMs(105)
    }
    return false
}

PickupScreen(s) {
    global inInfinite, raidHour
    if !MayPickUp(s) && (s.hourly || s.speedOnly || s.sentAt || s.queueStart || s.finishing
        || (s.stage != "lobby" && s.stage != "setup"))
        return false
    ; Lobby controls and inventory cards can resemble a raid badge.
    if SpHaveBag() {
        s.scan := 0
        return false
    }
    ; A one-run Infinite test can adopt combat but never a raid or a result screen.
    if !s.hourly && (Seen("Rewards") || RaidPanel() || Seen("RaidBadge"))
        return false
    ; The two fillers share the rewards screen. Never invent a recording,
    ; vote Retry or count a run that this session did not observe.
    if s.hourly && Seen("Rewards") && !RaidPanel() {
        s.scan := 0
        WaitMs(220)
        if Seen("Rewards") && Seen("LeaveButton") && Seen("RetryButton") && !RaidPanel() {
            s.stage := "pickupExit"
            s.leaveAfter := 0
            Status("Results found  |  returning to the lobby for the next activity")
        }
        return true
    }
    if s.hourly && (RaidPanel() || (Seen("RaidBadge") && (Seen("Battle") || Seen("Auto") || Seen("On")))) {
        s.scan := 0
        WaitMs(350)
        if !LobbyVisible() && (RaidPanel() || (Seen("RaidBadge") && (Seen("Battle") || Seen("Auto") || Seen("On")))) {
            Guard()
            s.stage := "battle", s.raid := true, s.dimension := false
            s.checkAgain := false, s.loadout := 0, s.joined := HourKey()
            raidHour := s.joined, inInfinite := false
            Status("Raid detected  |  continuing without rejoining")
        }
        return true
    }
    if (LobbyVisible() && !CombatAnchor()) || Seen("Tabs") || Seen("Modes") || Seen("SpPick") || Seen("SpIntro") || Seen("DailyPanel") {
        s.scan := 0
        return false
    }
    if !LiveHUD() && !Seen("Auto") && !Seen("Battle") && !Seen("DungeonHUD") && !CombatAnchor() {
        if IsObject(s.scan) {
            s.scan := 0
            PickupNotice("Waiting for the battle screen to return")
            WaitMs(300)
            return true
        }
        return false
    }
    if !IsObject(s.scan) {
        s.scan := {candidate:-1,previous:-1,stamp:0,changes:0,started:RouteClock(),due:PickupDeadline(A_Now,s.due)}
    }
    p := s.scan
    if MidCombat() && ProbeInfinite(p) {
        Guard()
        s.due := p.due, s.dimension := true, s.raid := false, s.loadout := 0
        if s.hourly && !s.replay.speedAt
            s.replay.speedAt := FillerSpeedCheck(false)
        s.stage := "battle", s.checkAgain := false, s.scan := 0
        inInfinite := true
        Status(FinishDue(s) ? "Infinite confirmed  |  cutoff reached, finishing now" : "Infinite confirmed  |  finish at :" infiniteMinute)
        return true
    }
    if RouteClock()-p.started > 18000 {
        s.scan := 0
        PauseInfiniteScan()
        return true
    }
    PickupNotice("Checking battle  |  show Auto and the timer")
    WaitMs(170)
    return true
}

PauseInfiniteScan() {
    global holdRun, rescan
    SetSessionPause(true), rescan := true
    Status("Paused  |  Cannot verify Infinite. Show Auto and the timer, then press " ShortcutLabel(3) ".")
}

PickupExit(s) {
    if Seen("Rewards") {
        if RouteClock() >= s.leaveAfter && Seen("RetryButton") && Seen("LeaveButton") && !RaidPanel() {
            s.leaveAfter := RouteClock()+3500
            SpClick("Rewards+RetryButton+LeaveButton",855,522,350)
        }
    } else {
        WaitMs(500)
        if !Seen("Rewards") {
            s.stage := "lobby", s.loadout := 0, s.equipped := "", s.dimension := false
            s.due := "", s.checkAgain := false
        }
    }
    WaitMs(200)
}

RunLoop(hourly, fromPanel := false, speedOnce := false) {
    global running, cancelled, gameWindow, scale, inInfinite, finishNow, rotation, rescan, holdRun, raidHour
    global sessionRoute
    requestedAt := RouteClock()
    if running || uiBusy
        return
    if (!hourly || filler = "Infinite") && !ApplyInterval(false)
        return
    running := true
    cancelled := false
    holdRun := false, rescan := false, inInfinite := false, finishNow := false
    try {
        rescue.disconnect := "", rescue.checkAt := 0, rescue.panelAt := 0
        rescue.failures := 0, rescue.focusAt := 0
        sessionRoute := 0
        ; Load a recording only when Dimensions wins the lobby decision.
        ; An empty slot must not block a ready Raid or Speed Raid.
        MinimizePanel()
        if fromPanel {
            gameWindow := WinExist("ahk_exe RobloxPlayerBeta.exe")
            if !gameWindow
                throw Error("Open Roblox first.")
            target := "ahk_id " gameWindow
            if WinGetMinMax(target) = -1
                WinRestore(target)
            WinActivate(target)
            if !WinWaitActive(target,,3)
                throw Error("Open the Roblox window and try again.")
            Sleep 400
        } else {
            gameWindow := WinActive("ahk_exe RobloxPlayerBeta.exe")
        }
        if !gameWindow
            throw Error("Focus Roblox first.")
        WinGetClientPos(,, &w, &h, "ahk_id " gameWindow)
        if !SupportedSize(w,h)
            throw Error("Use a Roblox game area of at least 960x540. Recommended 1920x1080.")
        BindGameSize(w,h)
        WriteLog("Roblox " w "x" h "  |  " (w = 1920 && h = 1080 ? "1080p reference" : "Adaptive layout. Use Tests to check screen detection."))
        if hookURL = ""
            WriteLog("Saving results on this PC. Open Webhooks to set up Discord.")
        if cancelled
            return
        if hourly
            ResetSession(requestedAt)
        rotation := NewCycle(hourly)
        rotation.speedOnly := speedOnce
        if hourly {
            if !fromPanel && !KeyWait(ShortcutBase(1),"T4")
                throw Error("Release " ShortcutLabel(1) " before starting.")
            WriteLog("Priority  |  Hourly Raid > Speed Raid > " filler ". Daily Challenge, if enabled, follows Speed Raid.")
            if RaidWindow(A_Now)
                raidHour := ""
        }
        Status(hourly ? "Checking current game screen" : "Checking lobby for test")
        StartActivityClock()
        SetActionArea()
        ParkBoard()
        while !cancelled {
            ; A link launch can replace the old player. The usual window guard
            ; is restored only after a stable lobby or a live raid is confirmed.
            if rotation.stage = "rejoin" {
                if !WaitRaidRejoin(rotation)
                    break
                if totals.active
                    vista.recoveries += 1
                if rotation.stage = "rejoin" {
                    network := rotation.recovery.network
                    ; A network rejoin returns to the lobby. Retain the pending
                    ; main until the affected row has been verified there.
                    if network && IsObject(rotation.sp) && rotation.sp.repair && rotation.sp.launched && IsObject(rotation.sp.original) {
                        rotation.stage := "speed"
                        SpReturnFromRaid(rotation)
                    } else {
                        rotation := NewCycle(hourly)
                        rotation.speedOnly := speedOnce
                    }
                }
                rescue.panelAt := 0, rescue.checkAt := 0
                rescue.lockChat := 0, rescue.lockList := 0
                StartActivityClock()
                continue
            }
            if !ReadyToRun(rotation)
                break
            try {
                Guard()
                if DismissJoinEvent()
                    continue
                if PickupScreen(rotation)
                    continue
                HideGamePanels()
                if rotation.stage = "setup" || rotation.stage = "lobby"
                    LobbyActivity(rotation)
                if !RunStage(rotation)
                    continue
                if !hourly {
                    if speedOnce
                        Status(rotation.stage = "speed" && rotation.sp.phase = "done" ? "Speed Raid test finished." : "Speed Raid test ended without a confirmed run.")
                    else
                        Status("One Infinite run complete.")
                    break
                }
                finishNow := false, inInfinite := false
                rotation := NewCycle(hourly)
            } catch as err {
                if cancelled
                    break
                if holdRun || rescan
                    continue
                if err.Message = "Roblox window size changed. Stopped." {
                    rescan := true
                    WriteLog("Window changed. Waiting for a stable size before continuing.")
                    continue
                }
                ; Refocus only after the active action's cleanup has run.
                if !WinActive("ahk_id " gameWindow)
                    continue
                if rescue.disconnect != "" {
                    if !RecoverDisconnect(rotation)
                        break
                    continue
                }
                ReportRunError(err)
                ; Restart the failed stage, retaining the launch and any resets already sent.
                rotation.checkAgain := true
                Status("Retrying " rotation.stage " in 3s  |  line " err.Line "  |  " err.Message)
                loop 30 {
                    if cancelled || holdRun || rescan || (finishNow && inInfinite && !rotation.finishing)
                        break
                    Sleep 100
                }
            }
        }
        if cancelled
            WriteLog("Run stopped.")
    } catch as err {
        if IsObject(rotation) && !cancelled && !holdRun
            FailureAlert("The active run stopped at line " Integer(err.Line) ".",true)
        WriteLog(err.Message)
    } finally {
        EndSession()
        ReleaseGameKeys()
        sessionRoute := 0
        rotation := 0, holdRun := false, rescan := false
        inInfinite := false, finishNow := false
        running := false
        RestoreDesk()
    }
}

; Rebuild the menu path from the currently visible page after every transition.
; Only our own launch or an explicitly verified Infinite can enter a live battle.
LateLaunch(s) {
    ; A delayed teleport may overtake a retry, even after the queue seemed stuck.
    if s.stage != "setup" || !s.sentAt
        return false
    if !RaidStalled(s) && !(RaidWatching(s) && !CanEnterRaid(A_Now))
        && !LiveHUD() && Seen(s.raid ? "Easy" : "Party")
        return false
    ; If the original queue control vanished, PLAY can be matchmaking.
    s.stage := "launch"
    WriteLog("Queue screen changed during recovery. Checking the launch.")
    return true
}

SearchHourlyRaid(s) {
    global holdRun, rescan
    if s.sentAt || s.queueStart || !s.hourly || !CanEnterRaid(A_Now) {
        WaitMs(300)
        return
    }
    target := raidNames[raidChoice]
    if s.raidScroll >= 36 {
        s.raidScroll := 18
        ; Listings may arrive late. Recheck from the top only within
        ; the entry window. Never fall through to First Easy.
        Status("Waiting for " target "  |  no verified Easy listing yet. Checking again shortly.")
        WaitMs(6000)
        return
    }
    if Mod(s.raidScroll,18) = 0 && runNote != ("Looking for " target " in Group Finder")
        Status("Looking for " target " in Group Finder")
    m := ReadLayout("Tabs")
    if m && m.finder && !m.HasOwnProp("named") {
        ; Allow a loading heading to settle before asking for intervention.
        if !s.HasOwnProp("unclearFinder")
            s.unclearFinder := RouteClock()
        if RouteClock()-s.unclearFinder < 5000 {
            WaitMs(350)
            return
        }
        s.DeleteProp("unclearFinder")
        SetSessionPause(true), rescan := true
        Status("Paused  |  Cannot verify Group Finder. Open the raid list and resume.")
        return
    }
    if s.HasOwnProp("unclearFinder")
        s.DeleteProp("unclearFinder")
    if !m || !m.finder || m.easy {
        WaitMs(300)
        return
    }
    v := gameView, unit := v.cw/960
    tx := v.x+Round((475+m.x)*unit), ty := v.y+Round((315+m.y)*unit)
    Guard()
    if GetKeyState("LButton","P") || GetKeyState("RButton","P") || GetKeyState("MButton","P")
        return
    MouseMove tx, ty, 0
    WaitMs(120)
    v.frames.Clear()
    again := ReadLayout("Tabs")
    if !again || !again.finder || !again.HasOwnProp("named") || again.easy
        || again.x != m.x || again.y != m.y || !PointerReady(tx,ty) || !CanEnterRaid(A_Now)
        return
    Guard()
    ; Confirm the end twice before counting a sweep, with a cap for hidden scrollbars.
    if Mod(s.raidScroll,18) && m.atEnd && again.atEnd {
        s.raidScroll += 18-Mod(s.raidScroll,18)
        WaitMs(350)
        return
    }
    if Mod(s.raidScroll,18) = 0
        Click "WheelUp 18"
    else
        Click "WheelDown"
    s.raidScroll += 1
    WaitMs(440)
}

SetupStep(s) {
    global sessionRoute, holdRun, rescan
    if LateLaunch(s)
        return
    ; If the next mode is known, use the visible dropdown immediately.
    ; Only PLAY can tell us whether a pending daily or Speed Raid is ready.
    if !s.sentAt && !s.queueStart && SpHaveBag() {
        if PrepareLobbyLoadout(s)
            return
        Status("Closing Bag to check the next mode")
        SpClick("@Bag",995,134,550)
        return
    }
    ; Prefer the deepest visible screen. PLAY may linger behind the browser.
    ; In the Dimension browser, a visible Join row is not an hourly raid.
    pages := s.dimension ? "Party|Options|Infinite|Tabs|Modes|DimensionMenu|Play"
        : "Party|Options|Infinite|Easy|Finder|Tabs|Modes|DimensionMenu|Play"
    page := MenuState(pages,0)
    if page = "" {
        if MayPickUp(s) {
            if !s.HasOwnProp("unknownMenu")
                s.unknownMenu := RouteClock()
            if RouteClock()-s.unknownMenu >= 15000 {
                s.DeleteProp("unknownMenu")
                SetSessionPause(true), rescan := true
                Status("Paused  |  Menu not recognized at " gameView.w "x" gameView.h ". Show lobby or modes and press " ShortcutLabel(3) ".")
                return
            }
            PickupNotice("Checking current screen  |  waiting for a menu or battle HUD")
            WaitMs(450)
            return
        }
        throw Error("Waiting for lobby or menu. No clicks sent.")
    }
    WaitMs(105)
    if s.HasOwnProp("unknownMenu")
        s.DeleteProp("unknownMenu")
    if MenuState(pages,0) != page || LateLaunch(s)
        return
    if (MayPickUp(s) || (!s.hourly && !s.speedOnly && !s.sentAt)) && !s.dimension && (page = "Infinite" || page = "Options" || page = "Party") && Seen("Tabs") {
        ; Only proceed from the verified Infinite browser. Never start a
        ; Dimension party or invent the progress of a recorded route.
        if (page != "Party" && Seen("DungeonParty")) || Seen("DungeonSetup") || Seen("Finder") {
            PickupNotice("Unclear party type  |  close the browser to continue")
            WaitMs(300)
            return
        }
        if s.hourly && (RaidDue() || filler != "Infinite") {
            SpClick("Tabs",832,156,650)
            return
        }
        s.stage := "setup", s.dimension := true
        if s.due = ""
            s.due := PickupDeadline(A_Now,"")
        if !s.replay.speedAt
            s.replay.speedAt := FillerSpeedCheck(false)
    }
    if s.raidScroll && !s.sentAt && !s.queueStart && !RaidDue() && (page = "Finder" || page = "Easy") {
        Status("Raid entry ended  |  closing the list without joining")
        if SpClick("Tabs",832,156,650)
            s.raidScroll := 0
        return
    }
    if MayPickUp(s) && (page = "Finder" || page = "Easy") && !RaidDue() {
        PickupNotice("Outside raid time  |  close Group Finder to continue from the lobby")
        WaitMs(500)
        return
    }
    if s.stage = "lobby" {
        if page != "Play" && page != "Modes" && page != "DimensionMenu"
            && !(s.hourly && (page = "Easy" || page = "Finder" || (page = "Tabs" && CanEnterRaid(A_Now))))
            throw Error("Waiting for the main lobby. Close the current menu.")
        s.stage := "setup"
    }
    ; A deadline can pass while the browser is opening or paused.
    ; Never back out of a party after its Start click has been sent.
    if s.hourly && s.dimension && !s.sentAt && (page = "Tabs" || page = "Infinite" || page = "Options" || page = "Party") {
        if RaidDue() || (speedEnabled && s.replay.speedAt && RouteClock() >= s.replay.speedAt) {
            Status("Leaving Infinite setup  |  checking the next raid")
            ; Use a single guarded X click. MenuClick treats a Party
            ; source as a launch, which would arm a false teleport.
            SpClick(page,832,156,650)
            return
        }
    }
    switch page {
        case "Play":
            s.dimension := false
            if PrepareLobbyLoadout(s)
                return
            Status("Opening PLAY")
            OpenPlayMenu()
        case "Modes", "DimensionMenu":
            if s.speedOnly {
                SpStart(s)
                if !SpReady()
                    SpSkip(s,"not ready or cooldown label unclear")
                return
            }
            checkedAt := RouteClock()
            nextMode := LobbyTask(s)
            if nextMode = "wait"
                return
            if nextMode = "Raid" {
                s.dimension := false
                if BeginLoadout(s,"Raid")
                    return
                Status("Opening raid lobby")
                MenuClick("Raid lobby",214,247,"Modes|DimensionMenu","",3500)
                ; This is a different PLAY in the destination lobby.
                s.playAfter := 0
                ; Stop waiting early only for two independent destination reads.
                untilLobby := RouteClock()+2200
                while RouteClock() < untilLobby {
                    WaitMs(120)
                    if Seen("Play") && !Seen("Modes") {
                        WaitMs(110)
                        if Seen("Play") && !Seen("Modes")
                            break
                    }
                }
            } else if nextMode = "Speed Raid" {
                WriteLog("Speed Raid ready  |  taking priority over " filler ".")
                SpStart(s)
                return
            } else {
                if TryDaily(s,checkedAt)
                    return
                maps := s.hourly && filler = "Dimensions"
                if maps && !IsObject(sessionRoute) {
                    try sessionRoute := LoadRoute(RouteFile())
                    catch {
                        FailureAlert("The selected Dimension recording is unavailable.")
                        SetSessionPause(true), rescan := true
                        Status("Paused  |  Click Stop run, then record a Dimension or select Infinite.")
                        return
                    }
                }
                ; A deadline may pass during the daily check or route validation.
                if s.hourly && (RaidDue() || SpeedWindowOpened(checkedAt))
                    return
                if BeginLoadout(s,maps ? "Dimensions" : "Infinite")
                    return
                if maps {
                    DimStart(s)
                    return
                }
                s.dimension := true
                s.due := HourKey() Format("{:02}",infiniteMinute) "00"
                s.replay.speedAt := s.hourly ? FillerSpeedCheck(false) : 0
                Status("Setting up Infinite")
                ; Aim higher on the Dimensions tile, away from the lower chat area.
                MenuClick("Dimension",120,236,"Modes|DimensionMenu","Tabs")
            }
        case "Tabs", "Easy", "Finder":
            if s.dimension && (page = "Tabs" || Seen("Tabs")) {
                MenuClick("Create tab",277,72,"Tabs","Infinite|Options|Party")
                return
            }
            ; PLAY opens the party browser directly in the raid lobby.
            if !s.hourly
                throw Error("Infinite test needs the main lobby. Return there to continue.")
            if !s.sentAt && !s.queueStart && BeginLoadout(s,"Raid")
                return
            if !CanEnterRaid(A_Now) {
                Status("Raid lobby  |  waiting for entry at :00")
                while !CanEnterRaid(A_Now) {
                    if !Seen("Tabs") || LiveHUD() || Seen("Rewards")
                        return
                    LobbyActivity(s)
                    WaitMs(400)
                }
                ; The page may have changed while waiting. Read it again.
                return
            }
            if page = "Easy" {
                s.raidScroll := 0
                Status(raidChoice = 1 ? "Joining first Easy raid" : "Joining " raidNames[raidChoice] "  |  Easy")
                MenuClick("Join Easy raid",365,137,"Easy","",3500)
            } else if page = "Finder" {
                if raidChoice > 1 {
                    SearchHourlyRaid(s)
                    return
                }
                ; The heading alone confirms the tab, never a specific row.
                s.finderAfter := RouteClock()+4000
                if runNote != "Group Finder open  |  waiting for the first Easy row"
                    Status("Group Finder open  |  waiting for the first Easy row")
                WaitMs(300)
            } else {
                s.raidScroll := 0
                Status("Opening Group Finder")
                MenuClick("Group Finder",329,72,"Tabs","Easy|Finder",4000)
            }
        case "Infinite":
            MenuClick("Infinite Mode",357,172,"Infinite","Options|Party")
        case "Options":
            panel := InfinitePanel()
            if !panel || panel.page != "Options"
                return
            if panel.access = ""
                throw Error("Infinite settings found. Cannot confirm Friends Only. Keep the switch visible.")
            if panel.access = "Private"
                MenuClick("Create Infinite party",354,264,"Options+Private","Party",2800)
            else
                MenuClick("Friends Only",302,265,"Options+Public","Options+Private")
        case "Party":
            MenuClick("Start Infinite",350,223,"Party","",3500)
    }
}

; A queue belongs to the first hourly Easy click, even if that button is retried.
; A timer expiry alone is never permission to open a URL.
RaidWatching(s) {
    return raidLink != "Off" && s.hourly && s.raid && s.queueStart
        && (s.stage = "launch" || s.stage = "setup")
}

RaidStalled(s) => RaidWatching(s) && RouteClock()-s.queueStart >= 125000

RaidQueueScreen() {
    if Seen("Rewards") || RaidPanel() || AutoHUD() || Seen("Auto") || LiveHUD()
        return ""
    if Seen("Finder")
        return "Finder"
    if LobbyVisible() && !Seen("Tabs") && !Seen("Modes")
        return "Play"
    return ""
}

; Restrict both launch paths to the fixed public place, regardless of INI content.
OpenRaidLink() {
    switch raidLink {
        case "App":
            Run("roblox://placeId=6938803436")
        case "Browser":
            Run("https://www.roblox.com/games/start?placeId=6938803436")
        default:
            throw Error("Raid rejoin is off.")
    }
}

RecoverRaidQueue(s) {
    global raidLinkHour, raidLinkCount, holdRun, rescan
    page := RaidQueueScreen()
    if !page
        return false
    ; Require the same menu across four readings. Give late teleports priority.
    loop 3 {
        WaitMs(400)
        if RaidQueueScreen() != page
            return false
    }
    if !RaidStalled(s)
        return false
    FailureAlert("Group Finder stalled while joining a raid.")
    stamp := A_Now
    if raidLinkHour != s.joined
        raidLinkHour := s.joined, raidLinkCount := 0
    ; If the entry window closed during matchmaking, return to the main lobby
    ; for the regular rotation. Never revive an hour-old request after a pause.
    if SubStr(stamp,1,10) != s.joined || Integer(SubStr(stamp,11,2)) >= 13 || raidLinkCount >= 2 {
        WriteLog("Raid queue expired or link limit reached. Returning to local setup.")
        s.queueStart := 0, s.sentAt := 0, s.raid := false, s.stage := "setup"
        return true
    }
    oldPid := WinGetPID("ahk_id " gameWindow)
    excluded := Map()
    for id in WinGetList("ahk_exe RobloxPlayerBeta.exe") {
        if id != gameWindow
            excluded[id] := true
    }
    Guard()
    if RaidQueueScreen() != page
        return false
    recovery := {hwnd:gameWindow, pid:oldPid, exclude:excluded, since:RouteClock(),
        departed:false, gap:0, last:0, stable:0, samples:0, manual:false, network:false}
    ; Commit before Windows can change the active HWND. Never kill a client.
    Guard()
    s.recovery := recovery
    s.stage := "rejoin"
    raidLinkCount += 1
    try {
        if cancelled || holdRun || rescan || !WinActive("ahk_id " gameWindow)
            throw Error("Interrupted.")
        OpenRaidLink()
        Status("Group Finder stalled  |  rejoining via " raidLink "  |  " raidLinkCount "/2")
    } catch {
        SetSessionPause(true), rescan := true
        recovery.manual := true
        Status("Paused  |  Join the lobby manually, then click Resume.")
    }
    return true
}

; Only this stage may adopt a new player window. Do not send input, close the
; old game, count a run or mark the hour as used while waiting for Roblox.
WaitRaidRejoin(s) {
    global gameWindow, scale, holdRun, rescan, raidHour, inInfinite
    r := s.recovery
    while !cancelled {
        Sleep 200
        if cancelled
            return false
        if holdRun
            continue
        if rescan {
            rescan := false
            r.since := RouteClock(), r.gap := 0, r.samples := 0
            if r.manual
                r.departed := true
            Status("Checking Roblox after rejoin")
        }
        if RouteClock()-r.since >= 90000 {
            if !r.HasOwnProp("retryRoute")
                FailureAlert("The lobby did not appear within 90 seconds of rejoining.",true)
            r.manual := true
            SetSessionPause(true), rescan := true
            Status("Paused  |  Lobby not detected after 90s. Rejoin and resume.")
            continue
        }
        hwnd := WinActive("ahk_exe RobloxPlayerBeta.exe")
        if r.network && hwnd = r.hwnd && RouteClock()-r.since >= 5000 && RouteClock() >= rescue.focusAt {
            ; A replacement process may have launched behind the old dialog.
            RejoinFocus(r,false)
            hwnd := WinActive("ahk_exe RobloxPlayerBeta.exe")
        }
        if !hwnd || r.exclude.Has(hwnd) {
            RejoinFocus(r)
            r.gap := 0, r.samples := 0
            continue
        }
        target := "ahk_id " hwnd
        try {
            if hwnd != r.last {
                r.last := hwnd, r.gap := 0, r.samples := 0
            }
            newClient := hwnd != r.hwnd || WinGetPID(target) != r.pid
            WinGetClientPos(,,&w,&h,target)
            if !SupportedSize(w,h) || WinGetMinMax(target) = -1 {
                r.samples := 0, r.gap := 0
                continue
            }
            gameWindow := hwnd
            BindGameSize(w,h)
            Guard()
            if !r.network && (RaidPanel() || LiveHUD()) {
                ; A late match takes priority over restarting the menu path.
                WaitMs(350)
                if RaidPanel() || LiveHUD() {
                    Guard()
                    s.stage := "battle", s.checkAgain := false
                    raidHour := s.joined, inInfinite := false
                    Status("Raid detected during rejoin  |  continuing the battle")
                    return true
                }
                r.gap := 0, r.samples := 0
                continue
            }
            if r.network {
                dialog := ReadDisconnect(w,h)
                if dialog != "" {
                    r.samples := 0
                    if dialog = "network" && !r.manual && RouteClock()-r.since >= 30000
                        && rescue.links.Length < 2 && WinActive(target) && !cancelled && !holdRun {
                        Sleep 350
                        if WinActive(target) && !cancelled && !holdRun && !rescan && ReadDisconnect(w,h) = "network" {
                            r.since := RouteClock()
                            rescue.links.Push(r.since)
                            WriteLog("Disconnect is still visible. Retrying the rejoin link once.")
                            OpenRaidLink()
                        }
                    }
                    continue
                }
            }
            if !LobbyVisible() {
                r.samples := 0
                ; A reused HWND must lose the lobby for a sustained interval.
                ; Browser focus changes or an unchanged Finder do not qualify.
                if Seen("Tabs") || Seen("Modes") || Seen("Rewards") || Seen("Auto")
                    r.gap := 0
                else if !r.gap
                    r.gap := RouteClock()
                else if !newClient && RouteClock()-r.gap >= 650
                    r.departed := true
                continue
            }
            r.gap := 0
            if !(newClient || r.departed) || RouteClock()-r.since < 2000 || RaidQueueScreen() != "Play" {
                r.samples := 0
                continue
            }
            if !r.samples
                r.stable := RouteClock()
            r.samples += 1
            if r.samples < 4 || RouteClock()-r.stable < 800
                continue
            Guard()
            if r.HasOwnProp("forRaid")
                Status("Raid cutoff  |  Lobby confirmed. Checking schedule.")
            else if r.network
                Status("Connection restored  |  Lobby confirmed. Checking schedule.")
            else
                Status(CanEnterRaid(A_Now) ? "Lobby confirmed  |  retrying the hourly raid"
                    : "Lobby confirmed  |  raid entry closed, resuming rotation")
            return true
        } catch {
            ; The original client may disappear between any two window reads.
            r.gap := 0, r.samples := 0
        }
    }
    return false
}


LaunchStep(s) {
    global raidHour, inInfinite
    Status(s.raid ? "Waiting for raid battle" : "Waiting for Infinite battle")
    deadline := RouteClock() + 120000
    loop {
        Guard()
        if (s.raid && RaidPanel()) || (!s.raid && Seen("Rewards")) {
            s.stage := "battle"
            break
        }
        if LiveHUD() {
            WaitMs(200)
            if LiveHUD() {
                s.stage := "battle"
                break
            }
        }
        if RaidStalled(s) {
            if RecoverRaidQueue(s)
                return
            if runNote != "Waiting for the raid battle, lobby or Group Finder"
                Status("Waiting for the raid battle, lobby or Group Finder")
            ; Blank loading screens and unknown overlays are not failed lobbies.
            WaitMs(300)
            continue
        }
        ; Matchmaking can show PLAY for several seconds before teleport.
        if RouteClock()-s.sentAt >= 3500 && (!RaidWatching(s) || CanEnterRaid(A_Now))
            && Seen(s.raid ? "Easy" : "Party") {
            WaitMs(300)
            if Seen(s.raid ? "Easy" : "Party") {
                s.stage := "setup"
                return
            }
        }
        if !RaidWatching(s) && RouteClock()-s.sentAt >= 90000 && LobbyVisible() {
            WaitMs(600)
            if LobbyVisible() {
                s.stage := "lobby"
                s.sentAt := 0
                return
            }
        }
        if !RaidWatching(s) && RouteClock() >= deadline
            throw Error("Waiting for the teleport or lobby.")
        WaitMs(250)
    }
    if s.raid
        raidHour := s.joined
    inInfinite := !s.raid
}

; A Dimension route contains combat only. F1 owns the lobby, results and retries.
; Use an elapsed-time clock during play. Save only the corresponding UTC
; deadline so a restart can recover it without reusing an old system uptime.
SpLoadDeadline() {
    try {
        stamp := IniRead(settingsFile,"SpeedRaid","NextReadyUTC","")
        if RegExMatch(stamp,"^[0-9]{14}$") {
            remaining := DateDiff(stamp,A_NowUTC,"Seconds")
            if remaining >= -3600 && remaining <= 1800
                return Max(1,RouteClock()+Max(0,remaining)*1000)
        }
    }
    return 0
}

SpMarkComplete(p) {
    global speedExpected
    if p.cooldownSet
        return
    ; The tile in the recording counts down from rewards, not the Start click.
    ; Keep the first timestamp through Leave retries, F3 and character restore.
    p.cooldownSet := true
    speedExpected := RouteClock()+1800000
    deadline := DateAdd(A_NowUTC,1800,"Seconds")
    WriteLog("Speed Raid finished  |  next check around " FormatTime(DateAdd(A_Now,1800,"Seconds"),"HH:mm:ss"))
    try {
        DirCreate(settingsDir)
        IniWrite(deadline,settingsFile,"SpeedRaid","NextReadyUTC")
    } catch {
        WriteLog("Speed Raid timer will last only until this script closes.")
    }
}

SpTimerText() {
    if !speedEnabled
        return "Automatic Speed Raids are off."
    now := RouteClock()
    if speedExpected > now
        return "Next Speed Raid check in " RouteTime(speedExpected-now+999)
    if speedBlock > now
        return "Check again in " RouteTime(speedBlock-now+999)
    return speedExpected ? "Due at the next available break" : "Checking readiness in the lobby"
}

; A known deadline belongs to the entire series of replays. If the last
; Speed Raid was outside this macro, we may have no reliable start time.
; Zero requests a lobby check at the next Infinite result. Short Dimensions
; can replay for five minutes between checks while the timer is unknown.
FillerSpeedCheck(maps) {
    if !speedEnabled
        return 0
    now := RouteClock(), due := Max(speedExpected,speedBlock)
    if due > now
        return due
    return maps ? now+300000 : 0
}

; Confirm two successive readings. Never click the tile from a timer alone.
; A late cooldown label gets a few seconds to change at the saved deadline.
SpEntryState(attempts, yieldToRaid := false, due := false) {
    previous := ""
    loop attempts {
        if (yieldToRaid && RaidDue()) || (!Seen("Modes"))
            return "wait"
        label := SpLabel()
        if label != "" && label = previous {
            if label = "ready" || !due || A_Index = attempts
                return label
        }
        previous := label
        if A_Index < attempts
            WaitMs((label = "ready" || (label = "cooldown" && !due)) ? 240 : 520)
    }
    return "unknown"
}

SpeedWindowOpened(since) {
    deadline := Max(speedExpected,speedBlock)
    return speedEnabled && since < deadline && RouteClock() >= deadline
}

; Use the same order on F1, after any return, after a reconnect and when
; reopening PLAY after a loadout check. The live label overrides a stale ETA.
LobbyTask(s) {
    if !s.hourly
        return "filler"
    if RaidDue()
        return "Raid"
    now := RouteClock()
    if !speedEnabled || now < speedBlock
        return "filler"
    due := speedExpected && now >= speedExpected
    if due
        Status("Speed Raid due  |  checking Ready to enter")
    state := SpEntryState((due || !speedExpected) ? 12 : 4,true,due)
    if state = "wait"
        return "wait"
    if RaidDue()
        return "Raid"
    if state = "ready"
        return "Speed Raid"
    if SpeedWindowOpened(now)
        return "wait"
    if state = "unknown" && (!speedExpected || due) && !s.speedRetried {
        s.speedRetried := true
        Status("Speed Raid  |  tile unclear, checking again before " filler)
        WaitMs(800)
        return "wait"
    }
    if state = "unknown" || due
        WriteLog("Speed Raid  |  " (state = "cooldown" ? "game still shows a cooldown" : "ready label unconfirmed") ". Checking again at a break.")
    return "filler"
}

; Both fillers use the same rewards panel. Only the next task can request Leave.
; The absolute raid cutoff and Speed Raid deadline belong to the whole session.
NewReplay(speedAt := 0) {
    return {speedAt:speedAt, counted:false, captureUntil:0, nextClick:0, action:"", sent:0}
}

FillerNext(s) {
    if !s.hourly
        return "end of test"
    stamp := A_Now
    if CanEnterRaid(stamp) || (s.due != "" && stamp >= s.due)
        return "hourly raid"
    if speedEnabled {
        if s.replay.speedAt && RouteClock() >= s.replay.speedAt
            return "Speed Raid"
        if !s.replay.speedAt && s.stage = "results"
            return "Speed Raid check"
    }
    if dailyEnabled && dailyChecked != DailyKey() && DailyDue()
        return "Daily Raid Challenge"
    ; Start can attach to Infinite while the hourly selection is Dimensions.
    if s.stage != "dim" && filler = "Dimensions"
        return "Dimensions"
    return ""
}

; Retry is a vote. A second press could cancel a vote that was accepted.
; Only repeat it if the small zero in "0 Players want to retry" is still
; visible. The initial vote does not depend on the tiny caption.
NoRetryVotes() {
    top := SpY(547), bottom := SpY(549)
    return PixelSearch(&x,&y,SpX(471),top,SpX(473),bottom,0x636363,53)
        && PixelSearch(&x,&y,SpX(475),top,SpX(477),bottom,0x636363,53)
        && PixelSearch(&x,&y,SpX(474),top,SpX(474),bottom,0xEEEEEE,38)
}

; Called only after the pointer, header and button have passed the hover checks.
CommitResultClick(s, source) {
    v := s.replay
    retry := source = "Rewards+RetryButton"
    if retry && v.action = "retry" && !NoRetryVotes()
        return false
    Guard()
    if !retry && raidLink != "Off" && FillerNext(s) = "hourly raid"
        return false
    if retry && (v.action = "leave" || FillerNext(s) != "")
        return false
    v.action := retry ? "retry" : "leave"
    v.sent := RouteClock(), v.nextClick := v.sent + (retry ? 3500 : 2500)
    return true
}

VoteOnResult(s) {
    v := s.replay
    if RouteClock() < v.nextClick
        return
    task := FillerNext(s)
    leave := task != "" || v.action = "leave"
    if !leave && v.action = "retry" && !NoRetryVotes() {
        v.nextClick := RouteClock()+400
        return
    }
    source := leave ? "Rewards+LeaveButton" : "Rewards+RetryButton"
    if !SpClick(source,leave ? 855 : 532,522,240,1,0,s) {
        v.nextClick := RouteClock()+250
        return
    }
    mode := s.stage = "dim" ? "Dimension" : "Infinite"
    if leave
        Status(mode " complete  |  Leave for " (task != "" ? task : "the next task"))
    else
        Status(mode " complete  |  Replay clicked  |  waiting for the next battle")
}

SendFillerReport(s) {
    if s.data.reported || !IsObject(s.data.png)
        return
    if s.stage = "dim"
        ScreenshotReport(s.data)
    else
        Report(false,s.data)
}

FillerResults(s) {
    maps := s.stage = "dim", v := s.replay
    if Seen("Rewards") {
        if !v.counted {
            WaitMs(150)
            if !Seen("Rewards")
                return false
            if maps {
                s.dim.phase := "results"
                counts.dimensions += 1
            } else if s.hourly
                counts.infinite += 1
            if s.hourly
                counts.runs += 1
            v.counted := true, v.captureUntil := RouteClock()+4000
            Status("Capturing " (maps ? dungeonName " Dimension" : "Infinite") " rewards")
        }
        if !IsObject(s.data.png) && RouteClock() < v.captureUntil {
            if maps
                CaptureResult(s.data,false)
            else
                ReadFinalInfinite(s.data)
            if !IsObject(s.data.png) && RouteClock() < v.captureUntil
                return false
        }
        if !v.nextClick {
            if !IsObject(s.data.png)
                ResultNote("No verified rewards PNG. Skipping this screenshot.")
            v.nextClick := RouteClock()
        }
        ; A scheduled rejoin can replace the client. Report under the original
        ; mode first and do not issue a vote or run another guard after launch.
        if raidLink != "Off" && FillerNext(s) = "hourly raid" {
            SendFillerReport(s)
            Guard()
            LaunchLobbyRejoin(s,0,false,true)
            return false
        }
        ; Use the button first. A Discord timeout must not cost us the vote.
        if Seen("Rewards")
            VoteOnResult(s)
        if v.action != ""
            SendFillerReport(s)
        WaitMs(140)
        return false
    }

    ; Disappearing rewards can mean a teleport in either direction. Never
    ; open PLAY just because the panel faded or a loading screen appeared.
    SendFillerReport(s)
    if FillerBattle(maps) {
        WaitMs(400)
        if FillerBattle(maps) {
            if maps
                DimNewFight(s)
            else
                InfiniteNewFight(s)
        }
        return false
    }
    if v.action = "retry" && RouteClock()-v.sent < 3500 {
        WaitMs(180)
        return false
    }
    if FillerLobby() {
        WaitMs(700)
        if FillerLobby() {
            if !v.counted && !maps {
                s.stage := "return"
                return false
            }
            WriteLog(v.action = "retry" ? "Game returned to the lobby after Retry. Resuming rotation."
                : "Lobby confirmed. Checking the next task.")
            return true
        }
    }
    WaitMs(180)
    return false
}

FillerLobby() => LobbyVisible() && !Seen("Rewards") && !Seen("Tabs") && !LiveHUD()

FillerBattle(maps) {
    if maps
        return DimBattle()
    return !Seen("Rewards") && !Seen("Tabs") && !LobbyVisible() && !RaidPanel() && LiveHUD()
}

InfiniteNewFight(s) {
    global inInfinite, finishNow, rotation
    ; Replace all run-local data, including reset keys, Auto, and the PNG.
    ; Keep the original cutoff and Speed Raid clock even after many replays.
    fresh := NewCycle(s.hourly)
    fresh.stage := "battle", fresh.dimension := true
    fresh.due := s.due, fresh.replay.speedAt := s.replay.speedAt
    rotation := fresh
    finishNow := false, inInfinite := true
    Status("Infinite replay loaded  |  checking Auto")
}

DimStart(s) {
    now := A_Now
    if CanEnterRaid(now) || Integer(SubStr(now,11,2)) >= cutoff
        return
    s.due := SubStr(now,1,10) Format("{:02}",cutoff) "00"
    s.replay := NewReplay(FillerSpeedCheck(true))
    s.dim := {route:sessionRoute, phase:"menu", mapped:false, sent:0,
        started:false, progress:0, endAt:0}
    s.stage := "dim"
    Status("Dimensions  |  " RouteTitle() "  |  stop replaying at :" cutoff)
    if speedEnabled {
        left := s.replay.speedAt-RouteClock()
        WriteLog("Speed Raid check in " RouteTime(Max(0,left)+999) "  |  wait for Dimension rewards.")
    }
}

DimBattle() {
    ; A loading screen can look like the dark timer diamonds. Require digits.
    if Seen("Rewards") || Seen("Tabs")
        return false
    if Seen("DungeonHUD") && PixelSearch(&tx,&ty,EdgeX(529),EdgeY(275),EdgeX(551),EdgeY(289),0xFFFFFF,55)
        return true
    if Seen("RaidBadge") || RaidPanel() || Seen("Play")
        return false
    return ShiftedTimer(GameImage(true))
}

ShiftedTimer(f) => IsObject(TimerPosition(f))

CombatAnchor() {
    f := GameImage(true)
    if !f.matches.Has("clock")
        f.matches["clock"] := TimerPosition(f)
    return f.matches["clock"]
}

TimerPosition(f) {
    ; Require red enemy marker, dark HUD geometry and separated bright digit strokes.
    pts := patterns["DungeonHUD"].Clone()
    pts.Length := 10
    for dy in ScanOrder(24,2) {
        for dx in ScanOrder(20,2) {
            if !CloseRGB(ImageRGB(f,934+dx,427+dy),0xFF5946,52)
                continue
            if MaskHits(f,pts,dx,dy,5/3,25,3) < 6
                continue
            strokes := 0, firstX := 0
            loop 45 {
                x := 875+dx+A_Index
                loop 16 {
                    if CloseRGB(ImageRGB(f,x,469+dy+A_Index),0xFFFFFF,64) {
                        if !firstX
                            firstX := x
                        strokes += 1
                        if strokes >= 5 && x-firstX >= 10
                            return {x:dx,y:dy}
                        break
                    }
                }
            }
        }
    }
    return false
}

DimSetup(s) {
    d := s.dim
    ; Before launching a new party, recheck for a newly due raid.
    task := FillerNext(s)
    if task = "hourly raid" || task = "Speed Raid" {
        if Seen("Tabs") {
            MenuClick("Close Dimension browser",374,70,"Tabs","Play")
            return false
        }
        if LobbyVisible() || Seen("Modes")
            return true
        WaitMs(350)
        return false
    }
    if Seen("DungeonParty") && d.mapped {
        Status("Starting " dungeonName " Dimension")
        if SpClick("DungeonParty",779,496)
            d.sent := RouteClock(), d.phase := "loading"
    } else if Seen("DungeonSetup") && d.mapped {
        ConfigureDimension()
    } else if Seen("Tabs") {
        if Seen("DungeonSetup") || Seen("DungeonParty")
            throw Error("Unconfirmed map. Close the party menu to retry.")
        if MenuState("@List",0) = "" {
            if MenuClick("Create tab",277,72,"Tabs","@List") != "@List"
                return false
        }
        FindAndOpen(dungeonName)
    } else if Seen("Modes") {
        d.mapped := false
        MenuClick("Dimension",120,236,"Modes|DimensionMenu","Tabs")
    } else if LobbyVisible() {
        d.mapped := false
        OpenPlayMenu()
    } else {
        if !d.HasOwnProp("unknownAt")
            d.unknownAt := RouteClock()
        if RouteClock()-d.unknownAt >= 10000 {
            d.DeleteProp("unknownAt")
            PauseUnknownMenu()
        }
        WaitMs(350)
        return false
    }
    if d.HasOwnProp("unknownAt")
        d.DeleteProp("unknownAt")
    return false
}

PauseUnknownMenu() {
    global holdRun, rescan
    SetSessionPause(true), rescan := true
    Status("Paused  |  Cannot identify Dimension menu. Show the lobby or list and press " ShortcutLabel(3) ".")
}

DimNewFight(s) {
    d := s.dim
    s.data := NewReading()
    s.data.mapName := dungeonName
    d.phase := "fight", d.started := true, d.progress := RouteProgress()
    s.replay := NewReplay(s.replay.speedAt)
    d.endAt := 0
    s.checkAgain := false
    Status("Loaded " dungeonName " Dimension  |  preparing the route")
}


DimStep(s) {
    d := s.dim
    if d.phase = "menu"
        return DimSetup(s)
    if d.phase = "results" || (d.started && Seen("Rewards"))
        return FillerResults(s)
    if d.phase = "fight" {
        if DimBattle() {
            outcome := PlayRoute(d.route,d.progress)
            if outcome = "lobby"
                return true
            if outcome = "rewards"
                return FillerResults(s)
            if outcome = "finished"
                d.phase := "waiting", d.endAt := RouteClock()
            else
                WaitMs(250)
            return false
        }
    } else if d.phase = "loading" {
        if DimBattle() {
            WaitMs(350)
            if DimBattle()
                DimNewFight(s)
            return false
        }
        if RouteClock()-d.sent >= 5000 && Seen("DungeonParty") {
            d.phase := "menu"
            return false
        }
    }
    ; PLAY can appear behind a Dimension timer on some maps. Combat takes priority.
    now := RouteClock()
    if (d.started || now-d.sent > 15000) && (!d.HasOwnProp("lobbyAt") || now >= d.lobbyAt) {
        d.lobbyAt := now+1800
        if FillerLobby() && !ShiftedTimer(GameImage(true)) {
            WaitMs(500)
            if FillerLobby() && !ShiftedTimer(GameImage(true)) {
                if d.phase != "waiting"
                    FailureAlert("Returned to the lobby without confirmed Dimension results.")
                WriteLog("Back in the lobby without confirmed Dimension results.")
                return true
            }
        }
    }
    if d.phase = "waiting" && d.endAt && RouteClock()-d.endAt >= 30000 {
        if Seen("Rewards")
            return FillerResults(s)
        if raidLink = "Off" {
            d.endAt := 0
            Status("Route finished  |  rejoin link off, waiting for rewards")
        } else {
            Guard()
            if !Seen("Rewards") && !LobbyVisible()
                return !BeginRecovery(s,true)
        }
    }

    WaitMs(d.phase = "waiting" ? 420 : 250)
    return false
}


RunStage(s) {
    global inInfinite
    data := s.data
    switch s.stage {
        case "pickupExit":
            PickupExit(s)
        case "dim":
            return DimStep(s)
        case "challenge":
            return DailyStep(s)
        case "speed":
            return SpStep(s)
        case "loadout":
            LoadoutStep(s)
            return false
        case "lobby","setup":
            SetupStep(s)
        case "launch":
            LaunchStep(s)
        case "battle":
            if !s.raid && s.finishing {
                s.checkAgain := false
                WriteLog("Continuing the reset timer after " s.resets "/3 sequences.")
                s.stage := RunResetClock(s)
                inInfinite := false
                return false
            }
            if LobbyVisible() {
                WaitMs(550)
                if LobbyVisible() {
                    s.stage := "return"
                    inInfinite := false
                    return false
                }
            }
            if !s.raid && Seen("Rewards") {
                s.stage := "results"
                inInfinite := false
                return false
            }
            if s.checkAgain {
                ; An active session remembers which mode it launched. Allow a late HUD.
                if !s.finishing && !(inInfinite && FinishDue(s)) && !LiveHUD() && !RaidPanel()
                    throw Error("Waiting for battle, results or lobby.")
                ; Never undo confirmed Auto on a single dim frame during recovery.
                if s.autoReady && !s.finishing && AutoHUD() && AutoState() = "Off" {
                    offStable := true
                    loop 6 {
                        WaitMs(200)
                        if !AutoHUD() || AutoState() != "Off" || FinishDue(s) {
                            offStable := false
                            break
                        }
                    }
                    if offStable
                        s.autoReady := false
                }
                s.checkAgain := false
                if s.raid
                    Status("Resumed raid  |  waiting for automatic return")
            }
            if !s.autoReady && !(s.raid ? RaidPanel() : FinishDue(s)) {
                s.autoReady := EnableAuto()
                return false
            }
            if s.raid {
                WaitForRaidReturn(data)
                s.stage := "return"
            } else {
                s.stage := WatchInfinite(s)
                inInfinite := false
            }
        case "results":
            return FillerResults(s)
        case "return":
            if !s.raid && Seen("Rewards") {
                s.stage := "results"
                return false
            }
            if !LobbyVisible() {
                WaitMs(500)
                return false
            }
            WaitMs(650)
            if !LobbyVisible()
                return false
            if !data.reported {
                if IsObject(data.png)
                    Report(s.raid, data)
                else
                    ResultNote((s.raid ? "Raid" : "Infinite") " ended without a verified screenshot. Nothing sent.")
            }
            if s.hourly {
                counts.runs += 1
                if s.raid
                    counts.raids += 1
                else
                    counts.infinite += 1
            }
            WriteLog(s.raid ? "Raid complete. Back in lobby." : "Infinite complete. Back in lobby.")
            data.png := 0, data.sale := 0
            return true
    }
    return false
}


; Optional Anti-AFK only. No cursor input in this section.
StartActivityClock() {
    global nextAfk
    nextAfk := RouteClock()+afkGap
}

AfkDue() => antiAfk && nextAfk > 0 && RouteClock() >= nextAfk

ActivityInputFree() {
    if !running || cancelled || holdRun || rescan || capturing || uiBusy || activityHeld
        return false
    if !gameWindow || !WinActive("ahk_id " gameWindow)
        return false
    for key in ["w","a","s","d","Ctrl","Alt","Shift","LWin","RWin","Enter","Escape","vkBF","LButton","RButton","MButton"] {
        if GetKeyState(key,"P") || GetKeyState(key)
            return false
    }
    return true
}

ReleaseActivityW(*) {
    global activityHeld
    if activityHeld {
        SendEvent "{Blind}{w up}"
        activityHeld := false
    }
}

ActivityTap(reason) {
    global activityHeld, nextAfk
    if !AfkDue() || !ActivityInputFree()
        return false
    Guard()
    oldDelay := A_KeyDelay, oldDuration := A_KeyDuration
    try {
        SetKeyDelay -1, -1
        Guard()
        activityHeld := true
        SendEvent "{Blind}{w down}"
        nextAfk := RouteClock()+afkGap
        WaitMs(85)
    } finally {
        ReleaseActivityW()
        SetKeyDelay oldDelay, oldDuration
    }
    WriteLog(reason "  |  Moved forward briefly")
    return true
}

; Also cover long waits in the raid browser, including the wait for :00.
LobbyActivity(s) {
    if !AfkDue() || rotation != s || s.tapping || s.sentAt || !ActivityInputFree()
        return
    if s.stage != "lobby" && s.stage != "setup"
        return
    if Seen("Rewards") || RaidPanel() || LiveHUD()
        return
    if LobbyVisible() || Seen("Tabs") || Seen("Modes")
        ActivityTap("Lobby  |  Anti-AFK")
}

BattleActivity(s) {
    if !AfkDue() || s.tapping || rotation != s || !ActivityInputFree()
        return
    if s.stage != "battle" || s.data.reported || s.part != 0
        return
    ; Keep the reset timer from overlapping the W tap.
    s.tapping := true
    try {
        if !s.raid && FinishDue(s) {
            if !s.finishing || !s.lastTry || RouteClock()-s.lastTry < 4500 || s.nextKey-RouteClock() < 3000
                return
        }
        Guard()
        if Seen("Rewards") || RaidPanel() || LobbyVisible() || MenuState("Modes|DimensionMenu|Tabs|Party|Options",0) != ""
            return
        if Seen("CounterPanel") || (AutoHUD() && AutoState() != "")
            ActivityTap((s.raid ? "Raid" : "Infinite") "  |  Anti-AFK")
    } finally {
        s.tapping := false
    }
}

WaitForRaidReturn(data) {
    ; Play is also visible during matchmaking. Enter here only after Auto is on.
    ; W activity is blocked during results and transitions.
    Status("Raid  |  Automatic return  |  Open the panel for controls.")
    deadline := A_TickCount + raidReturnLimit
    consecutive := 0
    while A_TickCount < deadline {
        HideGamePanels()
        if !data.reported && (IsObject(data.png) || RaidPanel()) {
            Status("Capturing raid results")
            ReadFinalRaid(data)
            if IsObject(data.png)
                Report(true,data)
            else
                Status("Raid  |  reward image unconfirmed. Checking for lobby.")
        }
        if !data.reported
            SampleGame(data, true)
        BattleActivity(rotation)

        if Seen("Play") && !Seen("On") && !Seen("CounterPanel") && !Seen("Auto") && !Seen("DungeonHUD") {
            consecutive += 1
            if consecutive >= 3
                return
        } else {
            consecutive := 0
        }
        WaitMs(500)
    }
    throw Error("Raid return delayed. Rechecking the lobby.")
}

AutoState() {
    if Seen("On") || Seen("CounterPanel") || (Seen("AutoGlow") && AutoHUD())
        return "On"
    if !AutoHUD()
        return ""
    a := AutoPosition()
    return a ? a.state : ""
}

AutoPosition() {
    f := GameImage(2)
    if !f.matches.Has("autoButton") {
        a := FindAutoButton(f)
        ; Keep the original exact match for clients whose downscaled lettering fades.
        if !a && Seen("Auto") && PixelSearch(&tx,&ty,ClientX(212),EdgeY(262),ClientX(230),EdgeY(265),0xFFFFFF,49)
            a := {x:0,y:0,state:"Off"}
        f.matches["autoButton"] := a
    }
    return f.matches["autoButton"]
}

FindAutoButton(f) {
    ; Score the complete button around the bottom-center anchor. Prefer
    ; any lit match over an off match and require lettering before clicking.
    best := 0, found := 0
    for dy in ScanOrder(20,2) {
        for dx in ScanOrder(16,2) {
            c := ImageRGB(f,369+dx,430+dy)
            d := ImageRGB(f,369+dx,449+dy)
            if CloseRGB(c,0xFF84B0,48) && CloseRGB(d,0x9B5E94,40) {
                if MaskHits(f,patterns["On"],dx,dy,5/3,35,3) >= 6
                    || MaskHits(f,patterns["AutoGlow"],dx,dy,5/3,40,3) >= 6
                    return {x:dx,y:dy,state:"On"}
            }
            if !CloseRGB(c,0x8F4A43,43) && !CloseRGB(d,0x653B2F,43)
                continue
            hits := MaskHits(f,patterns["Auto"],dx,dy,5/3,32,3)
            if hits < ((dx || dy) ? 6 : 5) || hits <= best
                continue
            ink := 0
            loop 30 {
                x := 353+dx+A_Index
                loop 7 {
                    if CloseRGB(ImageRGB(f,x,436+dy+A_Index),0xFFFFFF,49) {
                        ink += 1
                        break
                    }
                }
            }
            if ink >= 4
                best := hits, found := {x:dx,y:dy,state:"Off"}
        }
    }
    return found
}

ConfirmAuto(loadMs) {
    deadline := RouteClock() + loadMs
    attempts := 0, nextClick := IsObject(rotation) ? rotation.autoAfter : 0
    offSince := -1, activeAt := -1, foundOff := false
    while RouteClock() < deadline {
        if IsObject(rotation) {
            if Seen("Rewards") || RaidPanel() || LobbyVisible()
                return "Changed"
            if !rotation.raid && FinishDue(rotation)
                return "Finish"
        }
        state := AutoState()
        now := RouteClock()
        if state = "On" {
            ; Require two readings to tolerate brief flashes.
            if activeAt >= 0 && now-activeAt <= 1200 {
                Status("Auto confirmed")
                return state
            }
            activeAt := now
            nextClick := Max(nextClick,now+2500)
        }
        if state = "Off" && AutoHUD() {
            activeAt := -1
            if offSince < 0 {
                offSince := now
                if !foundOff {
                    foundOff := true
                    deadline := now + clickLimit*6500 + 5000
                    Status("Checking that Auto stays off before clicking.")
                }
            }
            if now-offSince >= 1000 && now >= nextClick {
                if attempts >= clickLimit
                    break
                Status("Enabling Auto   /   attempt " (attempts+1) " of " clickLimit)
                if ClickBurst("Auto",221,264,"@Auto","",attempts+1) {
                    attempts += 1
                    nextClick := RouteClock()+4000
                }
                offSince := -1
            }
        } else {
            offSince := -1
        }
        WaitMs(170)
    }
    if IsObject(rotation)
        throw Error(attempts ? "Auto is still off. Rechecking the button." : "Waiting for Auto or results.")
    if attempts
        throw Error("Unlock your cursor and try Check and turn on Auto in Tests.")
    throw Error("Show the Auto button in Roblox, then try again in Tests.")
}

EnableAuto() {
    Status("Waiting for battle and Auto")
    state := ConfirmAuto(15000)
    return state != "Changed" && state != "Finish"
}

; The Auto test enables Auto in a battle. It never queues or resets.
FocusForPanelCheck() {
    global gameWindow, scale
    gameWindow := WinExist("ahk_exe RobloxPlayerBeta.exe")
    if !gameWindow
        throw Error("Open Roblox before starting this check.")
    MinimizePanel()
    target := "ahk_id " gameWindow
    if WinGetMinMax(target) = -1
        WinRestore(target)
    WinActivate(target)
    if !WinWaitActive(target,,3)
        throw Error("Could not switch to Roblox. Open the game window and try again.")
    Sleep 300
    WinGetClientPos(,, &w, &h, target)
    if !SupportedSize(w,h)
        throw Error("Use a Roblox game area of at least 960x540. Recommended 1920x1080.")
    BindGameSize(w,h)
    Guard()
}

CheckAutoNow(*) {
    global running, cancelled, gameWindow, scale
    if running || uiBusy
        return
    running := true, cancelled := false
    try {
        FocusForPanelCheck()
        if LobbyVisible() || Seen("Rewards") || RaidPanel()
            throw Error("Join a Raid or Infinite fight before checking Auto.")
        Status("Checking Auto in the current battle")
        ConfirmAuto(6000)
        WaitMs(800)
    } catch as err {
        WriteLog(err.Message)
    } finally {
        running := false
        RestoreDesk()
    }
}

; The timer owns the keyboard sequence. The watcher only looks for a confirmed exit.
; Keep deadlines and the next key in this run so a pause cannot replay earlier steps.
ResetTick(s) {
    if cancelled || holdRun || rescan || !inInfinite || rotation != s
        return
    if s.tapping || !s.armed || s.stage != "battle" || s.raid || s.resets >= 3 || RouteClock() < s.nextKey
        return
    try {
        Guard()
        if Seen("ResultHeader") || LobbyVisible() || Seen("RaidBadge") || RaidPanel()
            return
        if !s.part && ((!LiveHUD() && !Seen("Battle")) || Seen("Tabs") || Seen("Modes") || SpHaveBag())
            return
        if !s.armed || rotation != s || s.stage != "battle" || !inInfinite
            return
        ; A longer key-down gives the game several frames to receive each input.
        SetKeyDelay 30, 110
        attempt := s.resets + 1
        if s.part = 0 {
            started := RouteClock()
            Press("{Esc}")
            s.resetAt := started
            s.part := 1
            s.nextKey := RouteClock()+950
            Status("Reset " attempt "/3  |  Opening the game menu")
        } else if s.part = 1 {
            Press("r")
            s.part := 2
            s.nextKey := RouteClock()+950
            WriteLog("Reset " attempt "/3  |  Requesting a reset")
        } else {
            Press("{Enter}")
            s.lastTry := RouteClock()
            s.part := 0
            s.resets := attempt
            s.nextKey := NextReset(s)
            WriteLog("Reset " attempt "/3  |  Confirming the reset")
            if attempt < 3
                WriteLog("Reset " (attempt+1) "/3 due at " ResetTime(s.nextKey))
            else
                Status("Three sequences sent  |  waiting for results or lobby")
        }
    } catch as err {
        if !cancelled && !holdRun && !rescan {
            s.armed := false
            s.tickError := "Reset input interrupted at line " err.Line ". " err.Message
        }
    }
}

ResetTime(tick) {
    seconds := Max(0,Round((tick-RouteClock())/1000))
    return FormatTime(DateAdd(A_Now,seconds,"Seconds"),"HH:mm:ss")
}

InfiniteExit() {
    ; Plain white attack flashes can match the light panel. Require its colored title.
    if Seen("ResultHeader") {
        WaitMs(200)
        if Seen("ResultHeader")
            return "results"
    }
    if LobbyVisible() {
        WaitMs(450)
        if LobbyVisible()
            return "return"
    }
    return ""
}

RunResetClock(s) {
    if !s.finishing {
        s.finishing := true
        s.nextKey := RouteClock()
        WriteLog((finishNow ? "Finish Infinite" : "Scheduled finish") "  |  3 reset attempts, " (resetGap//1000) "s apart")
    }
    lastSeconds := -1, lastProbe := 0
    pulse := ResetTick.Bind(s)
    s.tickError := "", s.armed := true
    try {
        SetTimer pulse, 80
        loop {
            Guard()
            if s.tickError != ""
                throw Error(s.tickError)
            now := RouteClock()
            if now-lastProbe >= 350 {
                lastProbe := now
                outcome := InfiniteExit()
                if outcome != "" {
                    s.armed := false
                    WriteLog("Reset timer ended after " s.resets "/3  |  " (outcome = "results" ? "results confirmed" : "lobby confirmed"))
                    return outcome
                }
            }
            BattleActivity(s)
            if s.resets >= 3 {
                if now >= s.nextKey && LiveHUD() {
                    WaitMs(900)
                    if s.resets >= 3 && LiveHUD() && !Seen("ResultHeader") && !LobbyVisible() {
                        FailureAlert("Infinite stayed active after three reset attempts.")
                        Status("Still fighting  |  retrying timed resets")
                        s.nextKey := RouteClock()
                        s.resets := 0
                    }
                }
            } else if s.part = 0 && s.resets > 0 {
                remaining := Max(0,Ceil((s.nextKey-RouteClock())/1000))
                if remaining != lastSeconds && !holdRun && !cancelled {
                    lastSeconds := remaining
                    tip := "Reset " (s.resets+1) "/3 in " remaining "s"

                    if remaining = 15 || remaining = 5
                        WriteLog(tip)
                }
            }
            WaitMs(100)
        }
    } finally {
        s.armed := false
        SetTimer pulse, 0
    }
}

WatchInfinite(s) {
    if !FinishDue(s)
        Status(s.hourly ? "Infinite  |  Finish at :" infiniteMinute "  |  Open the panel for controls."
            : "One Infinite run  |  Open the panel to finish early.")
    loop {
        Guard()
        outcome := InfiniteExit()
        if outcome != ""
            return outcome
        if FinishDue(s)
            return RunResetClock(s)
        HideGamePanels()
        BattleActivity(s)
        SampleGame(s.data,false)
        WaitMs(250)
    }
}


; Coordinates are based on a 576 by 324 reference grid.
; Each row holds minimum matches, RGB tolerance, then [x, y, RGB] samples.
Samples() {
    p := Map()
    p["DailyPanel"] := [9,42,[122,131,0xFDA09F],[129,176,0xFDFDFD],[160,138,0xFCA49F],[184,117,0xFCA29E],[206,148,0xFCEEE4],[215,202,0xFDFDFD],[254,115,0x0C0308],[289,148,0xFB7174],[298,190,0x0F040A],[116,92,0xFDEEED],[136,103,0xFCB3AE],[222,130,0xFCEEE4],[326,115,0xBD5990]]
    p["DailyStart"] := [3,48,[365,255,0xFD5A45],[439,255,0xFC8A4B],[415,264,0xFD7C4A],[360,264,0xFD5444]]
    p["Play"] := [5, 44, [525, 248, 0xFFAEA9], [514, 254, 0x413334], [523, 282, 0xC66552], [494, 275, 0xE17C61], [514, 266, 0x3D3736], [539, 271, 0x3F3130], [525, 304, 0x8B4C3A]]
    p["Modes"] := [5, 44, [114, 49, 0xFF7A76], [200, 48, 0xF2C87E], [310, 48, 0xC98BF4], [205, 87, 0xF7F5D1], [136, 70, 0xFF3470], [305, 100, 0xE9E0E5], [420, 52, 0x262626]]
    p["Tabs"] := [5, 44, [184, 110, 0xFD864B], [404, 112, 0xFF5767], [244, 65, 0x312C2F], [309, 78, 0x312C2F], [291, 66, 0x312C2F], [365, 57, 0x161725]]
    p["Infinite"] := [6, 44, [339, 171, 0xFF6641], [374, 172, 0xFF9649], [293, 166, 0x93D2F4], [265, 159, 0xAB93F3], [228, 172, 0x4B10C0], [208, 160, 0xDFDFDF], [276, 174, 0x9ECCF4], [223, 151, 0x780C3F]]
    p["Options"] := [7, 44, [221, 184, 0xFF6F43], [268, 130, 0xACC4FE], [221, 140, 0x3E0F98], [298, 135, 0x99CFF9], [209, 121, 0xDFB9FF], [335, 265, 0xFF6841], [372, 263, 0xFF9348], [276, 117, 0xAB8BE9], [216, 181, 0xFF6B42], [266, 181, 0xFF9748]]
    p["Private"] := [3, 44, [291, 265, 0x2C9F60], [314, 265, 0x77D771], [301, 263, 0x2C9F60]]
    p["Public"] := [3, 44, [291, 265, 0xF38174], [314, 265, 0xB94234], [301, 263, 0xB94234]]
    p["Party"] := [7, 44, [328, 221, 0xFF6641], [369, 225, 0xFF934A], [330, 263, 0x312C2F], [268, 130, 0xACC4FE], [221, 140, 0x410D98], [298, 135, 0x98D0F9], [209, 121, 0xE1B9FF], [276, 117, 0xAC8CEC], [242, 248, 0x262126]]
    p["Auto"] := [5, 32, [221, 258, 0x8F4A43], [221, 269, 0x653B2F], [216, 260, 0x8A4B43], [226, 268, 0x5F2F2A], [221, 256, 0x8D4F4A], [220, 270, 0x583127], [217, 267, 0x663B2E], [224, 260, 0x8C433E]]
    p["On"] := [5, 35, [221, 258, 0xFF84B0], [221, 269, 0x9B5E94], [216, 260, 0xEB86D0], [226, 268, 0xC95A77], [221, 256, 0xFF86B2], [220, 270, 0x925D99], [217, 267, 0xA06EBD], [224, 260, 0xFF7DA0]]
    ; Read-only marker for the alternate in-game reward counters.
    p["CounterPanel"] := [7, 34, [200, 94, 0x000000], [387, 96, 0x000000], [279, 68, 0x71D9B2], [288, 68, 0x71D9B2], [297, 68, 0x71D9B2], [174, 249, 0x091916], [319, 256, 0x091916], [397, 211, 0x000000], [120, 130, 0x000000]]
    p["RaidBadge"] := [6, 46, [508,206,0xFF6454], [511,206,0xEB3C2D], [509,207,0xFF5849], [512,207,0xEE4837], [524,207,0xFF9672], [536,207,0xFF956D], [547,207,0xFF946C], [553,207,0xFF966E], [516,209,0xFFA97A], [510,211,0xE14B3C]]
    p["Battle"] := [5, 24, [537, 294, 0x282828], [546, 283, 0x282828], [559, 253, 0x282627], [552, 265, 0x282828], [559, 274, 0x282828], [559, 297, 0x262826]]
    p["RetryButton"] := [6, 33, [214,226,0xF6F6F6], [238,224,0xF3F5F7], [275,226,0xE8EBF0], [209,234,0xEFF2F5], [281,231,0xE2E8ED], [201,243,0xE4E9EE], [226,242,0xECEEF4], [269,245,0xD8DEE8]]
    p["LeaveButton"] := [5, 34, [354,225,0xF6F5F8], [391,224,0xF0F3F6], [413,230,0xE1E6EE], [368,246,0xE7EDF2], [409,240,0xD9DFE9], [355,240,0xEBEDF3]]
    p["ResultHeader"] := [9, 40, [231,114,0x6AA9F4], [241,114,0x77A5F0], [264,114,0x999FF3], [275,114,0xA19AF6], [296,114,0xAD80F4], [341,117,0xF4F6FC], [410,106,0xF5F7FD], [435,147,0xE9EEF9], [409,200,0xE5EBFB], [282,202,0xEBEFFD]]
    p["Rewards"] := [7, 28, [341, 117, 0xF4F6FC], [410, 106, 0xF5F7FD], [435, 147, 0xEBEFFA], [353, 175, 0xEDF2FF], [409, 200, 0xE5EBFB], [282, 202, 0xEBEFFD], [209, 231, 0xF0F3F5], [269, 228, 0xE1E7EC], [352, 233, 0xEFF2F5], [417, 227, 0xE2E8ED]]
    ; The Join tab also has orange buttons. Check the Group Finder layout first.
    p["BrowserFrame"] := [8, 32, [185,90,0xFD864B],[187,144,0xFD834B],[400,93,0xFF5767],[406,150,0xFF5767],[410,204,0xFF5767],[411,241,0xFF5767],[194,270,0x131422],[363,74,0x131422],[374,85,0x131422],[299,85,0x131422]]
    p["FinderTitle"] := [5, 48, [262,91,0xC5C5C5],[267,91,0xC5C5C5],[272,91,0xC5C5C5],[278,93,0xC5C5C5],[287,91,0xC5C5C5],[302,91,0xC5C5C5],[309,92,0xC5C5C5],[316,91,0xC5C5C5],[323,92,0xC5C5C5]]
    p["RowEdges"] := [3, 22, [341,135,0x2E2E2E],[353,127,0x2E2E2E],[350,149,0x2F2F2F],[354,146,0x2E2E2E]]
    p["RaidArt"] := [2, 42, [236,126,0xFEC8AE],[242,149,0x4B5492]]
    p["Easy"] := [5, 34, [352,133,0xFF6941],[378,133,0xFF9549],[353,142,0xFF6941],[379,142,0xFF9549],[380,138,0xFF9748],[351,137,0xFF6641]]
    p["AutoGlow"] := [6, 40, [219,257,0xFF89C0],[222,259,0xFF82A8],[225,259,0xFF7C9E],[226,262,0xF3778C],[220,259,0xFF84B4],[218,261,0xE87FC1],[219,267,0xA868B3],[225,267,0xBE6088],[223,269,0xA05D8D]]
    p["DimensionMenu"] := [7, 45, [110,53,0xFF8367], [186,89,0xF7F3C2], [311,74,0xEEECEB], [174,67,0xF2EC92], [96,218,0xBC548F], [113,190,0x8B58AD], [136,70,0xFF347F], [305,100,0xE7E2E4], [420,52,0x262626]]
    p["HardYes"] := [3, 44, [291,239,0x2C9F60], [314,239,0x77D771], [301,237,0x2C9F60]]
    p["HardNo"] := [3, 44, [291,239,0xF38176], [314,239,0xB94234], [301,237,0xB94234]]
    ; The third difficulty row may be orange or absent. Check the first row,
    ; Create and Back instead. Infinite shares the layout and is excluded in Seen.
    p["DungeonSetup"] := [6, 36, [335,265,0xFF6B42], [372,264,0xFF9348], [352,247,0x312C2F], [328,240,0x312C2F], [211,181,0xFF6346], [264,181,0xFF9149], [330,273,0xFF6042]]
    p["DungeonParty"] := [6, 36, [327,225,0xFF6643], [372,225,0xFF9748], [330,263,0x312C2F], [367,268,0x312C2F], [291,239,0x262126], [314,239,0x262126], [328,110,0x2C2C2C]]
    p["DungeonHUD"] := [8, 14, [536,278,0x282828], [558,271,0x282828], [560,278,0x282828], [555,267,0x282828], [554,295,0x282828], [569,264,0x282828], [565,270,0x282828], [551,307,0x282828], [560,256,0xFF5946], [288,255,0x2E2E2E]]
    p["SpIntro"] := [8, 39, [360,208,0xFF5646], [442,206,0xFE8D4E], [368,216,0xFF5C47], [439,216,0xFF8B4D], [478,158,0xFB4369], [117,294,0xF47A4E], [226,202,0xDA7B8E], [133,184,0x8E63AD], [306,128,0xA89BAE], [382,187,0x96728A], [302,84,0x1E1C2A], [352,148,0x14131A]]
    p["SpPick"] := [8, 34, [251,256,0xFE5745], [320,256,0xFF904F], [253,266,0xFE5A47], [318,266,0xFE8F4E], [477,182,0xFB4369], [121,295,0xF47A4E], [128,256,0x181622], [204,69,0x201E2C], [381,72,0x1E1C2A], [452,179,0x14131A]]
    ; A separate Equip dialog can cover the list while the arrow stays visible.
    p["BagSlotDialog"] := [15,48, [176,119,0x21202C], [371,128,0x212029], [283,138,0x201F2A], [167,217,0x1E1C26], [253,118,0xF8F8F8], [268,123,0xF8F8F8], [275,120,0xF8F8F8], [282,121,0xF8F8F8], [290,125,0xF8F8F8], [301,118,0xF8F8F8], [307,121,0xF8F8F8], [316,123,0xF8F8F8], [320,125,0xF8F8F8], [399,120,0xF8F8F8], [402,123,0xF8F8F8], [395,125,0xF8F8F8]]
    return p
}

; ---- Optional Daily Raid Challenge. No hourly raid flag or Infinite reset state. ----
DailyKey() => SubStr(A_NowUTC,1,8)

ToggleDaily(*) {
    global dailyEnabled, dailyHold
    if running || uiBusy {
        WriteLog("Stop the run before changing Daily Raid Challenge.")
        return
    }
    want := !dailyEnabled
    try {
        DirCreate(settingsDir)
        IniWrite(want ? "1" : "0",settingsFile,"DailyChallenge","Enabled")
        dailyEnabled := want, dailyHold := 0
        RefreshSettings()
        WriteLog(want ? "Daily Raid Challenge on. The macro checks for an available reward." : "Daily Raid Challenge off.")
    } catch {
        WriteLog("Could not save Daily Raid Challenge. Check the settings folder.")
    }
}

DailyHint() {
    if !dailyEnabled
        return "Runs once when a reward is ready."
    if dailyLast = DailyKey()
        return "Start sent today. Resets at 7 PM EST."
    return PresetTitle("Daily Challenge") "   /   Resets at 7 PM EST."
}

; The purple Reward Available line sits just above RAID CHALLENGE.
; Require distributed text across the tile. A token or single bright area is not enough.
DailyBadge() {
    if MenuState("Modes|DimensionMenu",0) = ""
        return false
    f := ModeStrip(929,318,1036,337)
    bands := [0,0,0,0,0,0,0,0], hits := 0, lines := 0
    loop 13 {
        y := 320+A_Index, density := 0
        loop 96 {
            x := 934+A_Index
            c := SpColor(f,x,y), r := c>>16, g := (c>>8)&255, b := c&255
            if r >= 137 && b >= 168 && g >= 89 && r-g >= 13 && b-g >= 30 && b+22 >= r {
                bands[1+(x-935)//12] += 1
                hits += 1, density += 1
            }
        }
        if density >= 20
            lines += 1
    }
    for amount in bands {
        if amount < 8
            return false
    }
    return hits >= 135 && hits <= 550 && lines >= 3 && lines <= 10
}

; This is a second, independent veto. The centered unavailable line spans
; about 123 units. A short available line spans about 99. A blank line is
; permitted only after a confirmed positive tile and repeated stable panel reads.
DailyMessage() {
    if !Seen("DailyPanel") || !Seen("DailyStart")
        return "unclear"
    f := SpFrame(800,476,1000,505)
    left := 1000, right := 0, hits := 0
    loop 23 {
        y := 478+A_Index
        loop 184 {
            x := 807+A_Index
            c := SpColor(f,x,y), r := c>>16, g := (c>>8)&255, b := c&255
            if Max(r,g,b) >= 151 && (Min(r,g,b) >= 106 || g >= 162) {
                left := Min(left,x), right := Max(right,x)
                hits += 1
            }
        }
    }
    if hits = 0
        return "blank"
    width := right-left+1
    if width >= 110
        return "blocked"
    if Abs((left+right)/2-900) <= 5 && width >= 89 && width <= 107 && hits >= 110 && hits <= 700
        return "short"
    return "unclear"
}

DailyDue() => dailyEnabled && dailyLast != DailyKey() && (dailyChecked != DailyKey() || RouteClock() >= dailyHold)

; Only check the optional daily challenge after Raid and Speed Raid.
TryDaily(s,checkedAt) {
    global dailyHold, dailyChecked
    if !s.hourly || !DailyDue() || RaidDue()
        return false
    day := DailyKey(), dailyChecked := day, dailyHold := 0
    WaitMs(350)
    ready := DailyBadge()
    WaitMs(300)
    if !ready || !DailyBadge() {
        if MenuState("Modes|DimensionMenu",0) = ""
            return true
        dailyHold := RouteClock()+600000
        WriteLog("Daily Raid Challenge  |  Reward not confirmed. Continuing the rotation.")
        return false
    }
    if RaidDue() || SpeedWindowOpened(checkedAt) || day != DailyKey()
        return true
    if BeginLoadout(s,"Daily Challenge")
        return true
    s.daily := {rewardDay:day,phase:"open",opened:RouteClock(),tries:0,reads:0,message:"",
        nextCapture:0,sent:0,launched:0,battle:false,result:false,left:0,offAt:0}
    s.stage := "challenge"
    Status("Daily Raid Challenge  |  reward available, checking Start")
    return true
}

; Called after hover, immediately before the one Start press. Save the day
; first so pausing, relaunching, or a slow teleport cannot spend it twice.
ReserveDaily(d) {
    global dailyLast
    if d.phase != "open" || d.reads < 3 || !DailyDue() || RaidDue() || d.rewardDay != DailyKey()
        return false
    if (d.message != "short" && d.message != "blank") || DailyMessage() != d.message
        return false
    Guard()
    try {
        DirCreate(settingsDir)
        IniWrite(d.rewardDay,settingsFile,"DailyChallenge","LastStartUTC")
        if IniRead(settingsFile,"DailyChallenge","LastStartUTC","") != d.rewardDay
            throw Error("Daily setting was not saved.")
    } catch {
        SkipDaily(d,"Could not save today's entry. No Start sent.")
        return false
    }
    dailyLast := d.rewardDay
    Guard()
    return true
}

SkipDaily(d,why) {
    global dailyHold
    if why != "Reward Not Available. Skipping."
        FailureAlert("Daily Raid Challenge entry failed.")
    dailyHold := RouteClock()+900000
    d.phase := "close"
    Status("Daily Raid Challenge  |  " why)
}

DailyStep(s) {
    d := s.daily
    if d.phase = "open" {
        if s.checkAgain {
            d.reads := 0, d.message := "", s.checkAgain := false
        }
        if !DailyDue() || RaidDue() || DailyKey() != d.rewardDay {
            d.phase := "close"
            return false
        }
        if RouteClock()-d.opened > 22000 {
            SkipDaily(d,"Could not verify entry. Continuing the rotation.")
            return false
        }
        if Seen("DailyPanel") {
            if !d.reads
                WaitMs(600)
            label := DailyMessage()
            if label = "blocked" {
                SkipDaily(d,"Reward Not Available. Skipping.")
                return false
            }
            if label = "unclear" {
                d.reads := 0
                WaitMs(250)
                return false
            }
            d.reads := label = d.message ? d.reads+1 : 1
            d.message := label
            if d.reads < 3 {
                WaitMs(350)
                return false
            }
            if SpClick("DailyPanel+DailyStart",900,572,360,1,d)
                Status("Daily Raid Challenge  |  Start sent, waiting for battle")
            else
                WaitMs(300)
            return false
        }
        d.reads := 0
        if DailyBadge() && d.tries < 3 && !RaidDue() {
            d.tries += 1
            if SpClick("Modes|DimensionMenu",948,293,160)
                Expect("DailyPanel",790,false)
            else
                WaitMs(350)
        } else
            WaitMs(350)
        return false
    }
    if d.phase = "close" {
        if Seen("DailyPanel")
            SpClick("DailyPanel",994,140,650)
        else if LobbyVisible() || MenuState("Modes|DimensionMenu",0) != "" {
            s.stage := "setup", s.daily := 0
            WaitMs(250)
        } else
            WaitMs(450)
        return false
    }

    ; The challenge is its own session. Never vote Replay or run Infinite resets.
    elapsed := RouteClock()-d.sent
    if Seen("Rewards") || RaidPanel() {
        if !d.result
            Status("Daily Raid Challenge  |  results, returning to lobby")
        d.result := true
        if !IsObject(s.data.png) && RouteClock() >= d.nextCapture {
            d.nextCapture := RouteClock()+2500
            s.data.daily := true
            CaptureResult(s.data,RaidPanel())
        }
        if Seen("Rewards") && Seen("LeaveButton") && RouteClock() >= d.left {
            d.left := RouteClock()+3000
            SpClick("Rewards+LeaveButton",855,522)
        } else
            WaitMs(350)
        return false
    }
    if LobbyVisible() && (d.result || d.battle || elapsed > 90000) {
        WaitMs(750)
        if !LobbyVisible()
            return false
        if d.battle || d.result {
            counts.runs += 1, counts.daily += 1
            if IsObject(s.data.png)
                PublishReading(s.data,true,true)
            else
                NoteResult(totals,5,[-1,-1,-1,-1,-1,-1,-1],NewDrops(),SessionMs())
            WriteLog("Daily Raid Challenge complete. Back in the lobby.")
        } else {
            FailureAlert("Daily Raid Challenge battle did not start.")
            WriteLog("Daily Raid Challenge  |  Battle not confirmed. No second attempt today.")
        }
        return true
    }
    if !d.battle && elapsed > 15000 && Seen("DailyPanel") {
        SkipDaily(d,"Start did not leave the panel. No second attempt today.")
        return false
    }
    if !d.result && LiveHUD() {
        if !d.battle {
            WaitMs(220)
            if !LiveHUD()
                return false
            d.battle := true
            Status("Daily Raid Challenge  |  checking Auto")
        }
        if !s.autoReady {
            s.autoReady := EnableAuto()
            return false
        }
        if AutoHUD() && AutoState() = "Off" {
            if !d.offAt
                d.offAt := RouteClock()
            if RouteClock()-d.offAt > 2500
                s.autoReady := false
        } else
            d.offAt := 0
        if AfkDue() && ActivityInputFree() && !Seen("Rewards")
            ActivityTap("Daily Raid Challenge  |  Anti-AFK")
    }
    WaitMs(300)
    return false
}


; ---- Speed Raid: panels and roster, referenced to the 1280x720 recordings ----
SpPx(n) => Floor((n+0.5)*scale*0.45)

SpFrame(l,t,r,b) {
    Guard()
    x := SpX(l), y := SpY(t), w := SpX(r)-x, h := SpY(b)-y
    buf := CounterPixels(x,y,w,h)
    Guard()
    return {buf:buf, x:x, y:y, w:w, h:h}
}

SpColor(f,x,y) {
    if f.HasOwnProp("factor") {
        i := Floor(f.ox+(x+0.5)*f.factor)-f.x
        j := Floor(f.oy+(y+0.5)*f.factor)-f.y
    } else
        i := SpX(x)-f.x, j := SpY(y)-f.y
    if i < 0 || j < 0 || i >= f.w || j >= f.h
        throw Error("Sample outside the game panel.")
    return NumGet(f.buf,(j*f.w+i)*4,"UInt") & 0xFFFFFF
}

; On the mode tile, the centered gold countdown is wider than "Ready to enter".
; Reject missing, clipped, or uncertain labels. Check the live game even after restarts.
SpLabel() {
    if !Seen("Modes")
        return ""
    f := ModeStrip(605,598,771,628)
    left := 771, right := 0, hits := 0
    loop 21 {
        y := 602+A_Index
        loop 151 {
            x := 610+A_Index
            c := SpColor(f,x,y), r := c>>16, g := (c>>8)&255, b := c&255
            if r >= 169 && g >= 138 && r-b > 15 && r-g < 70 {
                left := Min(left,x), right := Max(right,x)
                hits += 1
            }
        }
    }
    if hits < 100 || Abs((left+right)/2-688) > 5
        return ""
    width := right-left+1
    if width >= 80 && width <= 95
        return "ready"
    return width >= 99 && width <= 122 ? "cooldown" : ""
}

; Recheck after visiting the Bag. Let a slow menu finish drawing.
SpReady() => SpEntryState(10) = "ready"

; A guarded click has a slight hover motion and checks its source again just before pressing.
SpClick(source,x,y,waitAfter := 360,step := 1,launch := 0,resultRun := 0) {
    Guard()
    if MenuState(source,0) = "" || GetKeyState("LButton","P") || GetKeyState("RButton","P")
        return false
    ; Only dismiss a verified Select Slot dialog. Recheck on hover, then
    ; let the next step read the dropdown again without selecting an assist.
    if (source = "@BagClosed" || source = "@Bag") && Seen("BagSlotDialog") {
        Status("Closing Select Slot to use the loadout dropdown")
        source := "@BagSlot", x := 889, y := 269
    }
    if !AimPoint(source,x,y,true,&tx,&ty)
        return false
    MouseMove tx, ty, 0
    WaitMs(step = 1 && !IsObject(launch) && !IsObject(resultRun) ? 60 : 100)
    if !RefreshHover(tx,ty,step) || MenuState(source,0) = ""
        || !AimStable(source,x,y,true,tx,ty) || !PointerReady(tx,ty)
        return false
    Guard()
    ; The :55/:57/:59 cutoff or a cooldown can pass during the hover. Check
    ; again immediately before pressing Retry, including after an F3 pause.
    if IsObject(resultRun) && !CommitResultClick(resultRun,source)
        return false
    if IsObject(launch) {
        if launch.HasOwnProp("rewardDay") && !ReserveDaily(launch)
            return false
        ; Commit the attempt only after all hover, focus and page checks pass.
        ; F3 during the click resumes the loading check instead of pressing again.
        launch.sent := RouteClock(), launch.launched += 1, launch.phase := "loading"
    }
    try {
        Click "Left Down"
        WaitMs(80)
    } finally {
        Click "Left Up"
    }
    WaitMs(waitAfter)
    return true
}

; Locate the narrow, gray scrollbar thumb. Ignore the frame and portraits.
SpThumb(f) {
    ; The 1080p layout places the handle near 1008, while other sizes
    ; place it near 1014. Find its middle, not the first bright edge.
    best := 0, longest := 0
    loop 22 {
        x := 1000+A_Index, streak := 0
        loop 342 {
            y := A_Index+193
            c := SpColor(f,x,y), r := c>>16, g := (c>>8)&255, b := c&255
            if Min(r,g,b) >= 60 && Max(r,g,b) <= 218 && Max(r,g,b)-Min(r,g,b) <= 33
                streak += 1
            else {
                if streak >= 9 && streak <= 331 && streak > longest {
                    longest := streak
                    best := {x:x,top:y-streak,bottom:y-1,len:streak}
                }
                streak := 0
            }
        }
    }
    if !best
        return 0
    mid := (best.top+best.bottom)//2
    left := best.x, right := best.x
    for dir in [-1,1] {
        loop 9 {
            xx := best.x+dir*A_Index
            if xx < 1001 || xx > 1022 || !CloseRGB(SpColor(f,xx,mid),0x858585,70)
                break
            if dir < 0
                left := xx
            else
                right := xx
        }
    }
    if right-left > 8
        return 0
    best.x := Round((left+right)/2)
    return best
}

SpReadThumb() {
    if !Seen("SpPick")
        throw Error("Character selection changed.")
    return SpThumb(SpFrame(1000,193,1024,537))
}

SpWheel(x,y,direction,n,bag := false) {
    Guard()
    MouseMove SpX(x),SpY(y),0
    WaitMs(90)
    loop n {
        if !PointerReady(SpX(x),SpY(y),Px(2))
            throw Error("Release the mouse and disable Shift Lock.")
        if (bag ? (!SpCharacters() || SpEquipVisible()) : !Seen("SpPick"))
            throw Error("The character list closed.")
        Click direction
        Sleep 36
    }
    WaitMs(400)
}

SpDrag(bar,toBottom) {
    x := SpX(bar.x), y := SpY((bar.top+bar.bottom)//2)
    goal := toBottom ? SpY(529) : SpY((bar.top+bar.bottom)//2-Max(3,Round(bar.len*0.38)))
    MouseMove x,y,0
    WaitMs(100)
    if !PointerReady(x,y) || !Seen("SpPick")
        throw Error("Unlock the cursor for character selection.")
    try {
        Click "Left Down"
        WaitMs(80)
        loop 6 {
            Guard()
            MouseMove x,Round(y+(goal-y)*A_Index/6),0
            WaitMs(28)
        }
        WaitMs(70)
    } finally {
        Click "Left Up"
    }
    ; A drawn cursor can split the thin scrollbar into two apparent segments.
    Guard()
    MouseMove SpX(999),SpY(350),0
    WaitMs(270)
}

; The common horizontal border across several portraits survives arbitrary scrolling.
SpLine(f,y) {
    hits := 0
    for cx in [324,473,623,772,922] {
        for offset in [-49,-32,-15,0,15,32,49] {
            c := SpColor(f,cx+offset,y), r := c>>16, g := (c>>8)&255, b := c&255
            if Min(r,g,b) > 71 && Max(r,g,b)-Min(r,g,b) <= 26
                hits += 1
        }
    }
    return hits
}

SpRows(f) {
    best := 0, anchor := 0
    ; Sample every physical scan line to find thin horizontal borders.
    loop SpPx(530)-SpPx(198) {
        y := (SpPx(198)+A_Index-0.5)/(scale*0.45)-0.5
        score := SpLine(f,y)
        if score > best {
            best := score
            anchor := Round(y)
        }
    }
    if best < 23
        throw Error("Cannot align the Speed Raid character rows.")
    rows := []
    ; Scan bottom to top. A partial row is included once its central portrait is visible.
    for offset in [353,212,71,-70,-211,-352] {
        cy := anchor+offset
        if cy >= 214 && cy <= 512
            rows.Push(cy)
    }
    return rows
}

; Disabled portraits have a dark tint. Sample only the visible part of the
; portrait itself. No highlight, outline or aura is required before Start.
SpAvailable(f,x,y) {
    bright := 0, bands := 0
    loop 21 {
        lit := 0
        yy := y-55+A_Index*5
        if yy < 201 || yy > 526
            continue
        loop 21 {
            c := SpColor(f,x-55+A_Index*5,yy)
            if Max(c>>16,(c>>8)&255,c&255) >= 105 {
                bright += 1
                lit += 1
            }
        }
        if lit >= 2
            bands += 1
        if bright >= 9 && bands >= 3
            return true
    }
    return false
}

; Give each visible row a stable number. A scroll can move the same character
; to a different y. Recover the whole-row shift using the scrollbar and the
; measured grid together, without using portrait artwork as an identifier.
SpBottomRow(p,rows,bar) {
    first := rows[1], row := 0
    if IsObject(p.view) {
        old := p.view
        moved := 0
        if IsObject(old.bar) && IsObject(bar)
            moved := (old.bar.top-bar.top)*333/Max(old.bar.len,bar.len)
        row := old.row + Round((first-old.y-moved)/141)
    }
    p.view := {bar:bar,y:first,row:row}
    return row
}

SpCandidate(p) {
    if !Seen("SpPick")
        throw Error("Waiting for the Speed Raid picker.")
    f := SpFrame(248,193,1024,537)
    rows := SpRows(f)
    if !rows.Length
        throw Error("Cannot locate a Speed Raid portrait row.")
    bottom := SpBottomRow(p,rows,SpThumb(f))
    nearest := 0, best := 0
    for i, cy in rows {
        row := bottom-i+1
        for cx in [922,772,623,473,324] {
            key := row "/" cx
            if p.tried.Has(key) || !SpAvailable(f,cx,cy)
                continue
            ; First attempt starts at the lowest available portrait. After
            ; a rejection, compare actual distances to the last failed slot.
            if !IsObject(p.failed)
                return {x:cx,y:cy,row:row,key:key}
            dx := cx-p.failed.x, dy := (row-p.failed.row)*141
            distance := dx*dx+dy*dy
            if !IsObject(nearest) || distance < best {
                nearest := {x:cx,y:cy,row:row,key:key}
                best := distance
            }
        }
    }
    return nearest
}

SpChoose(s) {
    Guard()
    p := s.sp
    MouseMove SpX(1002),SpY(350),0
    WaitMs(280)
    bar := SpReadThumb()
    if !p.positioned {
        if IsObject(bar) && bar.bottom < 525 {
            SpDrag(bar,true)
            bar := SpReadThumb()
        }
        if !IsObject(bar) || bar.bottom < 525 {
            loop 5 {
                SpWheel(985,368,"WheelDown",9)
                bar := SpReadThumb()
                if IsObject(bar) && bar.bottom >= 525
                    break
            }
            if IsObject(bar) && bar.bottom < 525
                throw Error("Could not confirm the bottom of the character list.")
        }
        if IsObject(bar)
            WriteLog("Speed Raid  |  scanning roster from the bottom")
        p.positioned := true
    }
    loop 65 {
        if !Seen("SpPick")
            throw Error("Character selector closed.")
        pick := SpCandidate(p)
        if IsObject(pick) {
            WaitMs(150)
            again := SpCandidate(p)
            if !IsObject(again) || again.key != pick.key || Abs(again.y-pick.y)>3
                throw Error("The character list is still moving.")
            p.pick := again
            WriteLog("Speed Raid  |  found available portrait at " again.x ", " again.y)
            ; Use three short clicks, each with fresh hover motion. Recheck
            ; the selector and cursor immediately before every mouse-down.
            for step, offset in [-3,3,0] {
                if !SpClick("SpPick",again.x+offset,again.y,110,step)
                    throw Error("Speed Raid portrait click blocked.")
            }
            WaitMs(170)
            return "clicked"
        }
        if !IsObject(bar) {
            WaitMs(240)
            bar := SpReadThumb()
            if !IsObject(bar)
                throw Error("Speed Raid scrollbar unclear. Cannot confirm the top of the roster.")
        }
        if bar.top <= 210
            return "empty"
        old := bar
        SpDrag(old,false)
        bar := SpReadThumb()
        if IsObject(bar) && bar.top > 210 && bar.top >= old.top-1 {
            SpWheel(985,368,"WheelUp",1)
            bar := SpReadThumb()
        }
        if !IsObject(bar) || (bar.top > 210 && bar.top >= old.top) || old.top-bar.top > old.len*0.59+1
            throw Error("Could not verify the character scroll distance.")
    }
    throw Error("Speed Raid roster search timed out.")
}

; Only give up on a portrait when the picker is still visible after the
; grace period. Loading, combat and results must never trigger another pick.
SpStartFailed(s) {
    p := s.sp
    if !Seen("SpPick") || LiveHUD() || Seen("Rewards")
        return
    WaitMs(450)
    if !Seen("SpPick") || LiveHUD() || Seen("Rewards")
        return
    if p.launched >= 5 {
        SpSkip(s,"Start failed on five different characters")
        return
    }
    p.failed := p.pick
    p.tried[p.pick.key] := true
    p.previousSend := p.sent, p.sent := 0, p.phase := "pick"
    Status("Speed Raid  |  Start failed. Trying the nearest unused character.")
}

; Loadout numbers are top-to-bottom rows. Names, characters and images can change.
PresetSlot(mode) {
    n := presets[mode]
    return mode = "Daily Challenge" && !n ? presets["Raid"] : n
}

PresetTitle(mode) {
    n := PresetSlot(mode)
    return n ? "Loadout " n : "Current"
}

HasLoadout(mode) => PresetSlot(mode) > 0

SetPreset(mode,n,*) {
    if running || uiBusy {
        WriteLog("Stop the run before changing loadouts.")
        return
    }
    presets[mode] := n
    try {
        DirCreate(settingsDir)
        IniWrite(n,settingsFile,"BagLoadouts",mode)
    } catch {
        WriteLog("Loadout changed for this session only.")
    }
    RefreshSettings()
    WriteLog(mode "  |  " (mode = "Daily Challenge" && !n ? "Same as Raid" : PresetTitle(mode)))
}

PaintPresets() {
    SwitchState("repairMain",repairSpeedMain)
    for mode in presetModes {
        for n in [0,1,2,3] {
            item := controls["preset" mode n]
            active := presets[mode] = n
            SurfaceStyle(item,(active ? "FF95BE" : "2B2D39"),(active ? "2B151D" : "F2F2F5"))
            item.Redraw()
        }
        controls["test" mode].Enabled := HasLoadout(mode) && !running
    }
}

TestPreset(mode,*) {
    global running, cancelled
    if running || uiBusy || !HasLoadout(mode)
        return
    running := true, cancelled := false
    try {
        FocusForPanelCheck()
        EquipOnce(mode)
        WriteLog(mode "  |  " PresetTitle(mode) " confirmed. No game joined.")
    } catch as err {
        WriteLog(cancelled ? "Loadout check stopped." : err.Message)
    } finally {
        running := false
        RestoreDesk()
    }
}

; Called with either the lobby or the Bag visible. Never interrupt a launch.
; A completed check sticks through the next PLAY press. Raid priority can
; still take over if a cutoff passes while switching.
PrepareLobbyLoadout(s) {
    if s.sentAt || s.queueStart
        return false
    mode := BagStartMode(s)
    if mode = ""
        return false
    return BeginLoadout(s,mode)
}

BagStartMode(s) {
    if s.speedOnly
        return ""
    if !s.hourly
        return "Infinite"
    if RaidDue()
        return "Raid"
    if s.equipped != ""
        return ""
    ; Read availability before changing a team for an optional activity.
    ; During a known cooldown there is nothing to check on the tile.
    if speedEnabled && RouteClock() >= Max(speedExpected,speedBlock)
        return ""
    if DailyDue()
        return ""
    return filler
}

; The loadout button is the same on every inventory page. Its arrow moves
; horizontally with the custom name. Only sample inside the button here.
; Return -1 if missing, 0 for the dark button, 1 for the orange button.
BagButton(f) {
    litEdges := 0, darkEdges := 0
    ; Both 1080p and 1440p buttons cover these interior strips.
    ; The upper edge at 115 was above the 1080p button.
    for y in [123,138] {
        for x in [590,613,716,739] {
            c := SpColor(f,x,y)
            r := c>>16, g := (c>>8)&255, b := c&255
            if OrangeButton(c)
                litEdges += 1
            else if r >= 27 && r < 100 && g < 86 && b < 94 && r >= g+3 && r >= b-3
                darkEdges += 1
        }
    }
    if Max(litEdges,darkEdges) < 5
        return -1
    ; Locate a wide white run with a narrow white tip below it. This
    ; tolerates antialiasing, short names and small vertical changes.
    ; On the 1280-wide reference grid the arrow begins around 120
    ; on 1440p and 128 on 1080p. Locate it instead of assuming one row.
    for y in [130,122,128,124,132,120,126,134,118,136] {
        streak := 0
        loop 83 {
            x := 746-A_Index
            c := SpColor(f,x,y)
            if Min(c>>16,(c>>8)&255,c&255) >= 166 {
                streak += 1
                continue
            }
            if streak >= 8 && streak <= 18 {
                mid := x+Round(streak/2)
                tipHits := 0, sides := 0
                for dx in [-6,-1,0,1,6] {
                    c := SpColor(f,mid+dx,y+7)
                    if Min(c>>16,(c>>8)&255,c&255) >= 153 {
                        if Abs(dx) = 6
                            sides += 1
                        else
                            tipHits += 1
                    }
                }
                if tipHits && sides < 2
                    return litEdges >= 5 ? 1 : 0
            }
            streak := 0
        }
    }
    return -1
}

; Find the white X and verify both diagonals, the gaps between them,
; and the loadout button on the same normalized frame. No name matching.
BagWhite(f,x,y) {
    c := ImageRGB(f,x,y)
    return Min(c>>16,(c>>8)&255,c&255) >= 148
}

BagCross(f,x,y) {
    if !BagWhite(f,x,y) || BagWhite(f,x-7,y) || BagWhite(f,x+7,y)
        || BagWhite(f,x,y-7) || BagWhite(f,x,y+7)
        return false
    for sign in [-1,1] {
        for side in [-1,1] {
            count := 0
            for d in [4,6,8] {
                xx := x+d*side, yy := y+d*sign
                if BagWhite(f,xx,yy) || BagWhite(f,xx,yy-1) || BagWhite(f,xx,yy+1)
                    count += 1
            }
            if count < 2
                return false
        }
    }
    return true
}

BagStrip(f,x,y) {
    lit := 0, dark := 0
    for dx in [-52,-44,-25,0,25,44,52] {
        c := ImageRGB(f,x+dx,y), r := c>>16, g := (c>>8)&255, b := c&255
        if r > 202 && g >= 48 && g < 173 && b < 144 && r-g > 63
            lit += 1
        else if r >= 32 && r <= 97 && g < 86 && b < 94 && r-g >= 5 && r >= b
            dark += 1
    }
    return lit >= 5 ? 1 : (dark >= 5 ? 0 : -1)
}

BagLocate(f) {
    if f.matches.Has("bagAnchor")
        return f.matches["bagAnchor"]
    hit := 0
    for dy in ScanOrder(32,1) {
        for dx in ScanOrder(24,1) {
            if !BagCross(f,745+dx,103+dy)
                continue
            ; Accommodate slightly different button widths and HUD insets.
            for offset in [0,4,-4,8,-8,12,-12] {
                x := 499+Round(dx*0.08), y := 100+dy+offset
                state := BagStrip(f,x,y-10)
                if state < 0 || BagStrip(f,x,y+10) != state
                    continue
                if BagStrip(f,x,y-18) = state || BagStrip(f,x,y+18) = state
                    continue
                ink := 0, tip := 0
                for sy in [-4,-2,0,2,4] {
                    loop 51 {
                        xx := x-52+2*A_Index
                        if BagWhite(f,xx,y+sy) {
                            ink += 1
                            if xx >= x+10
                                tip += 1
                        }
                    }
                }
                if ink < 8 || tip < 3
                    continue
                hit := {x:x,y:y,closeX:745+dx,closeY:103+dy,state:state}
                break
            }
            if hit
                break
        }
        if hit
            break
    }
    f.matches["bagAnchor"] := hit
    return hit
}

BagAim(source,x,y,&tx,&ty) {
    b := BagLocate(GameImage())
    if !b
        return true
    unit := gameView.cw/960
    if x = 995 {
        tx := gameView.x+Round(b.closeX*unit)
        ty := gameView.y+Round(b.closeY*unit)
    } else if x = 662 || InStr(source,"@BagRow") = 1 {
        tx := gameView.x+Round((x = 662 ? b.x : b.x+54)*unit)
        ty := gameView.y+Round((b.y+(x = 662 ? 0 : 44+(y-192)*0.75))*unit)
    }
    return true
}

SpHaveBag() => IsObject(BagLocate(GameImage())) || BagButton(SpFrame(575,105,755,155)) >= 0

; Search for the ACTIVE label within a row. Require orange bands both
; above and below white lettering so a hovered portrait is not a badge.
BagBadge(f,center) {
    for dy in [0,7,4,10,-3,13,-6,16,-9] {
        y := center+dy
        top := 0, bottom := 0
        for x in [828,837,846,855,864,873,880] {
            if OrangeButton(SpColor(f,x,y-8))
                top += 1
            if OrangeButton(SpColor(f,x,y+8))
                bottom += 1
        }
        if Min(top,bottom) < 4 || top+bottom < 10
            continue
        letters := 0
        for offset in [-2,0,2] {
            loop 25 {
                c := SpColor(f,828+2*A_Index,y+offset)
                if Min(c>>16,(c>>8)&255,c&255) > 165
                    letters += 1
            }
        }
        if letters >= 4
            return true
    }
    return false
}

; The pencil icons shift with the menu too. Only sample their small
; yellow centers. Row clicks stay far to their left.
BagPencil(f,center) {
    for dy in [14,20,11,17,23,8,26,29] {
        for dx in [-4,-2,0,2,4,-7,7,-10] {
            c := SpColor(f,912+dx,center+dy)
            if (c>>16) >= 190 && ((c>>8)&255) >= 140 && (c&255) < 148
                return true
        }
    }
    return false
}

; A closed dropdown is independent of the selected inventory tab.
; An open list needs two edit icons and exactly one ACTIVE badge.
BagSelection() {
    b := BagLocate(GameImage())
    if b {
        if !b.state
            return 0
        ; Translate the badge and pencil checks with the measured dropdown.
        f := SpFrame(565,55,972,462)
        f.factor := gameView.cw/1280
        f.ox := gameView.x+(b.x-499)*gameView.cw/960
        f.oy := gameView.y+(b.y-100)*gameView.cw/960
        buttonState := 1
    } else {
        f := SpFrame(575,100,950,385)
        buttonState := BagButton(f)
    }
    if buttonState <= 0
        return buttonState
    active := 0, pencils := 0
    loop 3 {
        n := A_Index, y := Round(178+(n-1)*74.5)
        if BagPencil(f,y)
            pencils += 1
        if BagBadge(f,y) {
            if active
                return -1
            active := n
        }
    }
    return pencils >= 2 && active ? active : -1
}

NewEquipJob(mode) {
    n := PresetSlot(mode)
    if !n
        throw Error("No loadout selected for " mode ".")
    return {mode:mode, phase:"equip", target:n, saved:0, bagDone:false, tries:0, errors:0, changeAfter:0}
}

; The same short transaction handles rotation, Equip now and Speed Raid.
; Changing a loadout closes the list. Reopen it to verify ACTIVE first.
SpBagStep(p,restore) {
    if (p.phase = "remember" || p.phase = "repairRow") && p.repair && SpMainSlots() {
        SpClick("@MainSlots",889,269)
        return
    }
    active := BagSelection()
    if active < 0 {
        if SpHaveBag() {
            if p.tries = 4 || p.tries = 12
                WriteLog("Loadout list open. Waiting for one clear ACTIVE label.")
            WaitMs(350)
            return
        }
        if Seen("Modes") {
            SpClick("Modes|DimensionMenu",1025,115)
            return
        }
        if LobbyVisible() {
            if p.bagDone {
                p.phase := restore ? "done" : "reopen"
                return
            }
            SpClick("Play",1236,482,650)
            return
        }
        if p.tries = 4 || p.tries = 12
            WriteLog("Bag dropdown not detected. Open the loadout list and use Tests > Check screen.")
        WaitMs(350)
        return
    }
    if p.bagDone {
        if active
            SpClick("@BagOpen",662,131)
        else
            SpClick("@BagClosed",995,134,550)
        return
    }
    if !active {
        if !SpClick("@BagClosed",662,131,460)
            WaitMs(250)
        return
    }
    WaitMs(180)
    if BagSelection() != active
        return
    if !restore && !p.saved
        p.saved := active
    if !p.target || p.target = active {
        WriteLog(p.mode "  |  Loadout " active " is active.")
        if p.phase = "remember" && p.repair {
            ; Capture only after verifying the requested Speed Raid row.
            ; Lock Current to its actual row even if the run is paused.
            p.raidRow := active, p.target := active
            p.phase := "snapshot"
            Status("Speed Raid  |  remembering the main in Loadout " active)
        } else if p.phase = "repairRow" {
            p.phase := "repairMain"
        } else
            p.bagDone := true
        SpClick("@BagOpen",662,131)
        return
    }
    if RouteClock() < p.changeAfter {
        WaitMs(Min(1000,Max(1,p.changeAfter-RouteClock())))
        return
    }
    Status(p.mode "  |  switching to Loadout " p.target)
    ; Recheck the original row during hover. A late switch can change ACTIVE.
    if SpClick("@BagRow" active,735,Round(192+(p.target-1)*74.5),950)
        p.changeAfter := RouteClock()+4400
}

BeginLoadout(s,mode) {
    if !HasLoadout(mode)
        return false
    if s.equipped != "" && PresetSlot(s.equipped) = PresetSlot(mode)
        return false
    s.loadout := NewEquipJob(mode)
    s.stage := "loadout"
    Status(mode "  |  checking " PresetTitle(mode))
    return true
}

LoadoutStep(s) {
    global holdRun, rescan
    p := s.loadout
    try {
        p.tries += 1
        if p.tries > 24 {
            ; A missed reading is recoverable. Refresh a recognized Bag and
            ; recheck the same row without advancing to PLAY or pausing F1.
            FailureAlert("Loadout switching could not be verified. Retrying.")
            Status(p.mode "  |  retrying Loadout " p.target " in 3s")
            if SpHaveBag()
                SpClick("@Bag",995,134,550)
            WaitMs(3000)
            s.loadout := NewEquipJob(p.mode)
            return
        }
        if p.mode = "Raid" && !p.bagDone && Seen("Tabs") && !SpHaveBag() {
            MenuClick("Close raid browser",374,70,"Tabs","Play")
            return
        }
        SpBagStep(p,true)
        if p.phase = "done" {
            s.equipped := p.mode, s.loadout := 0
            s.stage := "setup", s.checkAgain := false
        }
    } catch as err {
        if cancelled || holdRun || rescan || !WinActive("ahk_id " gameWindow)
            throw err
        ; Let the normal guarded retry path handle capture errors.
        p.errors += 1
        if p.errors >= 3
            s.loadout := NewEquipJob(p.mode)
        throw err
    }
}

EquipOnce(mode) {
    if !HasLoadout(mode)
        return
    p := NewEquipJob(mode)
    Status(mode "  |  checking " PresetTitle(mode))
    loop 24 {
        Guard()
        SpBagStep(p,true)
        if p.phase = "done"
            return
    }
    throw Error("Could not confirm " PresetTitle(mode) ". Check the dropdown at the top of the Bag and the ACTIVE label.")
}

; Save a small in-memory sample of the original main's Bag portrait before launch.
; Compare the upper part only, above the Equipped label. No images leave the PC.
SpFace(f,cx,top,unit := 1) {
    values := [], dark := 0, light := 0, low := 1020, high := 0
    loop 8 {
        y := 4+A_Index*7
        loop 8 {
            x := -45+A_Index*10, r := 0, g := 0, b := 0
            for dy in [-1,1] {
                for dx in [-1,1] {
                    c := SpColor(f,cx+(x+dx)*unit,top+(y+dy)*unit)
                    r += c>>16, g += (c>>8)&255, b += c&255
                }
            }
            values.Push(r/4,g/4,b/4)
            peak := Max(r,g,b)
            low := Min(low,peak), high := Max(high,peak)
            if Max(r,g,b) >= 340
                light += 1
            if Min(r,g,b) < 635
                dark += 1
        }
    }
    return {v:values, valid:light >= 3 && dark >= 3 && high-low >= 160}
}

SpDistance(a,b) {
    if !a.valid || !b.valid
        return 999
    diff := 0
    for i,v in a.v
        diff += Min(Abs(v-b.v[i]),88)
    return diff/a.v.Length
}

; Use the Bag insets for the two HUD sizes on the 1280-wide reference grid.
SpBagUnit() => scale < 4 ? 0.986 : 1.0
SpBagX(x) => 640+(x-640)*SpBagUnit()
SpBagY(y) => 720+(y-720)*SpBagUnit()

SpMainSlots() {
    if !SpHaveBag()
        return false
    if Seen("BagSlotDialog")
        return true
    ; Check the three dark buttons and both lines of text inside each.
    ; The loadout arrow is still visible when the dialog dims the Bag.
    f := SpFrame(345,220,931,520)
    for cx in [457,638,819] {
        for dy in [348,446] {
            c := SpColor(f,SpBagX(cx),SpBagY(dy))
            if (c>>16)>55 || ((c>>8)&255)>55 || (c&255)>70
                return false
        }
        for dy in [381,411] {
            hits := 0
            for offset in [-4,0,4] {
                loop 24 {
                    c := SpColor(f,SpBagX(cx-50+A_Index*4),SpBagY(dy+offset))
                    if Min(c>>16,(c>>8)&255,c&255)>175
                        hits += 1
                }
            }
            if hits < 7
                return false
        }
    }
    return true
}

SpCharacters() {
    if BagSelection() != 0
        return false
    f := SpFrame(335,158,473,205)
    hits := 0
    for x in [346,457] {
        for y in [171,185] {
            if OrangeButton(SpColor(f,SpBagX(x),SpBagY(y)))
                hits += 1
        }
    }
    return hits >= 3
}

SpEquipVisible() {
    f := SpFrame(254,555,491,610)
    hits := 0
    for x in [285,451] {
        for y in [575,590] {
            c := SpColor(f,SpBagX(x),SpBagY(y))
            if (c>>16)>180 && ((c>>8)&255)>48 && ((c>>8)&255)<190 && (c&255)<137
                hits += 1
        }
    }
    return hits >= 3
}

SpPortraitFrame() {
    if !SpCharacters() || SpEquipVisible()
        throw Error("Waiting for Bag > Characters.")
    return SpFrame(241,191,1032,627)
}

SpEquippedPair(f) {
    unit := SpBagUnit()
    team := {tile:SpFace(f,SpBagX(552),SpBagY(205),unit),main:SpFace(f,SpBagX(316),SpBagY(264),1.09*unit),assists:[]}
    for i,cx in [653,754] {
        side := SpFace(f,SpBagX(416),SpBagY(i = 1 ? 262 : 340),0.46*unit)
        tile := SpFace(f,SpBagX(cx),SpBagY(205),unit)
        ; The equipped strip is authoritative. Prefer the larger roster sample
        ; only when it is visibly the same character.
        team.assists.Push({side:side,tile:SpDistance(side,tile) <= 26 ? tile : side})
    }
    return team
}

SpSameMain(a,b) => SpDistance(a.main,b.main) <= 18 && SpDistance(a.tile,b.tile) <= 19

SpChangedAssist(a,b) {
    for n,slot in a.assists {
        other := b.assists[n]
        if !slot.side.valid && !other.side.valid
            continue
        if SpDistance(slot.side,other.side) > 18
            return n
    }
    return 0
}

; If someone manually moved the original main into an assist slot, do
; not ask the game to swap it out of that slot.
SpMainInAssists(saved) {
    f := SpPortraitFrame(), unit := SpBagUnit()
    for i, cx in [653,754] {
        tile := SpFace(f,SpBagX(cx),SpBagY(205),unit)
        side := SpFace(f,SpBagX(416),SpBagY(i = 1 ? 262 : 340),0.46*unit)
        if SpDistance(saved.tile,tile) <= 19 && SpDistance(saved.tile,side) <= 28
            return true
    }
    return false
}

; Match the side panel with the first tile twice, including small inventories
; with no scrollbar. Never save a blank or partially loaded portrait.
SpBagTop() {
    loop 6 {
        Guard()
        MouseMove SpX(975),SpY(151),0
        WaitMs(190)
        first := SpEquippedPair(SpPortraitFrame())
        if SpDistance(first.tile,first.main) <= 25 {
            WaitMs(230)
            again := SpEquippedPair(SpPortraitFrame())
            if SpDistance(again.tile,again.main) <= 25 && SpSameMain(first,again) && !SpChangedAssist(first,again)
                return again
        }
        if A_Index < 6
            SpWheel(948,345,"WheelUp",10,true)
    }
    return 0
}

; After scrolling, find portrait tops by their thin gray border and dark gap.
SpBagRows(f) {
    rows := [], lastY := 0
    start := SpPx(SpBagY(202)), step := 107.5*SpBagUnit()
    loop SpPx(SpBagY(545))-start {
        y := (start+A_Index-0.5)/(scale*0.45)-0.5
        if y-lastY <= 7
            continue
        hits := 0, above := 0
        for cx in [552,653,754,855,956] {
            c := SpColor(f,SpBagX(cx),y-5)
            if (c>>16)<47 && ((c>>8)&255)<47 && (c&255)<55
                above += 1
            for dx in [-30,-15,0,15,30] {
                c := SpColor(f,SpBagX(cx+dx),y), r := c>>16, g := (c>>8)&255, b := c&255
                if Min(r,g,b)>75 && Max(r,g,b)-Min(r,g,b)<35
                    hits += 1
            }
        }
        if hits >= 5 && above >= 4 {
            lastY := y
            rows.Push(y)
        }
    }
    aligned := []
    for a in rows {
        for b in rows {
            gap := Abs(a-b)
            if gap >= 98 && Abs(gap-Round(gap/step)*step) <= 3 {
                aligned.Push(a)
                break
            }
        }
    }
    return aligned.Length >= 2 ? aligned : rows
}

SpBestPortrait(f,tile,atTop) {
    best := 999, second := 999, found := 0, unit := SpBagUnit()
    ; The first page has known spacing even if the borders are faint.
    rows := atTop ? [SpBagY(205),SpBagY(312.5),SpBagY(420),SpBagY(527.5)] : SpBagRows(f)
    for top in rows {
        for cx in [552,653,754,855,956] {
            x := SpBagX(cx)
            distance := SpDistance(tile,SpFace(f,x,top,unit))
            if distance < best {
                second := best, best := distance
                found := {x:x,y:top+43*unit}
            } else if distance < second
                second := distance
        }
    }
    if best > 19
        return 0
    if second-best < 6
        return -1
    return found
}

SpFindMain(saved) {
    loop 65 {
        Guard()
        atTop := A_Index = 1
        if !atTop {
            MouseMove SpX(975),SpY(151),0
            WaitMs(180)
        }
        f := SpPortraitFrame()
        found := SpBestPortrait(f,saved.tile,atTop)
        if IsObject(found) {
            WaitMs(180)
            again := SpBestPortrait(SpPortraitFrame(),saved.tile,atTop)
            if IsObject(again) && found.x = again.x && Abs(found.y-again.y)<=1
                return again
            return 0
        }
        if found = -1 || (SpColor(f,SpBagX(1020),SpBagY(601))>>16) > 65 || A_Index = 65
            break
        SpWheel(948,345,"WheelDown",1,true)
    }
    return 0
}


; saved = previous active row, raidRow = row that the Speed Raid will use.
; original belongs to raidRow for one attempt only, including a Current row.
SpRecheckRow(p) {
    p.chosen := false, p.armSlot := false, p.settleUntil := 0
    p.bagDone := false, p.changeAfter := 0
    if p.phase = "snapshot"
        p.phase := "remember"
    if p.phase = "repairMain"
        p.phase := "repairRow"
    p.last := ""
}

SpReturnFromRaid(s) {
    p := s.sp
    if p.repair && IsObject(p.original) && p.launched {
        p.target := p.raidRow, p.phase := "repairRow"
        SpRecheckRow(p)
        Status("Speed Raid  |  checking the main in Loadout " p.raidRow)
    } else if SpNeedsRestore(s,p) {
        p.target := p.saved, p.phase := "restore"
        SpRecheckRow(p)
        Status("Speed Raid  |  returning to Loadout " p.saved)
    } else
        p.phase := "done"
}

SpMainStep(s) {
    p := s.sp
    fixing := p.phase = "repairMain"
    if RouteClock() < p.settleUntil {
        WaitMs(250)
        return
    }
    if SpMainSlots() {
        ; Only arm this action after checking the selected detail portrait.
        ; Any stale dialog must be closed, including after a pause.
        if !fixing || !p.armSlot {
            SpClick("@MainSlots",889,269)
            return
        }
        if SpClick("@MainSlots",[457,638,819][p.slot+1],396,700) {
            p.armSlot := false, p.chosen := false
            p.settleUntil := RouteClock()+700
            WriteLog("Speed Raid  |  verifying " (p.slot ? "Assist " p.slot : "Main") ".")
        }
        return
    }
    active := BagSelection()
    if active != 0 {
        ; Do not trust the last selected row after a menu interruption.
        if active > 0 && active = p.raidRow
            SpClick("@BagOpen",662,131)
        else
            SpRecheckRow(p)
        return
    }
    if !SpCharacters() {
        p.chosen := false, p.armSlot := false
        SpClick("@BagClosed",401,181,550)
        return
    }
    if SpEquipVisible() {
        if !fixing || !p.chosen {
            SpClick("@MainDetail",SpBagX(468),SpBagY(225))
            return
        }
        detail := SpFace(SpFrame(245,224,394,341),SpBagX(312),SpBagY(235),1.18*SpBagUnit())
        saved := p.slot ? p.original.assists[p.slot] : p.original
        if SpDistance(saved.tile,detail) > 25 {
            p.chosen := false
            SpPauseRestore(s,"The selected portrait does not match the saved slot.")
            return
        }
        p.armSlot := SpClick("@MainDetail",369,583,500)
        return
    }
    p.chosen := false, p.armSlot := false
    now := SpBagTop()
    if !IsObject(now) {
        if fixing
            SpPauseRestore(s,"Could not verify the main portrait in Characters.")
        else
            SpSkip(s,"could not save the main character before entering")
        return
    }
    if !fixing {
        p.original := now
        p.bagDone := true, p.phase := "remember"
        WriteLog("Speed Raid  |  saved main and assist portraits in Loadout " p.raidRow ".")
        return
    }
    if SpSameMain(p.original,now) {
        p.slot := SpChangedAssist(p.original,now)
        if p.slot {
            saved := p.original.assists[p.slot]
            if !saved.side.valid {
                SpPauseRestore(s,"Original Assist " p.slot " was empty or unreadable. Check it manually.")
                return
            }
            Status("Speed Raid  |  restoring Assist " p.slot " in Loadout " p.raidRow)
            target := SpFindMain(saved)
            if !IsObject(target) {
                SpPauseRestore(s,"Could not uniquely identify Assist " p.slot ".")
                return
            }
            p.chosen := SpClick("@MainRoster",target.x,target.y,490)
            return
        }
        WriteLog("Speed Raid  |  main and assists verified in Loadout " p.raidRow ".")
        switchBack := SpNeedsRestore(s,p) && p.saved != p.raidRow
        p.target := switchBack ? p.saved : p.raidRow
        p.phase := "restore", p.bagDone := !switchBack, p.changeAfter := 0
        if switchBack
            Status("Speed Raid  |  returning to Loadout " p.saved)
        return
    }
    if SpDistance(p.original.tile,now.tile) <= 19 || SpDistance(p.original.main,now.main) <= 18 {
        WaitMs(450)
        return
    }
    if SpMainInAssists(p.original) {
        SpPauseRestore(s,"The original main appears to be in an assist slot.")
        return
    }
    p.slot := 0
    Status("Speed Raid  |  finding the original main for Loadout " p.raidRow)
    target := SpFindMain(p.original)
    if !IsObject(target) {
        SpPauseRestore(s,"Could not identify a unique portrait for the original main.")
        return
    }
    p.chosen := SpClick("@MainRoster",target.x,target.y,490)
}


SpRememberPreset(s) {
    return restoreMain && (s.speedOnly || !HasLoadout("Raid") || !HasLoadout(filler))
}

SpNeedsRestore(s,p) {
    return restoreMain && p.saved && (s.speedOnly || !HasLoadout(RaidDue() ? "Raid" : filler))
}


; ---- Speed Raid rotation. Use a separate state so Speed results cannot trigger Infinite resets. ----
SpStart(s) {
    s.stage := "speed"
    s.data := NewReading(), s.data.isSpeed := true
    s.dimension := false
    s.due := ""
    initial := (repairSpeedMain || SpRememberPreset(s) || HasLoadout("Speed Raid")) ? "remember" : "open"
    s.sp := {phase:initial, mode:"Speed Raid", target:PresetSlot("Speed Raid"), changeAfter:0, budget:0, tries:0, last:"", saved:0,
        repair:repairSpeedMain, raidRow:0, original:0, slot:0, chosen:false, armSlot:false, settleUntil:0, skipped:false,
        pick:0, failed:0, tried:Map(), view:0, positioned:false, previousSend:0,
        captureUntil:0, warned:false, bagDone:false,
        sent:0, started:0, left:0, battle:false, result:false, cooldownSet:false, launched:0, autoOff:0}
    Status("Speed Raid  |  checking entry and character selection")
}

SpSkip(s,why) {
    global speedBlock
    if why != "not ready or cooldown label unclear" && why != "no untried available characters detected"
        FailureAlert("Speed Raid setup or entry could not be confirmed.")
    speedBlock := RouteClock()+120000
    s.sp.phase := "cancel", s.sp.skipped := true
    Status("Skipping Speed Raid  |  " why)
}

SpFinish(s) {
    global speedBlock, speedExpected
    p := s.sp
    if p.battle || p.result {
        if s.hourly
            counts.runs += 1, counts.speed += 1
        SpMarkComplete(p)
        speedBlock := Min(speedExpected,RouteClock()+90000)
        WriteLog("Speed Raid complete. Checking the next task before " filler ".")
    }
    return true
}

SpCleanup(s) {
    if SpHaveBag() {
        SpClick("@Bag",995,134)
    } else if Seen("SpPick") || Seen("SpIntro") {
        SpClick("SpPick|SpIntro",994,140)
    } else if Seen("Modes") {
        if !s.speedOnly
            return true
        SpClick("Modes|DimensionMenu",1025,115)
    } else if LobbyVisible() {
        WaitMs(400)
        return LobbyVisible()
    } else {
        WaitMs(450)
    }
    return false
}

; Capture the confirmed result before Leave. A failed capture never uploads
; another run's image, and a failed upload cannot block the return to the lobby.
SpResults(s) {
    p := s.sp
    if !p.result {
        WaitMs(180)
        if !Seen("Rewards")
            return
        SpMarkComplete(p)
        p.result := true, p.phase := "leaving", p.captureUntil := RouteClock()+4000
        Status("Speed Raid  |  capturing rewards")
    }
    if !IsObject(s.data.png) && RouteClock() < p.captureUntil {
        if !CaptureResult(s.data,false)
            return
    }
    if !IsObject(s.data.png) && !p.warned {
        p.warned := true
        ResultNote("No verified Speed Raid PNG. Skipping this screenshot.")
    }
    if Seen("Rewards") && Seen("LeaveButton") && RouteClock() >= p.left {
        p.left := RouteClock()+2500
        SpClick("Rewards+LeaveButton",855,522)
    }
    if IsObject(s.data.png) && !s.data.reported
        ScreenshotReport(s.data)
    WaitMs(250)
}

SpStep(s) {
    p := s.sp
    ; An interrupted Leave can resume after the popup is already gone.
    if p.result && IsObject(s.data.png) && !s.data.reported
        ScreenshotReport(s.data)
    ; A slow teleport may overtake the fallback selection, including after F3.
    if (p.phase = "pick" || p.phase = "start") && p.previousSend && !Seen("SpPick") {
        p.sent := p.previousSend, p.pick := p.failed, p.phase := "loading"
    }
    if p.last != p.phase {
        p.last := p.phase, p.tries := 0, p.budget := RouteClock()
    }
    p.tries += 1
    ; The lobby made the scheduling decision. Do not preempt selection, teleport,
    ; battle, results or character switching at any clock boundary.
    setup := p.phase = "remember" || p.phase = "snapshot" || p.phase = "reopen" || p.phase = "open" || p.phase = "pick" || p.phase = "start"
    if setup && !p.sent {
        if p.tries > (p.phase = "remember" ? 24 : 12) || RouteClock()-p.budget > 90000 {
            SpSkip(s,"setup could not be confirmed")
            return false
        }
    }
    switch p.phase {
        case "cancel":
            if !SpCleanup(s)
                return false
            if (p.repair && p.launched && IsObject(p.original)) || (SpNeedsRestore(s,p) && p.saved != p.target) {
                SpReturnFromRaid(s)
                return false
            }
            return true
        case "snapshot","repairMain":
            if p.phase = "repairMain" && (p.tries > 45 || RouteClock()-p.budget > 180000)
                SpPauseRestore(s,"Could not confirm the original main and assists.")
            else
                SpMainStep(s)
        case "remember","restore","repairRow":
            restoring := p.phase != "remember"
            if restoring && (p.tries > 18 || RouteClock()-p.budget > 100000) {
                ; Avoid an unverified equip or running the rest of the rotation with a wrong main.
                SpPauseRestore(s)
                return false
            }
            SpBagStep(p,restoring)
        case "reopen":
            if p.repair && (!IsObject(p.original) || !p.raidRow) {
                SpSkip(s,"original main not confirmed")
                return false
            }
            if Seen("Modes") {
                p.phase := "open"
                p.bagDone := false
                return false
            }
            if LobbyVisible()
                OpenPlayMenu()
            else
                WaitMs(450)
        case "open":
            if Seen("SpPick") {
                p.phase := "pick"
                Status("Speed Raid  |  finding the last unused character")
            } else if Seen("SpIntro") {
                if SpClick("SpIntro",894,462,140)
                    Expect("SpPick",720,false)
                else
                    WaitMs(350)
            } else if Seen("Modes") {
                if !SpReady() {
                    SpSkip(s,"the game did not confirm Ready to enter")
                    return false
                }
                if SpClick("Modes|DimensionMenu",689,510,140)
                    Expect("SpIntro|SpPick",670,false)
                else
                    WaitMs(350)
            } else
                WaitMs(350)
        case "pick":
            if !Seen("SpPick") {
                WaitMs(400)
                return false
            }
            outcome := SpChoose(s)
            if outcome = "clicked"
                p.phase := "start"
            else
                SpSkip(s,"no untried available characters detected")
        case "start":
            if !Seen("SpPick") {
                WaitMs(350)
                return false
            }
            Status("Speed Raid  |  trying Start with character " (p.launched+1) "/5")
            if !SpClick("SpPick",636,583,360,1,p) {
                WriteLog("Start click blocked. Keeping the same portrait.")
                WaitMs(350)
            }
        case "loading","fight","leaving":
            if Seen("Rewards") {
                SpResults(s)
                return false
            }
            if LobbyVisible() && (p.battle || p.result || RouteClock()-p.sent > 90000) {
                WaitMs(750)
                if LobbyVisible() {
                    ; No readable reward panel: use the first confirmed return.
                    if p.battle && !p.result
                        SpMarkComplete(p)
                    SpReturnFromRaid(s)
                }
                return false
            }
            if p.phase = "leaving" {
                WaitMs(450)
                return false
            }
            if p.phase = "loading" {
                if Seen("SpPick") && !LiveHUD() {
                    if RouteClock()-p.sent >= 5500
                        SpStartFailed(s)
                    else
                        WaitMs(280)
                    return false
                }
                if LiveHUD() {
                    WaitMs(180)
                    if LiveHUD() {
                        p.phase := "fight", p.battle := true, p.started := RouteClock()
                        Status("Speed Raid  |  checking Auto")
                    }
                } else
                    WaitMs(280)
                return false
            }
            if !s.autoReady {
                s.autoReady := EnableAuto()
                if s.autoReady
                    Status("Speed Raid  |  Auto active, waiting for rewards")
                return false
            }
            ; Never toggle a glowing Auto button. Only retry a sustained off state.
            if AutoHUD() && AutoState() = "Off" {
                if !p.autoOff
                    p.autoOff := RouteClock()
                if RouteClock()-p.autoOff > 2500
                    s.autoReady := false
            } else
                p.autoOff := 0
            if AfkDue() && ActivityInputFree() && LiveHUD() && !Seen("Rewards")
                ActivityTap("Speed Raid  |  Anti-AFK")
            WaitMs(300)
        case "done":
            if p.skipped {
                p.phase := "skipped"
                return true
            }
            if !p.battle && !p.result {
                SpSkip(s,"teleport did not reach a confirmed battle")
                ; The lobby and loadout were already checked on return.
                p.phase := "skipped"
                return true
            }
            return SpFinish(s)
    }
    return false
}

SpPauseRestore(s,why := "") {
    global holdRun, rescan
    p := s.sp
    if p.phase = "repairMain" || p.phase = "repairRow" {
        if why = ""
            why := "Could not confirm the Speed Raid loadout."
        prompt := "Check main and assists in Loadout " p.raidRow ", close Bag and resume."
    } else {
        why := "The previous loadout could not be restored."
        prompt := "Check your loadout, close Bag and resume."
    }
    WriteLog("Speed Raid  |  " why)
    FailureAlert(why " " prompt)
    SpRecheckRow(p)
    SetSessionPause(true), rescan := true
    Status("Paused  |  " prompt)
}


; ----- Roblox controls, in native client pixels. -----
; Chat is a filled speech bubble when open. An outline with an unread
; badge must not be clicked. Check the inner cutout and dark surround too.
PanelLight(buf,stride,x,y) {
    offset := 4*(y*stride+x)
    return Min(NumGet(buf,offset,"UChar"),NumGet(buf,offset+1,"UChar"),NumGet(buf,offset+2,"UChar"))
}

OpenChatButton() {
    buf := CounterPixels(0,0,320,100)
    for k in [1,1.25,1.5,0.8,2] {
        filled := 0
        for x in [131,134,138,142,145] {
            for y in [27,29,36,38]
                filled += PanelLight(buf,320,Round(x*k),Round(y*k)) >= 180
        }
        if filled < 17
            continue
        for x in [131,145] {
            for y in [31,33,34]
                filled += PanelLight(buf,320,Round(x*k),Round(y*k)) >= 180
        }
        if filled < 23
            continue
        dark := 0
        for pt in [[138,31],[138,34],[138,20],[123,31],[153,31],[138,47]]
            dark += PanelLight(buf,320,Round(pt[1]*k),Round(pt[2]*k)) < 135
        if dark >= 5
            return [Round(138*k),Round(33*k)]
    }
    return 0
}

; The list can be wider in battle. Locate its small X, then require the
; neighboring header and a dark strip. Click X directly, never toggle Tab.
ListCorner(buf,x,y,k) {
    if PanelLight(buf,800,x,y) < 123
        return false
    light := 0, dark := 0
    for dx in [-1,1] {
        for dy in [-1,1] {
            for distance in [2,3,4] {
                d := Round(distance*k)
                light += PanelLight(buf,800,x+dx*d,y+dy*d) >= 114
            }
        }
    }
    if light < 9
        return false
    for d in [4,6,8] {
        delta := Round(d*k)
        for m in [-1,1] {
            dark += PanelLight(buf,800,x+m*delta,y) < 117
            dark += PanelLight(buf,800,x,y+m*delta) < 117
        }
    }
    if dark < 10
        return false
    for dx in [14,27,40,55,70,85,98] {
        if PanelLight(buf,800,x+Round(dx*k),y) > 135
            return false
    }
    hits := 0
    loop 10 {
        row := y+Round((A_Index+11)*k)
        loop 19 {
            if PanelLight(buf,800,x+Round((3+A_Index*2)*k),row) >= 108
                hits += 1
        }
    }
    return hits >= 10 && hits <= 140
}

OpenListButton(w) {
    buf := CounterPixels(w-800,0,800,210)
    for k in [1,1.25,1.5,0.8,2] {
        for distance in [235,312] {
            ; Allow for native UI rounding and the optional Damage column.
            loop 9 {
                x := 800-Round(distance*k)+A_Index-5
                loop 5 {
                    y := Round(73.5*k)+A_Index-3
                    if ListCorner(buf,x,y,k)
                        return [w-800+x,y]
                }
            }
        }
    }
    return 0
}

JoinEventMatch(buf) {
    ; 400 x 422 dialog. Require the dark frame, blue footer, illustration and X.
    for p in [[20,12],[365,16],[14,308],[380,345],[180,410]] {
        if !CloseRGB(NumGet(buf,(p[2]*400+p[1])*4,"UInt") & 0xFFFFFF,0x262930,15)
            return false
    }
    for x in [52,110,285,335] {
        if !CloseRGB(NumGet(buf,(378*400+x)*4,"UInt") & 0xFFFFFF,0x345EFE,35)
            return false
    }
    hits := 0
    for p in [[40,122,0xC71C62],[140,122,0xFFEEA0],[230,122,0xFFC5A8],[340,122,0xF7F2F9]] {
        if CloseRGB(NumGet(buf,(p[2]*400+p[1])*4,"UInt") & 0xFFFFFF,p[3],65)
            hits += 1
    }
    if hits < 3
        return false
    for dx in [-5,5] {
        for dy in [-5,5] {
            lit := false
            loop 5 {
                c := NumGet(buf,((25+dy)*400+42+dx+A_Index-3)*4,"UInt")
                if Min((c>>16)&255,(c>>8)&255,c&255) >= 148
                    lit := true
            }
            if !lit
                return false
        }
    }
    return true
}

JoinEventPoint() {
    v := gameView
    for k in [1,v.cw/1920] {
        x := Round(v.w/2-200*k), y := Round(v.h/2-182*k)
        w := Round(400*k), h := Round(422*k)
        if x < 0 || y < 0 || x+w > v.w || y+h > v.h
            continue
        if CloseRGB(PixelGetColor(x+Round(52*k),y+Round(378*k)),0x345EFE,35)
            && JoinEventMatch(CounterPixels(x,y,w,h,false,false,400,422))
            return [x+Round(42*k),y+Round(25*k)]
        if v.cw = 1920
            break
    }
    return 0
}

DismissJoinEvent() {
    static nextCheck := 0
    if RouteClock() < nextCheck || capturing || heldGameKeys.Count || !ActivityInputFree()
        return false
    Guard()
    nextCheck := RouteClock()+600
    pt := JoinEventPoint()
    if !pt
        return false
    WaitMs(130)
    again := JoinEventPoint()
    if !again || again[1] != pt[1] || again[2] != pt[2] || !ActivityInputFree()
        return false
    Guard()
    MouseMove pt[1],pt[2],0
    WaitMs(100)
    if !PointerReady(pt[1],pt[2]) || !ActivityInputFree() || !JoinEventPoint()
        return false
    Guard()
    Click "Left"
    WaitMs(420)
    gameView.frames.Clear()
    WriteLog(JoinEventPoint() ? "Join Event still visible. Rechecking." : "Join Event dismissed.")
    nextCheck := RouteClock()+1200
    return true
}

HideGamePanels() {
    if IsObject(rotation) && !rotation.finishing && rotation.stage != "rejoin" && DismissJoinEvent()
        return
    if !rescue.Panels || !IsObject(rotation) || rotation.stage = "rejoin" || rotation.finishing
        return
    now := RouteClock()
    if now < rescue.panelAt || !ActivityInputFree() || heldGameKeys.Count
        return
    rescue.panelAt := now+2700
    w := gameView.w
    for name in ["Chat","List"] {
        if now < (name = "Chat" ? rescue.lockChat : rescue.lockList)
            continue
        Guard()
        pt := name = "Chat" ? OpenChatButton() : OpenListButton(w)
        if !IsObject(pt)
            continue
        WaitMs(100)
        check := name = "Chat" ? OpenChatButton() : OpenListButton(w)
        if !IsObject(check) || Abs(pt[1]-check[1]) > 2 || Abs(pt[2]-check[2]) > 2
            continue
        if !ActivityInputFree()
            return
        Guard()
        MouseMove pt[1],pt[2],0
        WaitMs(85)
        if !PointerReady(pt[1],pt[2]) || !ActivityInputFree()
            return
        Guard()
        Click "Left"
        if name = "Chat"
            rescue.lockChat := now+8000
        else
            rescue.lockList := now+8000
        WaitMs(240)
        after := name = "Chat" ? OpenChatButton() : OpenListButton(w)
        WriteLog((name = "Chat" ? "Chat" : "Player list") (IsObject(after) ? " still visible. Will recheck." : " closed."))
    }
}

; Called only between actions. Pausing, bringing up the panel and recording
; a route must always take priority over foreground recovery.
TryRobloxFocus(hwnd) {
    if !rescue.Refocus || cancelled || holdRun || !hwnd || !IsObject(rotation)
        return false
    target := "ahk_id " hwnd
    try {
        if BoardBlocksFocus() || WinGetProcessName(target) != "RobloxPlayerBeta.exe"
            return false
        if WinGetMinMax(target) = -1
            WinRestore(target)
        if cancelled || holdRun || BoardBlocksFocus()
            return false
        WinActivate(target)
        loop 15 {
            if cancelled || holdRun || BoardBlocksFocus()
                return false
            if WinActive(target) && WinGetMinMax(target) != -1 {
                Sleep 180
                if WinActive(target) && !cancelled && !holdRun {
                    if totals.active
                        vista.recoveries += 1
                    WriteLog("Roblox refocused. Rechecking the current screen.")
                    return true
                }
            }
            Sleep 90
        }
    }
    return false
}

RejoinFocus(r,allowOld := true) {
    ; Never take over another Roblox instance that was already open.
    if !rescue.Refocus || RouteClock()-r.since < 5000 || RouteClock() < rescue.focusAt
        return
    rescue.focusAt := RouteClock()+6000
    for id in WinGetList("ahk_exe RobloxPlayerBeta.exe") {
        if !r.exclude.Has(id) && id != r.hwnd {
            TryRobloxFocus(id)
            return
        }
    }
    if allowOld && WinExist("ahk_id " r.hwnd) && RouteClock()-r.since > 12000
        TryRobloxFocus(r.hwnd)
}


; ----- Network recovery. The guard only samples the game. Rejoin runs on the main loop. -----
; Coordinates below are relative to the middle of the supplied 400 x 250
; network dialog, independent of game resolution. Find the divider first.
DialogGray(buf,x,y) => NumGet(buf,4*((260+y)*840+420+x)+1,"UChar")

DialogLine(buf,k,x1,x2,y1,y2) {
    ink := 0
    loop Round((y2-y1)*k)+1 {
        y := Round(y1*k)+A_Index-1
        loop Round((x2-x1)*k)+1 {
            x := Round(x1*k)+A_Index-1
            ink += DialogGray(buf,x,y) > 104
        }
    }
    return ink/(k*k)
}

IsCode277(buf,k) {
    ; The long internet warning wraps to a single short word, then
    ; "(Error Code: 277)". A similar two-button dialog alone never qualifies.
    if DialogLine(buf,k,-165,-128,-29,-12) < 32 || DialogLine(buf,k,126,164,-29,-12) < 32
        return false
    if DialogLine(buf,k,-25,25,-9,7) < 55 || DialogLine(buf,k,-150,-28,-9,7) > 16
        || DialogLine(buf,k,29,150,-9,7) > 16 || DialogLine(buf,k,-60,-12,11,26) < 70
        return false
    ; Eleven rows of the 23-pixel code digits. Compare foreground AND
    ; background, allowing small font/scale offsets. Reject other codes.
    static digits := [3964799,6685443,131586,132614,394244,396300,789516,1574924,3147784,7346184,8329224]
    for dy in [0,-1,1,-2,2] {
        for dx in [0,-1,1,-2,2] {
            hit := 0, total := 0
            matches := [0,0,0], areas := [0,0,0]
            for row,bits in digits {
                y := Round((row+12.5)*k-0.5)+dy
                loop 23 {
                    x := Round((A_Index+29.5)*k-0.5)+dx
                    on := DialogGray(buf,x,y) > 103
                    want := (bits >> (23-A_Index)) & 1
                    n := 1+(A_Index-1)//8
                    if on && want {
                        hit += 1
                        matches[n] += 1
                    }
                    areas[n] += on+want
                    total += on+want
                }
            }
            if hit*2 >= total*0.74 && matches[1]*2 >= areas[1]*0.63 && matches[2]*2 >= areas[2]*0.63 && matches[3]*2 >= areas[3]*0.63
                return true
        }
    }
    return false
}

; Match the Disconnected heading relative to the divider, independent of message/code.
DisconnectTitle(buf,k,line) {
    static rows := [128,281474976710814,281474976710706,1043632143113886898,236734906146276530,250246529662113970,813230842813535386,446763204957412494]
    for dx in [0,-1,1,-2,2,-3,3] {
        for dy in [0,-1,1,-2,2] {
            miss := 0
            for j,bits in rows {
                y := line+Round((-33+2*(j-1))*k)+dy
                loop 60 {
                    x := Round((-60+2*(A_Index-1))*k)+dx
                    miss += (DialogGray(buf,x,y)>140) != ((bits>>(A_Index-1))&1)
                }
                if miss > 65
                    break
            }
            if miss <= 65
                return true
        }
    }
    return false
}

ReadDisconnect(w,h) {
    ; Cheap screen gate. Avoid allocating the larger buffer in gameplay.
    x := w//2, y := h//2
    strip := CounterPixels(x-108,y-40,217,96)
    blank := 0
    for rowOffset in [0,95*217] {
        blank := 0
        for i in [0,54,108,162,216] {
            rgb := NumGet(strip,4*(rowOffset+i),"UInt")
            r := (rgb >> 16) & 255, g := (rgb >> 8) & 255, b := rgb & 255
            if g >= 45 && g <= 74 && Max(r,g,b)-Min(r,g,b) <= 12
                blank += 1
        }
        if blank >= 4
            break
    }
    if blank < 4
        return ""
    buf := CounterPixels(x-420,y-260,840,520)
    loop 116 {
        d := 35+A_Index-1
        if DialogGray(buf,0,-d) < 104 || DialogGray(buf,65,-d) < 104 || DialogGray(buf,-65,-d) < 104
            continue
        ; Compact two-button dialog has less body text than the classic 277 panel.
        if DialogGray(buf,-155,-d)>104 && DialogGray(buf,155,-d)>104
            && DialogGray(buf,45,120-d)>215 && DialogGray(buf,145,120-d)>215
            && Abs(DialogGray(buf,-140,120-d)-59)<16 && Abs(DialogGray(buf,0,120-d)-59)<16
            && DisconnectTitle(buf,1,-d)
            return "network"
        if d >= 65 && d <= 145 && DialogGray(buf,-155,-d)>104 && DialogGray(buf,155,-d)>104
            && Abs(DialogGray(buf,-145,0)-59)<16 && Abs(DialogGray(buf,145,0)-59)<16
            && DisconnectTitle(buf,1,-d)
            return "network"
        if d < 54
            continue
        k := d/75
        ok := true
        for sampleX in [-168,-125,-90,90,125,168] {
            xx := Round(sampleX*k)
            if DialogGray(buf,xx,-d) < 104 || Abs(DialogGray(buf,xx,-d+6)-59) > 16
                || Abs(DialogGray(buf,xx,Round(43*k))-59) > 16 {
                ok := false
                break
            }
        }
        if !ok || DialogLine(buf,k,-65,65,-111,-86) < 140
            continue
        if DialogLine(buf,k,-160,-72,-111,-86) > 16 || DialogLine(buf,k,72,160,-111,-86) > 16
            continue
        ; Verify both buttons, including the narrow gap above the bottom.
        if DialogGray(buf,Round(143*k),Round(86*k)) < 139
            || DialogGray(buf,Round(30*k),Round(86*k)) < 139
            || Abs(DialogGray(buf,-Round(143*k),Round(86*k))-59) > 17
            || Abs(DialogGray(buf,0,Round(86*k))-59) > 20
            || Abs(DialogGray(buf,Round(125*k),Round(116*k))-59) > 17
            return "unknown"
        return IsCode277(buf,k) || DisconnectTitle(buf,k,-d) ? "network" : "unknown"
    }
    return ""
}

GuardNetwork(w,h) {
    if !IsObject(rotation) || rotation.stage = "rejoin"
        return
    if rescue.disconnect != ""
        throw Error("Disconnect dialog detected.")
    if RouteClock() < rescue.checkAt
        return
    playing := rotation.stage = "dim" && rotation.dim.phase = "fight"
    rescue.checkAt := RouteClock()+(playing ? 2200 : 850)
    kind := ""
    try kind := ReadDisconnect(w,h)
    if kind != "" {
        rescue.disconnect := kind
        throw Error("Roblox connection interrupted.")
    }
}

RecoverDisconnect(s) {
    global inInfinite, finishNow, holdRun, rescan, raidHour
    kind := rescue.disconnect, rescue.disconnect := ""
    ReleaseGameKeys()
    ReleaseActivityW()
    Sleep 320
    target := "ahk_id " gameWindow
    if cancelled || holdRun || rescan || !WinActive(target)
        return true
    w := gameView.w, h := gameView.h
    second := ""
    try second := ReadDisconnect(w,h)
    if second = "" || second != kind {
        rescue.checkAt := 0
        s.checkAgain := true
        return true
    }
    if kind != "network" {
        FailureAlert("Unrecognized disconnect dialog. Automatic rejoin skipped.",true)
        Status("Stopped  |  Unknown disconnect. No automatic rejoin.")
        return false
    }
    FailureAlert("Roblox disconnected.",true)
    if !rescue.Reconnect || raidLink = "Off" {
        Status("Stopped  |  Disconnected. Automatic rejoin is off.")
        return false
    }
    return BeginRecovery(s,false)
}

BeginRecovery(s,retryRoute) {
    global inInfinite, finishNow, holdRun, rescan, raidHour
    target := "ahk_id " gameWindow
    w := gameView.w, h := gameView.h
    now := RouteClock()
    if retryRoute {
        if !rescue.HasOwnProp("routeLinks")
            rescue.routeLinks := []
        links := rescue.routeLinks
    } else
        links := rescue.links
    while links.Length && now-links[1] >= 600000
        links.RemoveAt(1)
    if links.Length >= 2 {
        Status(retryRoute ? "Stopped  |  Two Dimension retries in ten minutes. Check the recording." : "Stopped  |  Two reconnects in ten minutes. Check your internet connection.")
        return false
    }
    if cancelled || holdRun || rescan || !WinActive(target) || !retryRoute && ReadDisconnect(w,h) != "network"
        return true
    return LaunchLobbyRejoin(s,links,retryRoute,false)
}

LaunchLobbyRejoin(s,links,retryRoute,forRaid) {
    global inInfinite, finishNow, holdRun, rescan, raidHour
    target := "ahk_id " gameWindow
    now := RouteClock()
    excluded := Map()
    for id in WinGetList("ahk_exe RobloxPlayerBeta.exe") {
        if id != gameWindow
            excluded[id] := true
    }
    if cancelled || holdRun || rescan || !WinActive(target)
        return true
    r := {hwnd:gameWindow, pid:WinGetPID(target), exclude:excluded, since:now,
        departed:true, gap:0, last:0, stable:0, samples:0, manual:false, network:true}
    if forRaid {
        if raidLink = "Off" || !Seen("Rewards") || FillerNext(s) != "hourly raid"
            return true
        r.forRaid := true
    } else if retryRoute {
        if Seen("Rewards") || LobbyVisible()
            return true
        r.retryRoute := true
        WriteLog("No rewards 30s after playback. Rejoining for a fresh attempt.")
    }
    if !forRaid && s.raid && s.joined != "" && s.joined = raidHour && !s.data.reported
        raidHour := ""
    s.recovery := r, s.stage := "rejoin"
    inInfinite := false, finishNow := false
    try {
        if cancelled || holdRun || rescan
            return true
        if !forRaid
            links.Push(now)
        OpenRaidLink()
        Status((forRaid ? "Raid cutoff  |  Rejoining via " : retryRoute ? "Dimension retry via " : "Reconnecting via ") raidLink ". Waiting for the lobby.")
    } catch {
        r.manual := true
        SetSessionPause(true), rescan := true
        Status("Paused  |  Could not open the rejoin link. Join manually and click Resume.")
    }
    return true
}


; ----- Recovery settings. No URLs, credentials or pictures in the INI. -----
RecoverySettings() {
    state := {Alerts:false, DiscordID:"", Reconnect:true, Refocus:true, Panels:true,
        notice:0, sent:Map(), recent:0, failures:0, failedAt:0, lastLine:0,
        checkAt:0, panelAt:0, lockChat:0, lockList:0, focusAt:0, disconnect:"", links:[]}
    for key in ["Alerts","Reconnect","Refocus","Panels"]
        try state.%key% := IniRead(settingsFile,"Recovery",key,state.%key% ? "1" : "0") = "1"
    try {
        id := IniRead(settingsFile,"Recovery","DiscordID","")
        if ValidPingID(id)
            state.DiscordID := id
    }
    return state
}

ValidPingID(id) => RegExMatch(id,"^[1-9][0-9]{16,19}\z")

SaveRecovery(key,value) {
    try {
        DirCreate(settingsDir)
        IniWrite(value,settingsFile,"Recovery",key)
    } catch {
        MsgBox "Could not save the setting. Check write access to your AnimeDimensions settings folder."
        return false
    }
    rescue.%key% := value
    return true
}

RecoveryOption(key,*) {
    global uiBusy
    if running || uiBusy {
        WriteLog("Stop the run before editing recovery or alert settings.")
        return
    }
    uiBusy := true
    try {
        desk.Opt("+OwnDialogs")
        if key = "DiscordID" {
            answer := InputBox("Enter the numeric Discord user ID to mention on failure. Leave it blank for alerts without a ping. Use Copy User ID in Discord, not a username or webhook URL.",
                "Failure alerts - Discord user ID","w465 h185",rescue.DiscordID)
            if answer.Result != "OK"
                return
            id := Trim(answer.Value)
            if id != "" && !ValidPingID(id) {
                MsgBox "Enter a Discord user ID of 17 to 20 digits, or leave it blank."
                return
            }
            if SaveRecovery(key,id)
                CancelNotice()
        } else {
            enabled := !rescue.%key%
            if key = "Alerts" && enabled {
                if !ValidWebhook(hookURL) {
                    MsgBox "Set your Discord webhook first."
                    return
                }
                if MsgBox("On failure, send a screenshot of the ENTIRE monitor containing Roblox to your saved Discord webhook? Other windows, notifications, names and chat may be visible to everyone in that channel.`n`nUse a private channel. Only the configured user ID can be pinged. You can turn this off at any time between runs.",
                    "Enable full-screen failure alerts?","YesNo Icon! Default2") != "Yes"
                    return
            }
            if SaveRecovery(key,enabled) && key = "Alerts" && !enabled
                CancelNotice()
        }
        RefreshSettings()
    } finally {
        uiBusy := false
    }
}

RefreshRecovery() {
    controls["alertSwitch"].Text := "Full-screen alerts      " (rescue.Alerts ? "ON" : "OFF")
    controls["alertID"].Text := rescue.DiscordID = "" ? "Set Discord user ID" : "Edit user ID    /    ends in " SubStr(rescue.DiscordID,-4)
    controls["reconnect"].Text := "Auto reconnect      " (rescue.Reconnect ? (raidLink = "Off" ? "Link off" : raidLink) : "OFF")
    controls["refocus"].Text := "Refocus Roblox      " (rescue.Refocus ? "ON" : "OFF")
    controls["panels"].Text := "Close chat and player list      " (rescue.Panels ? "ON" : "OFF")
}

; Capture one entire physical monitor. A background client or closed player
; yields a text-only alert. Never fall back to the primary or virtual desktop.
FailureScreen() {
    target := "ahk_id " gameWindow
    if !gameWindow || !WinActive(target) || WinGetMinMax(target) = -1 || WinGetProcessName(target) != "RobloxPlayerBeta.exe"
        return 0
    WinGetClientPos(&ox,&oy,&w,&h,target)
    cx := ox+w//2, cy := oy+h//2
    loop MonitorGetCount() {
        MonitorGet(A_Index,&l,&t,&r,&b)
        if cx < l || cx >= r || cy < t || cy >= b
            continue
        if !WinActive(target) || cancelled || holdRun
            return 0
        buf := CounterPixels(l,t,r-l,b-t,false,true)
        if !WinActive(target) || cancelled || holdRun
            return 0
        return EncodePng(buf,r-l,b-t,true)
    }
    return 0
}

; Use only fixed event names and numeric source lines. Never include raw
; exception text, clipboard contents, credentials or user-provided paths.
FailurePayload(id,why,withImage) {
    ping := ValidPingID(id)
    who := ping ? "<@" id "> " : ""
    users := ping ? ',"users":["' id '"]' : ""
    msg := who '**Failure detected! Atherls Macro needs help.**\n' why
        . '\nPlease review the screenshot for private information and send a report to **#bug-reports** in <' communityURL '>.'
    if !withImage
        msg := who '**Failure detected! Atherls Macro needs help.**\n' why
            . '\nScreenshot unavailable. Please report this in **#bug-reports** in <' communityURL '>.'
    return '{"allowed_mentions":{"parse":[]' users '},"content":"' msg '"'
        . (withImage ? ',"attachments":[{"id":0,"filename":"failure.jpg"}]' : '') '}'
}

FailureAlert(why,urgent := false) {
    if cancelled || holdRun || !running || !IsObject(rotation) || !rescue.Alerts || !ValidWebhook(hookURL)
        return
    now := RouteClock()
    if IsObject(rescue.notice) || (rescue.sent.Has(why) && now-rescue.sent[why] < 120000)
        return
    if !urgent && rescue.recent && now-rescue.recent < 30000
        return
    try {
        shot := 0
        try shot := FailureScreen()
        if cancelled || holdRun
            return
        rescue.sent[why] := now, rescue.recent := now
        rescue.notice := {why:why, image:shot, attempt:0, req:0, started:0}
        ; Asynchronous delivery must never delay a launch or an input timer.
        SendNotice()
    } catch {
        CancelNotice()
        WriteLog("Could not prepare the failure alert. Continuing recovery.")
    }
}

CancelNotice() {
    SetTimer SendNotice, 0
    SetTimer CheckNotice, 0
    if IsObject(rescue.notice) && IsObject(rescue.notice.req)
        try rescue.notice.req.Abort()
    rescue.notice := 0
}

SendNotice() {
    job := rescue.notice
    if !IsObject(job) || !rescue.Alerts || !ValidWebhook(hookURL)
        return
    job.attempt += 1
    try {
        payload := FailurePayload(rescue.DiscordID,job.why,IsObject(job.image))
        packet := payload, mime := "application/json"
        if IsObject(job.image) {
            boundary := "----AtherlsFailure" A_TickCount Random(100000,999999)
            packet := Multipart(payload,job.image,boundary,0,true)
            mime := "multipart/form-data; boundary=" boundary
        }
        req := ComObject("WinHttp.WinHttpRequest.5.1")
        req.SetTimeouts(2500,3000,10000,10000)
        req.Open("POST",hookURL "?wait=true",true)
        req.Option[6] := false
        req.SetRequestHeader("Content-Type",mime)
        job.req := req, job.started := RouteClock()
        if rescue.notice != job
            return
        req.Send(packet)
        SetTimer CheckNotice, -500
    } catch {
        NoticeFailed(job,0)
    }
}

CheckNotice() {
    job := rescue.notice
    if !IsObject(job) || !IsObject(job.req)
        return
    try {
        if !job.req.WaitForResponse(0) {
            if RouteClock()-job.started >= 30000 {
                NoticeFailed(job,0)
                return
            }
            SetTimer CheckNotice, -500
            return
        }
        code := job.req.Status
        if code >= 200 && code < 300 {
            rescue.notice := 0
            WriteLog(IsObject(job.image) ? "Failure screenshot delivered to Discord." : "Failure alert delivered without a screenshot.")
        } else
            NoticeFailed(job,code)
    } catch {
        NoticeFailed(job,0)
    }
}

NoticeFailed(job,code) {
    if rescue.notice != job
        return
    try job.req.Abort()
    job.req := 0
    if (code = 0 || code = 429 || code >= 500) && job.attempt < 3 {
        SetTimer SendNotice, job.attempt = 1 ? -15000 : -45000
        WriteLog("Failure alert pending. Will retry delivery.")
    } else {
        rescue.notice := 0
        WriteLog("Failure alert could not be delivered. Check your connection and webhook.")
    }
}

ReportRunError(err) {
    ; Ordinary waiting during a teleport is transient. Alert only if repeated.
    now := RouteClock()
    rescue.failures := (err.Line = rescue.lastLine && now-rescue.failedAt < 15000) ? rescue.failures+1 : 1
    rescue.lastLine := err.Line, rescue.failedAt := now
    if rescue.failures < 3 && RegExMatch(err.Message,"i)^(Waiting for (lobby|battle|the main lobby)|Dimension timer hidden)")
        return
    FailureAlert("Stage " rotation.stage " failed at line " Integer(err.Line) ".")
}


; ----- Webhooks -----
; One generic credential per Windows user on this PC, independent of the script path.
; Never write the URL to the script, log or settings file.
ValidWebhook(url) {
    return RegExMatch(url, "^https://discord\.com/api/(?:v[0-9]+/)?webhooks/[0-9]{15,22}/[A-Za-z0-9._-]{30,200}\z")
}

ReadSavedWebhook() {
    ptrCred := 0
    if !DllCall("Advapi32\CredReadW", "WStr", webhookTarget, "UInt", 1, "UInt", 0, "Ptr*", &ptrCred, "Int") {
        if A_LastError = 1168
            return ""
        throw Error("Credential Manager unavailable.")
    }
    try {
        is64 := A_PtrSize = 8
        size := NumGet(ptrCred, is64 ? 32 : 24, "UInt")
        blob := NumGet(ptrCred, is64 ? 40 : 28, "Ptr")
        if !blob || size < 2 || size > 1024 || Mod(size,2)
            throw Error("Invalid credential size.")
        url := StrGet(blob, size//2, "UTF-16")
        if StrLen(url)*2 != size || !ValidWebhook(url)
            throw Error("Invalid saved webhook.")
        return url
    } finally {
        DllCall("Advapi32\CredFree", "Ptr", ptrCred)
    }
}

StoreWebhook(url) {
    if url = "" {
        if !DllCall("Advapi32\CredDeleteW", "WStr", webhookTarget, "UInt", 1, "UInt", 0, "Int") {
            if A_LastError != 1168
                throw Error("Could not delete the saved webhook.")
        }
        return
    }
    if !ValidWebhook(url)
        throw Error("Invalid webhook.")
    ; CREDENTIALW offsets differ for native 64-bit and 32-bit AutoHotkey.
    is64 := A_PtrSize = 8
    entry := Buffer(is64 ? 80 : 52, 0)
    userLabel := "Atherls Macro"
    NumPut("UInt", 1, entry, 4)                              ; CRED_TYPE_GENERIC
    NumPut("Ptr", StrPtr(webhookTarget), entry, 8)
    NumPut("UInt", StrLen(url)*2, entry, is64 ? 32 : 24)
    NumPut("Ptr", StrPtr(url), entry, is64 ? 40 : 28)
    NumPut("UInt", 2, entry, is64 ? 48 : 32)                ; CRED_PERSIST_LOCAL_MACHINE
    NumPut("Ptr", StrPtr(userLabel), entry, is64 ? 72 : 48)
    if !DllCall("Advapi32\CredWriteW", "Ptr", entry.Ptr, "UInt", 0, "Int")
        throw Error("Could not save the webhook.")
}

ConfigureHook() {
    global hookURL, hookReadFailed, totals
    answer := InputBox("Paste a Discord webhook to send totals and reward screenshots. Windows Credential Manager saves it for your account on this PC. Leave blank and press OK to remove it. Cancel keeps the current setting.",
        "Atherls Macro - Webhooks", "Password w510 h190")
    if answer.Result != "OK"
        return
    url := Trim(answer.Value)
    if url != "" && !ValidWebhook(url) {
        MsgBox "Expected a Discord webhook URL copied from Integrations. Settings unchanged."
        return
    }
    try {
        if !(url == hookURL) {
            if rescue.Alerts && !SaveRecovery("Alerts",false)
                return
            CancelNotice()
        }
        StoreWebhook(url)
    } catch {
        WriteLog("Credential Manager could not update the webhook. Settings unchanged.")
        MsgBox "Windows could not update the saved webhook. Check Credential Manager and try again. Settings unchanged."
        return
    }
    if !(url == hookURL) {
        ResetSession()
        controls["delivery"].Text := "New report session."
    }
    hookURL := url
    hookReadFailed := false
    WriteLog(url = "" ? "Saved webhook cleared. Reports disabled." : "Webhook saved for this Windows account.")
    MsgBox(url = "" ? "Saved webhook removed. Reports off." : "Webhook saved. Click Send test report to check it.")
}

NewReading() => {isSpeed:false, mapName:"", drops:NewDrops(), scanned:false, traitSlot:-1, tokens:-1, snow:-1, trait:-1, gems:-1, live:-1, wave:-1, extra:-1, rank:-1, damage:-1, tick:0, png:0, sale:0, saleAmount:-1, saved:false, reported:false, chart:0, caption:"", heading:"", captureIssue:"Result closed or not detected."}

TestHook() {
    if hookURL = "" {
        MsgBox "Open Webhooks and click Edit webhook to add the URL first."
        return
    }
    win := SessionWindow(totals,SessionMs())
    try sample := ReportImage(totals,win,"Test report")
    catch as err {
        WriteLog("Test report failed at line " err.Line ".")
        MsgBox "Could not create the report. No message was sent."
        return
    }
    body := "**Test report - no game capture**`n`n" SessionText(totals,win)
    ok := PostDiscord("Atherls Macro | Test report",body,3447003,sample)
    WriteLog(ok ? "Report delivered to Discord." : "Discord test failed. " postIssue)
    MsgBox(ok ? "Discord accepted the test report." : "Delivery failed. Check the URL, channel and connection.")
}


; One local backup per mode. A failed read never reuses the previous PNG.
ResultNote(msg) {
    if InStr(msg,"No verified") || InStr(msg,"without a verified screenshot")
        FailureAlert("The reward screenshot could not be verified.")
    controls["delivery"].Text := msg
    WriteLog(msg)
}

KeepResult(data, raid) {
    mode := data.HasOwnProp("daily") ? "Daily challenge" : data.isSpeed ? "Speed Raid" : (data.mapName != "" ? "Dimensions" : (raid ? "Raid" : "Infinite"))
    controls["latestMode"].Text := mode "   /   " FormatTime(,"HH:mm:ss")
    dest := resultFolder "\" mode ".png"
    tmp := dest ".tmp"
    try {
        DirCreate(resultFolder)
        sink := FileOpen(tmp,"w","UTF-8-RAW")
        try {
            if sink.RawWrite(data.png, data.png.Size) != data.png.Size
                throw Error("Incomplete image.")
        } finally {
            sink.Close()
        }
        FileMove(tmp,dest,1)
        data.saved := true
        WriteLog("Saved " mode ".png to the results folder.")
    } catch {
        try FileDelete(tmp)
        WriteLog("Could not save the local reward image.")
    }
}

CaptureResult(data, raid) {
    if IsObject(data.png)
        return true
    WaitMs(100)
    loop 8 {
        Guard()
        if (raid ? RaidPanel() : Seen("Rewards")) {
            if !raid && !data.isSpeed && !IsObject(data.sale)
                try data.sale := SaleStrip()
            SavePanel(data,raid,Mod(A_Index,2) = 0)
            if IsObject(data.png) {
                KeepResult(data,raid)
                return true
            }
        }
        WaitMs(160)
    }
    WriteLog("No valid reward image. " data.captureIssue)
    return false
}

; Capture before reading any digits. The screenshot is independent of OCR.
SavePanel(data, raid, useWindow := false) {
    if raid {
        ; Reward column, damage and rank. Exclude names and chat.
        box := [1308,137,1745,940]
        factor := scale * 576 / 2048
    } else {
        ; Include the grade, rewards, time and wave.
        box := [168,181,980,435]
        factor := scale / 2
    }
    x := Round(box[1]*factor), y := Round(box[2]*factor)
    w := Round(box[3]*factor)-x, h := Round(box[4]*factor)-y
    Guard()
    try {
        ox := gameView.x, oy := gameView.y
        if raid {
            m := ReadLayout("Raid")
            if !m
                return
            ox += Round(m.x*gameView.cw/960), oy += Round(m.y*gameView.ch/540)
        }
        pixels := CounterPixels(x+ox, y+oy, w, h, useWindow)
        if !MatchesPanel(pixels,w,x,y,factor,raid) {
            data.captureIssue := "Reward pixels did not match."
            return
        }
    } catch {
        data.captureIssue := "Windows could not read the game."
        return
    }
    Guard()
    ; The capture itself passed MatchesPanel. Keep it even if teleport just started.
    if !raid && IsObject(data.sale)
        try data.png := StackRewards(pixels,w,h,data.sale)
    if !IsObject(data.png) {
        try data.png := EncodePng(pixels,w,h)
        catch
            data.captureIssue := "PNG conversion failed."
    }
    if IsObject(data.png) {
        try {
            ScanDrops(data,pixels,w,h,x,y,raid)
        } catch as scanErr {
            WriteLog("Item scan unavailable at line " scanErr.Line ". Keeping the verified PNG.")
        }
    }
}

MatchesPanel(pixels, w, x, y, factor, raid) {
    ; Check the actual captured buffer, not only the surrounding frames.
    static dark := [[1321,322],[1360,315],[1632,315],[1340,335],[1420,330],[1480,343]]
    static light := [[472,225],[500,196],[690,207],[778,205],[505,349],[650,377],
        [797,393],[770,334],[703,417],[500,405],[656,403]]
    points := raid ? dark : light
    good := 0
    for pt in points {
        col := Round(pt[1]*factor)-x, row := Round(pt[2]*factor)-y
        c := NumGet(pixels, 4*(row*w+col), "UInt")
        r := (c >> 16) & 255, g := (c >> 8) & 255, b := c & 255
        if raid {
            if Max(r,g,b) < 76 && b >= 12
                good += 1
        } else if Min(r,g,b) > 202
            good += 1
    }
    if good < points.Length-3
        return false
    ; Look for the orange REWARDS heading or the blue-purple underline.
    ; Allow for glyph and anti-aliasing variation without accepting a blank buffer.
    accents := 0
    stepX := raid ? 6 : 12, stepY := raid ? 4 : 1
    left := raid ? 1440 : 819, top := raid ? 292 : 405
    unit := raid ? factor : factor*9/16
    rows := raid ? 7 : 9, cols := raid ? 29 : 20
    loop rows {
        row := Round((top+(A_Index-1)*stepY)*unit)-y
        loop cols {
            col := Round((left+(A_Index-1)*stepX)*unit)-x
            c := NumGet(pixels,4*(row*w+col),"UInt")
            r := (c >> 16) & 255, g := (c >> 8) & 255, b := c & 255
            if (raid ? (r>162 && r-g>50 && r-b>57) : (b>185 && b-r>32 && b-g>30)) {
                accents += 1
                if accents >= 15
                    return true
            }
        }
    }
    return false
}

; Top-down BGRX from GDI. Use 32bpp RGB to ignore the unused fourth byte.
EncodePng(pixels, w, h, jpeg := false) {
    lib := DllCall("kernel32\LoadLibraryW", "WStr","gdiplus.dll", "Ptr")
    if !lib
        throw Error("PNG support unavailable.")
    token := 0, bmp := 0, stream := 0
    try {
        startup := Buffer(A_PtrSize = 8 ? 24 : 16, 0)
        NumPut("UInt", 1, startup)
        if DllCall("gdiplus\GdiplusStartup", "Ptr*",&token, "Ptr",startup, "Ptr",0)
            throw Error("Cannot initialize GDI+.")
        if DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int",w, "Int",h, "Int",w*4,
            "Int",0x22009, "Ptr",pixels, "Ptr*",&bmp)
            throw Error("Cannot prepare screenshot.")
        encoder := Buffer(16)
        clsid := jpeg ? "{557CF401-1A04-11D3-9A73-0000F81EF32E}" : "{557CF406-1A04-11D3-9A73-0000F81EF32E}"
        DllCall("ole32\CLSIDFromString", "WStr",clsid,
            "Ptr",encoder, "HRESULT")
        DllCall("ole32\CreateStreamOnHGlobal", "Ptr",0, "Int",1, "Ptr*",&stream, "HRESULT")
        if DllCall("gdiplus\GdipSaveImageToStream", "Ptr",bmp, "Ptr",stream, "Ptr",encoder, "Ptr",0)
            throw Error("PNG encoding failed.")
        bytes := 0, got := 0
        ComCall(5, stream, "Int64",0, "UInt",2, "Int64*",&bytes)
        if bytes < 32 || bytes > (jpeg ? 9437184 : 4194304)
            throw Error("Unexpected PNG size.")
        ComCall(5, stream, "Int64",0, "UInt",0, "Ptr",0)
        png := Buffer(bytes)
        ComCall(3, stream, "Ptr",png, "UInt",bytes, "UInt*",&got)
        if got != bytes || (jpeg ? NumGet(png,0,"UShort") != 0xD8FF : NumGet(png,0,"UInt") != 0x474E5089)
            throw Error("Incomplete PNG.")
        return png
    } finally {
        if stream
            ObjRelease(stream)
        if bmp
            DllCall("gdiplus\GdipDisposeImage", "Ptr",bmp)
        if token
            DllCall("gdiplus\GdiplusShutdown", "Ptr",token)
        DllCall("kernel32\FreeLibrary", "Ptr",lib)
    }
}

; Binary multipart. Each attachment appears once, with a matching slot and ID.
Multipart(payload,png,boundary,chart := 0,failure := false) {
    nl := "`r`n"
    head := "--" boundary nl
        . 'Content-Disposition: form-data; name="payload_json"' nl
        . "Content-Type: application/json" nl nl payload nl
        . "--" boundary nl
        . 'Content-Disposition: form-data; name="files[0]"; filename="rewards.png"' nl
        . "Content-Type: image/png" nl nl
    if failure
        head := StrReplace(StrReplace(head,"rewards.png","failure.jpg"),"image/png","image/jpeg")
    parts := [head,png]
    if IsObject(chart) {
        divider := nl "--" boundary nl
            . 'Content-Disposition: form-data; name="files[1]"; filename="session.png"' nl
            . "Content-Type: image/png" nl nl
        parts.Push(divider,chart)
    }
    parts.Push(nl "--" boundary "--" nl)
    lengths := [], total := 0
    for i,part in parts {
        if IsObject(part)
            n := part.Size
        else {
            encoded := Buffer(StrPut(part,"UTF-8"))
            StrPut(part,encoded,"UTF-8")
            parts[i] := encoded
            n := encoded.Size-1
        }
        lengths.Push(n)
        total += n
    }
    bytes := ComObjArray(0x11,total)
    sa := ComObjValue(bytes), ptrOut := 0
    DllCall("oleaut32\SafeArrayAccessData","Ptr",sa,"Ptr*",&ptrOut,"HRESULT")
    try {
        dest := ptrOut
        for i,part in parts {
            DllCall("ntdll\RtlMoveMemory","Ptr",dest,"Ptr",part,"UPtr",lengths[i])
            dest += lengths[i]
        }
    } finally {
        DllCall("oleaut32\SafeArrayUnaccessData","Ptr",sa,"HRESULT")
    }
    return bytes
}

ReportPayload(jsonStart,color,includeChart) {
    if !includeChart
        return jsonStart ',"image":{"url":"attachment://rewards.png"}}],'
            . '"attachments":[{"id":0,"filename":"rewards.png"}]}'
    return jsonStart ',"image":{"url":"attachment://session.png"}},'
        . '{"color":' color ',"image":{"url":"attachment://rewards.png"}}],'
        . '"attachments":[{"id":0,"filename":"rewards.png"},{"id":1,"filename":"session.png"}]}'
}

PostDiscord(title, body, color, png := 0, quick := false, chart := 0) {
    global postIssue
    postIssue := "Webhook is off."
    ; All text comes from constants and checked numbers.
    if hookURL = ""
        return false
    try {
        body := StrReplace(body, "`n", "\n")
        jsonStart := '{"allowed_mentions":{"parse":[]},"embeds":[{"title":"' title
            . '","description":"' body '","color":' color
        contentType := "application/json"
        packet := jsonStart '}]}'
        if IsObject(png) {
            try {
                boundary := "----AnimeDimensions" A_TickCount Random(100000,999999)
                payload := ReportPayload(jsonStart,color,IsObject(chart))
                packet := Multipart(payload,png,boundary,chart)
                contentType := "multipart/form-data; boundary=" boundary
            } catch {
                postIssue := "Image packaging error."
                return false
            }
        }

        req := ComObject("WinHttp.WinHttpRequest.5.1")
        if quick
            req.SetTimeouts(1200,1500,2500,2500)
        else
            req.SetTimeouts(2500, 3000, 10000, 10000)
        req.Open("POST", hookURL "?wait=true", false)
        req.Option[6] := false
        req.SetRequestHeader("Content-Type", contentType)
        req.Send(packet)
        if req.Status < 200 || req.Status >= 300 {
            postIssue := "HTTP " req.Status
            return false
        }
        postIssue := ""
        return true
    } catch {
        postIssue := "Connection error."
        return false
    }
}

; Only session statistics use active time. Scheduling and gameplay use their own clocks.
ResetSession(started := -1) {
    global totals
    totals := NewTotals()
    totals.since := started
    totals.active := started >= 0
    counts.runs := 0, counts.raids := 0, counts.speed := 0
    counts.dimensions := 0, counts.infinite := 0, counts.daily := 0
    vista.recoveries := 0
    controls["latestMode"].Text := "Waiting for a result"
    controls["delivery"].Text := "No report yet"
}

SessionMs() {
    book := totals
    return book.elapsed + (book.since < 0 ? 0 : Max(0,RouteClock()-book.since))
}

SetSessionPause(paused) {
    global holdRun
    holdRun := paused
    if !totals.active
        return
    if paused && totals.since >= 0 {
        totals.elapsed := SessionMs()
        totals.since := -1
    } else if !paused && totals.since < 0 && !cancelled
        totals.since := RouteClock()
}

EndSession() {
    if totals.active {
        totals.active := false
        totals.elapsed := SessionMs()
        totals.since := -1
    }
}

; Store a rolling hour of deltas. Lifetime totals need no screenshot history.
NewTotals() {
    return {start:0, active:false, since:-1, elapsed:0, runs:0, modes:[0,0,0,0,0], sums:[0,0,0,0,0,0,0],
        reads:[0,0,0,0,0,0,0], misses:[0,0,0,0,0,0,0], drops:NewDrops(), history:[]}
}

NewDrops() => [0,0,0,0,0,0,0]
ModeNames() => ["Raid","Infinite","Dimensions","Speed Raid","Daily challenge"]
ItemNames() => ["Raid tokens","Snowflakes","Trait rerolls","Truth Seeking Orbs","Boss Rush Tickets","Auto-sale gold","Gems"]
ChristmasNames() => ["Shrine Maiden Accessory","Rukia Accessory","Shrine Maiden Mythic Card","Rukia Mythic Card"]
ModeNumber(data,raid) => data.HasOwnProp("daily") ? 5 : raid ? 1 : (data.isSpeed ? 4 : (data.mapName != "" ? 3 : 2))

RunAmounts(data,id) {
    if id = 2
        return [data.tokens,data.snow,data.trait,data.scanned ? data.drops[2] : -1,
            data.scanned ? data.drops[3] : -1,data.saleAmount,data.gems]
    return [data.tokens,data.snow,data.trait,-1,-1,-1,data.gems]
}

NoteResult(book,id,values,items,stamp) {
    book.runs += 1
    book.modes[id] += 1
    for i,n in values {
        if n >= 0 {
            book.sums[i] += n
            book.reads[i] += 1
        } else if n = -2 || (id = 1 && i <= 2) || (id = 2 && i = 3) {
            ; Optional rewards are absent from most results. An absent tile
            ; contributes neither a zero nor a failed reading.
            book.misses[i] += 1
        }
    }
    if id = 1 || id = 5 {
        loop 4 {
            k := A_Index+3
            book.drops[k] += items[k]
        }
    }
    book.history.Push({at:stamp,amounts:values})
    while book.history.Length && stamp-book.history[1].at > 3600000
        book.history.RemoveAt(1)
}

SessionWindow(book,stamp) {
    win := {start:Max(book.start,stamp-3600000),finish:stamp,runs:0,
        sums:[0,0,0,0,0,0,0],reads:[0,0,0,0,0,0,0],rows:[]}
    for entry in book.history {
        if entry.at < win.start
            continue
        win.runs += 1
        win.rows.Push(entry)
        for i,n in entry.amounts {
            if n >= 0 {
                win.sums[i] += n
                win.reads[i] += 1
            }
        }
    }
    return win
}

ReportDuration(ms) {
    secs := Max(0,ms//1000)
    return Format("{:02}:{:02}:{:02}",secs//3600,Mod(secs//60,60),Mod(secs,60))
}

GroupDigits(n) => RegExReplace(String(n),"\d(?=(?:\d{3})+$)","$0,")
ItemValue(i,n) => i = 6 ? Format("{:.2f}M",n/100) : GroupDigits(n)
SumLabel(book,i) => book.reads[i] ? ItemValue(i,book.sums[i]) : "n/a"
DeltaLabel(i,n) => n < 0 ? "unreadable" : "+" ItemValue(i,n)

; Use the same positive-only session list for the caption and the chart.
SessionDrops(book) {
    rows := []
    if book.sums[4] > 0
        rows.Push({name:"Truth Seeking Orbs",qty:book.sums[4]})
    if book.sums[5] > 0
        rows.Push({name:"Boss Rush Tickets",qty:book.sums[5]})
    for i,label in ChristmasNames() {
        n := book.drops[i+3]
        if n > 0
            rows.Push({name:label,qty:n})
    }
    return rows
}

RareLines(book) {
    out := ""
    for item in SessionDrops(book) {
        out .= "`n" item.name "  x" GroupDigits(item.qty)
    }
    return out = "" ? "" : "`n`n**Rare drops  |  Session**" out
}

SessionText(book,win) {
    m := book.modes
    unit := book.runs = 1 ? " run" : " runs"
    txt := "**Session  |  " book.runs unit "  |  " ReportDuration(win.finish-book.start) "**"
        . "`nRaid tokens  **" SumLabel(book,1) "**   /   Snowflakes  **" SumLabel(book,2) "**"
        . "`nTrait rerolls  **" SumLabel(book,3) "**   /   Gems  **" SumLabel(book,7) "**"
    if book.reads[6]
        txt .= "`nAuto-sale gold  **" SumLabel(book,6) "**"
    txt .= "`nRaids " m[1] "  /  Infinite " m[2] "  /  Dimensions " m[3] "  /  Speed " m[4] "  /  Daily " m[5]
        . RareLines(book)
    gaps := []
    names := ItemNames()
    for i,missing in book.misses {
        if missing > 0
            gaps.Push(names[i] " unreadable in " missing (missing = 1 ? " run" : " runs"))
    }
    if gaps.Length {
        txt .= "`n`n**Partial totals**"
        for note in gaps
            txt .= "`n" note
    }
    return txt
}

RunText(data,id) {
    if id = 1 {
        txt := "**Raid tokens**  " DeltaLabel(1,data.tokens) "   /   **Snowflakes**  " DeltaLabel(2,data.snow)
        if data.trait != -1
            txt .= "`n**Trait rerolls**  " DeltaLabel(3,data.trait)
        if data.rank > 0
            txt .= "`nRank  #" data.rank
        if data.damage >= 0
            txt .= "   /   Damage  " GroupDigits(data.damage)
        if data.tokens < 0 && data.live >= 0
            txt .= "`nLive counter " data.live " excluded from totals."
        return txt
    }
    if id = 2 {
        vals := RunAmounts(data,id)
        txt := "**Trait tokens (rerolls)**  " DeltaLabel(3,vals[3])
        if data.snow != -1
            txt .= "`n**Snowflakes**  " DeltaLabel(2,data.snow)
        if data.saleAmount >= 0
            txt .= "`nAuto-sale gold  " DeltaLabel(6,data.saleAmount)
        else if IsObject(data.sale)
            txt .= "`nAuto-sale gold shown in screenshot."
        if data.wave >= 0
            txt .= "`nLast wave seen  " data.wave
        if data.extra >= 0
            txt .= "   /   Last reward count  " data.extra
        if data.trait < 0 && data.live >= 0
            txt .= "`nLive counter " data.live " excluded from totals."
        return txt
    }
    lines := ""
    if data.tokens != -1
        lines .= "**Raid tokens**  " DeltaLabel(1,data.tokens)
    if data.snow != -1
        lines .= (lines = "" ? "" : "   /   ") "**Snowflakes**  " DeltaLabel(2,data.snow)
    if data.trait != -1
        lines .= (lines = "" ? "" : "   /   ") "**Trait rerolls**  " DeltaLabel(3,data.trait)
    return lines = "" ? "Verified rewards" : lines


}

GemLine(data) {
    if data.gems = -1
        return ""
    return "`n**Gems**  " DeltaLabel(7,data.gems)
}

ScreenshotReport(data) {
    inRun := IsObject(rotation) && rotation.stage = (data.isSpeed ? "speed" : "dim")
    PublishReading(data,false,inRun)
}

Report(raid,data) => PublishReading(data,raid,true)

PublishReading(data,raid,countIt) {
    if data.reported || !IsObject(data.png)
        return
    Guard()
    data.reported := true
    id := ModeNumber(data,raid)
    stamp := SessionMs()
    countIt := countIt && totals.active
    if countIt
        NoteResult(totals,id,RunAmounts(data,id),data.drops,stamp)
    title := id = 3 ? data.mapName " Dimension" : ModeNames()[id]
    data.heading := "Atherls Macro | " title
    win := SessionWindow(totals,stamp)
    data.caption := (countIt ? "" : "**Preview - excluded from totals**`n") RunText(data,id) GemLine(data)
        . "`n`n" SessionText(totals,win)
    if hookURL = "" {
        ResultNote(data.saved ? "PNG saved. Discord is off." : "Save failed. Discord is off.")
        return
    }
    try data.chart := ReportImage(totals,win,title)
    catch as err
        WriteLog("Report graphic unavailable at line " err.Line ". Sending totals and screenshot.")
    Guard()
    WriteLog(title "  |  Uploading session report and rewards.")
    if PostDiscord(data.heading,data.caption,raid ? 15686213 : 8543743,data.png,!raid,data.chart)
        ResultNote(data.saved ? "Report sent. PNG saved." : "Report sent. Local save failed.")
    else {
        ResultNote("Discord failed. " postIssue)
    }
}


; A compact local PNG. All chart data comes from confirmed results in memory.
; This DC has its own blank bitmap. No desktop or game pixels are read here.
ChartRGB(c) => ((c&255)<<16) | (c&0xFF00) | (c>>16)

ChartBox(dc,x,y,w,h,color) {
    static brush := DllCall("gdi32\GetStockObject","Int",18,"Ptr")
    if w <= 0 || h <= 0
        return
    rect := Buffer(16)
    NumPut("Int",x,"Int",y,"Int",x+w,"Int",y+h,rect)
    DllCall("gdi32\SetDCBrushColor","Ptr",dc,"UInt",ChartRGB(color))
    DllCall("user32\FillRect","Ptr",dc,"Ptr",rect,"Ptr",brush)
}

ChartText(dc,x,y,w,h,s,size,color := 0xF4F5FA,weight := 500,align := 0) {
    font := DllCall("gdi32\CreateFontW","Int",-size,"Int",0,"Int",0,"Int",0,
        "Int",weight,"UInt",0,"UInt",0,"UInt",0,"UInt",1,"UInt",0,"UInt",0,
        "UInt",4,"UInt",0,"WStr","Segoe UI","Ptr")
    if !font
        throw Error("Report font unavailable.")
    old := DllCall("gdi32\SelectObject","Ptr",dc,"Ptr",font,"Ptr")
    try {
        rect := Buffer(16)
        NumPut("Int",x,"Int",y,"Int",x+w,"Int",y+h,rect)
        DllCall("gdi32\SetTextColor","Ptr",dc,"UInt",ChartRGB(color))
        DllCall("user32\DrawTextW","Ptr",dc,"WStr",String(s),"Int",-1,"Ptr",rect,
            "UInt",0x8824 | align)
    } finally {
        DllCall("gdi32\SelectObject","Ptr",dc,"Ptr",old,"Ptr")
        DllCall("gdi32\DeleteObject","Ptr",font)
    }
}

; A step is one result, never an interpolation of income between runs.
ChartSeries(dc,book,win,i,y,color) {
    faint := 0xABB3C5, left := 292, right := 810, base := y+134
    ChartBox(dc,28,y,806,176,0x1C202C)
    ChartBox(dc,28,y,5,176,color)
    ChartText(dc,54,y+15,227,32,ItemNames()[i],23,color,650)
    ChartText(dc,52,y+48,229,58,SumLabel(book,i),43,0xF7F8FE,700)
    ChartText(dc,54,y+108,220,25,"SESSION TOTAL",15,faint,650)
    n := book.reads[i]+book.misses[i]
    detail := n ? book.reads[i] " of " n (n = 1 ? " result read" : " results read") : "No results yet"
    ChartText(dc,54,y+135,229,26,detail,17,faint)
    delta := win.reads[i] ? "+" GroupDigits(win.sums[i]) : "n/a"
    ChartText(dc,left,y+10,300,30,"LAST 60 MIN",16,faint,650)
    ChartText(dc,right-200,y+9,200,32,delta,21,color,700,2)
    loop 5
        ChartBox(dc,left+Round((A_Index-1)*(right-left)/4),y+48,1,87,0x303749)
    loop 3
        ChartBox(dc,left,base-(A_Index-1)*43,right-left,1,0x303749)
    if !win.reads[i] {
        ChartText(dc,left,y+63,right-left,52,"No confirmed amounts in this period",18,faint,500,1)
    } else {
        lastX := left, lastY := base, sum := 0
        duration := Max(1,win.finish-win.start)
        for entry in win.rows {
            qty := entry.amounts[i]
            if qty < 0
                continue
            px := left+Round((right-left)*(entry.at-win.start)/duration)
            sum += qty
            py := base-Round(86*sum/Max(1,win.sums[i]))
            ChartBox(dc,lastX,lastY-1,px-lastX+1,3,color)
            ChartBox(dc,px-1,py,3,lastY-py+1,color)
            ChartBox(dc,px-4,py-4,9,9,color)
            lastX := px, lastY := py
        }
        ChartBox(dc,lastX,lastY-1,right-lastX+1,3,color)
    }
    axis := win.finish-win.start >= 3600000 ? "60 min ago" : "Session start"
    ChartText(dc,left,y+142,180,24,axis,16,faint)
    ChartText(dc,right-100,y+142,100,24,"Now",16,faint,500,2)
}

ChartRow(dc,y,label,value,color) {
    ChartText(dc,876,y,249,32,label,18,0xE2E6F2)
    ChartText(dc,1128,y,100,32,value,18,color,700,2)
}

PaintReport(dc,book,win,mode) {
    rose := 0xFF98AF, sky := 0x73CEFF, violet := 0xC2AAFF
    mint := 0x72E2BD, faint := 0xABB3C5, white := 0xF7F8FE
    ChartBox(dc,0,0,1280,944,0x10131C)
    ChartBox(dc,28,25,6,59,rose)
    ChartText(dc,52,17,490,44,"Atherls Macro",34,white,700)
    ChartText(dc,54,60,490,28,"ANIME DIMENSIONS    /    " StrUpper(mode),17,rose,650)
    ChartText(dc,551,17,200,30,"SESSION TIME",16,faint,650)
    ChartText(dc,551,44,200,45,ReportDuration(win.finish-book.start),30,white,700)
    ChartText(dc,790,17,195,30,"TOTAL RUNS",16,faint,650)
    ChartText(dc,790,44,195,45,GroupDigits(book.runs),30,white,700)
    ChartText(dc,1014,17,238,30,"RUNS IN LAST 60 MIN",16,faint,650)
    ChartText(dc,1014,44,238,45,GroupDigits(win.runs),30,mint,700)
    for i,color in [rose,sky,violet]
        ChartSeries(dc,book,win,i,108+(i-1)*188,color)
    ChartSeries(dc,book,win,7,672,0xFFB671)
    ChartBox(dc,850,108,402,364,0x1C202C)
    ChartText(dc,876,120,340,32,"RUNS BY MODE",17,faint,650)
    colors := [rose,violet,sky,mint,0xFFCE83]
    for i,label in ModeNames() {
        y := 174+(i-1)*59
        ChartText(dc,876,y,158,32,label,18,white)
        ChartBox(dc,1036,y+12,134,8,0x353B4B)
        n := book.modes[i]
        if n
            ChartBox(dc,1036,y+12,Max(2,Round(134*n/Max(1,book.runs))),8,colors[i])
        ChartText(dc,1172,y,56,32,GroupDigits(n),18,colors[i],700,2)
    }
    ChartBox(dc,850,484,402,364,0x1C202C)
    ChartText(dc,876,498,340,32,"SESSION DROPS",17,faint,650)
    nextY := 546
    if book.reads[6] {
        ChartRow(dc,nextY,"Auto-sale gold",SumLabel(book,6),0xFFCE83)
        nextY += 40
    }
    for item in SessionDrops(book) {
        ChartRow(dc,nextY,item.name,"x" GroupDigits(item.qty),mint)
        nextY += 40
    }
    ChartBox(dc,28,869,1224,1,0x303749)
    ChartText(dc,28,880,1224,26,"Each step shows a confirmed gain. Currency totals exclude unreadable amounts. Trait tokens and rerolls are the same reward.",17,faint)
    ChartText(dc,28,906,1224,26,"Rare drops appear after the first match. Each visible rare item counts at least once, even if sold.",17,faint)
}

ReportImage(book,win,mode) {
    w := 1280, h := 944, bits := 0, bmp := 0, old := 0
    dc := DllCall("gdi32\CreateCompatibleDC","Ptr",0,"Ptr")
    if !dc
        throw Error("Report DC unavailable.")
    try {
        header := Buffer(40,0)
        NumPut("UInt",40,"Int",w,"Int",-h,"UShort",1,"UShort",32,header)
        bmp := DllCall("gdi32\CreateDIBSection","Ptr",dc,"Ptr",header,"UInt",0,
            "Ptr*",&bits,"Ptr",0,"UInt",0,"Ptr")
        if !bmp || !bits
            throw Error("Report bitmap unavailable.")
        old := DllCall("gdi32\SelectObject","Ptr",dc,"Ptr",bmp,"Ptr")
        if !old
            throw Error("Report bitmap selection failed.")
        DllCall("gdi32\SetBkMode","Ptr",dc,"Int",1)
        PaintReport(dc,book,win,mode)
        DllCall("gdi32\GdiFlush")
        pixels := Buffer(w*h*4)
        DllCall("ntdll\RtlMoveMemory","Ptr",pixels,"Ptr",bits,"UPtr",pixels.Size)
        return EncodePng(pixels,w,h)
    } finally {
        if old
            DllCall("gdi32\SelectObject","Ptr",dc,"Ptr",old,"Ptr")
        if bmp
            DllCall("gdi32\DeleteObject","Ptr",bmp)
        DllCall("gdi32\DeleteDC","Ptr",dc)
    }
}


; Only use the verified results buffer. Rates, SOLD labels and stack quantities
; occupy the bottom of each cell, so classification ignores that band.
; The verified image is the only source for item quantities. The compact
; Infinite grid fits a scrollbar and uses a different pitch and label baseline.
ScanDrops(data, pixels, w, h, x, y, raid) {
    frame := {buf:pixels, stride:w, height:h, ox:x, oy:y, unit:scale*576/2048}
    found := NewDrops(), traitSlot := -1
    compact := false
    if !raid {
        dark := 0
        for px in [945,960,975,990,1005,1020] {
            c := DropPixel(frame,px,429)
            if Max(c>>16,(c>>8)&255,c&255) < 115
                dark += 1
        }
        compact := dark >= 4
    }
    width := raid ? 122 : (compact ? 119 : 131)
    slots := raid ? 12 : 5
    loop slots {
        slot := A_Index-1
        cx := raid ? 1396+126.5*Mod(slot,3) : (compact ? 982.5+135.5*slot : 984+147*slot)
        cy := raid ? 416+139*(slot//3) : (compact ? 484 : 499)
        ; The wide results layout starts a few pixels to the right of the
        ; original Infinite template. Use the matching label baseline too.
        wide := !raid && !compact
        tx := wide ? cx+3 : cx, ty := wide ? 496 : cy
        tw := wide ? 130 : width
        currency := TileCurrency(frame,tx,ty,tw,raid,data.isSpeed,&quality)
        if raid && (currency = "" || quality > 14) {
            ; Estimate displacement from a sparse icon grid, then require
            ; a full match. Keep the quantity out of the alignment score.
            origin := RaidIconOrigin(frame,cx,cy,tw)
            if origin {
                candidate := TileCurrency(frame,origin.x,origin.y,tw,true,false,&score)
                if candidate != "" && (currency = "" || (currency = candidate && score < quality)) {
                    tx := origin.x, ty := origin.y, currency := candidate
                }
            }
        }
        if currency != "" {
            value := StackValue(frame,tx,ty,tw,raid)
            ; -1 means absent, -2 is a visible currency with unreadable digits.
            if data.%currency% < 0
                data.%currency% := value > 0 ? value : -2
            continue
        }
        ; Standard Dimension and Speed panels only use the currency pass.
        if !raid && (data.isSpeed || data.mapName != "")
            continue
        kind := IdentifyDrop(frame,cx,cy,raid,width)
        if !kind
            continue
        if kind = 1 {
            traitSlot := slot
            value := StackValue(frame,cx,cy,width,raid)
            if value > 0
                data.trait := value
        }
        ; A ticket/orb without a readable stack still confirms one visible drop.
        ; Cards and accessories are individual tiles, including SOLD.
        qty := (kind = 2 || kind = 3) ? StackValue(frame,cx,cy,width,raid) : 1
        found[kind] += Max(1,qty)
    }
    data.drops := found
    data.traitSlot := traitSlot
    data.scanned := true
}

; Compare the upper icon grids before reading any quantity. The red coin
; and the orange diamond must beat each other by a clear margin.
RaidIconOrigin(frame,cx,cy,width) {
    static samples := CurrencySamples()
    best := 36, result := 0, step := width/14
    for dy in [0,6,-6,12,-12] {
        for dx in [0,6,-6,12,-12] {
            red := 0, blue := 0
            for row in [1,3,5,7] {
                for col in [1,4,7,10] {
                    pos := 3*(row*12+col)
                    c := DropPixel(frame,cx+dx+(col-5.5)*step,cy+dy+(row-5.5)*step)
                    for value in [c>>16,(c>>8)&255,c&255] {
                        pos += 1
                        red += Abs(value-samples[1][pos])
                        blue += Abs(value-samples[2][pos])
                    }
                }
            }
            cost := Min(red,blue)/48
            if cost < best {
                best := cost, result := {x:cx+dx,y:cy+dy}
            }
        }
    }
    return result
}

TileCurrency(frame,cx,cy,width,raid,speed,&quality) {
    static samples := CurrencySamples()
    red := 256, blue := 256, gem := 256
    for dx in [0,-2,2] {
        vec := DropSample(frame,cx+dx,cy,width)
        a := 0, b := 0, c := 0
        for i,v in vec {
            a += Abs(v-samples[1][i])
            b += Abs(v-samples[2][i])
            c += Abs(v-samples[3][i])
        }
        red := Min(red,a/vec.Length)
        blue := Min(blue,b/vec.Length)
        gem := Min(gem,c/vec.Length)
    }
    quality := Min(red,blue,gem)
    if gem <= 21 && Min(red,blue)-gem > 7
        return "gems"
    if blue <= 29 && red-blue > 12
        return "snow"
    if (raid || speed) && red <= 29 && blue-red > 12 && gem-red > 7
        return "tokens"
    return ""
}

; Copy only the quantity band of an identified tile. Use native pixels and
; require agreement at different white levels. Never substitute a live estimate.
StackValue(frame,cx,cy,width,raidBand := false) {
    x := Round((cx-width*0.466)*frame.unit)-frame.ox
    y := Round((cy+width*(raidBand ? 0.186 : 0.212))*frame.unit)-frame.oy
    w := Round(width*0.84*frame.unit), h := Round(width*(raidBand ? 0.30 : 0.238)*frame.unit)
    if x < 0 || y < 0 || x+w > frame.stride || y+h > frame.height
        return -1
    strip := Buffer(w*h*4)
    loop h {
        row := A_Index-1
        DllCall("ntdll\RtlMoveMemory","Ptr",strip.Ptr+row*w*4,
            "Ptr",frame.buf.Ptr+((row+y)*frame.stride+x)*4,"UPtr",w*4)
    }
    expected := width*0.17*frame.unit
    best := -1, votes := 0
    ; On small tiles retry finer thresholds only if the ordinary levels lack a quorum.
    for level in (expected < 17 ? [200,181,219,232,191,210,171] : [200,181,219,232]) {
        if A_Index > 4 && votes >= 2
            break
        n := ParseDigits(strip,w,h,expected,"tile",level)
        if n < 1
            continue
        if best > 0 && n != best
            return -1
        best := n, votes += 1
    }
    return votes >= 2 ? best : -1
}


CurrencySamples() {
    return [
        [
            29,31,40,30,31,40,31,30,40,39,32,42,88,45,47,138,58,66,135,57,65,87,44,49,37,31,39,30,30,40,30,30,40,29,30,39,
            30,31,38,30,31,37,62,37,44,204,115,117,253,203,208,241,176,179,246,177,179,247,160,159,202,85,86,62,36,42,30,29,37,28,29,37,
            29,30,40,56,33,38,224,132,135,244,157,154,239,126,129,254,191,188,249,179,177,232,125,123,243,144,144,221,74,76,45,32,40,28,29,37,
            29,30,38,172,89,92,242,143,138,251,142,140,255,174,172,252,162,164,254,143,143,254,133,135,249,116,116,217,94,95,154,56,60,29,28,37,
            41,33,39,243,128,132,206,45,44,254,124,123,254,175,176,253,176,175,245,127,122,253,101,101,252,137,136,212,66,65,223,75,76,35,29,38,
            66,37,44,250,113,113,218,76,76,246,114,113,248,118,120,249,223,221,240,172,174,249,71,71,232,75,75,209,39,40,246,83,83,46,32,40,
            65,37,45,243,87,86,196,24,25,248,177,176,231,103,99,249,170,172,253,165,168,226,97,97,201,81,80,194,25,25,246,80,79,43,31,41,
            39,30,38,218,58,57,184,29,29,237,125,121,250,147,148,240,143,143,234,119,121,240,79,80,172,31,34,218,45,41,192,46,47,33,29,39,
            30,29,36,144,56,61,217,64,67,208,62,60,181,31,32,165,24,23,168,31,29,171,31,29,209,64,62,203,52,55,133,56,63,29,29,38
        ],
        [
            29,30,39,29,30,39,29,31,40,30,30,40,29,30,38,101,125,141,27,67,100,28,32,40,30,31,40,29,30,39,29,30,38,29,30,38,
            29,30,38,29,30,38,29,30,39,27,29,38,51,98,132,193,233,250,84,182,249,21,31,51,29,30,37,28,29,37,28,29,37,28,29,37,
            29,31,40,40,50,62,64,84,99,32,62,88,104,187,241,177,231,252,64,183,250,83,186,240,26,29,35,51,76,95,25,33,47,29,29,38,
            51,89,133,161,206,248,166,217,250,28,77,120,15,82,142,177,241,251,20,189,242,15,45,74,107,138,158,171,219,252,88,179,242,19,30,55,
            28,48,77,84,173,248,80,179,250,84,183,245,129,227,253,204,251,252,85,229,249,157,236,252,113,195,251,51,150,246,37,151,240,27,29,38,
            28,29,37,22,50,89,121,212,247,47,189,247,76,230,249,177,253,254,129,245,248,38,213,245,31,174,243,102,205,245,21,31,55,28,28,38,
            29,30,38,35,57,71,36,94,149,100,143,171,167,241,252,67,232,245,71,233,247,89,219,249,25,75,115,47,111,157,28,35,49,26,29,37,
            29,29,38,86,152,202,164,223,249,117,203,242,28,183,241,115,235,250,44,200,249,31,185,249,135,213,248,130,203,237,27,88,135,28,28,37,
            22,31,54,168,213,241,72,167,246,71,177,237,16,29,51,136,224,249,38,159,246,19,45,75,128,208,251,82,159,249,70,150,216,30,27,35
        ],
        [
            30,29,38,30,29,38,33,28,39,60,40,52,106,55,70,123,60,76,123,60,76,105,52,67,51,35,45,30,29,38,30,29,38,29,28,37,
            30,28,39,32,29,38,80,45,58,182,106,118,251,243,238,251,247,244,251,243,234,233,216,182,164,63,80,63,36,48,29,28,37,29,28,37,
            31,28,37,90,44,57,187,114,126,250,229,227,253,212,220,253,221,220,250,221,192,252,246,198,216,203,143,167,70,84,64,37,48,30,28,36,
            81,41,55,174,80,92,225,138,137,248,178,178,251,149,134,255,204,166,250,157,122,254,207,139,254,235,185,229,186,170,168,74,92,48,31,40,
            129,64,74,246,160,158,208,132,160,238,118,138,251,148,132,253,198,153,236,122,100,242,149,103,252,202,137,217,171,161,241,241,239,87,41,54,
            136,62,80,209,103,117,197,81,91,242,112,113,245,116,100,254,211,128,254,234,160,242,225,162,239,180,145,199,79,133,216,163,176,75,40,51,
            55,36,46,176,73,91,207,112,119,236,101,104,234,119,104,255,208,128,247,189,108,251,111,115,219,94,177,195,100,165,162,65,83,37,28,37,
            32,26,38,89,43,54,185,93,104,245,150,151,225,105,103,254,162,121,248,159,112,250,97,145,225,123,223,152,67,89,62,34,46,28,27,36,
            28,26,35,31,25,36,94,44,57,166,82,92,242,151,154,253,125,118,242,116,102,240,151,223,173,86,118,70,34,51,28,27,35,28,27,36
        ]
    ]
}


DropPixel(frame, x, y) {
    col := Round(x*frame.unit)-frame.ox
    row := Round(y*frame.unit)-frame.oy
    if col < 0 || row < 0 || col >= frame.stride || row >= frame.height
        throw Error("Reward grid outside crop.")
    return NumGet(frame.buf,4*(row*frame.stride+col),"UInt") & 0xFFFFFF
}

OrbCenters(frame, cx, cy, width) {
    static centers := [[-5,-42],[-36,-25],[-49,3],[29,-29],[49,5],[-45,33]]
    hits := 0
    for xy in centers {
        rgb := DropPixel(frame,cx+xy[1]*width/146,cy+xy[2]*width/146)
        if Max(rgb>>16,(rgb>>8)&255,rgb&255) <= 21
            hits += 1
    }
    return hits >= 5
}

DropSample(frame, cx, cy, width) {
    vec := []
    step := width/14
    loop 9 {
        ty := cy+(A_Index-6.5)*step
        loop 12 {
            tx := cx+(A_Index-6.5)*step
            red := 0, green := 0, blue := 0
            for sx in [-0.23,0.23] {
                for sy in [-0.23,0.23] {
                    rgb := DropPixel(frame,tx+sx*step,ty+sy*step)
                    red += rgb>>16
                    green += (rgb>>8)&255
                    blue += rgb&255
                }
            }
            vec.Push(red//4,green//4,blue//4)
        }
    }
    return vec
}

IdentifyDrop(frame, cx, cy, raid, width) {
    static refs := DropPatterns()
    static limits := [23,12,20,20,20,20,20]
    ids := raid ? [1,4,5,6,7] : [1,2,3]
    shifts := raid ? [-2,0,2] : [-5,-2,1,4,7]
    errors := [256,256,256,256,256,256,256]
    rings := false
    for dx in shifts {
        if !raid && !rings
            rings := OrbCenters(frame,cx+dx,cy,width)
        vec := DropSample(frame,cx+dx,cy,width)
        for id in ids {
            sample := refs[id]
            delta := 0
            for i, channel in vec
                delta += Abs(channel-sample[i])
            errors[id] := Min(errors[id],delta/vec.Length)
        }
    }
    if !rings
        errors[2] := 256
    best := 256, second := 256, which := 0
    for id in ids {
        if errors[id] < best {
            second := best, best := errors[id], which := id
        } else if errors[id] < second
            second := errors[id]
    }
    if !which || best > limits[which] || second-best < 7
        return 0
    return which
}


; Color samples in tracker order. Each row is a 12 x 9 RGB grid.
DropPatterns() {
    return [
        [
            32,32,36,32,32,35,31,32,37,33,31,35,111,111,125,125,124,144,126,125,145,107,107,120,30,32,36,31,31,35,31,32,33,32,31,38,
            32,32,35,32,32,34,85,82,87,226,216,252,224,217,252,201,190,251,193,185,250,217,213,254,216,212,252,84,85,94,32,33,32,33,31,36,
            33,32,36,88,80,93,230,214,253,189,156,248,183,158,248,208,189,254,204,191,254,183,173,252,181,168,250,173,162,253,77,74,104,31,31,36,
            36,34,40,237,208,253,200,147,244,220,183,255,183,152,232,188,160,247,180,154,239,193,175,246,184,166,245,192,180,250,176,162,251,33,32,37,
            132,110,126,250,197,246,222,137,242,215,161,245,204,148,241,201,153,242,196,153,245,211,188,251,216,201,246,189,162,254,187,168,253,102,93,131,
            142,114,126,249,172,212,255,162,224,253,188,252,226,165,238,220,162,239,211,152,245,246,228,255,243,230,255,191,151,252,203,174,254,109,92,145,
            143,114,123,253,185,207,252,158,190,253,213,230,250,210,233,232,126,206,246,127,245,224,126,253,199,127,242,205,146,252,218,179,255,117,91,145,
            126,89,96,254,196,206,242,135,158,235,162,180,243,148,178,252,161,198,242,145,200,244,136,213,237,121,228,238,165,246,217,155,250,109,79,126,
            34,33,35,247,171,183,249,167,180,250,140,157,253,136,160,234,120,148,239,123,158,245,125,168,252,144,196,252,182,230,245,123,225,35,31,38
        ],
        [
            31,30,35,31,31,34,31,31,34,32,31,34,29,30,32,34,33,34,31,33,38,31,32,36,31,31,35,32,31,35,31,32,34,31,30,37,
            32,31,31,31,32,32,32,33,33,33,32,33,59,52,46,18,13,11,73,65,57,33,32,34,33,32,33,32,32,31,33,33,31,32,31,34,
            32,32,32,35,31,29,83,75,67,36,35,32,56,48,41,46,39,33,66,61,57,39,37,35,54,45,37,84,75,66,33,33,32,32,31,34,
            32,32,32,72,65,59,6,0,1,91,78,69,33,34,34,33,34,33,33,31,33,61,53,46,3,1,0,56,44,40,31,32,33,31,31,34,
            32,32,33,32,32,32,86,77,71,35,34,33,33,33,34,33,33,33,32,33,33,31,33,33,45,41,38,35,33,34,32,33,33,31,31,34,
            57,51,46,48,33,25,34,33,32,31,33,33,32,33,31,33,33,33,33,33,33,33,33,33,33,33,33,37,36,35,37,26,20,57,50,47,
            52,46,44,35,28,24,39,37,35,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,80,76,72,2,0,0,15,16,18,
            33,32,33,35,34,29,33,33,31,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,34,34,33,51,43,38,44,42,43,
            34,32,33,62,48,39,51,41,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,32,32,32,33
        ],
        [
            31,31,37,32,32,36,32,33,34,32,32,36,31,32,36,31,33,34,32,32,36,33,32,36,31,32,35,32,32,35,32,32,37,31,32,35,
            30,32,33,32,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,33,32,32,32,152,133,111,82,77,73,33,32,33,32,32,35,
            31,32,32,33,33,33,33,33,33,33,33,33,32,33,33,33,33,33,51,51,51,194,154,127,252,203,111,195,164,126,33,32,32,31,32,35,
            31,32,32,33,33,33,33,33,33,33,33,32,62,59,56,194,126,117,246,153,115,247,168,117,248,180,114,141,109,95,33,34,33,33,31,35,
            31,32,32,33,33,33,31,31,31,150,114,105,244,159,141,245,132,117,245,165,146,246,148,115,248,170,125,251,172,126,251,205,177,33,34,36,
            31,32,31,103,93,84,242,197,144,248,205,154,249,219,198,254,243,239,251,229,223,250,159,147,245,145,119,247,156,118,247,166,121,136,123,120,
            140,107,103,245,166,118,247,185,117,249,208,143,252,241,227,248,237,213,248,213,190,255,193,173,248,134,117,140,104,100,86,78,73,33,32,37,
            60,59,57,238,175,168,246,164,130,248,178,123,248,207,155,252,238,205,243,214,173,253,182,141,135,106,101,31,30,31,33,33,33,32,32,33,
            32,32,34,33,32,30,142,88,87,249,148,119,246,169,122,250,188,143,197,169,148,32,32,33,33,33,33,33,33,33,33,33,33,31,31,35
        ],
        [
            30,31,37,31,31,36,30,30,35,30,31,34,30,31,34,31,31,35,31,31,36,29,31,35,31,31,35,31,30,35,32,30,35,31,30,33,
            32,32,33,33,33,33,34,33,34,108,49,45,163,63,59,110,70,67,106,64,59,172,68,65,109,45,46,34,32,33,33,33,32,31,31,32,
            33,32,34,32,32,31,89,48,42,216,127,116,145,77,73,38,33,31,38,34,31,156,91,81,216,121,114,91,53,48,33,33,33,31,31,32,
            33,32,34,41,31,31,208,67,65,213,99,78,43,34,34,33,33,33,33,33,33,42,33,34,219,102,86,222,81,77,38,33,34,31,31,32,
            33,32,34,37,30,31,223,154,134,204,127,114,33,33,32,33,33,33,33,33,33,31,34,33,207,135,123,222,154,136,37,34,32,31,31,32,
            33,32,34,39,33,33,210,108,93,186,81,70,49,33,32,33,34,34,34,33,34,49,36,37,199,89,70,202,106,95,38,32,32,31,31,32,
            33,32,34,37,31,32,218,70,68,251,227,185,146,58,54,49,35,34,49,37,35,152,67,61,255,222,188,212,78,76,35,34,30,31,31,32,
            33,32,34,32,33,33,114,52,42,237,113,109,245,199,170,215,138,95,213,139,99,250,204,175,240,121,114,113,47,41,33,33,33,31,31,32,
            33,32,34,33,33,33,34,32,33,103,51,43,189,82,79,224,125,73,228,139,87,188,86,81,103,57,51,37,33,33,33,33,34,31,31,32
        ],
        [
            31,30,33,30,30,33,30,30,35,33,37,48,32,35,38,31,30,34,31,31,34,33,33,40,34,37,45,30,30,35,31,31,35,30,30,34,
            31,31,32,31,31,30,39,51,74,81,142,199,82,125,187,34,39,40,33,40,50,76,135,191,78,136,207,33,44,53,32,32,33,30,31,34,
            32,32,33,33,33,33,41,70,99,67,106,158,89,135,175,54,80,120,67,104,143,68,107,160,85,135,181,38,54,75,33,33,32,31,31,34,
            31,32,33,33,34,39,44,76,106,120,180,239,85,143,211,107,166,228,99,165,237,93,152,210,113,176,238,42,66,93,32,33,37,30,31,34,
            31,32,33,39,56,79,61,109,165,43,70,110,103,157,222,173,228,251,161,221,250,91,148,209,43,69,104,70,118,181,40,47,62,31,31,34,
            32,33,34,38,47,58,85,139,200,78,141,216,148,196,241,147,198,240,156,209,251,128,182,246,76,141,212,87,139,196,35,40,45,30,31,34,
            33,32,34,32,34,34,36,44,56,106,159,217,64,122,190,50,86,117,73,109,136,63,115,188,85,141,208,34,38,43,31,32,34,31,31,35,
            34,31,34,33,34,34,40,61,87,87,137,195,119,161,196,33,35,38,33,37,40,80,136,206,128,176,214,37,47,61,32,32,34,31,32,34,
            33,32,34,34,34,34,35,41,46,78,136,209,93,156,222,34,38,45,38,47,61,98,156,215,75,135,211,34,37,40,33,33,33,32,31,35
        ],
        [
            31,30,35,31,30,34,74,58,55,102,84,75,102,83,74,99,79,76,101,84,79,98,80,79,103,82,77,71,56,57,31,30,34,31,31,35,
            31,31,32,33,33,33,157,119,123,156,133,161,195,198,226,182,202,230,243,252,253,216,218,246,168,163,208,147,122,140,33,33,33,31,31,34,
            32,32,33,33,33,33,136,77,98,91,57,118,124,117,179,66,95,150,152,194,234,222,251,249,225,235,245,153,141,150,33,33,33,31,30,34,
            32,32,32,33,33,33,168,85,124,223,176,237,193,162,211,177,171,211,206,199,237,216,210,240,253,254,253,81,81,134,33,33,33,31,31,33,
            32,32,33,33,33,33,165,123,166,206,187,236,207,157,192,253,239,240,196,191,219,217,225,243,171,196,230,40,45,97,33,33,33,32,31,34,
            32,32,33,33,33,33,147,121,165,209,194,248,206,184,209,231,198,204,207,212,233,224,192,213,229,215,237,84,63,84,33,33,33,32,31,34,
            32,31,33,33,32,33,104,79,147,208,179,235,201,189,221,234,222,248,191,192,241,139,129,202,192,176,226,120,46,70,33,33,33,32,32,33,
            32,32,32,33,33,33,109,55,101,175,140,230,151,138,206,115,104,171,125,128,188,105,96,175,148,143,205,99,24,49,33,33,33,32,32,33,
            32,32,32,33,33,33,123,41,94,141,114,200,96,82,145,103,93,138,82,71,124,147,136,192,126,115,196,116,96,136,33,33,33,32,32,34
        ],
        [
            32,30,33,29,32,33,40,52,58,58,74,80,62,78,85,61,77,81,59,73,86,63,78,86,59,75,85,42,53,63,30,31,31,31,30,34,
            32,32,33,30,33,34,41,55,72,147,153,164,244,252,253,233,244,245,211,226,241,207,219,230,200,211,222,59,92,114,31,33,33,31,30,34,
            32,32,33,30,33,33,58,74,104,241,247,252,227,239,247,242,254,253,215,232,244,202,221,231,175,195,234,42,82,113,31,34,33,31,30,34,
            32,32,33,31,33,33,117,131,147,229,244,252,212,226,243,173,190,228,162,178,227,193,211,245,130,155,216,74,92,107,31,34,33,31,30,34,
            33,32,34,31,33,33,56,70,86,139,152,184,160,172,210,183,197,240,234,237,245,143,165,205,176,203,240,86,115,130,31,33,33,31,30,33,
            33,32,34,31,33,33,60,91,104,60,99,141,192,226,244,248,252,254,230,241,250,177,216,239,206,232,238,106,123,141,31,33,34,31,30,34,
            33,32,34,31,33,33,143,153,158,223,235,237,221,247,254,210,246,255,146,189,228,175,206,232,193,202,232,139,149,152,31,33,34,31,30,34,
            33,32,34,32,33,33,118,111,156,228,225,244,222,237,246,192,209,230,121,142,207,207,223,234,212,226,251,139,149,153,32,33,33,31,30,34,
            33,32,34,33,33,33,117,131,159,162,181,238,194,214,221,158,205,217,150,194,220,188,212,229,195,218,245,124,135,153,34,31,35,31,30,34
        ]
    ]
}

; ----- Result panels -----
AtGrid(x, y) => PixelGetColor(gameView.x+Round(x * scale * 576 / 2048), gameView.y+Round(y * scale * 576 / 2048))

RaidPanel() {
    Guard()
    return IsObject(ReadLayout("Raid"))
}

NativeRaidPanel() {
    Guard()
    static anchors := [[333,269,0xF47E4F],[1814,440,0xFD456A],[318,394,0xF57F51],
        [590,130,0x282934],[600,209,0xF8FAF9],[900,310,0xD97145],[1471,303,0xFC5F47],
        [1321,322,0x1C1C29],[960,226,0x1E1E2C],[1040,980,0x161420],[425,200,0xF8F8F5]]
    misses := 0
    for pt in anchors {
        a := AtGrid(pt[1],pt[2]), b := pt[3]
        if Abs((a >> 16) - (b >> 16)) > 48 || Abs(((a >> 8) & 255) - ((b >> 8) & 255)) > 48
            || Abs((a & 255) - (b & 255)) > 48
            misses += 1
        if misses > 4
            return false
    }
    return true
}


SampleGame(data, raid) {
    if hookURL = "" || A_TickCount < data.tick
        return
    data.tick := A_TickCount + (raid ? 4000 : 8000)
    if !Seen("CounterPanel")
        return
    n := ReadCounter(raid ? "raid" : "trait")
    if n >= 0
        data.live := n
    if !raid {
        wave := ReadCounter("wave"), extra := ReadCounter("extra")
        if wave >= 0
            data.wave := wave
        if extra >= 0
            data.extra := extra
    }
}

; Currency quantities are read during SavePanel from that exact image.
; The following two live passes only check additional rank/damage details.
ReadFinalRaid(data) {
    if !CaptureResult(data,true)
        return
    try {
        if !RaidPanel()
            return
        rank := ReadCounter("rank"), damage := ReadCounter("damage")
        WaitMs(160)
        if !RaidPanel()
            return
        if rank > 0 && rank = ReadCounter("rank")
            data.rank := rank
        if damage >= 0 && damage = ReadCounter("damage")
            data.damage := damage
    } catch {
        Guard()
        WriteLog("Raid details unavailable. Keeping the captured rewards.")
    }
}

ReadFinalInfinite(data) {
    if !CaptureResult(data,false) || !IsObject(data.sale)
        return
    try {
        if !Seen("Rewards")
            return
        saleFirst := ReadCounter("sale")
        WaitMs(150)
        if Seen("Rewards") && saleFirst >= 0 && IsObject(SaleStrip()) && ReadCounter("sale") = saleFirst
            data.saleAmount := saleFirst
    } catch {
        Guard()
        WriteLog("Auto-sale amount unavailable. Keeping the captured rewards.")
    }
}


; Include only a visible Infinite auto-sale notification, never the full screen.
SaleStrip() {
    Guard()
    s := scale * 576 / 2048
    x := Round(710*s), y := Round(137*s)
    w := Round(1331*s)-x, h := Round(257*s)-y
    try {
        pixels := CounterPixels(x+gameView.x,y+gameView.y,w,h)
        static anchors := [[728,149,0x130E12],[1210,196,0x130E12],[720,236,0x130E12],
            [750,220,0xF7E481],[761,224,0xDB943B],[744,211,0xE2D186],[763,215,0xD3A348],
            [787,222,0xF5DA6B],[955,221,0x130E12],[1200,241,0x130E12]]
        hits := 0
        for pt in anchors {
            col := Round(pt[1]*s)-x, row := Round(pt[2]*s)-y
            c := NumGet(pixels, 4*(row*w+col), "UInt") & 0xFFFFFF
            b := pt[3]
            if Abs((c >> 16)-(b >> 16)) <= 48 && Abs((c & 255)-(b & 255)) <= 48
                && Abs(((c >> 8) & 255)-((b >> 8) & 255)) <= 48
                hits += 1
        }
        if hits >= 8
            return {pixels:pixels, w:w, h:h}
    }
    return 0
}

StackRewards(pixels, w, h, sale) {
    if sale.w > w
        return EncodePng(pixels,w,h)
    gap := 8
    canvas := Buffer(w*(h+gap+sale.h)*4, 24)
    pad := Floor((w-sale.w)/2)
    loop sale.h {
        target := canvas.Ptr + ((A_Index-1)*w+pad)*4
        source := sale.pixels.Ptr + (A_Index-1)*sale.w*4
        DllCall("ntdll\RtlMoveMemory", "Ptr",target, "Ptr",source, "UPtr",sale.w*4)
    }
    DllCall("ntdll\RtlMoveMemory", "Ptr",canvas.Ptr+(sale.h+gap)*w*4,
        "Ptr",pixels, "UPtr",pixels.Size)
    return EncodePng(canvas, w, h+sale.h+gap)
}

; Match the displayed +N.NNM format only. Reject an unfamiliar suffix.
; Return hundredths of a million so session sums use integer arithmetic.
SaleAmount(mask, stride, parts, expected) {
    n := parts.Length
    if n < 6 || n > 8
        return -1
    amount := 0
    for i, part in parts {
        width := part[2]-part[1], height := part[4]-part[3]
        if i = n-3 {
            if width > expected*0.38 || height > expected*0.38 || part[3] < expected*0.8
                return -1
            continue
        }
        if i = 1 || i = n {
            bits := ShapeBits(mask, stride, part[1], part[3], width, height)
            if i = 1 {
                if height > expected*0.76 || height < expected*0.4
                    return -1
                err := Weight(bits[1] ^ 0x0C0300C0307FBFF) + Weight(bits[2] ^ 0x7FC300C0300C030)
            } else {
                if width < expected*0.85 || width > expected*1.25
                    return -1
                err := Weight(bits[1] ^ 0xE1F87E3ECFB26C9) + Weight(bits[2] ^ 0xB2649966799C631)
            }
            if err > 21
                return -1
            continue
        }
        if height < expected*0.8 || height > expected*1.2 || width > expected*1.12
            return -1
        digit := MatchDigit(mask, stride, part[1], part[3], width, height)
        if digit < 0
            return -1
        amount := amount*10 + digit
    }
    return amount
}

; Digit recognition also runs locally. Its pixel strips are discarded.
ReadCounter(kind, dx := 0, dy := 0) {
    static boxes := Map("raid", [428,395,562,427,18], "trait", [365,344,570,376,20],
        "extra", [498,405,646,440,18], "wave", [540,253,776,302,26],
        "result", [520,293,590,313,12])
    Guard()
    s := scale * 576 / 2048
    if kind = "result" && dx > 0 {
        s := scale/2
        bb := [520+dx*9/16,293,590+dx*9/16,313,12]
    } else if kind = "tile"
        bb := [1340+dx,441+dy,1428+dx,469+dy,20.5]
    else if kind = "sale"
        bb := [775,201,980,239,21]
    else if kind = "rank"
        bb := [1630,203,1740,243,25]
    else if kind = "damage"
        bb := [1300,159,1740,197,25]
    else {
        bb := boxes[kind]
        s := scale / 2
    }
    x := Round(bb[1] * s), y := Round(bb[2] * s)
    w := Round(bb[3] * s) - x, h := Round(bb[4] * s) - y
    try {
        ox := gameView.x, oy := gameView.y
        if kind = "rank" || kind = "damage" {
            m := ReadLayout("Raid")
            if !m
                return -1
            ox += Round(m.x*gameView.cw/960), oy += Round(m.y*gameView.ch/540)
        }
        pixels := CounterPixels(x+ox, y+oy, w, h)
        return ParseDigits(pixels, w, h, bb[5] * s, kind)
    } catch {
        return -1
    }
}

CounterPixels(x, y, w, h, useWindow := false, absolute := false, reducedW := 0, reducedH := 0) {
    if !absolute && (x < 0 || y < 0 || w < 1 || h < 1 || x+w > gameView.w || y+h > gameView.h)
        throw Error("Screen area outside Roblox.")
    sw := w, sh := h
    if reducedW && reducedH
        w := reducedW, h := reducedH
    sourceHwnd := useWindow ? gameWindow : 0
    if !sourceHwnd && !absolute {
        WinGetClientPos(&ox, &oy,,, "ahk_id " gameWindow)
        x += ox, y += oy
    }
    dc := DllCall("user32\GetDC", "Ptr", sourceHwnd, "Ptr")
    if !dc
        throw Error("No game display.")
    mem := 0, bmp := 0, old := 0
    try {
        mem := DllCall("gdi32\CreateCompatibleDC", "Ptr", dc, "Ptr")
        info := Buffer(40, 0)
        NumPut("UInt",40, "Int",w, "Int",-h, "UShort",1, "UShort",32, info)
        data := 0
        bmp := DllCall("gdi32\CreateDIBSection", "Ptr",dc, "Ptr",info, "UInt",0,
            "Ptr*",&data, "Ptr",0, "UInt",0, "Ptr")
        if !mem || !bmp || !data
            throw Error("Counter buffer unavailable.")
        old := DllCall("gdi32\SelectObject", "Ptr",mem, "Ptr",bmp, "Ptr")
        if !old
            throw Error("No display buffer.")
        if sw != w || sh != h {
            DllCall("gdi32\SetStretchBltMode","Ptr",mem,"Int",4)
            DllCall("gdi32\SetBrushOrgEx","Ptr",mem,"Int",0,"Int",0,"Ptr",0)
            ok := DllCall("gdi32\StretchBlt","Ptr",mem,"Int",0,"Int",0,"Int",w,"Int",h,
                "Ptr",dc,"Int",x,"Int",y,"Int",sw,"Int",sh,"UInt",0x00CC0020)
        } else
            ok := DllCall("gdi32\BitBlt", "Ptr",mem, "Int",0, "Int",0,
                "Int",w, "Int",h, "Ptr",dc, "Int",x, "Int",y, "UInt",0x00CC0020)
        if !ok
            throw Error("Counter not visible.")
        DllCall("gdi32\GdiFlush")
        pixels := Buffer(w * h * 4)
        DllCall("ntdll\RtlMoveMemory", "Ptr",pixels, "Ptr",data, "UPtr",pixels.Size)
        return pixels
    } finally {
        if old
            DllCall("gdi32\SelectObject", "Ptr",mem, "Ptr",old)
        if bmp
            DllCall("gdi32\DeleteObject", "Ptr",bmp)
        if mem
            DllCall("gdi32\DeleteDC", "Ptr",mem)
        DllCall("user32\ReleaseDC", "Ptr",sourceHwnd, "Ptr",dc)
    }
}

ParseDigits(pixels, w, h, expected, kind, level := 200) {
    gold := kind = "rank" || kind = "damage"
    reverse := kind = "raid" || kind = "wave" || gold
    mask := Buffer(w*h, 0)
    parts := []
    start := -1
    green := kind = "trait", white := kind = "result" || kind = "tile"
    loop w + 1 {
        col := A_Index - 1
        lit := false
        if col < w {
            loop h {
                row := A_Index - 1
                offset := row*w + col
                rgb := NumGet(pixels, offset * 4, "UInt")
                r := (rgb >> 16) & 255, g := (rgb >> 8) & 255, b := rgb & 255
                if kind = "sale"
                    ink := r > 180 && g > 150
                else if gold
                    ink := r > 185 && g > 165
                else if green
                    ink := g > 140 && g-r > 50 && b > 95
                else if white
                    ink := Min(r,g,b) > level && Max(r,g,b)-Min(r,g,b) < 34
                else
                    ink := Min(r,g,b) > 130
                if !ink
                    continue
                if start < 0
                    start := col, top := row, bottom := row
                top := Min(top,row), bottom := Max(bottom,row)
                lit := true
                NumPut("UChar", 1, mask, offset)
            }
        }
        if !lit && start >= 0 {
            if !white || bottom - top + 1 > 0.55 * expected
                parts.Push([start, col, top, bottom+1])
            start := -1
        }
    }
    if kind = "sale"
        return SaleAmount(mask, w, parts, expected)
    digits := ""
    loop parts.Length {
        part := parts[reverse ? parts.Length - A_Index + 1 : A_Index]
        if A_Index > 1 {
            gap := reverse ? prev[1]-part[2] : part[1]-prev[2]
            if gap >= expected * 0.34 {
                if kind = "tile"
                    return -1
                break
            }
        } else if white && part[1] > expected * 0.65
            return -1
        dw := part[2]-part[1], dh := part[4]-part[3]
        if dh < expected * 0.78 || dh > expected * 1.22 || dw < dh * 0.28
            || dw > dh * 1.12 || part[1] = 0 || part[2] = w
            return -1
        digit := MatchDigit(mask, w, part[1], part[3], dw, dh, kind = "tile")
        if digit < 0
            return -1
        digits := reverse ? digit . digits : digits . digit
        prev := part
    }
    limit := kind = "damage" ? 15 : (kind = "rank" ? 2 : 5)
    if StrLen(digits) > limit || !RegExMatch(digits, "^(0|[1-9][0-9]*)$")
        return -1
    return Integer(digits)
}

ShapeBits(mask, stride, x, y, w, h) {
    a := 0, b := 0
    loop 12 {
        row := A_Index - 1
        base := (y + Floor((row + 0.5)*h/12))*stride + x
        loop 10 {
            bit := NumGet(mask, base + Floor((A_Index - 0.5)*w/10), "UChar")
            if row < 6
                a := (a << 1) | bit
            else
                b := (b << 1) | bit
        }
    }
    return [a,b]
}

MatchDigit(mask, stride, x, y, w, h, reward := false) {
    static regular := DigitPatterns(), tiles := TileDigits()
    samples := reward ? tiles : regular
    bits := ShapeBits(mask, stride, x, y, w, h)
    a := bits[1], b := bits[2]
    scores := [121,121,121,121,121,121,121,121,121,121]
    for sample in samples {
        i := sample[1]+1
        scores[i] := Min(scores[i], Weight(a ^ sample[2]) + Weight(b ^ sample[3]))
    }
    best := Min(scores*)
    if best > 22
        return -1
    found := -1
    for i, score in scores {
        if score < best + 5 {
            if found >= 0
                return -1
            found := i-1
        }
    }
    return found
}

Weight(bits) {
    n := 0
    while bits {
        bits := bits & (bits - 1)
        n += 1
    }
    return n
}

; Additional glyphs for white numbers on colored reward icons only.
TileDigits() {
    samples := DigitPatterns()
    extra := [
        [1, 0x0FCFFFFC0F03C0F, 0x03C0F03C0F03C0F],
        [5, 0x7F9FE7F9806F1FE, 0x6380601F8EFF0F8],
        [2, 0x3E1FEE38070180E, 0x0F0783C3C0FFFFF],
        [4, 0x0703C0F06C331CC, 0x6339CFFC0C0300C],
        [3, 0x1F1FE61C070183C, 0x03C0700D077F8FC],
        [2, 0x3E3FCC38060380E, 0x0E070381C0FFFFF],
        [6, 0x0E47339CC27E1FC, 0xC1B06C1B063F0F8],
        [1, 0x0FFFF7BC0F03C0F, 0x03C0F03C0F03C0F],
        [1, 0x1FFFFFFC0F03C0F, 0x03C0F03C0F03C0F],
        [2, 0x1E1FEF380E0380E, 0x0E030381C0FFFFF],
        [2, 0x3E3FEF380E0380E, 0x0E0383C1C0FFFFF],
        [2, 0x7F3FE638060180E, 0x0E070381C0FFFFF],
        [2, 0x7F3FEE38060180E, 0x0E070381C0FFFFF],
        [3, 0x0C1FE6390E0383C, 0x0F00E01D07FF8F8],
        [3, 0x3F1FE6380E0F83C, 0x0780601FCEFF878],
        [6, 0x0E0701A0E0771FE, 0xE1F87E1F867F8FC],
        [6, 0x0E0701E1C07F9FE, 0xE1F83E0DCE7F878],
        [6, 0x0E0701E1C07F9FE, 0xE1F83E0DCF7F878],
        [8, 0x081FE739A6738FC, 0x7FB86C1F877F830],
        [9, 0x0C1FE71F87E0FC7, 0x7F8FE0701C0C030],
        [9, 0x0C1FE7FB87E0F87, 0x7F9FE0381C0E030],
        [9, 0x3E1FE63B87E1F87, 0x7F8FE070180E070],
        [9, 0x3E1FE73B87E1F87, 0x7F8FE070180E070]
    ]
    for sample in extra
        samples.Push(sample)
    return samples
}

; Two 60-bit halves per 10 x 12 numeral. Several weights per digit.
DigitPatterns() {
    return [
        [0, 0x1E0FC73B87E1F87, 0xE1F87E1DFE3F078],
        [1, 0xFFFFF07C1F07C1F, 0x07C1F07C1F07C1F],
        [2, 0x3F1FEF3C0701C0E, 0x0F0783C1E07FDFF],
        [3, 0x7F9FE0381C0E07E, 0x07C0701DDFFF8F8],
        [4, 0x060381C060381CC, 0x633FFFFC0C0300C],
        [5, 0x7F9FE701C07C1FE, 0x03C0701FDEFF8F8],
        [6, 0x0F8FE78B80E63FE, 0xFFF87E1DCF3F878],
        [7, 0xFFFFFE3B8E0381C, 0x070380E0701C070],
        [8, 0x3F1FE73F87738FE, 0x7FB87E1FCF7F87C],
        [9, 0x3E1FEE3B87E1FFF, 0x7FC0701D9E7F1F0],
        [0, 0x1E0024CA4980605, 0x816019253221078],
        [1, 0xFFE31FE4310C431, 0x0C4310C4310C43F],
        [2, 0x3E1029C48902412, 0x090482417F105FF],
        [3, 0x7F808048240E052, 0x1C40942671808F8],
        [4, 0x070201209028130, 0x14393844120401C],
        [5, 0x7F942401007E142, 0x7C40942671818F8],
        [6, 0x1F8004F8408F282, 0xAE6419053920878],
        [7, 0xFFE81FF68204814, 0x0902012048240F0],
        [8, 0x3E102126411E186, 0x1E601A067940878],
        [9, 0x3E1029628982635, 0x40401021F2010F0],
        [0, 0x1E1864CA4992645, 0x91649D253261878],
        [1, 0xFFF33FEC330CC33, 0x0CC330CC330CC3F],
        [2, 0x3E186DC9DB02C1A, 0x0906C2417F585FF],
        [3, 0x7F90A7F8341F05E, 0x1EC097EF73C18F8],
        [4, 0x0F028160D02F13C, 0xFFAD7FFFFF0501C],
        [5, 0x7F9627F9607F1C6, 0x7EC0B7EF72C18F8],
        [6, 0x0F8C26F9409F2C6, 0xBE64D9353B71878],
        [7, 0xFFECDFF6DAE4836, 0x0902C12048340F0],
        [8, 0x1E1865EE495EDFE, 0xFFE4DB377961878],
        [9, 0x3E186DCAC9B277D, 0x63479469F6430F0],
        [0, 0x1E0FE7FB7BF3FCF, 0xF3FCF5EDB63F078],
        [1, 0xFFFFFFFC770DC37, 0x0DC370DC370FC3F],
        [2, 0x1E1FEDD9FB26C1E, 0x1F87C7FDFF7FDFF],
        [3, 0x7F9FE7F83E1F07E, 0x1ED1B7EF76FF878],
        [4, 0x0F03C1E0D03F1FC, 0xFFFFFFFFFF0701C],
        [5, 0x7F9FE7F9E07F1EE, 0x7ED1B7EF76FF8F8],
        [6, 0x0F0FF6F97EFF3FE, 0xFEFCFDFDFB3F878],
        [7, 0xFFFFFFFFDEF7836, 0x0F06C1A0D83C0F0],
        [8, 0x1E1FE5EF4B5EDFE, 0xFFFCFFFF7B7F878],
        [9, 0x3E1FEDFBDBF2F7F, 0x7FCFB7F9F67F0F0],
        [0, 0x3F1FE73B87E1F87, 0xE1F87E1DCE7F8FC],
        [1, 0x0FDFFFFE1F07C1F, 0x07C1F07C1F07C1F],
        [2, 0x3F1FEE1F8701C0E, 0x078381C1E0FFFFF],
        [3, 0x3F1FEE38060387C, 0x1F80701F877F8FC],
        [4, 0x0783E0F86E3B8CE, 0x73B8EFFFFF0380E],
        [5, 0x7F9FE60180EF3FE, 0x63C0701F8F7F8FC],
        [6, 0x1F1FE71F80EF3FE, 0xF1F87E1D877F8FC],
        [7, 0xFFFFF01C0E0701C, 0x0E0381C0E0381C0],
        [8, 0x3F1FEE1D86738FC, 0x7FB87E1F877F8FC],
        [9, 0x3F1FEE1B87E1F8F, 0x7FCF701F8E7F8F8],
        [0, 0x1E1FE61B87C1F07, 0xC1F07E1D867F878],
        [1, 0x0E0F87E3B80E038, 0x0E0380E0387FDFF],
        [2, 0x1F1FE61D0701C06, 0x070381C0E0FFFFF],
        [3, 0x3F1FEE1C070183C, 0x03C0340F877F8FC],
        [4, 0x0301C0F07C3B0CC, 0x633FFFFC0C0300C],
        [5, 0x3FCFE301C07F1FE, 0x01C0301D07FF8F8],
        [6, 0x070381C060361FE, 0xE1F83E0F877F87C],
        [7, 0xFFFFF0180E0301C, 0x0E0301C060381C0],
        [8, 0x1F1FE61F87618FC, 0x73B87E1F877F8FC],
        [9, 0x1F1FEE1F87E1FCF, 0x3F81C060381C0E0],
        [0, 0x1E1FE73B87E1F87, 0xE1F87E1DCE7F878],
        [1, 0xFFFFFFFC3F0FC3F, 0x0FC3F0FC3F0FC3F],
        [2, 0x1F1FEF3F8701C0F, 0x0707C3E1E0FFFFF],
        [3, 0x3E1FEF3FCF0783C, 0x0F80FE1FCF7F8FC],
        [4, 0x0703C0F06C3B1CC, 0x733FFFFFFF0701C],
        [5, 0xFFBFEE0380EF3FE, 0xF3C0701FCF7F8F8],
        [6, 0x1E1FE73B87E63FE, 0xFFF87E1DCF7F87C],
        [7, 0xFFFFF03C0E0781C, 0x0F0381E0703C0E0],
        [8, 0x3E1FEF3FCF738FC, 0x7FB87E1FCF7F8F8],
        [9, 0x1E1FEF3F87E3FFF, 0x7FC07E1DCF7F878]
    ]
}

; ------------------- Desktop dashboard -------------------
; Screen-fit dashboard. Game samples always use the Roblox client dimensions.
; The dashboard is a DWM thumbnail host. Roblox keeps its own window,
; input focus, resolution and camera. No game actions use preview pixels.
; Public releases only. No tokens, local settings, webhook or screenshot data.
; Publish a stable tag such as v1.04 with Atherls-Macro-1.04.ahk as a release asset.
; Decimal numbering, so 1.09 < 1.1 = 1.10 < 1.11. Reject unexpected formats.
BuildRank(value) {
    if !RegExMatch(value,"^(0|[1-9][0-9]{0,4})\.([0-9]{1,6})\z",&parts)
        return -1
    return Integer(parts[1])*1000000+Integer("1" SubStr(parts[2] "000000",1,6))-1000000
}

ReleaseRequest(url,async := false) {
    req := ComObject("WinHttp.WinHttpRequest.5.1")
    req.SetTimeouts(3500,4000,8000,15000)
    req.Open("GET",url,async)
    req.SetAutoLogonPolicy(2)
    req.Option[6] := false
    req.SetRequestHeader("User-Agent","Atherls-Macro-Updater")
    req.SetRequestHeader("Accept",async ? "application/vnd.github+json" : "application/octet-stream")
    req.Send()
    return req
}

; Parse only literal metadata fields. Quoted release notes and labels are skipped.
; Asset size and digest must belong to the exact same download URL.
ReleaseInfo(json) {
    if StrLen(json) > 1500000
        throw Error("Release metadata is too large.")
    fields := Map(), stack := [], pos := 1, assets := []
    token := '"(?:[^"\\]++|\\.)*"|[{}\[\]:,]|-?[0-9]+(?:\.[0-9]+)?|true|false|null'
    prev := "", prop := "", arr := false
    while RegExMatch(json,token,&hit,pos) {
        pos := hit.Pos+hit.Len
        t := hit[0]
        if t = "{" || t = "[" {
            if stack.Length > 20
                throw Error("Unexpected release structure.")
            if stack.Length = 1 && prop == '"assets"' && t = "["
                arr := true
            if stack.Length = 2 && arr && t = "{"
                item := Map()
            stack.Push(t)
            prop := ""
        } else if t = "}" || t = "]" {
            if stack.Length = 3 && arr && t = "}"
                assets.Push(item)
            if stack.Length = 2
                arr := false
            stack.Pop()
            prop := ""
        } else if t = ":" {
            prop := prev
        } else if prev = ":" && prop != "" {
            if stack.Length = 1
                fields[Trim(prop,'"')] := Trim(t,'"')
            else if stack.Length = 3 && arr
                item[Trim(prop,'"')] := Trim(t,'"')
            prop := ""
        }
        prev := t
    }
    if stack.Length || fields.Get("draft","") != "false" || fields.Get("prerelease","") != "false"
        throw Error("No stable release was found.")
    tag := fields.Get("tag_name","")
    if !RegExMatch(tag,"^v?([0-9]{1,5}\.[0-9]{1,6})\z",&match) || BuildRank(match[1]) < 0
        throw Error("Expected a release tag like v1.02.")
    ver := match[1]
    if BuildRank(ver) <= BuildRank(macroVersion)
        return 0
    for a in assets {
        name := a.Get("name","")
        if !(name == "Atherls-Macro-" ver ".ahk" || name == "Atherls-Macro.ahk")
            continue
        url := "https://github.com/" releaseRepo "/releases/download/" tag "/" name
        if !(a.Get("browser_download_url","") == url) || a.Get("state","") != "uploaded"
            continue
        if !RegExMatch(a.Get("digest",""),"^sha256:([a-fA-F0-9]{64})\z",&sha)
            continue
        size := a.Get("size","")
        if RegExMatch(size,"^[0-9]{1,7}\z") && size >= 50000 && size <= 8000000
            return {ver:ver,url:url,digest:sha[1],size:Integer(size)}
    }
    throw Error("Version " ver " needs an uploaded .ahk release file with a GitHub SHA-256 digest.")
}

FileDigest(path) {
    raw := FileRead(path,"RAW")
    out := Buffer(32), size := out.Size
    if !DllCall("Crypt32\CryptHashCertificate2","WStr","SHA256","UInt",0,"Ptr",0,
        "Ptr",raw.Ptr,"UInt",raw.Size,"Ptr",out.Ptr,"UInt*",&size) || size != 32
        throw Error("Windows could not check the file.")
    hex := ""
    loop size
        hex .= Format("{:02x}",NumGet(out,A_Index-1,"UChar"))
    return hex
}

FetchBuild(info,path) {
    req := ReleaseRequest(info.url)
    if req.Status = 302 || req.Status = 307 || req.Status = 301 {
        dest := req.GetResponseHeader("Location")
        if !RegExMatch(dest,"i)^https://(release-assets|objects)\.githubusercontent\.com/[^\s\\]+\z")
            throw Error("Unexpected release host. Download canceled.")
        req := ReleaseRequest(dest)
    }
    if req.Status != 200
        throw Error("The update download failed. HTTP " req.Status ".")
    stream := ComObject("ADODB.Stream")
    stream.Type := 1
    stream.Open()
    try {
        stream.Write(req.ResponseBody)
        if stream.Size != info.size
            throw Error("The update download is incomplete.")
        stream.SaveToFile(path,1)
    } finally {
        stream.Close()
    }
    if StrCompare(FileDigest(path),info.digest,false) != 0
        throw Error("Update checksum mismatch.")
    code := FileRead(path,"UTF-8")
    if !RegExMatch(code,'m)^macroVersion := "([0-9.]+)"\r?$',&header)
        || StrCompare(header[1],info.ver,true) != 0 || !InStr(code,'releaseRepo := "' releaseRepo '"')
        || !InStr(code,"#Requires AutoHotkey v2.")
        throw Error("The file does not match the requested release.")
    if RunWait('"' A_AhkPath '" /ErrorStdOut /Validate "' path '"',A_ScriptDir,"Hide") != 0
        throw Error("AutoHotkey could not validate the new file.")
}

InstallBuild(info) {
    if running || capturing || A_IsCompiled || !RegExMatch(A_ScriptFullPath,"i)\.ahk$")
        throw Error("Stop the run and use the .ahk edition to update.")
    if A_IsAdmin
        throw Error("Reopen the macro without administrator privileges to install an update.")
    stem := A_ScriptFullPath "." A_Now "." Random(10000,99999)
    tmp := stem ".download.ahk", backup := stem ".bak", changed := false
    if FileExist(tmp) || FileExist(backup)
        throw Error("Please try again.")
    try {
        WriteLog("Downloading " info.ver " from " releaseRepo ".")
        FetchBuild(info,tmp)
        if running || capturing || StrCompare(FileDigest(tmp),info.digest,false) != 0
            throw Error("File or run state changed. Installation canceled.")
        FileCopy(A_ScriptFullPath,backup,0)
        if FileDigest(backup) != FileDigest(A_ScriptFullPath)
            throw Error("Could not verify the backup.")
        if !DllCall("Kernel32\MoveFileExW","WStr",tmp,"WStr",A_ScriptFullPath,"UInt",9)
            throw Error("Could not replace this file. Check folder permissions.")
        changed := true
        if StrCompare(FileDigest(A_ScriptFullPath),info.digest,false) != 0
            throw Error("The installed copy failed verification.")
        WriteLog("Installed " info.ver ". Backup saved beside the script. Restarting.")
        Reload()
        Sleep 5000
        throw Error("Automatic restart failed.")
    } catch as err {
        if changed && !DllCall("Kernel32\MoveFileExW","WStr",backup,"WStr",A_ScriptFullPath,"UInt",9)
            throw Error("Restore this backup before restarting: " backup)
        throw err
    } finally {
        if FileExist(tmp)
            try FileDelete(tmp)
    }
}

CheckReleases(manual := false,*) {
    global updateJob
    if running || capturing || uiBusy {
        if manual
            WriteLog("Stop the run before checking for updates.")
        else
            SetTimer AutoReleaseCheck,-60000
        return
    }
    if IsObject(updateJob) {
        if manual
            updateJob.manual := true
        return
    }
    try {
        controls["releaseStatus"].Text := "Checking GitHub..."
        url := "https://api.github.com/repos/" releaseRepo "/releases/latest"
        updateJob := {req:ReleaseRequest(url,true),start:RouteClock(),manual:manual}
        SetTimer ReadReleaseReply,-300
    } catch {
        ReleaseProblem("Could not reach GitHub.",manual)
    }
}

AutoReleaseCheck() => CheckReleases(false)

ReleaseProblem(msg,manual) {
    global updateJob
    updateJob := 0
    controls["releaseStatus"].Text := "Check unavailable"
    WriteLog("Updates  |  " msg)
    SetTimer AutoReleaseCheck,-3600000
    if manual && !running && !uiBusy
        MsgBox(msg,"Atherls Macro updates","Icon!")
}

ReadReleaseReply() {
    global updateJob, uiBusy
    job := updateJob
    if !IsObject(job)
        return
    try {
        if !job.req.WaitForResponse(0) {
            if RouteClock()-job.start > 24000 {
                job.req.Abort()
                throw Error("Update check timed out.")
            }
            SetTimer ReadReleaseReply,-300
            return
        }
        if running || capturing || uiBusy {
            job.req := 0, updateJob := 0
            SetTimer AutoReleaseCheck,-60000
            return
        }
        if job.req.Status = 404
            throw Error("No public stable release found for " releaseRepo ".")
        if job.req.Status != 200
            throw Error("GitHub returned HTTP " job.req.Status ". Please try later.")
        info := ReleaseInfo(job.req.ResponseText)
    } catch as err {
        ReleaseProblem(err.Message,job.manual)
        return
    }
    if running || capturing || uiBusy {
        updateJob := 0
        SetTimer AutoReleaseCheck,-60000
        return
    }
    updateJob := 0
    SetTimer AutoReleaseCheck,-21600000
    if !info {
        controls["releaseStatus"].Text := "No newer release"
        if job.manual
            MsgBox("You have version " buildLabel ". No newer release was found.","Atherls Macro","Iconi")
        return
    }
    controls["releaseStatus"].Text := "Version " info.ver " available"
    if !job.manual
        return
    uiBusy := true
    try {
        desk.Opt("+OwnDialogs")
        prompt := "Update Atherls Macro from " buildLabel " to " info.ver "?"
            . "`n`nSource: github.com/" releaseRepo "`n`nThis downloads and runs the new script. Only continue if you trust this publisher."
            . "`nYour current script will be backed up beside it. Settings and recordings stay in place."
            . "`n`nChoose No to keep this version. You can update later from About."
        if MsgBox(prompt,"Atherls Macro update","YesNo Default2 Icon?") = "Yes"
            InstallBuild(info)
    } catch as err {
        WriteLog("Update stopped  |  " err.Message)
        MsgBox("Update stopped. " err.Message,"Atherls Macro","Icon!")
    } finally {
        uiBusy := false
    }
}

MakeDashboard() {
    global desk, controls, pageItems, selectedPage, historyLines, previewHandle
    global previewSource, detectedWindow, lastDetected, previewSize, counts, uiBusy, uiRatio, vista
    controls := Map(), pageItems := Map(), historyLines := []
    selectedPage := "Dashboard"
    previewHandle := 0, previewSource := 0, detectedWindow := 0
    lastDetected := "", previewSize := "", uiBusy := false
    counts := {runs:0, raids:0, infinite:0, speed:0, dimensions:0, daily:0}
    vista := {overlay:true, position:1, mirror:false, parked:false, home:0, box:0, icon:0,
        drawn:false, hud:0, fields:Map(), actions:Map(), recoveries:0, dirty:false,
        focusStamp:0, recStart:0, tag:"", hudState:"", hudX:0, hudY:0, quiet:false}
    try vista.overlay := IniRead(settingsFile,"Display","Overlay","1") = "1"
    try vista.mirror := IniRead(settingsFile,"Display","Mirror","0") = "1"
    try vista.position := Max(1,Min(3,Integer(IniRead(settingsFile,"Display","Position","1"))))
    MonitorGetWorkArea(MonitorGetPrimary(), &workL, &workT, &workR, &workB)
    uiRatio := Min(1,(workR-workL-40)/1400,(workB-workT-72)/850)
    if vista.mirror && MonitorGetCount() = 2 {
        loop 2 {
            MonitorGetWorkArea(A_Index,&ax,&ay,&bx,&by)
            if bx-ax >= 1080 && by-ay >= 670
                uiRatio := Min(uiRatio,(bx-ax-36)/1400,(by-ay-64)/850)
        }
    }
    desk := Gui("+Resize +MaximizeBox +MinSize840x510 -DPIScale", "Atherls Macro  " buildLabel)
    vista.layout := Map()
    OnMessage(0x2B,PaintSurface)
    desk.BackColor := "121318"
    desk.OnEvent("Close", (*) => ExitApp())
    desk.OnEvent("Escape", HideBoard)
    A_IconTip := "Atherls Macro " buildLabel
    darkTitle := Buffer(4,0)
    NumPut("UInt",1,darkTitle)
    try DllCall("dwmapi\DwmSetWindowAttribute","Ptr",desk.Hwnd,"UInt",20,"Ptr",darkTitle,"UInt",4)
    NumPut("UInt",0x181312,darkTitle)
    try DllCall("dwmapi\DwmSetWindowAttribute","Ptr",desk.Hwnd,"UInt",35,"Ptr",darkTitle,"UInt",4)
    OnExit(ClosePreview)
    OnExit(DisposeBrand)
    Cell(0,0,188,850,"",10,"FFFFFF","18191F")
    try {
        brand := ReleaseBitmap("crest")
        desk.AddPicture(UiRect(16,18,40,40),"HBITMAP:" brand)
    } catch {
        Cell(16,18,40,40,"A",18,"301622","FF95BE",true,true)
    }
    Cell(65,12,121,30,"Atherls",18,"FAF7FA","18191F",false,true)
    Cell(66,41,120,21,"MACRO",9,"F6A7BA","18191F",false,true)
    Cell(187,0,1,850,"",10,"FFFFFF","2B2C36")
    pages := ["Dashboard","Modes","Dimensions","Speed Raid","Loadouts","Tests","Keybinds","Webhooks","Display","Guide","About"]
    Cell(24,85,142,22,"PLAY",9,"9598AD","18191F",false,true)
    Cell(24,380,142,22,"TOOLS",9,"9598AD","18191F",false,true)
    for i,label in pages {
        pageItems[label] := []
        y := (i <= 5 ? 117+(i-1)*49 : 406+(i-6)*44)
        key := "nav" label
        action := SelectPage.Bind(label)
        controls[key] := Act(10,y,168,41,"    " label,action,"18191F","E7E6EE",13,"Segoe UI",false)
    }
    Cell(21,677,144,1,"",10,"FFFFFF","333440")
    Act(14,711,158,43,"Minimize",HideBoard,"242630","D5D7E4",11)
    controls["exitKey"] := Act(14,765,158,43,"Exit   /   Ctrl+F12",(*) => ExitApp(),"242630","D5D7E4",10)
    controls["heading"] := Cell(222,8,286,59,"Dashboard",25,"F6F6FB","121318",false,true)
    controls["state"] := Cell(512,15,720,43,"Checking Roblox...",12,"C8C8D6","121318",false,false,"Right")
    controls["runBadge"] := Cell(1250,20,112,34,"STOPPED",10,"FFC0CC","3A2531",true,true)
    RoundControl(controls["runBadge"],16)
    Cell(188,76,1212,1,"",10,"FFFFFF","2C2E39")
    ; Thin outlines occupy only their borders, so they never cover an action.
    for page in pages {
        if page = "Dashboard"
            PanelOutline(page,206,88,686,468)
        else if page = "Loadouts" || page = "Keybinds"
            PanelOutline(page,206,88,1172,468)
        else
            for x in [206,602,998]
                PanelOutline(page,x,88,380,468)
    }
    PanelOutline("",206,610,786,232)
    PanelOutline("",998,610,380,232)
    BuildOverview()
    BuildPages()
    Cell(188,564,1212,1,"",10,"FFFFFF","30313E")
    controls["session"] := Cell(222,573,610,34,"",10,"AAAABD","121318")
    controls["clock"] := Cell(833,573,529,34,"",10,"BEBDCD","121318",false,false,"Right")
    Cell(222,619,127,31,"Activity",16,"F4F4F8","121318",false,true)
    controls["logSize"] := Cell(364,619,106,32,"",10,"FF9DB0")
    controls["details"] := Act(564,617,112,35,"Full log",ToggleDetails,"121318","D9D9E4",11)
    Act(686,617,90,35,"Copy",CopyHistory,"121318","DBDDE8",11)
    Act(786,617,90,35,"Clear",ClearHistory,"121318","DBDDE8",11)
    Act(886,617,90,35,"More",LogOptions,"121318","DBDDE8",11)
    vista.details := false, vista.rows := []
    loop 3 {
        y := 662+(A_Index-1)*56
        vista.rows.Push(Cell(222,y,99,48,"",11,"ABADBE","121318"))
        vista.rows.Push(Cell(325,y,649,48,"",12,A_Index=3 ? "87E5AC" : "E9E8F1","121318"))
        if A_Index < 3
            vista.rows.Push(Cell(222,y+52,754,1,"",9,"30313D","30313D"))
    }
    desk.SetFont("s" UiPt(11) " w400","Segoe UI")
    controls["history"] := desk.AddEdit(UiRect(222,664,754,164) " Hidden -E0x200 -Border Multi ReadOnly VScroll +Wrap cDBDDEA Background1B1D25")
    DllCall("user32\SendMessageW","Ptr",controls["history"].Hwnd,"UInt",0xC5,"Ptr",2000000,"Ptr",0,"Ptr")
    DllCall("user32\SendMessageW","Ptr",controls["history"].Hwnd,"UInt",0xD3,"Ptr",3,"Ptr",UiPx(12)*65537,"Ptr")
    Cell(1014,619,280,32,"Controls",16,"F4F4F7","121318",false,true)
    Act(1300,621,62,28,"Help",ExplainSetting.Bind("Quick actions"),"121318","A5A6BA",10)
    controls["primary"] := Act(1014,664,348,56,"",PageAction.Bind(true),"FF90C7","251222",17)
    controls["secondary"] := Act(1014,731,348,48,"",PageAction.Bind(false),"2B2D39","F3F3F6",13)
    controls["hint"] := Cell(1014,790,348,38,"",11,"ACB1C6","121318",true)
    controls["finishInf"] := Act(1014,789,348,42,"Finish Infinite  /  " ShortcutLabel(5),FinishFromPanel,"3A2531","FFB0BF",11)
    controls["finishInf"].Visible := false
    OnMessage(0x20,BoardCursor)
    OnMessage(0x21,BoardMouseActivate)
    UpdateRouteInfo()
    SelectPage("Dashboard")
    SyncPanel()
    WriteLog("Atherls Macro " buildLabel " ready.")
    if hookReadFailed
        WriteLog("Open Webhooks and add your URL again to resume Discord reports.")
    else if hookURL != ""
        WriteLog("Saved webhook loaded. Reward reports enabled.")
    for hwnd,ctl in desk {
        ctl.GetPos(&x,&y,&w,&h)
        if vista.layout.Has(hwnd)
            continue
        vista.layout[hwnd] := {pt:InStr(ctl.Type,"Pic") ? 0 : (ctl = controls["history"] ? 11 : (ctl.Type = "Edit" ? 13 : 12))}
        b := vista.layout[hwnd]
        b.x := x/uiRatio, b.y := y/uiRatio, b.w := w/uiRatio, b.h := h/uiRatio
    }
    desk.OnEvent("Size",QueueBoardSize)
    desk.Show("w" UiPx(1400) " h" UiPx(850) " Center")
    SaveBoardBounds()
    LatestLog()
    RefreshDesk()
    SetTimer RefreshDesk, 1000
}

QueueBoardSize(guiObj,state,w,h) {
    if state != -1
        SetTimer FitDashboard,-90
}

FitDashboard() {
    global uiRatio
    if WinGetMinMax("ahk_id " desk.Hwnd) = -1
        return
    desk.GetClientPos(,,&w,&h)
    ratio := Min(w/1400,h/850)
    if ratio < 0.55 || Abs(ratio-uiRatio)<0.001
        return
    Critical
    ClosePreview()
    uiRatio := ratio
    for hwnd,ctl in desk {
        if !vista.layout.Has(hwnd)
            continue
        b := vista.layout[hwnd]
        if b.pt
            ctl.SetFont("s" UiPt(b.pt))
        ctl.Move(UiPx(b.x),UiPx(b.y),Max(1,UiPx(b.x+b.w)-UiPx(b.x)),Max(1,UiPx(b.y+b.h)-UiPx(b.y)))
        if b.HasOwnProp("radius")
            RoundControl(ctl,b.radius,b.outline)
        if !b.pt {
            try ctl.Value := "*w" UiPx(b.w) " *h" UiPx(b.h) " HBITMAP:" ReleaseBitmap(b.w>100 ? "scene" : "crest")
        }
    }
    RefreshSettings()
    DimPaintChoices()
    RepaintTab()
    SaveBoardBounds()
    Critical "Off"
}

; Clear the shared tab area after
; switching pages, leaving the activity log and live controls untouched.
RepaintTab() {
    if !DllCall("user32\IsWindowVisible","Ptr",desk.Hwnd) || DllCall("user32\IsIconic","Ptr",desk.Hwnd)
        return
    area := Buffer(16,0)
    NumPut("Int",UiPx(188),"Int",UiPx(77),"Int",UiPx(1400),"Int",UiPx(564),area)
    ; RDW_INVALIDATE | RDW_ERASE | RDW_ALLCHILDREN | RDW_UPDATENOW
    DllCall("user32\RedrawWindow","Ptr",desk.Hwnd,"Ptr",area,"Ptr",0,"UInt",0x185)
}

BoardCursor(wp,lp,msg,hwnd) {
    if vista.actions.Has(wp) && (lp & 0xFFFF) = 1 {
        static hand := DllCall("user32\LoadCursorW","Ptr",0,"Ptr",32649,"Ptr")
        DllCall("user32\SetCursor","Ptr",hand,"Ptr")
        return 1
    }
}

ReleaseBitmap(name) {
    b64 := BrandBytes(name)
    n := 0
    if !DllCall("crypt32\CryptStringToBinaryW","Str",b64,"UInt",0,"UInt",1,"Ptr",0,"UInt*",&n,"Ptr",0,"Ptr",0)
        throw Error("Artwork unavailable.")
    buf := Buffer(n)
    if !DllCall("crypt32\CryptStringToBinaryW","Str",b64,"UInt",0,"UInt",1,"Ptr",buf,"UInt*",&n,"Ptr",0,"Ptr",0)
        throw Error("Could not read artwork.")
    lib := DllCall("kernel32\LoadLibraryW","Str","gdiplus.dll","Ptr")
    if !lib
        throw Error("Graphics unavailable.")
    token := 0, img := 0, stream := 0, pic := 0
    try {
        startup := Buffer(A_PtrSize = 8 ? 24 : 16,0)
        NumPut("UInt",1,startup)
        if DllCall("gdiplus\GdiplusStartup","Ptr*",&token,"Ptr",startup,"Ptr",0)
            throw Error("Graphics unavailable.")
        stream := DllCall("shlwapi\SHCreateMemStream","Ptr",buf,"UInt",n,"Ptr")
        if !stream || DllCall("gdiplus\GdipCreateBitmapFromStream","Ptr",stream,"Ptr*",&img)
            throw Error("Could not decode artwork.")
        if name = "crest" {
            ico := 0
            if !DllCall("gdiplus\GdipCreateHICONFromBitmap","Ptr",img,"Ptr*",&ico) && ico {
                vista.icon := ico
                for which in [0,1]
                    DllCall("user32\SendMessageW","Ptr",desk.Hwnd,"UInt",0x80,"Ptr",which,"Ptr",ico,"Ptr")
                try TraySetIcon("HICON:*" ico,,true)
            }
        }
        if DllCall("gdiplus\GdipCreateHBITMAPFromBitmap","Ptr",img,"Ptr*",&pic,"UInt",0xFF18191F)
            throw Error("Artwork unavailable.")
        return pic
    } finally {
        if img
            DllCall("gdiplus\GdipDisposeImage","Ptr",img)
        if stream
            ObjRelease(stream)
        if token
            DllCall("gdiplus\GdiplusShutdown","Ptr",token)
        DllCall("kernel32\FreeLibrary","Ptr",lib)
    }
}

DisposeBrand(*) {
    if vista.icon
        DllCall("user32\DestroyIcon","Ptr",vista.icon)
}


HomeItem(key,x,y,w,h,text,pt:=11,fg:="F3F4FA",bg:="1D1F29",bold:=false,align:="") {
    item := OnPage("Dashboard",Cell(x,y,w,h,text,pt,fg,bg,align="Center",bold,align="Right" ? align : ""))
    if key != ""
        controls[key] := item
    if text = "" && key = "" && w > 150 && h > 60
        RoundControl(item,10)
    return item
}

BuildOverview() {
    pg := "Dashboard"
    HomeItem("",222,93,186,36,"Game preview",16,"F7F7FC","121318",true)
    HelpButton(pg,410,97,"Live Roblox preview")
    HomeItem("feed",444,94,434,34,"Waiting for Roblox",10,"B9BCD1","121318",false,"Right")
    try {
        pic := ReleaseBitmap("scene")
        view := desk.AddPicture(UiRect(222,142,656,369),"HBITMAP:" pic)
        controls["placeholder"] := OnPage(pg,view)
    } catch {
        HomeItem("placeholder",222,142,656,369,"Roblox preview",18,"FFBDCA","211D2A",true,"Center")
    }
    HomeItem("nowMode",222,515,194,36,"Waiting for Roblox",12,"FFA6B9","121318",true)
    HomeItem("nowDetail",423,515,455,36,"Open Anime Dimensions in Roblox.",11,"C0C3D5","121318",false,"Right")

    HomeItem("",900,99,462,85,"")
    for i,label in ["Session time","Runs","Recoveries"] {
        x := [900,1077,1225][i], w := [167,138,137][i]
        if i > 1
            HomeItem("",x,110,1,63,"",10,"FFFFFF","41424D")
        HomeItem("",x+15,108,w-30,25,label,11,"B7BCD2","1D1F29",true)
        HomeItem("metric" i,x+15,132,w-30,41,"0",20,i = 1 ? "F6F6FA" : (i = 2 ? "FFA7BA" : "88E4C5"),"1D1F29",true)
    }
    HomeItem("",900,195,462,78,"")
    for i,label in ["Raids","Infinite","Dimensions","Speed","Daily"] {
        x := [908,988,1071,1182,1268][i], w := [80,83,111,86,86][i]
        HomeItem("",x+2,203,w-4,25,label,10,"B7BCD2","1D1F29",false,"Center")
        HomeItem("byMode" i,x+2,229,w-4,35,"0",14,"F0F1F8","1D1F29",true,"Center")
        if i > 1
            HomeItem("",x,213,1,42,"",10,"FFFFFF","363948")
    }
    HomeItem("",900,287,462,106,"")
    HomeItem("",1130,299,1,81,"",10,"FFFFFF","41424D")
    for i,label in ["Hourly raid","Speed Raid"] {
        x := (i = 1 ? 900 : 1137), tint := (i = 1 ? "FFA6BF" : "B9ADFF")
        HomeItem("",x+15,296,194,25,label,11,tint,"1D1F29",true)
        HomeItem("timer" i,x+15,322,194,36,"--:--",18,i=1 ? "F9F9FC" : "86E8B4","1D1F29",true)
        HomeItem("when" i,x+15,360,194,24,"",10,"B7BCD1")
    }
    HomeItem("",900,407,462,143,"")
    HomeItem("",917,416,214,28,"Rewards",14,"F5F5FC","1D1F29",true)
    HelpButton(pg,1319,416,"Session rewards")
    HomeItem("",917,453,427,1,"",10,"FFFFFF","343747")
    for i,label in ["Raid tokens","Snowflakes","Trait rerolls","Gems"] {
        x := (Mod(i,2) ? 918 : 1137), y := (i <= 2 ? 463 : 503)
        hue := ["FF99AF","8DD5FF","C5AEFF","79E1C5"][i]
        HomeItem("",x,y,118,30,label,11,"E3E3EC")
        HomeItem("gain" i,x+119,y,78,30,"-",11,hue,"1D1F29",true,"Right")
    }
    BuildDisplay()
}

BuildDisplay() {
    p := "Display"
    Pane(p,222,"01","Status overlay")
    ModeSwitch(p,222,175,"showHUD","Status overlay",DisplayChange.Bind("Overlay"))
    PgText(p,222,238,"Compact view in smaller windows.")
    PgText(p,222,287,"Position on the left edge",true)
    for i,title in ["Upper","Middle","Lower"]
        controls["anchor" i] := PgButton(p,222+(i-1)*118,331,112,title,DisplayChange.Bind("Position",i))
    PgText(p,222,402,"The overlay ignores mouse clicks.")
    PgText(p,222,441,"It hides when you leave Roblox.")
    PgText(p,222,480,"Changes are saved on this PC.")
    Pane(p,618,"02","Second monitor")
    ModeSwitch(p,618,175,"mirror","Live dashboard",DisplayChange.Bind("Mirror"))
    controls["screenCount"] := PgText(p,618,240,"",true)
    PgText(p,618,288,"The dashboard stays live on a free")
    PgText(p,618,321,"screen during the hourly loop.")
    PgText(p,618,376,"Roblox stays at its original size.")
    PgText(p,618,411,"If no other screen fits, the panel")
    PgText(p,618,444,"minimizes when the run starts.")
    PgText(p,618,492,"Pause before changing settings.")
    Pane(p,1014,"03","Live Roblox preview")
    PgText(p,1014,175,"Read-only game view",true)
    PgText(p,1014,220,"Play in the actual Roblox window.")
    PgText(p,1014,262,"Aim for a 1920 x 1080 Roblox")
    PgText(p,1014,295,"game area. Keep Roblox visible.")
    PgText(p,1014,353,"One screen",true)
    PgText(p,1014,395,"Restore the panel to pause the loop.")
    PgButton(p,1014,465,348,"View dashboard",SelectPage.Bind("Dashboard"),true)
}

DisplayChange(key,value:=0,*) {
    if (running && !holdRun) || uiBusy {
        WriteLog("Pause before changing the display.")
        return
    }
    if key = "Overlay"
        value := !vista.overlay
    if key = "Mirror"
        value := !vista.mirror
    vista.%key% := value
    if key = "Overlay" && !value
        HideStatus()
    try {
        DirCreate(settingsDir)
        IniWrite(value,settingsFile,"Display",key)
        WriteLog("Display preference saved.")
    } catch {
        WriteLog("Display preference changed for this session only.")
    }
    DisplayLabels()
}

DisplayLabels() {
    SwitchState("showHUD",vista.overlay)
    SwitchState("mirror",vista.mirror)
    total := MonitorGetCount()
    controls["screenCount"].Text := total = 1 ? "One screen detected" : total " screens detected"
    loop 3 {
        ctl := controls["anchor" A_Index]
        active := vista.position = A_Index
        SurfaceStyle(ctl,(active ? "FF95BE" : "2B2D39"),(active ? "2B151D" : "E7E8EE"))
        ctl.Redraw()
    }
}

BoardPut(key,value) {
    item := controls[key]
    if !(item.Text == String(value))
        item.Text := value
}

LiveMode() {
    if !running
        return "Stopped"
    if cancelled
        return "Stopping"
    if capturing
        return "Recording"
    s := rotation
    if !IsObject(s)
        return "In progress"
    switch s.stage {
        case "rejoin":
            return "Rejoining"
        case "loadout":
            return "Loadout"
        case "speed":
            return "Speed Raid"
        case "challenge":
            return "Daily challenge"
        case "dim":
            return "Dimensions"
        case "lobby":
            return "Lobby"
        case "return":
            return "Returning"
        case "results":
            return "Rewards"
    }
    if s.finishing
        return "Finishing Infinite"
    if s.raid
        return "Raid"
    if inInfinite || s.stage = "battle"
        return "Infinite"
    if s.stage = "launch"
        return "Joining Infinite"
    return "Setup"
}

PanelSummary() {
    if selectedPage = "Dashboard"
        return "Auto reconnect     " (rescue.Reconnect && raidLink != "Off" ? "On" : "Off") "           Daily Challenge     " (dailyEnabled ? "On" : "Off")
    return "Runs     " counts.runs "           Between raids     " filler
}

BoardSchedule() {
    t := A_Now, now := RouteClock()
    into := Integer(SubStr(t,11,2))*60+Integer(SubStr(t,13,2))
    open := CanEnterRaid(t)
    raid := open ? "Open" : RouteTime((3600-into)*1000)
    info := open ? "Closes in " RouteTime((600-into)*1000) : "Until the next hour"
    s := rotation
    due := Max(speedExpected,speedBlock)
    if IsObject(s) && s.stage != "speed" && s.replay.speedAt > due
        due := s.replay.speedAt
    if !speedEnabled
        speed := "Off", note := "Disabled in Speed Raid"
    else if IsObject(s) && s.stage = "speed"
        speed := "Active", note := "Checking or playing"
    else if due > now
        speed := RouteTime(due-now+999), note := "Until the next check"
    else if due
        speed := "Due", note := "At the next break"
    else
        speed := "Check lobby", note := "Cooldown unknown"
    return {raid:raid,info:info,speed:speed,note:note,time:ReportDuration(SessionMs())}
}

UpdateOverview(tick) {
    if selectedPage != "Dashboard"
        return
    BoardPut("metric1",tick.time)
    BoardPut("metric2",GroupDigits(counts.runs))
    BoardPut("metric3",GroupDigits(vista.recoveries))
    for i,n in [counts.raids,counts.infinite,counts.dimensions,counts.speed,counts.daily]
        BoardPut("byMode" i,GroupDigits(n))
    BoardPut("timer1",tick.raid)
    BoardPut("when1",tick.info)
    BoardPut("timer2",tick.speed)
    BoardPut("when2",tick.note)
    for i,idx in [1,2,3,7]
        BoardPut("gain" i,totals.reads[idx] ? SumLabel(totals,idx) : Chr(0x2014))
    mode := LiveMode()
    BoardPut("nowMode",running ? mode : "Selected mode")
    scheduled := mode = "Raid" || mode = "Speed Raid" || mode = "Infinite" || mode = "Dimensions" ? mode : filler
    if mode = "Daily challenge"
        scheduled := "Daily Challenge"
    load := PresetTitle(scheduled)
    BoardPut("nowDetail",scheduled "     /     " (load = "Current" ? "Current loadout" : load))
}

UiPx(n) => Round(n*uiRatio)
UiPt(n) => Max(6,Round(n*uiRatio*96/A_ScreenDPI))
UiRect(x,y,w,h) => "x" UiPx(x) " y" UiPx(y) " w" Max(1,UiPx(x+w)-UiPx(x)) " h" Max(1,UiPx(y+h)-UiPx(y))

Cell(x,y,w,h,caption,pt:=10,fg:="DADAE2",bg:="121318",center:=false,bold:=false,align:="",face:="Segoe UI") {
    opts := UiRect(x,y,w,h) " +0x4280 Background" bg " c" fg
    opts .= center ? " Center" : " " align
    weightOpt := bold ? " w650 q5" : " w400 q5"
    desk.SetFont("s" UiPt(pt) weightOpt,face)
    item := desk.AddText(opts,caption)
    vista.layout[item.Hwnd] := {pt:pt,x:x,y:y,w:w,h:h,center:center,fill:bg,ink:fg}
    return item
}

RoundControl(ctl,radius:=8,outline:=false) {
    b := vista.layout[ctl.Hwnd]
    if ctl.Type != "Text"
        return
    b.radius := radius, b.outline := outline
    ; Native STATIC controls can ignore their clipping regions during repaint.
    ; Paint the actual curve, including its corners, in every drawing context.
    style := DllCall("GetWindowLongW","Ptr",ctl.Hwnd,"Int",-16,"UInt")
    if (style & 15) != 13
        DllCall("SetWindowLongW","Ptr",ctl.Hwnd,"Int",-16,"UInt",(style & ~15) | 13)
}

PanelOutline(page,x,y,w,h) {
    line := Cell(x,y,w,h,"",10,"42434F","121318")
    RoundControl(line,12,true)
    if page != ""
        OnPage(page,line)
}

SmoothSurface(dc,b,w,h,d) {
    static token := 0, module := 0
    if !token {
        if !module
            module := DllCall("LoadLibraryW","Str","gdiplus.dll","Ptr")
        startup := Buffer(A_PtrSize=8 ? 24 : 16,0)
        NumPut("UInt",1,startup)
        if !module || DllCall("gdiplus\GdiplusStartup","Ptr*",&token,"Ptr",startup,"Ptr",0)
            return false
        OnExit(EndSurfaces.Bind(token,module))
    }
    g := 0, path := 0, fill := 0, stroke := 0, knob := 0
    try {
        if DllCall("gdiplus\GdipCreateFromHDC","Ptr",dc,"Ptr*",&g)
            return false
        DllCall("gdiplus\GdipSetSmoothingMode","Ptr",g,"Int",4)
        if DllCall("gdiplus\GdipCreatePath","Int",0,"Ptr*",&path)
            return false
        d := Min(d,w-1,h-1)
        loop 4 {
            x := A_Index=2 || A_Index=3 ? w-1-d : 0
            y := A_Index>2 ? h-1-d : 0
            DllCall("gdiplus\GdipAddPathArcI","Ptr",path,"Int",x,"Int",y,"Int",d,"Int",d,"Float",90+A_Index*90,"Float",90)
        }
        DllCall("gdiplus\GdipClosePathFigure","Ptr",path)
        if !b.outline {
            DllCall("gdiplus\GdipCreateSolidFill","UInt",Integer("0xFF" b.fill),"Ptr*",&fill)
            DllCall("gdiplus\GdipFillPath","Ptr",g,"Ptr",fill,"Ptr",path)
        }
        if b.outline || b.fill="2B2D39" {
            DllCall("gdiplus\GdipCreatePen1","UInt",b.outline ? 0xFF484955 : 0xFF555663,"Float",1,"Int",2,"Ptr*",&stroke)
            DllCall("gdiplus\GdipDrawPath","Ptr",g,"Ptr",stroke,"Ptr",path)
        }
        if b.HasOwnProp("on") {
            pad := Max(2,UiPx(3)), size := h-1-2*pad
            DllCall("gdiplus\GdipCreateSolidFill","UInt",0xFFFFFFFF,"Ptr*",&knob)
            DllCall("gdiplus\GdipFillEllipseI","Ptr",g,"Ptr",knob,"Int",b.on ? w-h+pad : pad,"Int",pad,"Int",size,"Int",size)
        }
        return true
    } finally {
        if knob
            DllCall("gdiplus\GdipDeleteBrush","Ptr",knob)
        if fill
            DllCall("gdiplus\GdipDeleteBrush","Ptr",fill)
        if stroke
            DllCall("gdiplus\GdipDeletePen","Ptr",stroke)
        if path
            DllCall("gdiplus\GdipDeletePath","Ptr",path)
        if g
            DllCall("gdiplus\GdipDeleteGraphics","Ptr",g)
    }
}

EndSurfaces(token,module,*) {
    OnMessage(0x2B,PaintSurface,0)
    DllCall("gdiplus\GdiplusShutdown","Ptr",token)
    DllCall("FreeLibrary","Ptr",module)
}

SurfaceColor(rgb) {
    n := Integer("0x" rgb)
    return ((n & 255)<<16) | (n & 0xFF00) | (n>>16)
}

SurfaceStyle(c,bg,fg) {
    b := vista.layout[c.Hwnd]
    b.fill := bg, b.ink := fg
    c.Redraw()
}

PaintSurface(wp,lp,msg,hwnd) {
    if hwnd != desk.Hwnd || !lp || NumGet(lp,0,"UInt") != 5
        return
    off := A_PtrSize=8 ? 24 : 20
    id := NumGet(lp,off,"Ptr")
    if !vista.layout.Has(id)
        return
    b := vista.layout[id]
    if !b.HasOwnProp("radius")
        return
    dc := NumGet(lp,off+A_PtrSize,"Ptr"), rect := lp+off+2*A_PtrSize
    w := NumGet(rect,8,"Int"), h := NumGet(rect,12,"Int")
    d := Min(w,h,Max(2,UiPx(b.radius*2)))
    saved := DllCall("SaveDC","Ptr",dc)
    if !saved
        return
    try {
        brush := DllCall("GetStockObject","Int",18,"Ptr")
        DllCall("SelectObject","Ptr",dc,"Ptr",brush,"Ptr")
        DllCall("SetDCBrushColor","Ptr",dc,"UInt",b.x<188 ? 0x1F1918 : 0x181312)
        if !b.outline
            DllCall("FillRect","Ptr",dc,"Ptr",rect,"Ptr",brush)
        if b.outline || b.fill != "121318" && b.fill != "18191F" {
            if !SmoothSurface(dc,b,w,h,d) && !b.outline {
                DllCall("SetDCBrushColor","Ptr",dc,"UInt",SurfaceColor(b.fill))
                DllCall("FillRect","Ptr",dc,"Ptr",rect,"Ptr",brush)
            } else if b.outline || b.HasOwnProp("on")
                return 1
        }
        buf := Buffer(1024,0)
        if !DllCall("GetWindowTextW","Ptr",id,"Ptr",buf,"Int",512)
            return 1
        font := DllCall("SendMessageW","Ptr",id,"UInt",0x31,"Ptr",0,"Ptr",0,"Ptr")
        DllCall("SelectObject","Ptr",dc,"Ptr",font,"Ptr")
        DllCall("SetBkMode","Ptr",dc,"Int",1)
        DllCall("SetTextColor","Ptr",dc,"UInt",DllCall("IsWindowEnabled","Ptr",id) ? SurfaceColor(b.ink) : 0xABA09D)
        DllCall("DrawTextW","Ptr",dc,"Ptr",buf,"Int",-1,"Ptr",rect,"UInt",0x8824 | b.center)
    } finally {
        DllCall("RestoreDC","Ptr",dc,"Int",saved)
    }
    return 1
}

ModeSwitch(page,x,y,key,label,callback) {
    OnPage(page,Act(x,y,254,42,label,callback,"121318","F4F4FA",13,"Segoe UI",false))
    pill := OnPage(page,Act(x+286,y+5,62,32,"",callback,"383B49","FFFFFF",18,"Segoe UI Symbol",false))
    RoundControl(pill,16)
    controls[key] := pill
}

SwitchState(key,enabled) {
    ctl := controls[key]
    vista.layout[ctl.Hwnd].on := enabled
    ctl.Text := enabled ? "On" : "Off"
    SurfaceStyle(ctl,enabled ? "68ED9C" : "393B49","FFFFFF")
}

Act(x,y,w,h,caption,action,bg:="2B2D39",fg:="F3F3F6",pt:=10,face:="Segoe UI",center:=true) {
    item := Cell(x,y,w,h,caption,pt,fg,bg,center,true,"",face)
    RoundControl(item,w <= 30 ? 14 : 9)
    item.OnEvent("Click",action)
    vista.actions[item.Hwnd] := true
    return item
}

OnPage(page,item) {
    item.Visible := false
    pageItems[page].Push(item)
    return item
}

PgText(page,x,y,caption,heading:=false,w:=348) {
    return OnPage(page,Cell(x,y,w,31,caption,heading ? 14 : 11,heading ? "F4F4F8" : "C9C8D9","121318",false,heading))
}

PgButton(page,x,y,w,caption,action,pink:=false) {
    return OnPage(page,Act(x,y,w,46,caption,action,pink ? "FF95BE" : "2B2D39",pink ? "2B151D" : "F3F3F6",w >= 150 ? 13 : 12))
}

; Small help buttons with examples that do not change any settings.
HelpButton(page,x,y,topic) {
    return OnPage(page,Act(x,y,29,28,"?",ExplainSetting.Bind(topic),"121318","9899B0",10))
}

ExplainSetting(topic,*) {
    global uiBusy
    PauseForNavigation()
    if uiBusy
        return
    uiBusy := true
    try {
        desk.Opt("+OwnDialogs")
        if topic = "Finish time"
            topic := filler = "Dimensions" ? "Stop replaying Dimensions at" : "Finish Infinite at"
        if topic = "Between raids settings"
            topic := filler = "Dimensions" ? "Map and party" : "Reset interval"
        MsgBox(HelpText(topic),topic "   /   Atherls Macro","Iconi")
    } finally {
        uiBusy := false
    }
}

HelpText(topic) {
    switch topic {
        case "Check screen":
            return "Show the battle timer, the Bag with its loadout list open, PLAY, the mode menu, Group Finder, the raid badge or raid results in Roblox and click Check screen. It reads two frames without clicking. The Raid target is in Roblox client coordinates. For best results use 1920 x 1080. Other aspect ratios and UI scales may change the layout."
        case "Updates":
            return "Checks public GitHub releases at startup and every six hours while idle. Background checks only change the status on About. Click Check for updates to review and install. Installation needs a writable folder and a normal Windows account. The old script is kept as a .bak beside your file. To roll back, close the macro and rename the backup to end in .ahk."
        case "Hourly rotation","Play between raids":
            return "Start in the lobby or during Infinite. Keep Auto and the timer visible. The macro joins an hourly Raid during the first ten minutes of the hour. A ready Speed Raid runs next. Between raids, choose Infinite for in-game Auto or Dimensions for a recorded route.`n`nClick Start hourly loop to keep playing. Stop run ends the loop."
        case "Daily Raid Challenge":
            return "Turn this on to check the daily challenge from the lobby. It only starts when the reward looks available. The entry is saved when Start is pressed. The daily check resets at midnight UTC, usually 7 PM EST.`n`nThe challenge uses your Raid loadout unless you choose another one in Loadouts."
        case "Between raids":
            return "The minute buttons tell the macro when to prepare for the next hourly Raid. Infinite uses timed resets. Dimensions finishes the current fight. At cutoff both modes capture rewards and rejoin through the selected App or Browser link. Off uses Leave.`n`nEach mode remembers its own minute. A Speed Raid already in progress finishes first."
        case "Finish Infinite at":
            return "Choose :57 or :59. At 8:57 or 8:59, for example, the macro starts resetting your character to finish Infinite before the next raid.`n`nChoose :57 for more time to reset and load. Choose :59 to play longer. A slow return may put you into the raid window a little late."
        case "Stop replaying Dimensions at":
            return "Select :55, :57 or :59. After that minute, the macro finishes the current fight and chooses Leave instead of Replay. Your character is never reset here.`n`nPick an earlier minute if your route takes longer."
        case "Reset interval":
            return "Enter the number of seconds between the starts of reset attempts, then click Save. Try 30 first.`n`nThe macro sends Escape, R and Enter up to three times while waiting for results. Finish Infinite starts this early. Start hourly loop also picks up an active Infinite battle."
        case "Hourly raid":
            return "First Easy uses the original top listing. Pick a specific raid to search Group Finder for its Easy button instead. If the macro cannot confirm that raid, it pauses after two searches. Stop the run to change your choice. Speed Raid and the Daily Raid Challenge are separate."
        case "Raid and recovery":
            return "Choose how Roblox should reopen after a stuck hourly raid search. Test the link from the lobby. You can also turn on a brief movement during idle waits.`n`nKeep Roblox in front. If the panel pauses the run, click Resume."
        case "Stalled Group Finder":
            return "If a raid search stalls for 125 seconds, the macro looks for the lobby or Group Finder before trying to rejoin.`n`nClick Raid rejoin to cycle through App, Browser or Off. App opens Roblox directly. Browser uses the website and may ask permission. Test link tries your choice now. There are at most two rejoin requests per raid hour.`n`nDimensions also uses this link if rewards are missing 30 seconds after playback. Two retries are allowed in ten minutes. Off disables link recovery."
        case "Prevent idle disconnects":
            return "When enabled, the macro briefly presses W during eligible waits about every five minutes. This can move your character. Turn it off if that movement affects your route. It does not restore a disconnected game."
        case "Rotation":
            return "The hourly Raid comes first. A ready Speed Raid comes next, ahead of the optional Daily Challenge and Infinite or Dimensions.`n`nThe 30-minute timer starts at Speed Raid rewards. If it expires during a run, finish the fight and choose Leave to check the lobby. A Speed Raid already in progress always finishes."
        case "Restore main + assists":
            return "Before Speed Raid the macro saves the main and both assist portraits for the active raid row. Afterward it re-equips changed characters and checks the team before changing rows. If a portrait is unclear or an empty slot needs clearing, check the team manually, close Bag and resume."
        case "After Speed Raid":
            return "Use Loadouts > Restore main + assists to repair the Speed Raid team first. The next mode equips its own saved row. When the next mode is set to Current, Restore previous loadout tries to bring back the row you used before the Speed Raid. It also applies to single Speed Raid tests."
        case "Single run":
            return "Run one Speed Raid starts a real attempt. It picks an unused character near the bottom of the list. If the game refuses to start, it tries another character.`n`nA successful test uses a Speed Raid entry."
        case "Pick a saved loadout","Rows in Bag":
            return "Save your main and assists in the game's Bag. Loadout 1 is the top row, 2 is the middle and 3 is the bottom, even if you renamed them.`n`nPick a row beside each mode. Current skips switching. Same as Raid follows your Raid choice. Speed Raid still needs an unused character."
        case "Equip now":
            return "In the lobby, turn off Shift Lock and click Equip now. Any Bag tab can be open. The macro opens the loadout list, selects your row and checks for ACTIVE. It leaves that loadout equipped without starting a game.`n`nThe button is unavailable when there is no row to switch to."
        case "Map and party","Difficulty":
            return "Choose the same map and difficulty as your recording. Giant is Titan. Christmas 2026 uses Nightmare with Hardcore off. Your Hardcore choice for other maps is kept. Select Nightmare only when Roblox offers it.`n`nHardcore is a separate party option. Friends Only restricts who can join. Choose your Dimensions loadout before recording or playing a route."
        case "Recording slots":
            return "Each map and difficulty has three recording slots. Pick an empty slot for a new route. Record movement, attacks and left clicks with a fixed view. Use the same starting angle for every replay.`n`nImport loads a shared file. Export saves a copy to share. Open About to find the recordings folder."
        case "Share recordings":
            return "To share, choose a saved slot and click Export. Send the .adr file along with your team and starting view.`n`nTo use one, select a slot, click Import and review the map and difficulty. Use Join and replay once from the lobby to test it. Only load files you trust. Never run a script somebody sends as a recording."
        case "Record a run","Record a Dimension":
            return "Choose the map, difficulty and slot first. Turn off Auto Play, Auto Retry and Shift Lock. From the lobby, choose Join and record. If already inside, choose Record here or " ShortcutLabel(4) ". This skips timer detection.`n`nWait for REC, then play only the fight. Do not move the mouse or right-click. Rewards or " ShortcutLabel(2) " finish and save. Match your original camera when replaying."
        case "Automatic reports":
            return "Results save a cropped reward image per mode. A saved webhook also receives the session report. Failure alerts are separate and optional. Check the process log for delivery errors."
        case "Discord webhook":
            return "Optional. Click Edit webhook and paste the Discord webhook URL for the channel you want to use. A server invite is a different link. Use Send test report to check delivery.`n`nKeep the URL secret. Leave it blank for local captures only. Clearing or changing the URL starts a new report session. Exported recordings leave out your webhook and images."
        case "Failure alerts":
            return "Set a webhook first. Enter a Discord user ID if you want a ping. Turn on Full-screen alerts to send a picture of the entire monitor containing Roblox when the run fails. Background or unavailable windows get a text alert only. Use a private channel and check for sensitive details before sharing. Changing the webhook turns this option off. Repeated errors are limited to prevent spam. Test reports never ping."
        case "Auto recovery":
            return "During rotation, Auto reconnect uses the Raid rejoin link after two matching Roblox disconnect checks. It allows two reconnects in ten minutes. Unrecognized dialogs stop the run. Turn the link off in Modes to disable all automatic rejoins."
        case "What gets sent":
            return "Verified runs send a cropped image and a report with session totals and a last-hour graph. Verified daily rewards get a report when you return to the lobby. The graphs track raid tokens, snowflakes, trait rerolls and gems. Speed Raid tokens join the raid token total.`n`nOnly visible rewards count. Unreadable currencies stay out of totals. Rare drops appear only after a match. A recognized orb or ticket with no readable quantity counts once. Christmas accessories and mythic cards count even if sold. Test reports leave session totals unchanged."
        case "From the lobby":
            return "Pick a single run to test joining, fighting and returning. These buttons start real runs. Make sure the correct loadout and route are selected first."
        case "Already in battle":
            return "In a Raid or Infinite, use the Auto check to turn on Auto if needed. In a Dimension, Replay recording once plays the selected combat route from your current position."
        case "Setup checks":
            return "Check screen reads the game without clicking. You can also test your webhook, rejoin link or loadouts. No hourly loop is started."
        case "Getting started":
            return "Use 1920 x 1080 when possible. Other sizes from 960 x 540 are experimental. Try Check screen in Tests. Close game menus and turn off Auto Retry. Webhooks includes automatic panel closing and refocus settings. Pick your activity in Modes, then click Start hourly loop."
        case "Manage a run","Quick actions":
            return "Start macro repeats until you stop it. A one-run test ends after one activity. Restore a minimized panel to pause. On a second screen, click Pause. Then choose Resume or Stop run.`n`nFinish Infinite starts the reset sequence early. " ShortcutLabel(1) " checks for an active fight before opening the lobby."
        case "Community":
            return "Join the Discord server for updates and help. To share a route, export it from Dimensions and post just the .adr file. Never post your webhook or settings file."
        case "Creator links":
            return "These buttons open the creator's official pages when links have been added. Coming soon means there is no link yet."
        case "Control panel":
            return "The version number shows which AutoHotkey is running. Open recordings folder shows your local route files. Use Dimensions to import or export a recording."
        case "Live Roblox preview":
            return "The dashboard shows a read-only Windows preview of Roblox. Your game stays at its original resolution. Leave Roblox open and use the game window for controls. Display lets you set up a second screen."
        case "Session rewards":
            return "These four amounts use the same confirmed readings as your webhook. A dash means no amount has been read yet. Run counts include completed runs even when a reward could not be read. Start macro begins a new session. Pauses do not count. Stop freezes the timer until the next start. Changing the webhook clears the session. Recoveries count successful refocuses and rejoins."
        case "Status overlay":
            return "The panel shows activity, time, runs and raids. It hides on small game areas to keep buttons and reward images clear. It ignores clicks. Choose an upper, middle or lower position on the left edge of Roblox, or turn it off. Speed Raid shows a check time until the game confirms availability."
        case "Second monitor":
            return "Enable Live dashboard before starting the hourly loop. The macro looks for another screen that fits the panel. Only the dashboard moves. If there is no space, it minimizes. Pause to edit settings. Your choice is saved. Restart with both displays connected if you need the dashboard to scale down."

        case "Process log":
            return "Open logs shows the 10 most recent text files on this PC. Each launch starts a new file and long sessions split at about 1 MB. Export saves a copy of the current file. Review it before sharing. No automatic uploads.`n`nLatest scrolls down. Copy log copies the visible history. Clear log only clears the panel. Delete saved files in Open logs."
        default:
            return "Open Guide for setup steps. Select a page to see its actions."
    }
}


ModeHelp(x,*) {
    topics := x=222 ? ["Hourly rotation","Play between raids","Daily Raid Challenge"]
        : x=618 ? ["Between raids","Finish time","Between raids settings"]
        : ["Raid and recovery","Hourly raid","Stalled Group Finder","Prevent idle disconnects"]
    options := Menu()
    for topic in topics
        options.Add(topic,ExplainSetting.Bind(topic))
    options.Show()
}

Pane(page,x,ordinal,caption) {
    title := caption
    if page = "Modes"
        title := x = 222 ? "Game modes" : x = 618 ? "Infinite settings" : "Raids & rejoining"
    head := OnPage(page,Cell(x,96,page = "Modes" ? 293 : 315,44,title,18,"F6F6FA","121318",false,true))
    if page = "Modes" && x = 618
        controls["betweenHeading"] := head
    if page = "Modes" {
        controls["modeHead" x] := head
        OnPage(page,Act(x+296,102,52,32,"Help",ModeHelp.Bind(x),"121318","BDBBCB",10))
    } else
        HelpButton(page,x+319,103,caption)
    OnPage(page,Cell(x,148,348,1,"",10,"FFFFFF","323440"))
}

SocialButton(y, site, url) {
    if url = ""
        OnPage("About",Cell(618,y,348,46,site "    /    Coming soon",11,"B9BED1","26272D",true,true))
    else
        PgButton("About",618,y,348,"Visit " site,OpenCommunity.Bind(url))
}

OpenCommunity(url, *) {
    if !RegExMatch(url,"i)^https://(?:discord\.gg|(?:www\.)?(?:youtube\.com|tiktok\.com)|youtu\.be)/[^\s\x22<>]+\z") {
        MsgBox "Check the public link at the top of the script."
        return
    }
    try {
        Run(url)
    } catch {
        MsgBox "Windows could not open this link in your browser."
    }
}

BuildKeybinds() {
    p := "Keybinds"
    for i,title in ["Run controls","In Roblox","Macro controls"] {
        x := 222+(i-1)*396
        OnPage(p,Cell(x,100,348,38,title,14,"F4F4F8","121318",false,true))
        OnPage(p,Cell(x,148,348,1,"",10,"FFFFFF","323440"))
    }
    for i,title in shortcuts.names {
        x := i <= 3 ? 222 : i <= 5 ? 618 : 1014
        y := 164 + (i <= 3 ? i-1 : i <= 5 ? i-4 : i-6)*96
        PgText(p,x,y,title,true)
        desk.SetFont("s" UiPt(11) " w400","Segoe UI")
        field := desk.AddHotkey(UiRect(x,y+35,348,36),shortcuts.keys[i])
        shortcuts.fields.Push(OnPage(p,field))
    }
    PgText(p,618,356,"Select a field, then press a key.")
    PgText(p,618,388,"Ctrl, Alt and Shift are optional.")
    PgText(p,618,420,"Gameplay keys are reserved.")
    PgButton(p,222,486,169,"Save changes",SaveShortcuts.Bind(false),true)
    PgButton(p,401,486,169,"Restore defaults",SaveShortcuts.Bind(true))
    controls["keyNote"] := OnPage(p,Cell(618,486,744,46,"Stop and Exit work outside Roblox. Choose shortcuts with care.",11,"FFB0BF","121318"))
}

BuildPages() {
    BuildKeybinds()
    BuildDungeonPages()
    p := "Modes"
    Pane(p,222,"01","Hourly rotation")
    PgText(p,222,164,"Play between raids",true,309)
    for i, name in ["Infinite","Dimensions"]
        controls["fill" name] := PgButton(p,222+(i-1)*179,207,169,name,ChooseFiller.Bind(name))
    controls["speedMode"] := PgButton(p,222,263,348,"",SelectPage.Bind("Speed Raid"))
    controls["raidMain"] := PgButton(p,222,319,348,"",SelectPage.Bind("Loadouts"))
    PgText(p,222,371,"Raids open for 10 min each hour.")
    OnPage(p,Cell(222,410,348,1,"",10,"FFFFFF","323440"))
    ModeSwitch(p,222,428,"dailyToggle","Daily Challenge",ToggleDaily)
    controls["dailyHint"] := PgText(p,222,478,"")
    Pane(p,618,"02","Between raids")
    controls["fillerTitle"] := PgText(p,618,164,"",true,309)
    for i, minute in [55,57,59]
        controls["minute" minute] := PgButton(p,618+(i-1)*118,207,112,":" minute,ChooseMinute.Bind(minute))
    controls["fillerDetail"] := PgText(p,618,303,"",true,309)
    desk.SetFont("s" UiPt(13) " w500","Segoe UI")
    controls["gapEdit"] := OnPage(p,desk.AddEdit(UiRect(618,351,200,42) " -E0x200 -Border Center Number Limit9 cF4F4F8 Background292A34",resetGap//1000))
    vista.layout[controls["gapEdit"].Hwnd] := {x:618,y:351,w:200,h:42,pt:13}

    controls["gapSave"] := PgButton(p,828,349,138,"Save",ApplyInterval.Bind(true),true)
    controls["editRoute"] := PgButton(p,618,349,348,"Choose map or record a run",SelectPage.Bind("Dimensions"),true)
    controls["fillerHelp"] := PgText(p,618,406,"")
    controls["pickupHint"] := PgText(p,618,257,"")
    controls["dimHint"] := PgText(p,618,257,"")
    controls["fillerMain"] := PgButton(p,618,482,348,"",SelectPage.Bind("Loadouts"))
    Pane(p,1014,"03","Raid and recovery")
    PgText(p,1014,164,"Hourly raid",true,309)
    desk.SetFont("s" UiPt(12) " w500","Segoe UI")
    controls["raidPick"] := desk.AddDropDownList("Hidden x0 y0 w1 Choose" raidChoice,raidNames)
    controls["raidChoiceButton"] := PgButton(p,1014,201,348,raidNames[raidChoice] "     ▾",PickGameOption.Bind(true))
    PgText(p,1014,252,"Rejoin using",true,309)
    controls["raidLink"] := PgButton(p,1014,289,228,"",ToggleRaidLink)
    controls["testLink"] := PgButton(p,1252,289,110,"Test link",TestRaidLink)
    controls["raidHint"] := PgText(p,1014,348,"")
    OnPage(p,Cell(1014,399,348,1,"",10,"FFFFFF","323440"))
    ModeSwitch(p,1014,428,"afk","Prevent idle kicks",ToggleAntiAfk)
    PgText(p,1014,480,"Move every 5 minutes.",false,295)

    p := "Speed Raid"
    Pane(p,222,"01","Rotation")
    ModeSwitch(p,222,175,"speedToggle","Play Speed Raids",SpToggle.Bind("Enabled"))
    PgText(p,222,248,"Ready 30 min after rewards.")
    PgText(p,222,284,"Runs before Infinite or Dimensions.")
    PgText(p,222,320,"An active Speed Raid always finishes.")
    controls["speedTimer"] := PgText(p,222,356,"",true)
    controls["speedCount"] := PgText(p,222,399,"",true)
    PgButton(p,222,461,348,"Back to Modes",SelectPage.Bind("Modes"))
    Pane(p,618,"02","After Speed Raid")
    PgButton(p,618,175,348,"Game loadouts",SelectPage.Bind("Loadouts"),true)
    PgText(p,618,248,"The next mode uses its saved loadout.")
    PgText(p,618,301,"If you chose Current",true)
    ModeSwitch(p,618,347,"restoreToggle","Restore last loadout",SpToggle.Bind("RestoreMain"))
    PgText(p,618,418,"Also applies to single Speed Raid tests.")
    PgText(p,618,462,"Set main restoration under Loadouts.")
    Pane(p,1014,"03","Single run")
    PgText(p,1014,177,"Character selection",true)
    PgText(p,1014,225,"Starts with the lowest available slot.")
    PgText(p,1014,261,"If Start fails, the macro tries a nearby")
    PgText(p,1014,293,"character that it has not tried yet.")
    PgText(p,1014,399,"A test uses one available entry.",true)
    PgButton(p,1014,461,348,"Run one Speed Raid",SpTest)

    p := "Loadouts"
    Pane(p,222,"01","Pick a saved loadout")
    PgText(p,618,105,"Rows in your Bag",true,309)
    HelpButton(p,937,106,"Rows in Bag")
    PgText(p,1014,105,"Test from the main lobby",true,309)
    HelpButton(p,1333,106,"Equip now")
    for i, mode in presetModes {
        y := 165+(i-1)*60
        PgText(p,222,y+7,mode,true,198)
        for n in [0,1,2,3] {
            label := n ? "Loadout " n : (mode = "Daily Challenge" ? "Same as Raid" : "Current")
            controls["preset" mode n] := PgButton(p,424+n*181,y,169,label,SetPreset.Bind(mode,n))
        }
        controls["test" mode] := PgButton(p,1160,y,202,"Equip now",TestPreset.Bind(mode))
    }
    ModeSwitch(p,222,480,"repairMain","Restore main + assists",SpToggle.Bind("RepairMain"))
    HelpButton(p,582,489,"Restore main + assists")
    PgText(p,630,469,"After Speed Raid",true,732)
    PgText(p,630,503,"Restore the original main and both assists in the Speed Raid loadout.",false,732)

    p := "Webhooks"
    Pane(p,222,"01","Discord webhook")
    controls["hookStatus"] := PgText(p,222,177,"",true)
    controls["hookKey"] := PgButton(p,222,240,348,"Edit webhook  /  Ctrl+F10",EditDiscord,true)
    PgButton(p,222,304,348,"Send test report",TestDiscord)
    PgText(p,222,376,"The test sends your current totals")
    PgText(p,222,408,"without capturing a game screen.")
    PgText(p,222,462,"Saved by Windows on this PC.")
    PgText(p,222,494,"Keep your webhook URL private.")

    Pane(p,618,"02","Automatic reports")
    controls["latestMode"] := PgText(p,618,177,"Waiting for a result",true)
    controls["delivery"] := PgText(p,618,215,"No report yet")
    PgText(p,618,258,"Failure alerts",true,300)
    HelpButton(p,937,259,"Failure alerts")
    controls["alertID"] := PgButton(p,618,305,348,"",RecoveryOption.Bind("DiscordID"))
    controls["alertSwitch"] := PgButton(p,618,365,348,"",RecoveryOption.Bind("Alerts"))
    PgText(p,618,428,"Uses the entire Roblox monitor.")
    PgText(p,618,463,"Other apps and chat may be visible.")
    PgText(p,618,498,"Choose a private Discord channel.")

    Pane(p,1014,"03","Auto recovery")
    controls["reconnect"] := PgButton(p,1014,177,348,"",RecoveryOption.Bind("Reconnect"))
    PgText(p,1014,238,"Uses Raid rejoin in Modes.")
    PgText(p,1014,273,"Checks for the lobby before playing.")
    controls["refocus"] := PgButton(p,1014,325,348,"",RecoveryOption.Bind("Refocus"))
    controls["panels"] := PgButton(p,1014,388,348,"",RecoveryOption.Bind("Panels"))
    PgText(p,1014,465,"Pause before switching windows.")
    PgText(p,1014,500,"These settings work without Discord.")

    p := "Tests"
    controls["checks"] := []
    Pane(p,222,"01","From the lobby")
    controls["testNote"] := PgText(p,222,166,"The buttons below start real runs.")
    controls["checks"].Push(PgButton(p,222,208,348,"Run Infinite once",StartFromPanel.Bind(false),true))
    PgText(p,222,263,"Use Finish Infinite to end it early.")
    controls["checks"].Push(PgButton(p,222,318,348,"Run one Speed Raid",SpTest))
    PgText(p,222,373,"Uses one available Speed Raid entry.")
    controls["checks"].Push(PgButton(p,222,428,348,"Play a saved Dimension",DungeonTask.Bind("joinPlay",true)))
    PgText(p,222,483,"Uses your selected recording.")

    Pane(p,618,"02","Already in battle")
    PgText(p,618,166,"In a Raid or Infinite",true)
    controls["checks"].Push(PgButton(p,618,208,348,"Check and turn on Auto",CheckAutoNow))
    PgText(p,618,263,"If Auto is on, it stays on.")
    PgText(p,618,318,"In a Dimension",true)
    controls["testRoute"] := PgText(p,618,355,"")
    controls["checks"].Push(PgButton(p,618,398,348,"Replay recording once",DungeonTask.Bind("play",true)))
    PgButton(p,618,459,348,"Choose or record a route",SelectPage.Bind("Dimensions"))

    Pane(p,1014,"03","Setup checks")
    controls["checks"].Push(PgButton(p,1014,157,301,"Check screen",ReadScreenTest,true))
    HelpButton(p,1333,166,"Check screen")
    controls["checks"].Push(PgButton(p,1014,216,348,"Send test report",TestDiscord))
    PgText(p,1014,263,"Sends Discord totals without images.")
    controls["checks"].Push(PgButton(p,1014,318,348,"Test raid rejoin",TestRaidLink))
    PgText(p,1014,373,"Use in the lobby. Roblox may reopen.")
    PgButton(p,1014,428,348,"Open Loadouts",SelectPage.Bind("Loadouts"))
    PgText(p,1014,483,"Click Equip now to test a loadout.")

    p := "Guide"
    Pane(p,222,"01","Getting started")
    PgText(p,222,168,"Open Anime Dimensions.",true)
    PgText(p,222,211,"1920 x 1080 works best. Try Tests.")
    PgText(p,222,246,"Turn off Auto Retry and Shift Lock.")
    PgText(p,222,302,"What should run between raids?",true)
    PgText(p,222,345,"Open Modes and pick what to play.")
    PgText(p,222,380,"Pick a saved row in Loadouts.")
    PgText(p,222,415,"Then click Start macro.")
    PgButton(p,222,475,348,"Choose a mode",SelectPage.Bind("Modes"),true)

    Pane(p,618,"02","Manage a run")
    PgText(p,618,168,"Runs until you press Stop.",true)
    PgText(p,618,211,"Set shortcuts on the Keybinds page.")
    PgText(p,618,246,"Restart only while idle.")
    PgText(p,618,281,"Pause before resizing during replay.")
    PgText(p,618,337,"Playing Infinite?",true)
    PgText(p,618,380,"Finish Infinite starts resets early.")
    PgText(p,618,415,"Start can detect an active run.")
    PgButton(p,618,475,348,"Open tests",SelectPage.Bind("Tests"))

    Pane(p,1014,"03","Record a Dimension")
    PgText(p,1014,168,"Pick a map, difficulty and slot.",true)
    PgText(p,1014,211,"Turn off Auto Play and Shift Lock.")
    PgText(p,1014,246,"In the lobby, click Join and record.")
    PgText(p,1014,281,"Rewards save your run automatically.")
    PgText(p,1014,337,"Start playing when REC appears.",true)
    PgText(p,1014,380,"Press Stop to save early.")
    PgText(p,1014,415,"Use the same camera angle to replay.")
    PgButton(p,1014,475,348,"Open Dimensions",SelectPage.Bind("Dimensions"))


    p := "About"
    Pane(p,222,"01","Community")
    PgText(p,222,177,"Atherls Macro  " buildLabel,true)
    PgText(p,222,226,"Join for updates, setup help and")
    PgText(p,222,258,"bug reports.")
    PgButton(p,222,325,348,"Join the Discord server",OpenCommunity.Bind(communityURL),true)
    PgText(p,222,392,communityURL)
    Pane(p,618,"02","Creator links")
    SocialButton(175,"YouTube",youtubeURL)
    SocialButton(239,"TikTok",tiktokURL)
    PgText(p,618,316,"Updates",true,299)
    HelpButton(p,937,317,"Updates")
    controls["releaseStatus"] := PgText(p,618,359,"Version " buildLabel)
    PgButton(p,618,412,348,"Check for updates",CheckReleases.Bind(true),true)
    Pane(p,1014,"03","Control panel")
    PgText(p,1014,177,"AutoHotkey " A_AhkVersion,true)
    PgText(p,1014,266,"Version " buildLabel "   /   Adaptive menus")
    PgText(p,1014,226,"Settings and recordings stay on this PC.")
    PgButton(p,1014,325,348,"Open recordings folder",OpenRouteFolder)
    PgButton(p,1014,389,348,"Open setup guide",SelectPage.Bind("Guide"))
    controls["restartKey"] := PgButton(p,1014,453,348,"Restart macro  /  F5",RestartPanel)
}

SelectPage(label, *) {
    global selectedPage
    if label != "Dashboard" {
        PauseForNavigation()
        ClosePreview()
    }
    ; The pages share one client area. Always hide the outgoing controls
    ; before revealing the new page, even when navigating backwards.
    if selectedPage != label {
        for item in pageItems[selectedPage]
            item.Visible := false
    }
    selectedPage := label
    for item in pageItems[label]
        item.Visible := true
    for name, items in pageItems {
        active := name = label
        nav := controls["nav" name]
        SurfaceStyle(nav,(active ? "E94E86" : "18191F"),(active ? "FFFFFF" : "E7E6EE"))
        nav.Redraw()
    }
    controls["heading"].Text := label
    SetActionArea()
    RefreshSettings()
    if label = "Dashboard" && DllCall("user32\IsWindowVisible","Ptr",desk.Hwnd)
        RefreshDesk()
    RepaintTab()
}

ChooseMinute(minute, *) {
    global cutoff, infiniteMinute, dimensionMinute
    if running || uiBusy {
        WriteLog("Stop the run before changing the cutoff.")
        return
    }
    if minute != 57 && minute != 59 && !(filler = "Dimensions" && minute = 55)
        return
    if filler = "Dimensions"
        dimensionMinute := minute
    else
        infiniteMinute := minute
    cutoff := minute
    SaveFillerSettings()
    RefreshSettings()
    WriteLog(filler = "Dimensions" ? "Stop replaying at :" cutoff ". Finish the current run first."
        : "Infinite cutoff set to :" cutoff ".")
}

ApplyInterval(announce := true, *) {
    global resetGap
    raw := Trim(controls["gapEdit"].Value)
    if !RegExMatch(raw,"^[0-9]{1,9}$") || Integer(raw) < 1 {
        WriteLog("Enter a positive whole number of seconds in Modes.")
        if !running || holdRun {
            desk.Restore()
            SelectPage("Modes")
            controls["gapEdit"].Focus()
        }
        return false
    }
    seconds := Integer(raw)
    if seconds*1000 != resetGap || announce {
        resetGap := seconds*1000
        if IsObject(rotation) && rotation.finishing && rotation.part = 0 && rotation.lastTry
            rotation.nextKey := NextReset(rotation)
        controls["gapEdit"].Value := seconds
        try {
            DirCreate(settingsDir)
            IniWrite(seconds,settingsFile,"Infinite","ResetSeconds")
            WriteLog("Reset interval saved  |  " seconds " seconds between starts.")
        } catch {
            WriteLog("Interval set to " seconds "s for this session. Could not save locally.")
        }
    }
    return true
}

NextReset(s) {
    ; Let Enter finish even when the requested interval is shorter than a sequence.
    return Max(s.resetAt+resetGap, s.lastTry+Max(300,resetGap-2500))
}


ToggleRaidLink(*) {
    global raidLink
    if running || uiBusy {
        WriteLog("Stop the macro before changing the rejoin method.")
        return
    }
    raidLink := raidLink = "App" ? "Browser" : (raidLink = "Browser" ? "Off" : "App")
    RefreshSettings()
    WriteLog("Raid rejoin  |  " raidLink "  |  App, Browser or Off")
    try {
        DirCreate(settingsDir)
        IniWrite(raidLink,settingsFile,"Raid","Rejoin")
    } catch {
        WriteLog("Rejoin method changed for this session only.")
    }
}

TestRaidLink(*) {
    global uiBusy
    if running || uiBusy || raidLink = "Off" {
        WriteLog("Choose App or Browser and stop the macro before testing.")
        return
    }
    uiBusy := true
    try {
        if MsgBox("Open Anime Dimensions using " raidLink "? This can replace your current Roblox session. Only test from the lobby.",
            "Test raid rejoin", "YesNo Default2 Icon!") != "Yes"
            return
        if running
            return
        OpenRaidLink()
        WriteLog("Launch requested via " raidLink ". Check whether Roblox joins automatically.")
    } catch {
        WriteLog("Windows could not open " raidLink ". Try the other method in Modes.")
    } finally {
        uiBusy := false
    }
}

ToggleAntiAfk(*) {
    global antiAfk
    antiAfk := !antiAfk
    StartActivityClock()
    RefreshSettings()
    WriteLog(antiAfk ? "Anti-AFK on  |  Brief movement every 5 minutes." : "Anti-AFK off.")
    try {
        DirCreate(settingsDir)
        IniWrite(antiAfk ? "1" : "0",settingsFile,"Activity","AntiAFK")
    } catch {
        WriteLog("Could not save Anti-AFK. Using this setting until exit.")
    }
}

SpTest(*) {
    if !running && !uiBusy
        SetTimer RunLoop.Bind(false,true,true), -1
}

SpToggle(which,*) {
    global speedEnabled, restoreMain, repairSpeedMain
    if running || uiBusy {
        WriteLog("Stop the run before changing Speed Raid settings.")
        return
    }
    if which = "Enabled" {
        speedEnabled := !speedEnabled
        value := speedEnabled
    } else if which = "RepairMain" {
        repairSpeedMain := !repairSpeedMain
        value := repairSpeedMain
    } else {
        restoreMain := !restoreMain
        value := restoreMain
    }
    RefreshSettings()
    try {
        DirCreate(settingsDir)
        IniWrite(value ? "1" : "0",settingsFile,"SpeedRaid",which)
    } catch {
        WriteLog("Speed Raid setting changed for this session only.")
    }
}

; Recolor and resize only controls belonging to the visible page.
RefreshSettings() {
    BoardPut("session",PanelSummary())
    controls["clock"].Text := FormatTime(,"HH:mm:ss") "    /    " (inInfinite ? "Infinite" : filler) " cutoff  :" (inInfinite ? infiniteMinute : cutoff)
    switch selectedPage {
        case "Modes":
            PaintModeSettings()
        case "Dimensions":
            controls["dimMain"].Text := "Dimensions   /   " PresetTitle("Dimensions")
            UpdateRouteInfo()
        case "Display":
            DisplayLabels()
        case "Webhooks":
            RefreshRecovery()
            controls["hookStatus"].Text := hookReadFailed ? "Off  /  Could not read saved URL" : (hookURL = "" ? "Off  /  No URL saved" : "Saved for this Windows account")
        case "Loadouts":
            PaintPresets()
        case "Speed Raid":
            SwitchState("speedToggle",speedEnabled)
            SwitchState("restoreToggle",restoreMain)
            controls["speedCount"].Text := "Speed Raids this session     " counts.speed
            controls["speedTimer"].Text := SpTimerText()
    }
}

PaintModeSettings() {
    controls["raidChoiceButton"].Text := raidNames[raidChoice] "     ▾"
    for minute in [55,57,59] {
        item := controls["minute" minute]
        maps := filler = "Dimensions"
        if !maps && minute = 55 {
            item.Visible := false
            continue
        }
        x := maps ? 618+(A_Index-1)*118 : (minute = 57 ? 618 : 797)
        item.Move(UiPx(x),UiPx(207),UiPx(maps ? 112 : 169),UiPx(46))
        RoundControl(item)
        item.Visible := true
        SurfaceStyle(item,(cutoff = minute ? "FF95BE" : "2B2D39"),(cutoff = minute ? "2B151D" : "F2F2F5"))
        item.Redraw()
    }
    controls["raidLink"].Text := (raidLink = "App" ? "Roblox app" : raidLink) "     ▾"
    controls["raidHint"].Text := raidLink = "Off" ? "Click to select App or Browser." : "Testing may reopen Roblox."
    SwitchState("afk",antiAfk)
    SwitchState("dailyToggle",dailyEnabled)
    controls["dailyHint"].Text := DailyHint()
    ShowFiller()
}

EditDiscord(*) {
    global uiBusy
    if running || uiBusy
        return
    uiBusy := true
    try {
        ConfigureHook()
        RefreshSettings()
    } finally {
        uiBusy := false
    }
}

TestDiscord(*) {
    global uiBusy
    if running || uiBusy
        return
    uiBusy := true
    try {
        TestHook()
    } finally {
        uiBusy := false
    }
}

CleanActivity(msg) {
    line := StrReplace(StrReplace(msg,"`r"," "),"`n"," ")
    if hookURL != ""
        line := StrReplace(line,hookURL,"[webhook]")
    line := RegExReplace(line,"i)(?:[a-z]+://|(?:canary\.|ptb\.)?discord(?:app)?\.com/api/|/api/webhooks/|www\.)\S+","[link]")
    line := RegExReplace(line,"i)\b(token|secret|password|authorization|privateServerLinkCode|accessCode)\s*[:=]\s*.*","$1=[hidden]")
    line := RegExReplace(line,"i)(?:\b[A-Z]:[\\/]|\\\\).*","[local path]")
    return SubStr(line,1,1500)
}

NewJournal() {
    DirCreate(journal.folder)
    journal.part += 1
    path := journal.folder "\" journal.prefix Format("{:04}",journal.part) ".txt"
    if FileExist(path)
        throw Error("Log already exists.")
    FileAppend("Atherls Macro " buildLabel "   |   " FormatTime(,"yyyy-MM-dd HH:mm:ss")
        "   |   AHK " A_AhkVersion "   |   DPI " A_ScreenDPI "`r`n",path,"UTF-8")
    journal.path := path
    ; Never prune unrelated text files, exports or linked files.
    try {
        names := ""
        loop files journal.folder "\Atherls-*.txt", "F" {
            if RegExMatch(A_LoopFileName,"^Atherls-\d{14}-\d{1,3}-\d+-\d{4,}\.txt$") && !InStr(A_LoopFileAttrib,"L")
                && A_LoopFileFullPath != path
                names .= A_LoopFileName "`n"
        }
        if names != "" {
            for i,leaf in StrSplit(Sort(RTrim(names,"`n"),"R"),"`n")
                if i > 9
                    try FileDelete(journal.folder "\" leaf)
        }
    }
}

FlushJournal(*) {
    ; Short buffered writes. A failed write must never stop a run.
    if journal.pending = ""
        return 0
    previous := A_IsCritical
    Critical "On"
    try {
        if journal.path = "" || !FileExist(journal.path) || FileGetSize(journal.path) >= 1048576
            NewJournal()
        FileAppend(journal.pending,journal.path,"UTF-8")
        journal.pending := ""
        journal.failed := false
    } catch {
        journal.failed := true
        if StrLen(journal.pending) > 64000
            journal.pending := SubStr(journal.pending,-64000)
    } finally {
        Critical previous
    }
    return 0
}

OpenLogs(*) {
    FlushJournal()
    try {
        DirCreate(journal.folder)
        Run('explorer.exe "' journal.folder '"')
    } catch {
        MsgBox("Could not open the local Logs folder. Use Copy log instead.","Activity log")
    }
}

ExportLog(*) {
    global uiBusy
    if uiBusy || (running && !holdRun) {
        WriteLog("Pause or stop the run before exporting a log.")
        return
    }
    uiBusy := true
    try {
        FlushJournal()
        src := journal.path
        if journal.failed || src = "" || !FileExist(src)
            throw Error("No saved file available. Use Copy log instead.")
        desk.Opt("+OwnDialogs")
        dest := FileSelect("S",A_MyDocuments "\Atherls-report-" A_Now ".txt","Save current log","Text files (*.txt)")
        if dest = ""
            return
        if !RegExMatch(dest,"i)\.txt$")
            dest .= ".txt"
        SplitPath(dest,&leaf,&folder)
        if FileExist(dest) || InStr(leaf,":") || folder = journal.folder
            throw Error("Choose a new file outside the Logs folder.")
        FileCopy(src,dest,0)
        WriteLog("Log exported. Review the text before sharing.")
    } catch as err {
        MsgBox(CleanActivity(err.Message),"Activity log")
    } finally {
        uiBusy := false
    }
}

WriteLog(msg) {
    stamp := FormatTime(,"HH:mm:ss") "." A_MSec
    clean := CleanActivity(msg)
    line := stamp "   " clean
    context := IsObject(rotation) ? rotation.stage : (capturing ? "recording" : (running ? "task" : "panel"))
    if IsObject(gameView) && running
        context .= " " gameView.w "x" gameView.h
    startBuffer := journal.pending = ""
    journal.pending .= FormatTime(,"yyyy-MM-dd") " " stamp " [" context "] " clean "`r`n"
    if startBuffer || journal.failed
        SetTimer FlushJournal,-750
    if !running || holdRun || StrLen(journal.pending) >= 16384 || InStr(msg,"stopped") || InStr(msg,"Paused")
        FlushJournal()
    historyLines.Push(line)
    vista.dirty := true
    if historyLines.Length > 1500
        historyLines.RemoveAt(1)
    ; Keep the keyboard timer independent from rendering a long history.
    if !running || holdRun
        PaintLog()
}

ClearHistory(*) {
    historyLines.Length := 0
    PaintLog()
}

LogText() {
    body := ""
    for line in historyLines
        body .= (body = "" ? "" : "`r`n") line
    return body
}

CopyHistory(*) {
    if historyLines.Length
        A_Clipboard := LogText()
}

LatestLog(*) {
    hwnd := controls["history"].Hwnd
    ; EM_LINESCROLL works even while the panel is hidden or lacks focus.
    DllCall("user32\SendMessageW","Ptr",hwnd,"UInt",0xB6,"Ptr",0,"Ptr",1000000,"Ptr")
}

LogOptions(*) {
    options := Menu()
    options.Add("Open log folder",OpenLogs)
    options.Add("Export log",ExportLog)
    options.Add("Jump to latest",ShowLatest)
    options.Add("About the log",ExplainSetting.Bind("Process log"))
    options.Show()
}

ShowLatest(*) {
    if !vista.details
        ToggleDetails()
    LatestLog()
}

ToggleDetails(*) {
    vista.details := !vista.details
    controls["history"].Visible := false
    for ctl in vista.rows
        ctl.Visible := !vista.details
    controls["details"].Text := vista.details ? "Recent" : "Full log"
    controls["history"].Visible := vista.details
    PaintLog()
}

PaintLog() {
    vista.dirty := false
    controls["logSize"].Text := journal.failed ? "Disk error" : ""
    if !vista.details {
        loop 3 {
            row := (A_Index-1)*3+1
            line := historyLines.Has(Max(0,historyLines.Length-3)+A_Index) ? historyLines[Max(0,historyLines.Length-3)+A_Index] : ""
            vista.rows[row].Text := SubStr(line,1,8)
            message := Trim(SubStr(line,13))
            if InStr(message,"Between raids  |  ") = 1
                message := Trim(SubStr(message,InStr(message,"|")+1)) " selected"
            else if InStr(message,"Roblox    /    ") = 1 && (InStr(message,"Ready") || InStr(message,"Adaptive"))
                message := "Roblox connected"
            vista.rows[row+1].SetFont(A_Index=3 && !RegExMatch(message,"i)error|unable|failed|stopped|paused|could not|missing") ? "c87E5AC" : "cE9E8F1")
            vista.rows[row+1].Text := message
        }
        return
    }
    ; A live update should not drag the view back down while reading a failure.
    hwnd := controls["history"].Hwnd
    si := Buffer(28,0)
    NumPut("UInt",28,"UInt",7,si)
    keep := DllCall("user32\GetScrollInfo","Ptr",hwnd,"Int",1,"Ptr",si)
        && NumGet(si,16,"UInt") > 0 && NumGet(si,20,"Int")+NumGet(si,16,"UInt")+1 < NumGet(si,12,"Int")
    if keep
        first := DllCall("user32\SendMessageW","Ptr",hwnd,"UInt",0xCE,"Ptr",0,"Ptr",0,"Int")
    controls["history"].Value := LogText()
    controls["logSize"].Text := journal.failed ? "Disk error" : ""
    if keep {
        current := DllCall("user32\SendMessageW","Ptr",hwnd,"UInt",0xCE,"Ptr",0,"Ptr",0,"Int")
        DllCall("user32\SendMessageW","Ptr",hwnd,"UInt",0xB6,"Ptr",0,"Ptr",first-current)
    } else
        LatestLog()
}


ClosePreview(*) {
    global previewHandle, previewSource, previewSize
    if previewHandle
        try DllCall("dwmapi\DwmUnregisterThumbnail","Ptr",previewHandle)
    previewHandle := 0, previewSource := 0, previewSize := ""
}

ShowPreview(hwnd, w, h) {
    global previewHandle, previewSource, previewSize
    if selectedPage != "Dashboard"
        return
    if previewHandle && previewSource = hwnd && previewSize = (w "x" h) {
        controls["placeholder"].Visible := false
        return
    }
    ClosePreview()
    thumb := 0
    try {
        DllCall("dwmapi\DwmRegisterThumbnail","Ptr",desk.Hwnd,"Ptr",hwnd,"Ptr*",&thumb,"HRESULT")
        previewHandle := thumb
        prop := Buffer(48,0)
        areaW := UiPx(878)-UiPx(222), areaH := UiPx(511)-UiPx(142)
        ratio := Min(areaW/w,areaH/h)
        pw := Round(ratio*w), ph := Round(ratio*h)
        x := UiPx(222)+Floor((areaW-pw)/2), y := UiPx(142)+Floor((areaH-ph)/2)
        NumPut("UInt",29,"Int",x,"Int",y,"Int",x+pw,"Int",y+ph,prop)
        NumPut("UChar",255,prop,36)
        NumPut("Int",1,"Int",1,prop,40)
        DllCall("dwmapi\DwmUpdateThumbnailProperties","Ptr",thumb,"Ptr",prop,"HRESULT")
        previewSource := hwnd, previewSize := w "x" h
        controls["placeholder"].Visible := false
    } catch {
        ClosePreview()
        controls["placeholder"].Visible := selectedPage = "Dashboard"
    }
}

MinimizePanel() {
    global lastDetected,runNote
    SaveBoardBounds()
    vista.quiet := false
    lastDetected := "", runNote := "Starting"
    HideBoard()
    SyncPanel()
}

SyncPanel() {
    static previous := ""
    state := !running ? "STOPPED" : cancelled ? "STOPPING" : holdRun ? "PAUSED" : "RUNNING"
    if previous != state {
        previous := state
        for field in shortcuts.fields
            field.Enabled := !running
        controls["raidChoiceButton"].Enabled := !running
        controls["mapChoiceButton"].Enabled := !running
        controls["gapEdit"].Enabled := !running || holdRun
        controls["gapSave"].Enabled := !running || holdRun
        controls["testNote"].Text := running ? "Stop the current run to use Tests." : "The buttons below start real runs."
        for item in controls["checks"]
            item.Enabled := !running
        badge := controls["runBadge"]
        fg := state = "RUNNING" ? "91DBB4" : state = "PAUSED" ? "FFD68E" : "FFC0CC"
        bg := state = "RUNNING" ? "22362F" : state = "PAUSED" ? "423422" : "3A2531"
        SurfaceStyle(badge,bg,fg)
        badge.Text := state
        badge.Redraw()
        SetActionArea()
        if state = "PAUSED" {
            PaintLog()
            RefreshSettings()
        }
    }
    ShowFinishAction()
    detail := running ? SubStr(runNote,1,72) : "Control panel"
    caption := state "  |  Atherls Macro " buildLabel "  |  " detail
    if desk.Title != caption {
        desk.Title := caption
        A_IconTip := SubStr(caption,1,120)
    }
    if running {
        BoardPut("state",detail)
        BoardPut("session",PanelSummary())
        if vista.parked && selectedPage = "Dashboard"
            BoardPut("nowMode",LiveMode())
    }
}

PanelRunAction(first) {
    global holdRun, rescan
    if !first {
        RouteStop()
        return
    }
    if !IsObject(rotation) || cancelled
        return
    if !holdRun {
        SetSessionPause(true), rescan := true
        Status("Paused from the control panel")
        return
    }
    target := "ahk_id " gameWindow
    if rotation.stage = "rejoin" {
        player := WinExist("ahk_exe RobloxPlayerBeta.exe")
        if !player || rotation.recovery.exclude.Has(player) {
            WriteLog("Join the Anime Dimensions lobby, then click Resume.")
            return
        }
        target := "ahk_id " player
    }
    if !WinExist(target)
        return
    if !ApplyInterval(false)
        return
    if !vista.mirror || !vista.parked
        HideBoard()
    else if selectedPage != "Dashboard"
        SelectPage("Dashboard")
    if WinGetMinMax(target) = -1
        WinRestore(target)
    WinActivate(target)
    if !WinWaitActive(target,,2) {
        desk.Restore()
        Status("Paused  |  Make sure Roblox is open, then click Resume.")
        return
    }
    if !running || cancelled || !IsObject(rotation)
        return
    rescan := true, SetSessionPause(false)
    Status("Resuming  |  rechecking time and game")
    if !vista.parked
        ParkBoard()
}


; Put the dashboard on an unused work area only. No movement or resizing
; of Roblox. Losing a monitor falls back to the usual minimized layout.
SaveBoardBounds() {
    if vista.parked || WinGetMinMax("ahk_id " desk.Hwnd) = -1
        return
    WinGetPos(&x,&y,&w,&h,"ahk_id " desk.Hwnd)
    vista.home := {x:x,y:y,w:w,h:h}
}

BoardBlocksFocus() {
    return WinGetMinMax("ahk_id " desk.Hwnd) != -1 && (!vista.parked || WinActive("ahk_id " desk.Hwnd))
}

BoardMouseActivate(wp,lp,msg,hwnd) {
    ; Let the user press Pause or Stop without a competing focus-loss event.
    if vista.parked && running && !holdRun && wp = desk.Hwnd && (lp & 0xFFFF) = 1
        return 3
}

PauseForNavigation() {
    global holdRun,rescan
    if vista.parked && running && !cancelled && !holdRun && IsObject(rotation) {
        SetSessionPause(true), rescan := true
        Status("Paused  |  Reviewing the control panel")
    }
}

HideBoard(*) {
    vista.parked := false
    ClosePreview()
    desk.Minimize()
}

BoardScreen() {
    if !gameWindow || !IsObject(vista.home) || MonitorGetCount() < 2
        return 0
    gp := "ahk_id " gameWindow
    if !WinExist(gp) || WinGetMinMax(gp) = -1
        return 0
    WinGetClientPos(&gx,&gy,&gw,&gh,gp)
    sz := vista.home
    loop MonitorGetCount() {
        MonitorGetWorkArea(A_Index,&l,&t,&r,&b)
        if (gx < r && gx+gw > l && gy < b && gy+gh > t) || sz.w > r-l || sz.h > b-t
            continue
        return {l:l,t:t,r:r,b:b,x:l+(r-l-sz.w)//2,y:t+(b-t-sz.h)//2}
    }
    return 0
}

BoardIsSafe() {
    if !vista.parked
        return false
    try {
        target := "ahk_id " desk.Hwnd
        if MonitorGetCount() < 2 || WinGetMinMax(target) = -1
            return false
        WinGetPos(&x,&y,&w,&h,target)
        fits := false
        loop MonitorGetCount() {
            MonitorGetWorkArea(A_Index,&l,&t,&r,&b)
            if x >= l && y >= t && x+w <= r && y+h <= b {
                fits := true
                break
            }
        }
        if !fits
            return false
        gp := "ahk_id " gameWindow
        if !gameWindow || !WinExist(gp) || WinGetMinMax(gp) = -1
            return true
        WinGetClientPos(&gx,&gy,&gw,&gh,gp)
        return x+w <= gx || x >= gx+gw || y+h <= gy || y >= gy+gh
    }
    return false
}

ParkBoard() {
    if !vista.mirror || !IsObject(rotation) || !rotation.hourly || cancelled || holdRun
        return
    try {
        slot := BoardScreen()
        if !IsObject(slot) {
            WriteLog("No free display fits the dashboard. Using minimized view.")
            return
        }
        if selectedPage != "Dashboard"
            SelectPage("Dashboard")
        vista.parked := true
        ; SW_SHOWNOACTIVATE followed by SWP_NOACTIVATE | SWP_NOSIZE.
        DllCall("user32\ShowWindow","Ptr",desk.Hwnd,"Int",4)
        if !DllCall("user32\SetWindowPos","Ptr",desk.Hwnd,"Ptr",0,"Int",slot.x,"Int",slot.y,"Int",0,"Int",0,"UInt",0x11)
            throw Error("Could not move the panel.")
        if !BoardIsSafe()
            throw Error("Dashboard did not fit.")
        WriteLog("Live dashboard on the second monitor.")
        PaintLog()
        RefreshDesk()
    } catch {
        HideBoard()
        WriteLog("Could not show the dashboard there. Using minimized view.")
    }
}

ReturnBoard() {
    parked := vista.parked
    vista.parked := false
    HideStatus()
    if parked && IsObject(vista.home) {
        h := vista.home
        try {
            loop MonitorGetCount() {
                MonitorGetWorkArea(A_Index,&l,&t,&r,&b)
                if h.x+h.w//2 >= l && h.x+h.w//2 < r && h.y+h.h//2 >= t && h.y+h.h//2 < b {
                    WinMove(h.x,h.y,,,"ahk_id " desk.Hwnd)
                    break
                }
            }
        }
    }
}

; One click-through, non-activating status strip on the Roblox monitor.
; It remains inside x=12..251, away from the result crops at both sizes.
StatusCell(key,x,y,w,h,value,size,color,bold:=false,right:=false) {
    obj := vista.hud
    obj.SetFont("s" Max(7,Round(size*96/A_ScreenDPI)) " w" (bold ? 600 : 400) " c" color,"Segoe UI")
    opt := "x" x " y" y " w" w " h" h " +0x4280 Background191A23" (right ? " Right" : "")
    vista.fields[key] := obj.AddText(opt,value)
}

MakeStatus() {
    hud := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08080020")
    vista.hud := hud
    hud.BackColor := "191A23"
    hud.AddText("x0 y0 w4 h150 BackgroundFF95BE","")
    StatusCell("name",15,7,112,20,"Atherls Macro",10,"FFA5BA",true)
    StatusCell("live",128,7,99,20,"RUNNING",9,"8AE7C3",true,true)
    StatusCell("mode",15,29,212,25,"Starting",12,"F5F5FA",true)
    StatusCell("detail",15,54,211,19,"",9,"BFC2D5")
    hud.AddText("x15 y79 w211 h1 Background393B49","")
    StatusCell("time",15,84,113,20,"",10,"F5F5FB",true)
    StatusCell("runs",130,84,96,20,"",10,"D9DAE6",false,true)
    StatusCell("hour",15,105,103,19,"Hourly raid",9,"C4C7D9")
    StatusCell("raid",121,105,105,19,"",9,"FFB3C6",true,true)
    StatusCell("timer",15,125,103,19,"Speed Raid",9,"C4C7D9")
    StatusCell("speed",121,125,105,19,"",9,"C9BEFF",true,true)
    region := DllCall("gdi32\CreateRoundRectRgn","Int",0,"Int",0,"Int",241,"Int",151,"Int",18,"Int",18,"Ptr")
    if region && !DllCall("user32\SetWindowRgn","Ptr",hud.Hwnd,"Ptr",region,"Int",0)
        DllCall("gdi32\DeleteObject","Ptr",region)
    ; The window is hidden at initialization. Work directly with its handle.
    if !DllCall("user32\SetLayeredWindowAttributes","Ptr",hud.Hwnd,"UInt",0,"UChar",239,"UInt",2)
        throw Error("Windows could not draw the status overlay.")
}

HudPut(key,value) {
    ctl := vista.fields[key]
    if !(ctl.Text == String(value))
        ctl.Text := value
}

HideStatus() {
    if vista.drawn && IsObject(vista.hud)
        try vista.hud.Hide()
    vista.drawn := false
}

DrawStatus(tick) {
    if IsObject(recCard) || !running || cancelled || !vista.overlay || vista.quiet || !gameWindow || !WinActive("ahk_id " gameWindow) {
        HideStatus()
        return
    }
    try {
        WinGetClientPos(&x,&y,&w,&h,"ahk_id " gameWindow)
        if !SupportedSize(w,h) {
            HideStatus()
            return
        }
        if !IsObject(vista.hud)
            MakeStatus()
        ; Use just the title and current activity on smaller clients.
        height := Min(w,h*16/9) < 1820 ? 78 : 150
        ; Keep the status panel above the navigation artwork where possible.
        navigating := IsObject(rotation) && (rotation.stage = "lobby" || rotation.stage = "setup"
            || rotation.stage = "loadout" || (rotation.stage = "dim" && rotation.dim.phase = "menu"))
        if navigating {
            height := h >= 680 ? 78 : 54
            x += 8, y += 4
        } else
            x += 12, y += (vista.position = 1 ? Min(114,h//7) : (vista.position = 2 ? (h-height)//2 : h-height-16))
        state := holdRun ? "PAUSED" : capturing ? "REC" : "RUNNING"
        if state != vista.hudState {
            vista.fields["live"].SetFont("c" (holdRun ? "FFD388" : (capturing ? "FF849D" : "8AE7C3")))
            HudPut("live",state)
            vista.hudState := state
        }
        detail := runNote
        if holdRun
            detail := "Resume from the panel"
        else if capturing && vista.recStart
            detail := "Recording   " RouteTime(RouteClock()-vista.recStart)
        else if IsObject(rotation) && rotation.finishing && rotation.resets < 3 && !rotation.part
            detail := "Reset " (rotation.resets+1) " of 3 in " Max(0,Ceil((rotation.nextKey-RouteClock())/1000)) "s"
        else if InStr(detail,"  |  ")
            detail := StrSplit(detail,"  |  ")[1]
        HudPut("mode",capturing ? dungeonName " Dimension" : LiveMode())
        HudPut("detail",detail)
        HudPut("time",tick.time)
        HudPut("runs",counts.runs (counts.runs = 1 ? " run" : " runs"))
        HudPut("raid",tick.raid)
        HudPut("speed",tick.speed)
        if !vista.drawn || x != vista.hudX || y != vista.hudY || !vista.HasOwnProp("hudHeight") || height != vista.hudHeight {
            vista.hud.Show("NA x" x " y" y " w240 h" height)
            vista.hudHeight := height
            vista.drawn := true, vista.hudX := x, vista.hudY := y
        }
    } catch {
        HideStatus()
        vista.quiet := true
        vista.hud := 0, vista.fields := Map(), vista.hudState := ""
        WriteLog("The overlay is unavailable. The run can continue without it.")
    }
}

RefreshDesk(*) {
    global detectedWindow,lastDetected
    SyncPanel()
    tick := BoardSchedule()
    DrawStatus(tick)
    if vista.parked && !BoardIsSafe() {
        HideBoard()
        WriteLog("Dashboard minimized. Checking for a clear game area.")
    }
    if selectedPage = "Speed Raid"
        BoardPut("speedTimer",SpTimerText())
    if selectedPage = "Modes"
        BoardPut("dailyHint",DailyHint())
    if selectedPage = "Display"
        BoardPut("screenCount",MonitorGetCount() = 1 ? "One screen detected" : MonitorGetCount() " screens detected")
    if WinGetMinMax("ahk_id " desk.Hwnd) = -1 {
        ClosePreview()
        return
    }
    if vista.dirty
        PaintLog()
    BoardPut("session",PanelSummary())
    BoardPut("clock",FormatTime(,"HH:mm:ss") "     /     " (inInfinite ? "Infinite" : filler) " cutoff   :" (inInfinite ? infiniteMinute : cutoff))
    UpdateOverview(tick)
    if running && selectedPage != "Dashboard"
        return
    hwnd := running ? gameWindow : WinExist("ahk_exe RobloxPlayerBeta.exe")
    detectedWindow := hwnd
    note := "Roblox not detected", hint := "Open Roblox to connect"
    if hwnd {
        try {
            WinGetClientPos(,,&w,&h,"ahk_id " hwnd)
            if WinGetMinMax("ahk_id " hwnd) = -1 || w <= 0 || h <= 0 {
                note := "Roblox minimized", hint := "Restore Roblox to see the preview"
            } else {
                note := "Roblox    /    " w " x " h "    /    " (SupportedSize(w,h) ? (w = 1920 && h = 1080 ? "Ready" : "Adaptive") : "Use 960x540 or larger")
                hint := ""
                if selectedPage = "Dashboard" {
                    ShowPreview(hwnd,w,h)
                    BoardPut("feed",previewHandle ? "Live    /    " w " x " h : "Preview unavailable")
                }
            }
        } catch {
            hint := "Waiting for the Roblox window"
        }
    }
    if hint != "" {
        ClosePreview()
        if selectedPage = "Dashboard" {
            BoardPut("feed",hint)
            controls["placeholder"].Visible := true
        }
    }
    if !running && lastDetected != note {
        lastDetected := note
        connected := hint = "" && SupportedSize(w,h)
        controls["state"].SetFont(connected ? "c83ECB1" : "cCBCBD9")
        BoardPut("state",connected ? "Roblox connected" : note)
        WriteLog(note)
    }
}

SupportedSize(w,h) => w >= 960 && h >= 540

StartFromPanel(hourly, *) {
    if running || uiBusy
        return
    if !WinExist("ahk_exe RobloxPlayerBeta.exe") {
        WriteLog("Open Roblox and enter Anime Dimensions first.")
        return
    }
    RunLoop(hourly, true)
}

RestoreDesk() {
    ReturnBoard()
    RefreshSettings()
    desk.Restore()
    RefreshDesk()
    PaintLog()
}


LoadFillerSettings() {
    global filler, dungeonName, routeSlot, useHard, friendsOnly, cutoff
    global infiniteMinute, dimensionMinute
    try {
        choice := IniRead(settingsFile,"Rotation","Filler","Infinite")
        if choice = "Dimensions"
            filler := "Dimensions"
        legacy := IniRead(settingsFile,"Rotation","Cutoff","55")
        inf := IniRead(settingsFile,"Rotation","InfiniteCutoff",legacy)
        dim := IniRead(settingsFile,"Rotation","DimensionsCutoff",legacy)
        infiniteMinute := inf = "59" ? 59 : 57
        dimensionMinute := dim = "59" ? 59 : (dim = "57" ? 57 : 55)
        cutoff := filler = "Dimensions" ? dimensionMinute : infiniteMinute
        name := IniRead(settingsFile,"Dimensions","Map","Death")
        for entry in dungeonNames {
            if name = entry
                dungeonName := entry
        }
        n := IniRead(settingsFile,"Dimensions","Slot","1")
        if RegExMatch(n,"^[123]$")
            routeSlot := Integer(n)
        useHard := IniRead(settingsFile,"Dimensions","Hardcore","1") = "1"
        friendsOnly := IniRead(settingsFile,"Dimensions","FriendsOnly","0") = "1"
    }
}

SaveFillerSettings() {
    try {
        DirCreate(settingsDir)
        IniWrite(filler,settingsFile,"Rotation","Filler")
        IniWrite(infiniteMinute,settingsFile,"Rotation","InfiniteCutoff")
        IniWrite(dimensionMinute,settingsFile,"Rotation","DimensionsCutoff")
        IniWrite(cutoff,settingsFile,"Rotation","Cutoff")
        IniWrite(dungeonName,settingsFile,"Dimensions","Map")
        IniWrite(dimDifficulty,settingsFile,"DimensionDifficulty",dungeonName)
        IniWrite(routeSlot,settingsFile,"Dimensions","Slot")
        IniWrite(useHard ? 1 : 0,settingsFile,"Dimensions","Hardcore")
        IniWrite(friendsOnly ? 1 : 0,settingsFile,"Dimensions","FriendsOnly")
    } catch {
        WriteLog("Mode changed for this session only.")
    }
}

ChooseFiller(mode,*) {
    global filler, cutoff
    if running || uiBusy {
        WriteLog("Stop the run before changing modes.")
        return
    }
    if mode = "Dimensions"
        controls["gapEdit"].Value := resetGap//1000
    filler := mode
    cutoff := filler = "Dimensions" ? dimensionMinute : infiniteMinute
    SetActionArea()
    SaveFillerSettings()
    RefreshSettings()
    WriteLog("Between raids  |  " mode)
}

DimIndex() {
    for i, name in dungeonNames {
        if name = dungeonName
            return i
    }
    return 13
}

ShowFiller() {
    maps := filler = "Dimensions"
    for name in ["Infinite","Dimensions"] {
        item := controls["fill" name]
        active := filler = name
        SurfaceStyle(item,(active ? "FF95BE" : "2B2D39"),(active ? "2B151D" : "F2F2F5"))
        item.Redraw()
    }
    controls["betweenHeading"].Text := maps ? "Dimension settings" : "Infinite settings"
    controls["fillerTitle"].Text := maps ? "Stop starting runs at" : "Finish Infinite at"
    controls["pickupHint"].Text := (60-Integer(cutoff)) " min before the next raid."
    controls["dimHint"].Text := raidLink = "Off" ? "Leave after rewards." : "Rejoin after rewards at cutoff."
    controls["fillerDetail"].Text := maps ? RouteTitle() : "Seconds between resets"
    controls["fillerHelp"].Text := maps ? (FileExist(RouteFile()) ? "Recording ready." : "Record a run in Dimensions first.") : "Already in Infinite? Press Start."
    controls["raidMain"].Text := "Raid loadout      " PresetTitle("Raid")
    controls["fillerMain"].Text := filler " loadout      " PresetTitle(filler)
    for key in ["gapEdit","gapSave","pickupHint"]
        controls[key].Visible := !maps && selectedPage = "Modes"
    for key in ["editRoute","dimHint"]
        controls[key].Visible := maps && selectedPage = "Modes"
    controls["speedMode"].Text := "Speed Raid        " (speedEnabled ? "On" : "Off")
    SurfaceStyle(controls["speedMode"],"2B2D39",speedEnabled ? "86E8B4" : "DDDDE8")
}


BuildDungeonPages() {
    p := "Dimensions"
    Pane(p,222,"01","Map and party")
    PgText(p,222,162,"Dimension",true)
    desk.SetFont("s" UiPt(12) " w500","Segoe UI")
    controls["DimensionsPick"] := desk.AddDropDownList("Hidden x0 y0 w1 Choose" DimIndex(),dungeonList)
    controls["mapChoiceButton"] := PgButton(p,222,201,348,dungeonList[DimIndex()] "     ▾",PickGameOption.Bind(false))
    PgText(p,222,249,"Difficulty",true,309)
    HelpButton(p,541,250,"Difficulty")
    for i in [1,2,3] {
        controls["difficulty" i] := PgButton(p,222+(i-1)*118,289,112,"",ChooseDifficulty.Bind(i))
        controls["difficulty" i].Visible := false
    }
    controls["diffNote"] := PgText(p,222,342,"")
    ModeSwitch(p,222,385,"hard","Hardcore",ToggleDungeon.Bind("hard"))
    ModeSwitch(p,222,443,"friends","Friends only",ToggleDungeon.Bind("friends"))
    controls["dimMain"] := PgButton(p,222,501,348,"",SelectPage.Bind("Loadouts"))

    Pane(p,618,"02","Recording slots")
    controls["routeName"] := PgText(p,618,162,"",true)
    for i in [1,2,3]
        controls["DimensionsSlot" i] := PgButton(p,618+(i-1)*118,208,112,"Slot " i,ChooseRoute.Bind(i))
    controls["DimensionsInfo"] := PgText(p,618,268,"")
    PgText(p,618,318,"Do not move the mouse or right-click.")
    PgButton(p,618,370,149,"Import .adr",ShareRecording.Bind("import"))
    controls["shareOut"] := PgButton(p,776,370,150,"Export .adr",ShareRecording.Bind("export"))
    HelpButton(p,937,379,"Share recordings")
    controls["importRoute"] := PgButton(p,618,428,348,"Use my previous recording",ImportOldRoute)
    controls["recNote"] := PgText(p,618,434,"Share the exported file with friends.")
    controls["setDimFiller"] := PgButton(p,618,489,348,"",ChooseFiller.Bind("Dimensions"))

    Pane(p,1014,"03","Record a run")
    PgText(p,1014,162,"From the main lobby",true)
    PgButton(p,1014,208,348,"Join and record",DungeonTask.Bind("joinRec",true),true)
    PgText(p,1014,265,"Wait for REC, then play the fight.")
    PgText(p,1014,297,"Press Stop to save early.")
    PgText(p,1014,329,"Rewards save your run automatically.")
    PgText(p,1014,385,"Already inside this Dimension?",true)
    PgButton(p,1014,428,169,"Record here",DungeonTask.Bind("rec",true))
    PgButton(p,1193,428,169,"Replay once",DungeonTask.Bind("play",true))
    PgText(p,1014,495,"Keep mouse still. Do not right-click.")
}

DimPaintChoices() {
    choices := DimChoices(DimIndex())
    for i in [1,2,3] {
        btn := controls["difficulty" i]
        if i > choices.Length || selectedPage != "Dimensions" {
            btn.Visible := false
            continue
        }
        active := dimDifficulty = choices[i]
        w := Floor(354/choices.Length)-6
        x := 222+(i-1)*(w+6)
        btn.Move(UiPx(x), UiPx(289), UiPx(w), UiPx(46))
        RoundControl(btn)
        btn.Text := choices[i]
        SurfaceStyle(btn,(active ? "FF95BE" : "2B2D39"),(active ? "2B151D" : "F2F2F5"))
        btn.Visible := true
        btn.Redraw()
    }
    controls["diffNote"].Text := choices.Length = 3 ? "Easy, Hard, Nightmare from top to bottom."
        : (choices.Length = 2 ? "Easy or Nightmare on this map." : "Nightmare is the only difficulty.")
    controls["setDimFiller"].Text := filler = "Dimensions" ? "Selected for the hourly loop" : "Use Dimensions in the hourly loop"
    canImport := DimIndex() <= 8 && FileExist(OldRouteFile()) && !FileExist(RouteFile())
    controls["importRoute"].Visible := selectedPage = "Dimensions" && canImport
    controls["recNote"].Visible := selectedPage = "Dimensions" && !canImport
}

; Earlier releases did not store difficulty. Keep the original and let
; the user assign it to a difficulty explicitly. Single-option maps still
; use the old file name so that their existing recordings work immediately.
OldRouteFile() => routeDir "\" dungeonName "-" routeSlot ".adr"

ImportOldRoute(*) {
    if running || uiBusy || DimIndex() > 8 || FileExist(RouteFile())
        return
    try {
        LoadRoute(OldRouteFile())
        FileCopy(OldRouteFile(),RouteFile(),0)
        UpdateRouteInfo()
        RefreshSettings()
        WriteLog("Copied the earlier recording to " RouteTitle() ". Click Replay once to test it in battle.")
    } catch as err {
        WriteLog("Could not import the old route. " err.Message)
    }
}

PickGameOption(raid,*) {
    if running || uiBusy
        return
    choices := raid ? raidNames : dungeonList
    current := raid ? raidChoice : DimIndex()
    list := Menu()
    for i,name in choices
        list.Add(name,ApplyGameChoice.Bind(raid,i))
    list.Check(current "&")
    btn := controls[raid ? "raidChoiceButton" : "mapChoiceButton"]
    btn.GetPos(&x,&y,,&h)
    CoordMode "Menu","Client"
    list.Show(x,y+h)
}

ApplyGameChoice(raid,i,*) {
    if running || uiBusy
        return
    choice := controls[raid ? "raidPick" : "DimensionsPick"]
    choice.Choose(i)
    if raid
        ChooseHourlyRaid(choice)
    else
        ChooseDungeon(choice)
    RefreshSettings()
}

ChooseHourlyRaid(ctrl, *) {
    global raidChoice
    n := ctrl.Value
    if running || uiBusy || n < 1 || n > raidNames.Length {
        ctrl.Choose(raidChoice)
        return
    }
    try {
        DirCreate(settingsDir)
        IniWrite(raidNames[n],settingsFile,"Raid","HourlyTarget")
    } catch {
        ctrl.Choose(raidChoice)
        WriteLog("Could not save the hourly raid. Check the settings folder.")
        return
    }
    raidChoice := n
    if IsObject(gameView)
        gameView.frames.Clear()
    WriteLog("Hourly raid  |  " raidNames[n])
}

ChooseDungeon(ctrl, *) {
    global dungeonName, dimDifficulty
    if running || uiBusy || !ctrl.Value {
        ctrl.Choose(DimIndex())
        return
    }
    dungeonName := dungeonNames[ctrl.Value]
    dimDifficulty := DimReadDifficulty()
    SaveFillerSettings()
    UpdateRouteInfo()
    RefreshSettings()
    WriteLog("Selected " RouteTitle() ".")
}

ChooseRoute(n, *) {
    global routeSlot
    if running || uiBusy
        return
    routeSlot := n
    SaveFillerSettings()
    UpdateRouteInfo()
    RefreshSettings()
}

ToggleDungeon(which, *) {
    global useHard, friendsOnly
    if running || uiBusy
        return
    switch which {
        case "hard":
            if dungeonName = "Christmas"
                return
            useHard := !useHard
        case "friends": friendsOnly := !friendsOnly
    }
    SaveFillerSettings()
    UpdateRouteInfo()
}

OpenRouteFolder(*) {
    try {
        DirCreate(routeDir)
        Run('explorer.exe "' routeDir '"')
    } catch as err {
        WriteLog(err.Message)
    }
}

UpdateRouteInfo() {
    note := "Empty slot   /   Ready to record"
    if FileExist(RouteFile()) {
        try {
            if FileGetSize(RouteFile()) > 5000000
                throw Error("Invalid route size.")
            stream := FileOpen(RouteFile(),"r","UTF-8")
            header := stream.ReadLine()
            stream.Close()
            note := RegExMatch(header,"^AD[23] [A-Za-z]+ (?:[A-Za-z]+ )?([0-9]{1,7}) ([0-9]{1,6})",&m)
                ? "Saved   /   " RouteTime(Integer(m[1])) "   /   " m[2] " events" : "Invalid route"
        } catch {
            note := "Could not read this route"
        }
    }
    controls["testRoute"].Text := FileExist(RouteFile()) ? RouteTitle() : "Choose a saved recording first."
    if selectedPage != "Dimensions"
        return
    controls["mapChoiceButton"].Text := dungeonList[DimIndex()] "     ▾"
    controls["routeName"].Text := RouteTitle()
    controls["DimensionsInfo"].Text := note
    controls["shareOut"].Enabled := !!FileExist(RouteFile())
    for i in [1,2,3] {
        item := controls["DimensionsSlot" i]
        SurfaceStyle(item,(routeSlot = i ? "FF95BE" : "2B2D39"),(routeSlot = i ? "2B151D" : "F2F2F5"))
        item.Redraw()
    }
    DimPaintChoices()

    controls["hard"].Enabled := dungeonName != "Christmas"
    SwitchState("hard",useHard && dungeonName != "Christmas")
    if dungeonName = "Christmas"
        controls["hard"].Text := "Off"
    SwitchState("friends",friendsOnly)
}

CanFinishFromPanel() {
    return running && !cancelled && inInfinite && IsObject(rotation) && rotation.stage = "battle"
        && !rotation.raid && !rotation.finishing && !finishNow
}

ShowFinishAction() {
    available := CanFinishFromPanel()
    controls["hint"].Visible := !available
    controls["finishInf"].Visible := available
    if available
        controls["finishInf"].Text := holdRun ? "Resume and finish Infinite" : "Finish Infinite  /  " ShortcutLabel(5)
}

FinishFromPanel(*) {
    global holdRun, rescan
    if !CanFinishFromPanel()
        return
    ; The control panel can gain focus just before the normal auto-pause.
    SetSessionPause(true), rescan := true
    PanelRunAction(true)
    if CanFinishFromPanel() && !holdRun && WinActive("ahk_id " gameWindow) {
        FinishEarly()
        Status("Finishing Infinite  |  starting timed resets")
    }
}

SetActionArea() {
    ShowFinishAction()
    if running {
        controls["primary"].Text := !IsObject(rotation) ? (capturing ? "Recording" : "In progress") : (holdRun ? "Resume  /  " ShortcutLabel(3) : "Pause  /  " ShortcutLabel(3))
        controls["primary"].Enabled := IsObject(rotation) && !cancelled
        controls["secondary"].Text := capturing ? "Save recording  /  " ShortcutLabel(2) : (IsObject(rotation) ? "Stop run  /  " ShortcutLabel(2) : "Stop  /  " ShortcutLabel(2))
        controls["hint"].Text := holdRun ? "Resume returns you to Roblox." : (vista.parked ? "Pause to edit your settings." : "Keep Roblox in front while playing.")
        return
    }
    controls["primary"].Enabled := true
    switch selectedPage {
        case "Dashboard":
            top :=  "Start macro      " ShortcutLabel(1), bottom := "Display settings", hint := "Keep Roblox open while playing."
        case "Dimensions":
            top := "Join only", bottom := "Join and replay once", hint := "Start in the main lobby."
        case "Tests":
            top := "Open Modes", bottom := "Open guide", hint := "Each test runs once."
        case "Modes":
            top :=  "Start macro      " ShortcutLabel(1), bottom := filler = "Dimensions" ? "Run a Dimension once" : "Run Infinite once"
            hint := "Runs until you press Stop."
        default:
            top :=  "Start macro      " ShortcutLabel(1), bottom := "Open tests", hint := "Keep Roblox open while playing."
    }
    controls["primary"].Text := top
    controls["secondary"].Text := bottom
    controls["hint"].Text := hint
}

PageAction(first, *) {
    if running {
        PanelRunAction(first)
        return
    }
    if uiBusy
        return
    switch selectedPage {
        case "Dashboard":
            if first
                SetTimer StartFromPanel.Bind(true), -1
            else
                SelectPage("Display")
        case "Dimensions":
            DungeonTask(first ? "join" : "joinPlay")
        case "Tests":
            SelectPage(first ? "Modes" : "Guide")
        case "Modes":
            if !first && filler = "Dimensions"
                DungeonTask("joinPlay")
            else
                SetTimer StartFromPanel.Bind(first), -1
        default:
            if first
                SetTimer StartFromPanel.Bind(true), -1
            else
                SelectPage("Tests")
    }
}


; Local routes store movement, attacks, left clicks, aim points and timing.
; Input notifications are enabled only during active recording.
RouteFile() => DimIndex() > 8 ? OldRouteFile() : routeDir "\" dungeonName "-" dimDifficulty "-" routeSlot ".adr"
RouteClock() => DllCall("kernel32\GetTickCount64","Int64")
RouteTime(ms) => Format("{:02}:{:02}",ms//60000,Mod(ms//1000,60))
RouteTitle() => dungeonName "  /  " dimDifficulty "  /  Slot " routeSlot

RouteStop() {
    global finishRoute
    if capturing
        finishRoute := true
    else
        StopLoop()
}

; Local slots keep the original AD2 format. Portable AD3 adds the difficulty.
; Only a validated map, difficulty, duration and numeric events are written.
WriteRecording(path,events,elapsed,gameMap,level := "") {
    stream := FileOpen(path,"w","UTF-8-RAW")
    try {
        prefix := level = "" ? "AD2 " gameMap : "AD3 " gameMap " " level
        stream.Write(prefix " " elapsed " " events.Length "`n")
        for e in events
            stream.Write(e[1] " " e[2] " " e[3] " " e[4] "`n")
    } finally {
        stream.Close()
    }
}

SaveRoute(events, elapsed) {
    if !events.Length
        throw Error("No actions recorded. Your slot is unchanged.")
    DirCreate(routeDir)
    path := RouteFile()
    temp := path ".tmp"
    try {
        WriteRecording(temp,events,elapsed,dungeonName)
        LoadRoute(temp)
        if FileExist(path)
            FileCopy(path,path ".bak",1)
        FileMove(temp,path,1)
    } finally {
        if FileExist(temp)
            try FileDelete(temp)
    }
    WriteLog("Saved " RouteTitle() "   /   " RouteTime(elapsed) "   /   " events.Length " events")
}

LoadRoute(path,portable := false) {
    if !FileExist(path)
        throw Error("Record a run for " RouteTitle() " first.")
    if FileGetSize(path) > 5000000
        throw Error("Recording exceeds the 5 MB limit.")
    bytes := FileRead(path,"RAW M5000001")
    if !bytes.Size || bytes.Size > 5000000
        throw Error("Empty or oversized recording.")
    raw := StrGet(bytes.Ptr,bytes.Size,"UTF-8")
    if StrLen(raw) != bytes.Size || RegExMatch(raw,"[^A-Za-z0-9 `r`n-]")
        throw Error("Only plain recording data can be imported.")
    lines := StrSplit(Trim(StrReplace(raw,"`r`n","`n"),"`n"),"`n",,150002)
    if !lines.Length || lines.Length < 2 || lines.Length > 150001
        throw Error("Invalid number of recorded actions.")
    level := ""
    if RegExMatch(lines[1],"^AD3 ([A-Za-z]+) (Easy|Hard|Nightmare) ([0-9]{1,7}) ([0-9]{1,6})$",&h) {
        gameMap := h[1], level := h[2], duration := Integer(h[3]), total := Integer(h[4])
    } else if RegExMatch(lines[1],"^AD2 ([A-Za-z]+) ([0-9]{1,7}) ([0-9]{1,6})$",&h) {
        gameMap := h[1], duration := Integer(h[2]), total := Integer(h[3])
    } else
        throw Error("Choose an Atherls recording. This file has an invalid header.")
    idx := 0
    for i,name in dungeonNames {
        if gameMap == name {
            idx := i
            break
        }
    }
    if !idx
        throw Error("This recording uses an unknown map.")
    if level != "" {
        offered := false
        for option in DimChoices(idx) {
            if option = level
                offered := true
        }
        if !offered
            throw Error("The recorded difficulty is unavailable for this map.")
    }
    if !portable && (gameMap != dungeonName || (level != "" && level != dimDifficulty))
        throw Error("Wrong map or difficulty. Use Import in Dimensions.")
    if duration > 1200000 || lines.Length-1 != total
        throw Error("Recording is incomplete or longer than 20 minutes.")

    events := [], down := Map(), last := 0
    loop lines.Length-1 {
        if !RegExMatch(lines[A_Index+1],"^([0-9]{1,7}) ([0-9]{1,2}) (-?[0-9]{1,5}) (-?[0-9]{1,5})$",&m)
            throw Error("Invalid input record.")
        t := Integer(m[1]), id := Integer(m[2]), u := Integer(m[3]), z := Integer(m[4])
        if t < last || t > duration || id > gameKeys.Length+1
            throw Error("Invalid route timing or button.")
        if id = gameKeys.Length+1 {
            if u < 1 || u > 5759 || z < 1 || z > 3239
                throw Error("Aim point outside Roblox.")
        } else if !id {
            if !down.Get(1,false) || Abs(u)>16000 || Abs(z)>16000
                throw Error("Invalid legacy input.")
        } else {
            if (u != 1 && u != 0) || z || down.Get(id,false) = u
                throw Error("Invalid button transition.")
            down[id] := u
        }
        ; Validate legacy records above before dropping relative motion (0),
        ; the right button (1) and the aim point paired with its press.
        ; Retain the original absolute times for every other game action.
        last := t
        if id = 1 && u && events.Length && events[-1][1] = t && events[-1][2] = gameKeys.Length+1
            events.Pop()
        if id >= 2
            events.Push([t,id,u,z])
    }
    if !events.Length
        throw Error("No playable actions. Record the fight again with a fixed view.")
    if events.Length < total
        WriteLog("Dimensions  |  Skipped old camera inputs. Re-record if the route needs turns.")
    return {events:events, duration:duration, gameMap:gameMap, level:level, idx:idx}
}

; File dialogs never start playback. Import validates in memory, then rewrites
; only the allowed fields into the user's chosen slot, with a local backup.
ShareRecording(action,*) {
    global uiBusy, dungeonName, dimDifficulty
    if running || uiBusy {
        WriteLog("Stop the current run before sharing recordings.")
        return
    }
    uiBusy := true
    try {
        desk.Opt("+OwnDialogs")
        if action = "export" {
            route := LoadRoute(RouteFile())
            suggested := A_MyDocuments "\Atherls-" dungeonName "-" dimDifficulty "-Slot" routeSlot ".adr"
            out := FileSelect("S",suggested,"Export the selected recording","Atherls recordings (*.adr)")
            if out = ""
                return
            if !RegExMatch(out,"i)\.adr$")
                out .= ".adr"
            SplitPath(out,&leaf,&folder)
            if folder = routeDir || InStr(leaf,":") || RegExMatch(leaf,'[<>|*?"]')
                throw Error("Save the shared copy outside your recordings folder.")
            if FileExist(out)
                throw Error("Choose a new file name. The existing file was left alone.")
            ; Write and verify locally, then copy without replacing a destination.
            temp := routeDir "\Export-" A_ScriptHwnd "-" RouteClock() ".tmp"
            if FileExist(temp)
                throw Error("Please try exporting again.")
            try {
                WriteRecording(temp,route.events,route.duration,dungeonName,dimDifficulty)
                LoadRoute(temp)
                FileCopy(temp,out,0)
            } finally {
                if FileExist(temp)
                    try FileDelete(temp)
            }
            WriteLog("Exported " RouteTitle() " to " out)
            MsgBox("Saved " leaf ".`n`nShare this .adr file. Include the team and starting view you used. The file contains only the map, difficulty, timing and game inputs.","Recording exported")
            return
        }
        path := FileSelect(1,,"Import a shared recording","Atherls recordings (*.adr)")
        if path = ""
            return
        if !RegExMatch(path,"i)\.adr$")
            throw Error("Choose a recording ending in .adr.")
        route := LoadRoute(path,true)
        legacy := route.level = ""
        if legacy && route.gameMap != dungeonName
            throw Error("This older recording is for " route.gameMap ". Select that map and the correct difficulty first.")
        level := legacy ? dimDifficulty : route.level
        dest := routeDir "\" route.gameMap "-" (route.idx <= 8 ? level "-" : "") routeSlot ".adr"
        note := "Import into " route.gameMap "  /  " level "  /  Slot " routeSlot "?`n"
        note .= RouteTime(route.duration) "     " route.events.Length " actions`n`n"
        if legacy
            note .= "Older recording. Confirm that your selected difficulty matches the creator's.`n`n"
        if FileExist(dest)
            note .= "This replaces the saved recording. The current version will be kept as a .bak file.`n`n"
        note .= "Use recordings from people you trust. Nothing will play during import."
        if MsgBox(note,"Import recording","YesNo Default2") != "Yes"
            return
        oldMap := dungeonName, oldLevel := dimDifficulty
        try {
            dungeonName := route.gameMap, dimDifficulty := level
            if RouteFile() != dest
                throw Error("The destination changed. Select the slot and try again.")
            SaveRoute(route.events,route.duration)
        } catch as err {
            dungeonName := oldMap, dimDifficulty := oldLevel
            throw err
        }
        controls["DimensionsPick"].Choose(route.idx)
        SaveFillerSettings()
        UpdateRouteInfo()
        RefreshSettings()
        WriteLog("Imported " RouteTitle() ". Use Join and replay once from the lobby.")
        MsgBox("Imported " RouteTitle() ".`n`nMatch the creator's team and camera, then use Join and replay once from the lobby.","Recording ready")
    } catch as err {
        WriteLog("Recording " action " failed. " err.Message)
        MsgBox(err.Message,"Recording " action,"Icon!")
    } finally {
        uiBusy := false
    }
}

; Use Windows virtual keys for letters and digits so the active keyboard
; layout supplies the logical keys. Keep stored event IDs unchanged.
RouteKey(id) {
    key := gameKeys[id]
    return StrLen(key) = 1 ? "vk" Format("{:02X}", Ord(StrUpper(key))) : key
}

; Keyboard notifications retain individual transitions during chords.
; Mouse clicks are captured separately because InputHook handles keyboards.
RouteCaptureKey(pressed, hook, vk, sc) {
    global routeCapture
    if !capturing || cancelled || finishRoute || !IsObject(routeCapture)
        return
    for id, key in gameKeys {
        if id <= 2
            continue
        expected := GetKeyVK(RouteKey(id))
        if (id = 8 ? (sc = 0x2A && (vk = 0x10 || vk = 0xA0)) : vk = expected) {
            RouteCaptureEvent(id, pressed)
            return
        }
    }
}

RouteCaptureMouse(pressed, *) {
    if !capturing || cancelled || !WinActive("ahk_id " gameWindow)
        return
    try {
        if pressed && Seen("Rewards")
            return
        RouteCaptureEvent(2, pressed)
    } catch {
        if capturing
            routeCapture.failed := true
    }
}

RouteCaptureContext(*) {
    return capturing && IsSet(routeCapture) && IsObject(routeCapture) && WinActive("ahk_id " gameWindow)
}

RouteCaptureEvent(id, pressed) {
    global routeCapture
    if !capturing || cancelled || finishRoute || !IsObject(routeCapture)
        return
    Critical "On"
    try {
        c := routeCapture
        if c.failed || c.down.Get(id,false) = pressed
            return
        if !WinActive("ahk_id " gameWindow)
            return
        t := RouteClock()-c.started
        if c.events.Length >= 149950 || t >= 1200000
            return
        if pressed && (id = 2 || id >= 9) {
            MouseGetPos &mx,&my
            if mx < 0 || my < 0 || mx >= gameView.w || my >= gameView.h {
                c.failed := true
                return
            }
            c.events.Push([t,gameKeys.Length+1,Min(5759,Max(1,Round(mx*5760/gameView.w))),Min(3239,Max(1,Round(my*3240/gameView.h)))])
        }
        c.down[id] := pressed
        c.events.Push([t,id,pressed,0])
    } finally {
        Critical "Off"
    }
}

RouteGuard() {
    Guard()
    ; Give a modified stop/save chord time to complete before the shortcut guard fires.
    for key in ["Escape","Enter","vkBF","LWin","RWin","Alt","Ctrl"] {
        if capturing && (key = "Ctrl" || key = "Alt") && InStr(shortcuts.keys[2],key = "Ctrl" ? "^" : "!") && GetKeyState(key,"P") {
            untilKey := A_TickCount+650
            while !finishRoute && GetKeyState(key,"P") && A_TickCount < untilKey
                WaitMs(15)
            if finishRoute
                return
        }
        if GetKeyState(key,"P")
            throw Error("Stopped for a menu, chat or shortcut.")
    }
}

RestartPanel(*) {
    if running || uiBusy || capturing {
        WriteLog("Stop the run or finish the current task before restarting.")
        return
    }
    if !KeyWait(ShortcutBase(6),"T3") || running || uiBusy || capturing
        return
    Reload()
}

HideRecordBanner(*) {
    global recCard
    if IsObject(recCard)
        try recCard.Destroy()
    recCard := 0
    ToolTip(,,,17)
}

RecordBanner(title,detail,brief := false) {
    global recCard
    SetTimer HideRecordBanner,0
    try {
        if !IsObject(recCard) {
            HideStatus()
            g := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08080020")
            g.BackColor := "191922"
            g.SetFont("s" Max(7,Round(12*96/A_ScreenDPI)) " Bold cFF95BE","Segoe UI")
            g.AddText("vHeadline x14 y7 w338 h24",title)
            g.SetFont("s" Max(7,Round(10*96/A_ScreenDPI)) " Norm cF4F4F8","Segoe UI")
            g.AddText("vDetail x14 y33 w338 h22",detail)
            recCard := g
        }
        recCard["Headline"].Text := title
        recCard["Detail"].Text := detail
        WinGetClientPos(&left,&top,,,"ahk_id " gameWindow)
        recCard.Show("NA x" (left+16) " y" (top+60) " w366 h62")
        WinSetTransparent(245,"ahk_id " recCard.Hwnd)
    } catch {
        HideRecordBanner()
        ToolTip(title "`n" detail,16,60,17)
    }
    if brief
        SetTimer HideRecordBanner,-2800
}

CountdownRoute(label,manual := false,recording := false) {
    deadline := RouteClock()+180000
    loop {
        if !manual
            WaitDimensionReady(deadline)
        loop 3 {
            if recording
                RecordBanner("Get ready   /   " (4-A_Index),"Keep mouse still. No right-click.")
            Status(label " in " (4-A_Index))
            WaitMs(1000)
        }
        RouteGuard()
        if manual || DimBattle()
            break
        Status("Waiting for the Dimension timer before restarting countdown")
    }
    for id, key in gameKeys

        if GetKeyState(RouteKey(id),"P")
            throw Error("Release game controls before starting.")
}

CaptureRoute(manual) {
    global capturing, finishRoute, routeCapture
    CountdownRoute("Record " RouteTitle(),manual,true)
    routeCapture := {started:RouteClock(),events:[],down:Map(),failed:false}
    finishRoute := false
    vista.recStart := routeCapture.started
    hook := InputHook("V L0")
    for id,key in gameKeys
        if id > 2
            hook.KeyOpt("{" RouteKey(id) "}","N")
    hook.OnKeyDown := RouteCaptureKey.Bind(true)
    hook.OnKeyUp := RouteCaptureKey.Bind(false)
    openedPanel := false, shown := -1, checkAt := 0, rewards := 0
    try {
        capturing := true
        HotIf RouteCaptureContext
        Hotkey "~*LButton", RouteCaptureMouse.Bind(true), "On"
        Hotkey "~*LButton Up", RouteCaptureMouse.Bind(false), "On"
        HotIf
        hook.Start()
        SetActionArea()
        Status("REC  |  " RouteTitle())
        DrawStatus(BoardSchedule())
        loop {
            RouteGuard()
            t := RouteClock()-routeCapture.started
            if routeCapture.failed
                throw Error("Pointer moved outside Roblox. Recording cancelled.")
            if finishRoute || t >= 1200000 || routeCapture.events.Length >= 149950
                break
            if t >= checkAt {
                rewards := Seen("Rewards") ? rewards+1 : 0
                if rewards >= 2 {
                    WriteLog("Rewards confirmed. Saving combat inputs.")
                    break
                }
                if shown != t//1000 {
                    shown := t//1000
                    RecordBanner(Format("REC   {:02}:{:02}     /     " ShortcutLabel(2) " to save",shown//60,Mod(shown,60)),RouteTitle())
                }
                checkAt := t + (rewards ? 120 : 350)
            }
            Sleep 15
        }
    } catch as err {
        if cancelled || !routeCapture.events.Length || !WinWaitActive("ahk_id " desk.Hwnd,,1)
            throw err
        openedPanel := true
    } finally {
        capturing := false
        ended := RouteClock()
        hook.Stop()
        HotIf RouteCaptureContext
        try Hotkey "~*LButton", "Off"
        try Hotkey "~*LButton Up", "Off"
        HotIf
        capturing := false
        SetActionArea()
        vista.recStart := 0
        HideRecordBanner()
        HideStatus()
    }
    events := routeCapture.events
    duration := Min(ended-routeCapture.started,1200000)
    ; Close any holds still active when recording ended.
    for id, pressed in routeCapture.down
        if pressed
            events.Push([duration,id,0,0])
    if openedPanel {
        if cancelled || MsgBox("Save the fight so far to " RouteTitle() "? Choosing No keeps the previous recording.",
            "Finish recording", "YesNo Default2") != "Yes"
            return false
    }
    SaveRoute(events,duration)
    RecordBanner("Recording saved",RouteTitle(),true)
    return true
}
ReleaseGameKeys(*) {
    for id, active in heldGameKeys {
        if active
            try SendEvent "{Blind}{" RouteKey(id) " up}"
    }
    heldGameKeys.Clear()
}

; Only idle gaps in a dungeon replay are eligible. Leave recorded input alone.
ReplayActivity(route, index, elapsed) {
    if !AfkDue() || !ActivityInputFree()
        return
    upcoming := index <= route.events.Length ? route.events[index][1] : route.duration
    if upcoming-elapsed < 1000
        return
    for id, active in heldGameKeys {
        if active
            return
    }
    if Seen("DungeonHUD") && !Seen("Rewards") && !RaidPanel()
        ActivityTap("Dungeon idle  |  Anti-AFK")
}

RouteProgress() => {index:1, elapsed:0, held:Map(), started:false}

PlayRoute(route, state := 0) {
    if !IsObject(state)
        state := RouteProgress()
    if !state.started {
        CountdownRoute("Replay " RouteTitle())
        state.started := true
    }
    RouteGuard()
    if Seen("Rewards")
        return "rewards"
    if !DimBattle()
        return "pending"
    Status("Replaying " RouteTitle())
    SetKeyDelay -1,-1
    SetMouseDelay -1
    StartActivityClock()
    started := RouteClock()-state.elapsed, checkAt := state.elapsed+500, lobbyAt := state.elapsed+2000
    try {
        ; Guard throws on pause or focus loss. Only reapply recorded holds
        ; after confirming combat, never during a popup or countdown.
        for id, pressed in state.held {
            if pressed {
                RouteGuard()
                heldGameKeys[id] := true
                SendEvent "{Blind}{" RouteKey(id) " down}"
            }
        }
        loop {
            RouteGuard()
            t := RouteClock()-started
            state.elapsed := Min(t,route.duration)
            ; A missing battle clock is not a transition. Check for positive
            ; evidence of results or a stable lobby instead of restarting input.
            if t >= checkAt {
                if Seen("Rewards")
                    return "rewards"
                checkAt := t+500
                ReplayActivity(route,state.index,t)
            }
            if t >= lobbyAt {
                lobbyAt := t+2000
                if FillerLobby() && !ShiftedTimer(GameImage(true)) {
                    ; Release holds before waiting on a possible teleport.
                    ReleaseGameKeys()
                    WaitMs(500)
                    if Seen("Rewards")
                        return "rewards"
                    if FillerLobby() && !ShiftedTimer(GameImage(true)) {
                        WriteLog("Replay ended  |  confirmed return to lobby")
                        return "lobby"
                    }
                    return "pending"
                }
            }
            if state.index <= route.events.Length && route.events[state.index][1] <= t
                StartActivityClock()
            while state.index <= route.events.Length && route.events[state.index][1] <= t {
                e := route.events[state.index], id := e[2]
                Guard()
                if id = gameKeys.Length+1 {
                    MouseMove Min(gameView.w-1,Round(e[3]*gameView.w/5760)), Min(gameView.h-1,Round(e[4]*gameView.h/3240)), 0
                } else {
                    if id = 2 && e[3] && Seen("Rewards")
                        return "rewards"
                    if e[3]
                        heldGameKeys[id] := true
                    SendEvent "{Blind}{" RouteKey(id) (e[3] ? " down}" : " up}")
                    state.held[id] := e[3]
                    if !e[3]
                        heldGameKeys[id] := false
                }
                state.index += 1
            }
            if t >= route.duration
                break
            ; Sleep longer in quiet gaps, with a full guard before each input.
            nextEvent := state.index <= route.events.Length ? route.events[state.index][1] : route.duration
            Sleep Max(1,Min(24,nextEvent-(RouteClock()-started)-10))
        }
    } finally {
        ReleaseGameKeys()
        SetKeyDelay 35,45
        SetMouseDelay 25
    }
    WriteLog("Replay finished. " RouteTitle())
    return "finished"
}

; Record and single-run tests never vote Retry or Leave.
DimTestCapture(wait) {
    stopAt := RouteClock()+wait
    loop {
        Guard()
        if Seen("Rewards") {
            data := NewReading()
            data.mapName := dungeonName
            if CaptureResult(data,false)
                ScreenshotReport(data)
            return
        }
        if RouteClock() >= stopAt
            return
        WaitMs(150)
    }
}


DungeonTask(task, fromPanel := true, *) {
    global running, cancelled, gameWindow, scale
    if running || uiBusy
        return
    if (task = "play" || task = "joinPlay") && !FileExist(RouteFile()) {
        SelectPage("Dimensions")
        MsgBox("No recording saved for " RouteTitle() ". Select a saved slot or click Join and record from the lobby.", "Choose a recording")
        return
    }
    running := true, cancelled := false
    stayInGame := false
    try {
        if task = "play" || task = "joinPlay"
            route := LoadRoute(RouteFile())
        gameWindow := fromPanel ? WinExist("ahk_exe RobloxPlayerBeta.exe") : WinActive("ahk_exe RobloxPlayerBeta.exe")
        if !gameWindow
            throw Error("Open Roblox first.")
        target := "ahk_id " gameWindow
        MinimizePanel()
        if fromPanel {
            if WinGetMinMax(target) = -1
                WinRestore(target)
            WinActivate(target)
            if !WinWaitActive(target,,3)
                throw Error("Could not focus Roblox.")
            Sleep 350
        }
        WinGetClientPos(,,&w,&h,target)
        if !SupportedSize(w,h)
            throw Error("Use a Roblox game area of at least 960x540. Recommended 1920x1080.")
        BindGameSize(w,h)
        Guard()
        if task = "joinRec"
            WriteLog("Join and record  |  " RouteTitle() "  |  recording starts after the countdown.")
        if InStr(task,"join") = 1
            JoinDungeon()
        switch task {
            case "join":
                stayInGame := true
                WriteLog("Dimension ready. Open Dimensions to record or replay.")
            case "joinRec", "rec":
                if CaptureRoute(task = "rec") && WinActive("ahk_id " gameWindow)
                    try DimTestCapture(500)
            case "joinPlay", "play":
                progress := RouteProgress()
                loop {
                    outcome := PlayRoute(route,progress)
                    if outcome != "pending"
                        break
                    WaitDimensionReady(RouteClock()+180000)
                }
                if outcome != "lobby"
                    DimTestCapture(12000)
        }
    } catch as err {
        if task = "rec" || task = "joinRec"
            RecordBanner("Recording not saved","See the activity log for details.",true)
        WriteLog(err.Message)
    } finally {
        ReleaseGameKeys()
        running := false
        UpdateRouteInfo()
        if stayInGame {
            HideStatus()
            ; The user can open Dimensions to record or replay inside the battle.
            RefreshDesk()
            PaintLog()
        } else {
            RestoreDesk()
        }
    }
}


; Read each visible Create button and compare its thumbnail to the selected map.
; Sampling is relative to the Roblox client, including on a larger desktop.
MapPixel(frame, x, y) {
    return NumGet(frame.buf, ((ClientY(y)-frame.y)*frame.w + ClientX(x)-frame.x)*4, "UInt") & 0xFFFFFF
}

OrangeButton(c) {
    g := (c >> 8) & 255
    return (c >> 16) > 218 && g > 60 && g < 190 && (c & 255) < 130
}

MapAt(frame, y) {
    static art := DungeonColors()
    samples := []
    for dy in [-21,-11,-1] {
        for x in [213,229,245,261,277,293] {
            r := 0, g := 0, b := 0
            for j in [-3,0,3] {
                for i in [-4,0,4] {
                    c := MapPixel(frame,x+i,y+dy+j)
                    r += c >> 16
                    g += (c >> 8) & 255
                    b += c & 255
                }
            }
            samples.Push(Round(r/9),Round(g/9),Round(b/9))
        }
    }
    best := 999, second := 999, winner := ""
    for name, ref in art {
        diff := 0
        for i, val in samples
            diff += Abs(val-ref[i])
        score := diff / samples.Length
        if score < best {
            second := best, best := score, winner := name
        } else if score < second {
            second := score
        }
    }
    return best <= 23 && second-best >= 8 ? winner : ""
}

MapBand(frame,line) {
    ; Read both colored shoulders, including rows where translated
    ; lettering covers the former two probe points.
    left := 0, right := 0
    for col in [336,338,340,342,344,368,370,372,374,376] {
        if OrangeButton(MapPixel(frame,col,line)) {
            if col < 357
                left += 1
            else
                right += 1
        }
    }
    return left >= 2 && right >= 2
}

FindMap(name,&centerX := 0) {
    Guard()
    x := ClientX(203), y := ClientY(98), w := ClientX(388)-x
    frame := {x:x, y:y, w:w, buf:CounterPixels(x,y,w,ClientY(282)-y)}
    start := 0, last := 0, previous := 0, priorName := ""
    loop 183 {
        line := A_Index+101
        if line <= 280 && MapBand(frame,line) {
            if !start
                start := line
            last := line
            continue
        }
        if !start || line-last < 4
            continue
        center := (start+last)//2, height := last-start+1, start := 0
        if center < 127 || height < 12 || height > 19
            continue
        matched := MapAt(frame,center)
        if matched = ""
            continue
        if name = "" {
            ; Join rows have a different pitch and can repeat a map.
            if previous && center-previous >= 38 && center-previous <= 44 && matched != priorName
                return center
            previous := center, priorName := matched
        } else if name = matched {
            left := 388, right := 0
            loop 57 {
                col := 330+A_Index
                if OrangeButton(MapPixel(frame,col,center-4)) || OrangeButton(MapPixel(frame,col,center+4)) {
                    left := Min(left,col), right := Max(right,col)
                }
            }
            if right-left >= 32 && right-left <= 50 {
                centerX := (left+right)//2
                return center
            }
        }
    }
    return 0
}

FindAndOpen(name) {
    Status("Looking for " name " Dimension")
    MouseMove ClientX(320), ClientY(192), 0
    WaitMs(160)
    ; Reset scroll position, then move a single notch between checks.
    loop 3 {
        if !Seen("Tabs") || !PointerReady(ClientX(320),ClientY(192),Px(2))
            throw Error("Dimension menu closed or cursor moved.")
        Click "WheelUp 5"
        WaitMs(140)
    }
    WaitMs(400)
    loop 28 {
        if !Seen("Tabs")
            throw Error("Dimension list changed.")
        y := FindMap(name)
        if y {
            WaitMs(170)
            if Seen("Tabs") && FindMap(name) = y {
                Status("Found " name " Dimension")
                MenuClick(name " Dimension",357,y,"@Map","DungeonSetup")
                return
            }
            continue
        }
        Guard()
        if !PointerReady(ClientX(320),ClientY(192),Px(2))
            throw Error("Dimension scroll interrupted.")
        Click "WheelDown"
        WaitMs(430)
    }
    throw Error("No clear match for " name ". Check the Create list and UI scale.")
}

; "Giant" is the in-game name of Titan. Hardcore is a separate party switch.
DimChoices(index) {
    if index <= 4
        return ["Easy","Hard","Nightmare"]
    if index <= 8
        return ["Easy","Nightmare"]
    return ["Nightmare"]
}

DimReadDifficulty() {
    choices := DimChoices(DimIndex())
    saved := ""
    try saved := IniRead(settingsFile,"DimensionDifficulty",dungeonName,"")
    for choice in choices
        if saved = choice
            return choice
    return choices[1]
}

ChooseDifficulty(n,*) {
    global dimDifficulty
    if running || uiBusy
        return
    choices := DimChoices(DimIndex())
    if n < 1 || n > choices.Length
        return
    dimDifficulty := choices[n]
    SaveFillerSettings()
    UpdateRouteInfo()
    RefreshSettings()
    WriteLog("Selected " RouteTitle() ".")
}

; Detect the orange ends of each button, not the translated label.
; A missing or clipped option must not renumber the remaining choices.
DimRows() {
    f := GameImage(), rows := [], start := 0
    shift := MenuShift(f)
    loop 94 {
        y := 281+shift+A_Index, hits := 0
        for x in [351,354,357,440,444,447] {
            c := ImageRGB(f,x,y), r := c>>16, g := (c>>8)&255, b := c&255
            if r > 201 && g > 40 && g < 196 && r-g > 41 && b < 148
                hits += 1
        }
        if hits >= 4 {
            if !start
                start := y
        } else if start {
            h := y-start
            if h >= 6 {
                if h < 13 || h > 26 || Abs(start-(295+shift+28*rows.Length)) > 7
                    return []
                rows.Push(Round(((start+y-1)/2)/0.75-0.5))
            }
            start := 0
        }
    }
    if start || rows.Length != DimChoices(DimIndex()).Length
        return []
    return rows
}

; Fingerprint just the gold selection under the level. Compare the same
; label across frames without assuming a script, spelling or word length.
DimStamp() {
    f := GameImage(), ink := [], count := 0
    shift := MenuShift(f)
    loop 16 {
        y := 204+shift+A_Index
        loop 102 {
            c := ImageRGB(f,534+A_Index,y)
            r := c>>16, g := (c>>8)&255, b := c&255
            bit := r >= 160 && g >= 109 && r-b >= 36 && r-g >= 6 && g-b >= 10
            ink.Push(bit)
            count += bit
        }
    }
    return count >= 10 && count <= 650 ? {ink:ink,count:count} : 0
}

DimDifference(a,b) {
    if !a || !b
        return -1
    diff := 0
    for i, bit in a.ink
        diff += (bit != b.ink[i])
    return diff/(a.count+b.count)
}

DimSame(a,b) {
    delta := DimDifference(a,b)
    return delta >= 0 && delta <= 0.13
}

DimCheckDifficulty() {
    v := dimVerified
    if !v || v.name != dungeonName || v.level != dimDifficulty || !Seen("DungeonSetup")
        return false
    if dungeonName = "Christmas" && !ChristmasPanel(GameImage())
        return false
    rows := DimRows()
    return rows.Length && Abs(rows[v.index]-v.y) <= 4
        && (dungeonName = "Christmas" ? rows.Length = 1 : DimSame(v.stamp,DimStamp()))
}

DimPressRow(index,rows) {
    fresh := DimRows()
    if !fresh.Length || Abs(fresh[index]-rows[index]) > 4 || !Seen("DungeonSetup")
        return 0
    if !SpClick("DungeonSetup",528,fresh[index],380,index)
        return 0
    Guard()
    MouseMove SpX(675),SpY(352),0
    WaitMs(170)
    if !Seen("DungeonSetup")
        return 0
    stamp := DimStamp()
    WaitMs(160)
    return Seen("DungeonSetup") && DimSame(stamp,DimStamp()) ? stamp : 0
}

DimPickDifficulty() {
    global dimVerified
    dimVerified := 0
    choices := DimChoices(DimIndex()), index := 0
    for n, level in choices {
        if level = dimDifficulty
            index := n
    }
    if !index
        throw Error("Difficulty unavailable for this map.")
    Status(dungeonName "  |  checking " dimDifficulty " by button position")
    Guard()
    MouseMove SpX(675),SpY(352),0
    WaitMs(220)
    loop 3 {
        if !Seen("DungeonSetup")
            throw Error("Dimension settings closed before difficulty was confirmed.")
        rows := DimRows()
        WaitMs(170)
        fresh := DimRows()
        if !rows.Length || !fresh.Length || Abs(rows[index]-fresh[index]) > 4
            continue
        ; Christmas has exactly one allowed difficulty. Verify its picture,
        ; sole row and setup controls instead of requiring a gold text label.
        seasonal := dungeonName = "Christmas" && choices.Length = 1
        if seasonal && !ChristmasPanel(GameImage())
            continue
        initial := seasonal ? 0 : DimStamp()
        if !seasonal && !initial
            continue
        if choices.Length = 1 {
            finalStamp := initial
        } else {
            finalStamp := DimPressRow(index,rows)
            if !finalStamp
                continue
            ; Already selected and ignored clicks look identical. Switch
            ; briefly to another row, then require the original label back.
            if DimSame(initial,finalStamp) {
                alternate := DimPressRow(index = 1 ? 2 : 1,rows)
                if DimDifference(initial,alternate) < 0.22
                    continue
                finalStamp := DimPressRow(index,rows)
                if !DimSame(initial,finalStamp)
                    continue
            } else if DimDifference(initial,finalStamp) < 0.22
                continue
        }
        dimVerified := {name:dungeonName,level:dimDifficulty,index:index,y:rows[index],stamp:finalStamp}
        WaitMs(170)
        if DimCheckDifficulty() {
            WriteLog(dungeonName "  |  " dimDifficulty " confirmed on row " index " of " rows.Length)
            return
        }
        dimVerified := 0
    }
    if dungeonName = "Christmas"
        throw Error("Christmas  |  Cannot verify the Christmas artwork and single difficulty button. Party not created.")
    throw Error(dungeonName "  |  Could not verify " choices.Length " difficulty rows and the selected label. Party not created.")
}

ConfigureDimension() {
    DimPickDifficulty()
    seasonal := dungeonName = "Christmas"
    Status(seasonal ? "Christmas 2026  |  checking party settings" : "Setting Hardcore and Friends Only")
    hardFrom := useHard ? "HardNo" : "HardYes"
    hardTo := !seasonal && useHard ? "HardYes" : "HardNo"
    accessFrom := friendsOnly ? "Public" : "Private"
    accessTo := friendsOnly ? "Private" : "Public"
    if seasonal {
        if !Seen("HardNo")
            throw Error("Christmas requires Hardcore off. Check the party settings.")
    } else
        MenuClick("Hardcore",301,239,"DungeonSetup+" hardFrom,"DungeonSetup+" hardTo)
    MenuClick("Friends Only",302,265,"DungeonSetup+" accessFrom,"DungeonSetup+" accessTo)
    Status("Creating party  |  " dungeonName "  /  " dimDifficulty)
    MenuClick("Create Dimension party",354,264,"@Difficulty+" hardTo "+" accessTo,"DungeonParty",2800)
}

JoinDungeon() {
    Status("Starting " dungeonName " Dimension")
    if DimBattle()
        throw Error("Return to the main lobby first.")
    deadline := RouteClock()+180000
    while !MenuState("Play|Modes|DimensionMenu|Tabs",0) && !SpHaveBag() {
        if RouteClock() >= deadline
            throw Error("Lobby still loading. Check Roblox and try again.")
        DismissJoinEvent()
        WaitMs(300)
    }
    EquipOnce("Dimensions")
    if OpenPlayMenu() = "Tabs"
        throw Error("Return to the main lobby to start a dungeon.")
    MenuClick("Dimension",120,236,"Modes|DimensionMenu","Tabs")
    MenuClick("Create tab",277,72,"Tabs","@List")
    FindAndOpen(dungeonName)
    ConfigureDimension()
    Status("Starting the party  |  " dungeonName "  /  " dimDifficulty)
    MenuClick("Start Dimension",350,223,"DungeonParty","",3500)

    Status("Waiting for the Dimension battle timer  |  " ShortcutLabel(2) " to cancel")
    WaitDimensionReady(RouteClock()+180000)
}

WaitDimensionReady(deadline) {
    while RouteClock() < deadline {
        RouteGuard()
        if DimBattle() {
            WaitMs(350)
            if DimBattle()
                return
        }
        WaitMs(250)
    }
    throw Error("Battle timer did not stabilize. Use " ShortcutLabel(4) " once ready.")

}


DungeonColors() {
    refs := Map()
    refs["Christmas"] := [118,94,145,164,103,168,116,82,153,78,81,156,72,71,147,114,105,167,143,86,88,147,93,97,188,116,111,71,67,145,124,114,183,103,102,171,186,176,207,114,83,96,208,167,190,54,56,112,119,98,145,87,111,161]
    refs["Infinite"] := [109,85,116,93,12,61,163,105,152,207,122,193,204,127,215,138,119,221,129,106,174,88,51,140,152,119,210,183,153,245,158,155,224,150,185,247,135,74,241,108,76,207,161,153,245,172,194,252,161,202,247,154,206,244]
    refs["Giant"] := [47,29,26,51,29,28,106,46,33,81,43,45,180,114,95,132,89,81,94,48,36,47,25,21,164,109,69,122,82,66,89,57,56,96,60,60,89,54,41,76,42,32,169,121,88,170,120,85,123,91,84,140,104,91]
    refs["Demon"] := [20,20,37,21,53,58,47,31,121,2,37,161,1,31,149,6,49,181,4,29,47,51,24,33,1,63,214,8,42,112,65,70,104,60,68,219,3,31,34,114,39,37,39,48,80,84,52,82,77,37,51,110,71,125]
    refs["Curse"] := [177,124,88,169,109,77,162,98,68,242,199,180,228,134,105,233,136,106,199,146,105,195,135,95,208,148,111,234,202,188,208,139,105,211,133,101,191,135,95,174,108,73,200,131,96,241,209,192,206,132,103,197,111,83]
    refs["Villain"] := [4,8,7,17,36,39,14,39,42,6,17,9,64,29,156,89,108,242,12,14,31,23,17,48,27,32,62,7,25,19,144,111,168,88,131,242,14,9,25,27,19,81,99,85,190,87,82,103,111,92,196,79,96,210]
    refs["Sword"] := [0,67,117,29,139,206,20,122,192,29,139,206,70,42,55,80,19,30,7,67,114,11,103,170,0,97,174,0,95,169,73,42,66,23,21,36,11,71,128,31,101,152,1,52,101,3,66,123,103,100,138,86,64,91]
    refs["Ghoul"] := [29,39,155,0,4,129,14,20,108,20,28,196,47,54,146,0,5,127,101,118,233,5,31,242,20,38,223,6,18,226,76,88,226,1,13,167,140,165,210,157,160,228,160,189,245,141,178,232,116,188,255,122,155,215]
    refs["Fate"] := [0,0,21,107,128,174,104,139,205,155,65,104,182,60,58,254,120,115,0,0,24,0,1,33,53,64,88,65,30,34,152,110,105,127,46,74,15,17,85,9,3,51,68,41,99,111,47,78,97,51,68,107,24,60]
    refs["Gel"] := [135,70,103,184,175,194,151,204,221,115,196,208,62,175,192,141,193,206,70,96,112,76,142,154,97,189,204,117,187,205,117,198,217,104,190,206,93,158,186,118,175,192,139,179,194,149,179,189,101,167,188,107,171,187]
    refs["Devil"] := [28,17,19,25,6,6,45,15,13,46,12,10,83,45,43,29,4,1,178,29,16,146,36,33,56,17,15,66,20,14,83,22,18,50,14,9,106,28,21,225,65,53,96,48,29,87,34,30,62,31,29,110,23,16]
    refs["Pirate"] := [11,55,111,24,69,129,19,67,130,44,115,187,92,131,193,75,30,32,27,37,62,30,71,127,7,40,92,27,83,139,33,75,123,30,6,5,16,36,62,113,144,210,14,56,116,51,66,93,116,111,104,107,24,2]
    refs["Alien"] := [247,130,186,225,171,191,238,180,205,227,181,208,245,204,161,251,178,186,226,125,151,217,148,184,213,163,199,231,183,217,245,194,164,240,166,181,121,24,85,238,157,221,178,130,167,222,151,198,228,165,164,224,145,179]
    refs["Level"] := [36,23,95,48,20,108,34,26,94,76,49,135,25,41,103,13,38,68,45,32,127,50,28,120,45,31,103,62,26,118,87,92,152,59,79,157,56,55,137,124,94,134,95,156,191,54,51,111,110,157,230,117,114,175]
    refs["Death"] := [239,127,186,112,50,103,122,51,98,195,112,155,226,145,187,151,87,117,225,115,183,117,45,105,126,55,102,179,100,145,229,153,193,192,106,138,196,91,165,147,70,119,137,58,98,147,70,110,163,97,150,166,88,132]
    return refs
}

; Local artwork for the control panel. No network dependency.
BrandBytes(name) {
    if name = "crest" {
        data := ""
        data .= "iVBORw0KGgoAAAANSUhEUgAAAFAAAABQCAYAAACOEfKtAAAACXBIWXMAAA7DAAAOwwHHb6hkAAAAGXRFWHRTb2Z0d2FyZQB3d3cuaW5rc2NhcGUub3Jnm+48GgAACYdJREFUeJztnflTFGcaxz/vMCMoIIn3hSaKipoyMdEYFTyiIoJaW7Vldq3duBotqxI0buIfkMpvW1ulLipaoUTNsWs22TUqcqOC4MGK53rgfWAU8OSSY5h594dx4nD2vE03E1w/VV1qz/M8/fjl6e5nnnmnEVJKlNixbzhOooAIpDMcIQaDCAZpUwvka4QdZAVwGyhCkg8yk2ULripF8UrAxEQb1gGLgE9ATtSVb2dBcAxkAre7f88X0xs0zTUFTNobC5Z4hBxmVI6dhKtYxGqWzEtty6h1ATf/GESAfwKIxWZk14nYgc1/JR9GVbf0YssCJu7qj9WWDow1ObnOgZSn8bPOZUlMSdOXmguYuKs/fl3y/g9PWS2uYvGLbCqipZHJt5mBWG1pL8VrkTCcjlQS93Xz3NlYQHvtZuDNjsyqkzEOGxs9dzw/hZP2RiNEmi+yMoWQQJACKqqMjy3lPJYtSAF3BSYm2sCyyfgj+ZBBfSG0jzmxBev4MscKbgGtAxa9cNe90D4wuK9JwcUIBlV9AL9cA2WcSUfyDSGB0D0Igp/9aQaCOAAhtycPxykvm3MUHzFmqGsDOH/dtRmPRFjCLDicc8yI7lM8r32mncYIpIyyIMRks47gE0KanLZmnsY4I6zAaJOiK3Hk6iWWbd2i5DM5bCRJyz9+viMkEEYPbW445nW4cB3KW3w72w7EKCswyOCoykgpic9oc+jRDCEEq+fEuERztyytVVpoX9dWXQN3H0BxKTx4YkDmDLYCwUZEag8Z585wtviW1/Zhw4excumfGBsTpXZ6BnaF4aGuzRgxgy1AF73eRuBwOtmUla7kY6+3887AwVCvOe9s48AOqLe3Lwb4W9vjbQQ/FRZwrazZlKhNJvQdSK97T+BeoauqBvaGQX2g1yttO1ZUQXGZazPoLZ5PBaxrsJNwIEPJx99qI+59j86rugYu33Zt7ptIaJPWpbjUpJtI02lMB/P3o3mUPFG7/vxhUiT9Xmml0sqr4VwLTfP5G6aIBz4UsLqujm25B5R8Av39+Wja+20bVVY3Pj3Lq82ZyDzDZwIm5e7nYZXaf2zZtJn0DPLirltc9vzvd0oVM1PDJwI+qq7im8O5Sj49AoNYPGWad8a3PUTzFNMEfHIT2bI/g+q6OiWfj2fOIdDf3ztj92ls1kDVgw4X8OfHj/ih4KiSz8BXe/DBxElqBzK58tx0uIAbMtOod6g1r59GzaWLn2KqJl/73HSogFdK77HvdKGSz/C+/Zn31nhNu6NXL+NwOogYMcq1w6S2pSkdKuD69BSciouZPouOxSKEpl18RipV9TXsCRuJn6Xj7o0ddqSzxbfIKTqv5DM2dAjTw8do2mWdP8uZ4ptcKy1l94n/6E1RFx0m4Lr0ZFSX0n0ePR+hUX0Op5P4zJRf/r0+I0X5Dt8eOkTAQ0UXKLimtOyOqeGjmTgsTNNuz8njXCt9fsN4WFXJ9ryDyjnqxXQBpZT8zaNCvEEIwZ+jYjXt7A0OtuzPbLY/KXc/JeWGDEw1MV3AlDMnuXj3ZyWf2DffZtSAgZp2OwsOc+fxw2b7a+12NmWrzRj1YqqADQ4nG7PUVotY/Sysmj1X0+5pfT2JB7Naff2nwgLlH5weTBXwx+NHuf3wgZLPwgmTGNyzl6bd13k5PKyqbPV1p5T8NXW3"
        data .= "0rH1YJqAtXZ7mxXSEgE2GytmzNa0q6h5yo78HE27Y1evkH/5olIOqpgm4Df5ucoX8sVTptEvRGMsD3x1IJuKmqdexfxLym4cTqdSHiqYImBlTQ3bFFuJ4K5d+WjqDE27sopy/nEs3+u4ZjfXpgiYmJNN+VO196Irps8ipFugpl3C/nRq7fVKsc1srg0X8H5lBd8dyVPy6R3cnT9OjtS0u/XgPrsKC5RzMrO5NlzAhGz1CombFU2ATfvj6fisVBoc+q5nZjXXhgp468F9/l14TMlnSK/e/Hb8e5p2l0ruknH2tN7UTGuuDRVwg44K+XR2DFY/7TTWpSUrj8KaYkZzbZiAl0rukq5YISP7DSB67FuadiduXufQpfb3c2Y014YJuDZ1r3KFrIlZ4N2wNFNt5VZbGN1cGyLgiRvXyLtcpOTzzuvDiBwRrmmXW3SB49fVRmFaGNlcGyLg2vRkZZ810fM1baSUjYalRmFkc91uAfdfOMepWzeVfGaOfoNxQ17TtEs9c8q0iYpRzXW7BHRKySbFcZVFCFZ6Ma5qcDjZkGXcta8pRjXX7RJw76lCiu6pVciCceMJ7689LP1XofooTBUjmmvdAtobHGxWbExtVj8+mRWtaVfXYOerA2qjsHeHhvHuUO3PUDwxornWLeDOgsMUP2o+Tm+LRROnENqjp6bdd4fzlCsjblY0cV78cJrS3uZal4Ba4/SW6Nali1fD0sraWrbmZivFdlefnipsb3OtS8Adhw62OU5viSVTZ9AzSPsLAdsOHeDJU++GpW48K09PFbanuVYW8PHTarbnq929Xu0WyNII7WHpo+oqvlVcN9i06vRUIehvrpUFTDyYTVVtrZLPihmzCAoI0LTTs26wpYrTU4V6m2slAUvLy/leYZwO0DckhN+/F6Fpd/eJ+rrB1qpNbxXqaa6VBNyYlUqt3a50gFWzYwiwaT8VaqOOdYNtVZqeKtTTXHst4M0HZew+eVwp+Gu9+vCbtydo2t24X0by6RNKsbWqTG8VqjbXXgu4Pj1F+SL7WXSsV2v11qYlK8f2psL0VKFqc20BND/AOHenmKzzZ5USeWNQKLPHaD/46L/Ftzlw8ZxSbG+rS28VKjTXdRZAs6Fbm6a+tm/NXO21fQDr0vcpx1apLD1VqNBcVwi5dc8phNCeq7+kOYITFoQwd/HIi4yURRYQh32dR6dFijwL0qn2fdOXuJFIMi2uZ4YK9fUSLznC8vk3XE2alAk+TqbzIUgAdyN9J3gnYOxnhy82lwiq/QHcAn4xvQFhWenTlDoTFvE5Cxc6wPOt3NLYDGCHj1LqTCR5Ptm38RtVm/9KpNS/BOrF5yTBtas8dzQW8MOoavysc3l5PWyJKzhlDAsX1njubD4qWRJTgsUvEjjVUZl1Ak7ilJEsX9DsS8gtz5qWxJTQICIQYpvpqf36SSK4NqIl8cC7R8FHI4gHMcKM7H7FXEJYVj+7ubaKd7+M4MscK6FVv8P1ywherOcNNkaCOIokge41/3S3Km3hnYCebE8ZipRRCBmJJBwYgusJcD59iJkO6oFKBDeRsggp8pBksnz+DZUg/wN2g9AjYWzo5AAAAABJRU5ErkJggg=="
        return data
    }
    if name = "scene" {
        data := ""
        data .= "/9j/4AAQSkZJRgABAQIAJQAlAAD/2wBDAAIBAQEBAQIBAQECAgICAgQDAgICAgUEBAMEBgUGBgYFBgYGBwkIBgcJBwYGCAsICQoKCgoKBggLDAsKDAkKCgr/2wBDAQICAgICAgUDAwUKBwYHCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgr/wAARCAFxApADAREAAhEBAxEB/8QAHgAAAQQDAQEBAAAAAAAAAAAAAAECAwQFBgcICQr/xABzEAABAgQEAgYGAwgJDQkKDAcBAgMABAURBgcSIQgxCRNBUWFxFCJSgZGhFTJCChYjkrHB0fAzYnKCk6LS0+EXGCQ0Q1ODlZakssLxJkRHVFeUo8PUGTU2RVljhIaztSUnRlVWWGRzhYeX1Sg4OWVmdHf/xAAcAQEAAwEBAQEBAAAAAAAAAAAAAQIDBAUGBwj/xABMEQACAQIEAwQGBgULAgYCAwAAAQIDEQQFEiExQVEGE2FxIoGRobHRFBUyUsHwI0JTkqIHFjNDVGJystLh8YLCNERVc5PTJDVjs+L/2gAMAwEAAhEDEQA/APihHsGYo84EiiAFEALAkIAIE8QgBYEh5wAecAFvCACAF5wAQJFA7oAUCBIoECRQIEixKQEtFkAtEgLXiUBdMSibC6e+LAcEwJsGk9ogQASewQAaTFgGkxYWQuknnAmyAIN+cBYUN37ItYmw4N9sSLAGz2xIF6q3ZAkA2IkAGr/pi3AEiZYk8vKFyUiVEt4CBZRJm5W/ZC5dRJkSu9oguoIsNyhBF9vdC5ooEzUn2BJiLl1AsIkwdgPzwNFAvUZ+eotTlq1S3yzMyj6Hpd4AEoWlQUlXdsRfe8VaTTTLxgyR9ExPzTk7OLK3XnFLdWR9ZRNyfiTBJJWRdQMlV5LDZVKfe0zOpHoTQnfTloN5m34Qt6APwd/q3374rFz31GigE8ucrE85Uqi4FvOm7ig2lAO3ckADl2CJSUVZF1AG5Cw3ELllAlRIEdnyiLl1AlTT7ckmFy2gemQF/q++IuToJEyF+zshclQJ3m5uaS2iamHHEst9WyFrKg2m5OlN+Quom3eT4xHAtoEFPPLT84XGgUU+4to9xhcnQT0+lSjtQYYqTymWFPJS+4lNyhBPrEDtIF9ohvYtCnFyWrZHQM9uHGcyg9CrFNrAqlGqAAl50NhJSu2rSqxIN07hQ52OwtGVKsqmz2Z6eZZVLA2lF6ovn+fcSZ08LOKMm8DYRzHfq8tU6Ni+ktTUrMyqCky7y2kuKYWDfcBWygfW0q2FrRFLERqzlHg0TmGS1sBh6VfUpRqJNNcna9n+dzm3oF+Q3+Mb3PK0CGn3F7eZibkaDN4Ly+GJ33HZx9TUuyQFFAGpRPYL7e+OTFYr6Okkrtn0WQdn/repKVSWmEeNuLfRfMuY+yylMP0NyuUBE3MqZsXJWwWopvYqFrctyYyw2OlVqaJpbnrZ32SoYPCPEYWUnp4p2e3W6tw4viUJPLesMUj74pphCUJRrDCvr6faI+ffGs8ZT192uJyZZ2ZxcKSxlaK02uovj5tflmNr1GbrtPVT3ZpxpKlAktkb27DfmO2JhLS7noYvDRxdHu22vL88DAUPENSolbGF6/MtlpA0tvqG42BTv3Ed8azhGUdUTycLjK+FxX0XENWWyfw3Mo3ktWsw8UNyWDQDMzjg6xtxJ0IvzWVJB0p7Tt+iKPExo07z4I65dnMRmmMUcL9qXFO9vF3V9uphajgOYwxTZqqS9VaeelUqUR1X4NaE"
        data .= "87G972Fx8LRoq7bVkeRjcjdHCynru47+DsdZwBx04pmpmRw3N0ylyUmpKGRVas688WAE2K3NFisXHgd9z2x5dTKoOLndt9Fb3H3GV/yj4yUqeHlGMYbLVNyk1ZWvK28vc+rNakc3s0c8cU1fC9ZclqhTqkwomX6spYkVoFmphrVdSCFaQe1QUQR3dPcYfAwjNbNe19UzxXm+ddqsTXwlS04VE9uEYNfZnG92t7X5tNprpjsX5B4ho1O9NYfZnGgR1gZJSpHjY8xv/RHRSzChWlpex42P7F5tltPvqTVRc7cV6nx9W/gGXzD+G3RL1OmuJMvOJcVLzCCnVa10m/7mx84nE6Z/ZfI6+zUa2EjKNem01K9mmr8Nt/Lc9frzXwVVsLGq06oB/wBIlyG5bQdVyLaVDkLHn+ePlHQqQqaWj+gfrfA18J3kJXuuHPyf4nmTiSEtWZelYZlNC55Uyp0C+7bekgk9wJ/0Y+gyq8HKo+H4n4p2+VPGrD4KnZ1XJvyjbe/RP8DUcKYZxRgKeFewVjaZptRDSkddLJ0pUk80kX3Gw535A22juq1qVeOmpC6PAwGQ4/KZ9/gsU6dW1rpWXk9+Hn52NFr9Pr9Rr0y/WzMzU/MTKjMPOXcW84o3Jv8AaJJv43jqjVpxglFWSPlcVlWNrYucsRJyqSe73bcn487ktNpM9giuys/ifB63UpXrElU5ZaEvJ8ja/wAx3g8opUqqvBxpy9aOjBZZLK8VCrjKF7P7M00mvLa/w6pnoOl5h5NPVSXk5Gp0xqbb2YIlwgNkixSlzTpGxtsY+elQxii207H7JQzXs3KvCNOUFNcNrWvtZStbw2ZuTLRfWEJWlPitQA+ccbdj6SK1OxzbOXFNPpVYdlJ9zT9HNAOoT6xJWNQIt2EWseR77R62BoylC65nxfaPNcJhK0lVl/RrdcXd7rbx2s+D62Ot4E4XMocTZL0qn4gw4hyZqMs3UZipsK0TAedQFnS4PsgK0hJumwBtfePNrZhiaeKk4vZbW5WR9llnY/Isb2epRrUvSmlNyW0ryV9n0V7JcOdrnz4EeyfyAKIEiiAFECRYAIEiwAQJC362gAgA5QAsAEAFoAUCBIogSOA7oEigQJF1HTpHK94ADEoBa8XAWgBbd8CRQmLE2HBPdEk2C0SBbQIDT+totYmwBN++JFhQg84kkckKSkpH2hvdI8/dCwAIi9gOCPdEgNHj4wAujfnAkOribk2HpYKjyi1wkSty/wC1iC6iWEySktpdNtKiQNxfbw7OcCyiSty3ZaBdRLDcrvC5ook7UrffT7rxFzRRJ25QA/V90GXUSy1Jmw9W3uiDRRRYZk72IT7zA0UCw1Jg7kQLqBZakrnlaIuaKBYbkR3bxFy6gWGpHstb3RFzRQLDckDzHjziC6gSokN/qjxiLllAlRTzy0/K0RcsobEqZDVyHvhctoHpkO3TEXJ0E6KNMKl1TiZZwsoWEKd0HSFEEhJPIEgK2/anuiLq5KgIKffcI/2wuSoEkvKvSzyJiWWW1trCkLSbFJBuCPG+8L7E6CSdbnKjOvVGoPKefmHVOvuuKupa1G5UT2kneCslZDQWHahX5iloocxWZtck2oFuTXNKLSSO0IvYHn2RFo3uaOVVwUHJ26X2L05jPHNRwVL5c1DFM6/Q5Oa9Jk6W+8VMy7tlDUhJ+p9dWwsPWO28QowU9SW5rKviZ4dUJSbgndLkvL2lHD7NNka9JT1ZkfSZNmbbXNS/98bCrqTvbmLj3xMrtOxlSjCNSLkrpPc6Hirh+xNiqfqOMaJLSUoz"
        data .= "OTDkxJ0tRKXA2TdIIA0pUR9m9he20cCzGhCSg77cz7mXYHN8VQeKhpWrdQbaduS4WTfS/nY0/BtWaw669Tqm2ptC131ad0KGxBHP9FovjKEqyUoHndm81pZXOdDEbJvjbg1s7o61lnhfDGN6JNz846JlHWql9CVWCPVBJt2/W7dvCPGrd7Qmk9nxP1bJoZbnOFnNPXG+l+xdePHyKGZ2D6dSplVIknFBmalDso3KCbp/NeFGo7qXQZrgqVNulHhJezkcqp2WOM6zXDQaRSTMPBOsqQ4kICL21EkjSPOPX+kUlT1t7HxFPK8ZWxf0anHVK19ny4XfRefqIOIuqZbYwxRQcE0aVpiahTk+izSqEFOB51RQlLOsNpvZQPfus7je+mAhUp05VJt2e+/x4s8ntnicHjsbQwmFhDXD0W4O927JRvpV7Pz4nd8MZFTlOwY3hOqZiVlDfoyWVM05bTKEJAtoB0FRAG25tba0eRUxsZVtcaa9d3+J+k4PsjWp5YsJWxlW1rWi4xXlfS5W5bvgcHzuyHmsvJtFBmKm/N0mdQVSToVoICSLoVbtTcdpBBG3YPbwWJpYuDdrNcT8o7W5HmHZ+pHDyqudGa9F8HtxT8Vt4NW8lq+DuE/H2O5Z6awU2j0do7rqDgbTci9kqA9Y+7a4ud4mtjsNhnpkznyfsXnea0XUoxSj/edvw/PM0/DuMsV5aVScYoc20y8XOqmSWkuA6FEWFwdr35RvUo0sRFakeXg8xx+TVpqhJJ8HsnwZ23K/MJ7N6hJw6pltusTbxky2gHQdSf2XtskC5P7kx5FfDfRaupfZW/8AsfpWSZw8+wnctJVZPTbluvteCtx8jW83sH43yzwlMViv0JyUvMolpVxxYs48q5ASQfW9VKjcbbc466FelVmlB3PF7RYHH5Vl0p1oON2op3/W47epN7dDmMrm3jmjgqbqD7aVfW9HmloB91zHbKFN/agmfALNc4obxrzXlJlKYxjUaxNKnkzcwiYVu66p8la/Eq5mNFKEo6UrLoc9CtWdaVaU25vnd39vE3fAddq9TljJ1WTdu02FJmlg/hAeQNxubdvbHNVjFO6PtMpxeIrw0VYvZcXzNiQ4tpYcbWUqSbpUk2IMZNJnspuLuh2cmM5Cdytl6bPTLC6m9MJCEKSFOBCSbuDb1bj1b7Xuod8Y4Wg44ptcEU7R5jSqZLGnNp1G/XZcX4dL8911OXS2EzM4LmcZ/fDTEejTyJb6McmrTbmpJPWJbtugcib87x6TqWqqFnur35Hw8MFry+WK7yK0yUdN/Td1e6XTxOrZPZzYGomE26BimviUnWFrKxMNr9a5ve9jv2+N48nGYepOrqgro+57O9osrwuXqhiammabvdPe7vfgZagZsUzN2pVnBGHqK45LejKQKk+kdUW1J0lSkGyr6ibJ7QN9O9sJ0JUIxnJ79D0MJntDP61fB0Kd42a1PhZq12uPHgua42N0RjfNrK3JqWwpgWoSlSmqMhKWZiflSXFyqAfwQSlVioCwH7UW57xjGnh6+J1VFZPp1PdeLzzJez8cPgpKcqXByW7iuSSdrrgvBW47nhoR65/J4ogSKPOAHCBIQAQJFgAgSAgAEALAAOdr2gBSAFEA3F+ffAABAkUCBI4ecAKBAkLWgSL5RIARKAo74sBQmBNhwT4QLJC2iyJFAiwAJgBQm4iUBwR3RZAUI8IkChA7YCwoSO6LImx3Wf4fsp6JwCyXELUMSLdxbW8XGSp8o3MAIYZb61K2VNjmopT1pUeQLYFrnVzKtUeLdNLZI+mllOBp"
        data .= "9l446Ur1ZTsl0SvdW99/L18M0bC3w7o6z5uwobMCRQ0TsIAkbY35RYlImbYubkQ3LKJYbl/2t4GiiTty3eIjiXUSw1LX3tA0USdqVtb1bwNFFIstSpsLxBoollmVNthA0USy1J77DytEGiiWmpM9o+ULmiiWGpLuT74qXUC01Iju+URc0USy1JE7gbQuaKJZZkR3RFzRQLDdP2sBEXLqBMiR2F9ogsoEqJDfZBiCygTsU5CnUpWdIKhdVr2Hf3mIbJ0mQxFQaTS65M0+g1tNUk2nNMvPpllNB9NvraF+snfsMVjKTinJWLKD5lZMksJKLkJJuU32J/UxNyVAUSHeIXJ0D0yG+w7Yi5OgEyA5EQuToHCQ8IXGgPQB7NvKJuNAegAb6eXhEXGk7blznZQ8cT7eGjJTDNTS2rrwUDqjoG6gq97Hut2++PnsTg5ULyvsfvmR9o6OawhTlFqo1d9OG9jHZo5KYcVhepYgw3LLZqTDDsyFLfUpL6gCohQJsL+FrRvhcdV7yMJ7p7Hh9pOx2WSwFbFYeLjUipT4tqVrt3T4X3ta25wzBlfxrQ5qWnKLOzrE8AlS0pBBKgLkKRyI53BFreEepWpwqtqaufEZbjZZfQjVw89Nlv5+K5+TNxnJbMDEMwutzmKlB59IOlwX8thsgeAEcVSeFhLRGOyPoMBSzrFUHiMRWeue+/TltwXkkYvDOJsXYZkcXUyVcmFTs3QJhtKkG60vgeosK53sVWt3iNJwpTVOXJNGdDF43BxxVOF+8nTktuN0tnfjzsvFo4TgXESMIY3o+K3ZcupplUYmltDmsNuJWQPE2j1qsO9pSh1TR+Z5bi1gcxo4lq+iUZW/wtM+h2GMTULGNClsTYaqTc3JTjeth9o3BHce4g7EHcEEGPjKlOdKbjJWaP6mweMw2Pw0cRQlqhJXTX59TXJ7HH+KHFVIrs3IYYpjyH3JFbjk0ts3CFEABF+/Y3HlHuZTRnTjKctr8D8k/lHzXC4utSwdFqTp3cmuTdkl59fUatlJnDiHLapTorCpqpyEww2iUp6XEoRLrSLagdJJuAAfLt2tbFYBVklFWfUrkHaxZc5zqzcoNK0LpaWvVd3/ADc5BjnLes1XEM5iWjyDbEnUZ115plRUEtFSiooSq1lBN7d8erSTjTUW7tI/OMfKGIxlStTjpjKTaXS7vY3LI/EM/kg+7UZGjSE9Nvpst6aQu7W3JshQttzJF/jGOKwkMXFKUmvI9fs/2ixPZ2rKpSpxm396915Wf4GF4lM0MX5mvSE3iNTSWJdaxLy0ugpbZJA3FySVEcySeW1hE4bB0MJG0OPUwz7tHmXaKvGeKaSj9mK2Sv5ttt9WznmFKQK9ian0YyaXxMzjbZaUSAQVC97b2tufARrWko0m3yPMwGH+lY2nR031SSt6zp+P8oVt0ByXmaZLsttouzNSyBZogjba1r8rdt44KFeFWoopn2Oe5KqGXTlKCSitmuX/ADwJGMDVPL6mydBqkgplZk23kqUmwdC0hWoHt5+47dkW1wm3pd7OxthsvrZdhKVOpHS3FPzur39/4Eby59QLdNpMxNvWOhplsm/nYGw90XUYvjJLzMq+Iq0lanSlN8lFX+F9jUKThh97MJlOaNOm0MTLqi+1KsOFY9UhCdITrtcAbAm0bT1xwzlSafjfY+ZwajXzlRzOEo6nurNPhskrXt5bnY8keEaSxK5P4urFILdPVOkUNmqawtTab3UpvbYnYBYv6u43jycXmU4pQi97b2+fyP0bs72HoYmVTE1oehq/RqV72XNr8Jb7"
        data .= "bozlM4QXsX5z1up5i0BlGHQzLdUtpxIXPvJSLhCknU2gAWUbAnkO0jneP7vDJQfpfA9Cn2HeP7Q16mOppULRtwvNpLg07xXKWyb4Lmzo1XyDwThWll/LDBspT3hYTLcoghT6Be1yT6xFzz33McaxNSo/0krn1kuzeXYClfAUVB87c0vjY0yruCgTkrIVxK5N6eUtMm3MoKC8UgFQTcbkXHxEdEISqRcoq6XHwPFxFalhK1OlXemU7qKe17cbeR4OG0e0fyIKIEjhACgQJCBIsAAgA84Eh5wAsAEAEAKE33A7NzAkUCAFAgSOAgSLy5wJDwiQEAKB4RZAcBeJJQ4CBYUDtgSLbbfsi6AumJA5KN7E2F94kEsyzLtzC25V8uthVkOFGnUO+3ZEx4AaE7RYkehvWbagnYm6vLlAlITTAmw4I8IskSTmbn1yCKW5OPGWadW63Llw9WhxQSFKCb2CiEJBPMhI7hEpJbltUnHTfbp+fIjCB2iJKjg33d8STYkbaJ5CBZInbYHdAuok7cvfc9sC6iZnDdSYw3iOm4ik5UvKkJpiZLL4GlxaFhZSbfZNorJNpo6aEu5qxqJcGn7DrXGLjjIPNnFtKzKyVpq6bM1GRUMR0hch1HUzCSNLnqjQoqCiCUE/sdzurfnw0K1OLjPfoe9n2IyzHV4YjCLS5L0la1n16b+HQ5I1Lbb++Ok8RRLLUr4fGBoolpmVSDygaKJaZlL2BEQaqJeYkpT0QLDrgf623V9UNGi3PVqve/Za3bfsit3c0USZmTG236/r+SINFEtMydwDaBoolpmSFwbfKIuaKJf+hpuXZbmZiVcQ27cNuKQQlenY2PbY90VunsaKJMzIW7Ii5ooFlEgAeXziLl1EmbkbjZMRctoJkSJJtp+X6/qYi5bSSIkNh6vv/X3fCIuW0EqZAHmIi5OgemQHO0LsnSPTTx2o7Ii5OgeJA33RC5Okd9Hq9n5wuToFFPJ+z4becLjQApx7E9vdC40CfRx7hy/X80LjQYt+cmMA4hlsYUWopYm0LJSytOoO32ULDsI2PysYzq041YOMuDPeyjMcTgq0Z0lvHny8mZ/EXExXMR0s0ZyhMyjTydM04w6VLUntABtYH3+cclHA06VRSbvY+mzftJjsywMsPCKgpKz5trp4X58TmWG87pGp4mboz9Fdkw871LL4fuoKPqgKAAtflsTa/vj1nTaje5+XRxClU0NWNqpeeWDqhUEUGnNzk3Ol8MNNS7As6e1SVFQGnxJHfHk1cFUi3K6txP0TL+1GDrQhQ0ydTaNkuPindK3W5tErTXZWoO1ZaUBTybOoRckWAtv28oxlVhKiqa5HpUsDiqGZTxk5JqSs0r7Lbh14b8DSKHgjLvHuLXFVPCEvLuuL1BYmltNlRUB64CgkHe99uR5x1zliqNJKEm/UePTwWQ47Gaq9OMXJ7PU4pu/PdLx+Jn8o0Z45eZxTU1i1uep2EZRMwhUo++TJqaCVBhEsm+lStWixQOWom1zFK0MNiMOo095u2/Pxb/3OnKq+fZHnc62MvDCxUvRb9Bqz0KmuDd7fZ5XvZXNTZxNTcTZgSuXlAJM7PTqZfrQkdU0pR3BN77dtgeUejVk6VFz6I+KyulQzDNYYe283ZdE318EZrOPh6zVy7qNJq2E8SO4hRUqgmUTTmZLq1IcKVLAtqVdGlCyVkjTa5sNxx4TMqVVSU1psr3ufTdpOxGYZfOlPDS73XLTpjGzTs3wu7qyd27W57HQJnDedmF8rZrAD+EpWpUucmEvJlwgPPyjxt6zZQoFJ2Fz6"
        data .= "wG/YTeVjsFOpqUrNe8T7IdpcNhu5lSUoSfK0nF9bJ3+KOZ1XCmIaE6GMQ0CakVqF0iZZKdY8CefujuoYinXT0vgfM5tkmKymcVWi1q4XVuBip+hylQZMvUpVDzRNy24DufMbj3bxoovU3c4p1qTw8Kfdq8eL6/jv5+RuGW+WOD8MNN1+QoBZnnEqGt9alqbBJHq6vq3HbzsbXjw8ZXqSqOGq6R+k9ncpwVDDQxSo6ajT4328r8Lr17lPOzM2lYNkEYem6Q5Nu1FhZ2WEpbSNgq5Bub728OYi+AoTnU7xO1mYdrM1oYTCPCThqdSL8Euj8bPe3hxNcrXEHVsWyFIy8xC236PT2kmSnt0rWFIToSscjZNgFfG/OO6WDp0qsqsOfFHz+G7VYrG4SjgMVa0Noy58LJS5cNk/b1NsytpznWTFVLo0aeqCAd73Buf1748/GT4RPr8lpO8ql9uH4m6sUJ/EK/o5imGaK9i2G9Xx7vOOHX3e97Hv/RVi/wBG4ar8rXKfD3xY4IkKC9lzmdUZmnViiTcwwXZiXW6H20uqtdTYVZaR6pvztcE3sNsRl9erU10VdPfY8js327yrC4R4LM5unUpOUbyTldJu26T3XB342um7neKRWKXXqWzWqPPNzErMNhbL7SrpUk9v68o8ydOdObhJWaP0zDYrD4zDxr0JKUJK6a4NGqYy4gspcGUl6ozONJCcdaCgiSp00h91xY+zZBOnfa6rAR10MtxteaioNeLVkfO5n2z7OZXh5VJYiM2v1YSUpN9LJu3m7I8iZw5y44zkqUvO4mdZbZkVOegyss3pSzqIJN+ajZKdz7OwG8fZYPAUMFFqHF8Wz+b+0vanNu09eE8U0lC+mMVZK/vb2W/htY4GP13jyz89FHLnADh4wJFgBfCAAiBIQJDxgBYAOUAFvCAFtvACjltAkUQJHQJFG0CQ98SBRAB5xIFSIsSh6RAshwECRbRKQFA7ouB6UjwgBwTb4RZAUJHaIktYUJHdEk2F03gSPCDzieAHBHdF7E2HabdkCUhUpubCJ4E2JW2bAajAlInbZvyT8YXNEiw2wOwG9oGiiWGpbv8AyQLqJZbl99h8og0USw1LgbaSffA1US0zLd6fOBooltiWO2kRBoollmV5ADe0QaKJcZlCbqKeW5v5xDNVEvStJmXpdc21KuKaaKQ46lBKUFV9Nz2Xsbd9orfkbRpyabSJ2ZPuEGy6iW2JO53HlFWzRRLjMn2AWiGzRRLbMl22iLmiiXGZH1uUQ2aqBdmKOJN4M9e07+DQrWyvUn1khVr94vYjsIMUTurl1HYciQJ+z8RC5bSiZFPv+W1oi5ZRJ0SKNGkN+tqJKr9lhYW+PxiLkqI9Mj26flEFtBImRFtk+HOIuNA8SPcIi6LKA8SKr7CFyVEcKebA2hcaRfo/vT8YXJ0EpZvJpkhKteq4V9aEeubgC1/Z2uB33hfe40EXoHh2wuNBx/iBy/xxVsTMVekUx+ck/RktoDAuWVgkm47L3B1fojpozgluebjMPiKlRaFdE9Mw5W6fQm53EKFSzMuyn0udmQQlPIX33VvttzMYyd29KufSUatOjRiq00rJXfH4E1P4dJFydcxGzilU0282t6QShgIGtQJQoqCjcAkHYC9vdFo15unaUbM8jEZdh4YxzpVdceKdrcd/XY5xgmsP5bZhS1RrdPcSqQfW3NsEeskFJQq3iAbjvjavT7+g4rmcWVYv6qzSFaovsvdeDVvxv4nVsUcSeEaO42zh+ScqpUgKWtKy0hF+y6kkk94t748qll1Wa9J2"
        data .= "Pvcd2ywGHaWHi6njwS9qvf1eszmCa3JY5oIxDTqY/LhxZStt9q1yO1KuS0+I98dTrRpVNE9jwaWXVsfg1icOm03umrNeXJry9hiM38L4xxDhlFJwbITM0+5NJD0rKIKnHG7HYAbkXsSPDwMdEakI+lJ2R5NbB4vESVGjBym3bSlv7CPIvhCzNXjOWq2OqbN0GXlFJmGJtmbbLwWkgjSEqUUqvb6w232NrHixeZUFSapvU3sfXdm+wubPHxqYyLpRjaSaavddLN2fn7z1qiSaS81NPPLcdabKErWob3IubCwubDe3f3x85q2sftyppSUm7tbe33E42ipsjXM26XTapl7U0VJtJDMup1lR5pcTumx7CTt7yI7MBOcMXHTzdvUfO9rcNhsT2fr98vsxck+klwt5vb1nn2j05Ca3LtvtE/hh6mnmewW87R9PiJN4eTi+R+E5TRgs2pRrL9ZbPry99jD5l54T2FHi1R5ZpR6xSGQ4L69PNR7h4c48/D4GNSN5H1mddpamAdqST3sr+HF+RqVMzXp+ZtekqBmfh+n9S8+GpaoMBaDKKWQNSrqVqRe1x3b72jpeGlhoOVFvxXU+dp57RzrFQo5lTjZuykrrS3zau7rr4G+1zhuwg+xVW8xcRTFAq9ObT6ClppLjc03pVaw+3ciwsRbe422fTZ1ZQ7iOpPj1R3T7KYPB08R9aVe5qR3hZXjJWfDrd7JXVt+PLklQzMn8uEqouCsQPvTYNn5t1YcQi32Qk3SSPI28ezprU6E1pcbnxlLOsxwM/wD8eq0/O69juvcZ7KriR4iZYT0jQsRMKZm1Avzk3T21GXVa127AC9vskFPbYXJjl+rcPWktuB7OA7c9p8JGcadVPVzcU7Pw2Xs3XgRStAYpyXCgqcdecU5MTDqtS3Vk3KlHtJJMezThGnGyPlpqU5OUndvdvqydM9WZOTcp8nVppqXdv1rDb6koX5gGxizhCUtTSuXjiMVSpOlCo1F8Um0n5rgY12S3vp7eyNUcTgVXpPtA7OyJMZQRx8d1/nHz58yOEAKIEiiAFgSHnABAC+UCQ/XnABAC+cAKBAkclJVy7BAkAIAd5wLC2iQH684AIkBaAHpESWQ9I2iSwtoAdaLJAclO3KLEjwns/PAIcB23iUSkKAYsiwoTEgclESgPCQIskWsO0xJNhyWydhAkmbZ7vywJSJ22ST+aJNEiw0yeQEDRRLDTAFrxBokWWpcqsSIGiRZalz3QNUi21L2MDRRLTMtsOfhEGsYltmWv238LxVs0US2xLbjthc1jEtsSnZaIZpGNzq+VuYODKDkbjHAFblNNQqaUOyKy1qD5GhITfsKD64vtue0b81SE3WjJcj2sHiaFLLq1Ga9KXDx/44mgMSdxYCNmzzlEuMSm3KK3NVEusyfeIrc0US+3LJU0htMsgFN7uC919197cu60QaKJZYkQTyue68VbNVEttSXLbtiLl1EmbkT7P6/qYrcsokyJHb6sRcsokzcgO6IuTpJUSItuj5RFyyjsSJkDy09kRqJ0kiaer2fKI1EqI8SF4XJ0jvQN789/GFwoiinW20/r+phcnSL9Hj2fdaGoaRDT+wjwibjSYtFeoLuIV4XRM3nEpuUaDa4Goi9rXtvE8rlnSlp1FityVJbpMy7X0MmSQypU16SkFvQASdQVsQLGCbvsZzjBQblw5nHqVxY4YceqEk/hx1ltkOfQymj6ryUj1ELH9zJtzFwL+G+6pNvieLTzelKUouPkcpxLjCv4urSq7XZzrn9V0ApGhAvskJ5WH+28dcYRirI4"
        data .= "alarWlqm7myP5fnFeAZbM+jzDkzNKqy5St0tlsFxHJSX20IFw2QQki1grkbGyedVnGu6TXK6f4HtSyynXymGYQld63Gcea5qS56Wtn0fDjZeg5KWlpOTalJJgNstNhDTaU2CUgWAt2R89Jtyd+J+v0VTjSiqf2bK1unI37JqRlCqdqKmwXxoQkkbhJuT8SPlFK8591GL4bnpZBh8I8xr1opd4lFPwvf42XsRoGI+KrFSMROpw5TJIU9l0paRMNqUt1INtRIULX52A28Y7IZdTcPSbueRiu2GMWKfcRjoT2ve79/58TaHs338Y4OaabpaWVzLaS871l9wd7C224jhlh+6qtN8D2vrmWOwStG2ribrlzVZyqYXbfqDpUtpxTfWLO6ki1iT8r+Ec9VJT2Pdy2tOrhU5vhzMhiilylaw7OU+dYS42thVgo2AIF0m/ZYgG8TRnOnVUo8S+ZYTD43AVKNdXi15cN078rPe55sM1U52vJxphKVd0UuZl/Sg+8AS6XPUGgquR6tjblb3x7sdVOm6c3xv7OZ+VThTxGJjjcPC6g4NttX1X9Hi7vgVM9+HKs43mXcXZUOs1FAUt5yjhYRNMhRBUlKTssJPKxuQbWJ5xg8fCmlCrt48jPtR2TxOYyeJy60+LcOElfjZc7eH/Oi5R8LWa+OMZSkjWsGVKkU1qYSqoTtSlFsBLYN1BAWAVqI2AF9zvYbx2YnMMPSpNxkm+Vtz5fI+xud5jj4Qq0ZU6aa1SknHbna9rvpb17HoTjRmqRK5fzUzMzIafbpb6UrSrSrUooDYv+7Bt5nvjw8uc1WWnr/yfqX8oH0X6nm6nFRftbWn3/iePcvssqljF0T82FsU9CvWetu6fZT+nkI+mhByP51oYeVXfkdXk6DI0iTRIU6WS0y2LJQkfPxMdkUkrI7+7UVZCKkm+sT14UEahq087e+LbpFHG5Tfkk3OlJI7ItuYuBVdlOdh7rxZMzlAqvSe/wBWLmMobHCo+fPkBRADhAkOUAKBAkBAC8oEhABAC++AAQA4bQJFAgShQLQJQvKBItokBEgWAFSN4Eoekd8SWHAW2iSRxSQbEWMSgOSOz88XLD0p74EDgPGBZIckC/rg27ReLLckUJHdFgPSjvESWsPSi3ZFi1hwFokDkN72tb3wBMhqwtb4wLJE7TJPMfGBokWW2r8uUDRIsNsAdkDRIstS9tzA0US0zL37PdaBqolplgdg98DRItMS4TYBNoi5qolxmW7084rc1US4zLkger8Yg0ii4xLDlbsiLmqiy4xKdtohs1US6xKctQtFTRRMlLUpJk/Sg+2CHAjqb+udvrW7toq5b2NUizLynbp+UVuaqJdYkrWChbwiGzRRLrEjyGm3mIrc1US9LyXcNvGKtmiiWW5I2sBFbl1EsNyB2NvdeK3LKJOiQt/siLllEmRIjlp+UQ2TpJUSXaE+8CIuW0kiZE7erEaidJv2XmbMtgvDbuGqjgCm1NtalFLjqUoUSexy6T1g+B7IxnDU73PRw2MWHpOnKCkvzx6mnVBAqM+9PJkmJdLzhWGGE2bbub6UjewHIbxonZHFO0pN2sRin7cvlDUQojhTxztC40gKeB2RNxpA04cgmFxpKScIUVurqr6Ka2JxSNKpgJ3IsB5ctr87bROraxaztYdVcG0/F1Oew1VaamZlptHVvS6yQFDz5jvv2WuIh1FTWpvgXpYCpmNRYaEdTltb8/E5PW+AxGG5qcxJhqsCosJYUWaPMMEuJO1wly/rm17ApB5bk7xnDM4SkotW8T2IfyaVsEpV9ans"
        data .= "/Qs/c+b422XtOUSGSNZq+KmcMyNQYbdmH+qbZmnEtOlXagBxSQpfZpuCY9SWKjCnqa/PqPkodmq9bGqhCaTbsk2k79Em0m/C6OtUbHuVWT6JLLqpUpdKTLpcamKpUJcGZmJgLCldZ1d9CASbC5HK52vHDGnOtN1ZO990lwR9FmGPwWRYOngKUdFrqUpJapPne17Lfhd8t9jbay0ccYRnHMsq5JTM6+wUSMzLzSFIDh5esLgHz5GJcKKlqqLgceHxmPrUVQwdXeWy3Vrvx5Hn7BvEznHgZbZpOKOuShR1onmEvdaOelSlesR5EEd8d1XB0K0dMkeDlnaTN8pxHfUKm7433v533/HxNnm8QUHFaWcSUCSclUTjXWTMos3Sw/qIWhB5lFxdN97Gx5XjmjCdP0Zb2+B9S8XhsdGOIox06ldrpLml4dOdjZstMQ1N+tyeFFuJW1NOpZl9VhoWo2Tv3E7e+OXE0YODmuKPaynGVu/hh+Kk7LwbOtVSo1Sh0ZeB5MpaclHSaq7LzGrX1qQW0q29QaUnYfWufKKYOlh5tVHu+V/AnP8AGZ5hNeFb00tk9Nm91wb4q65bJrruYd6s1t6RNMeq82WCjQWlPqKdPda/LwjGEasKzno38j0a9bCYjARwzrtQdkvTe66bv1bmFfpUsl8zDbCNZH19IuffHs0JynTUpKzPgcxoUsNipUqM9UVw3/K2JpTEtQwnMJxA3UUMiTBcU48QEBIG+o91r3ik8Fhpppx4nTh+0Wb4KcZxq/Z33t73xa67mJr/AEkWGpSWmJfD+XszNTSLpYedmwhhZ9vkVWvvawJHaI8v6oev7e3kfRVf5WsOqD0YZuf+L0b9eF7eHvOXyUvmbxA1MY1zbrDppqnutlqehIaQ73WSOSANgo3URyPbHsYfC0qK9FH51jcyzftDV77HVLxvdRWy9SXTgm7u3M3lNLYlWUysqwltttIShCEgBIGwAHdHcuBm4JKyIHpIC/qxZGbiVXZMja0XRlKI2Qo8rP1JmRnZ9uTaddCXJp1JUloHmogbmJcmo3SuZuBjpuQQh1aG1hYSohKxeyhfnvF0ZOJUdk73/PF0ZOB50THgHww4CAFECReUAFoEhtAkUeEAEALABACiAFtaBYcBAkUCBIvlEgWAD4xIACAHJHhAlEiRaJRccBEgUDu/JFkSkPQneLE8iQAwJSHARKJFCSeXfFkCRKIkskPCQO+LFhwSSdvlEgelvflEk2Jmmidk/OBZRJmmrbkQLpFhtkqgapFlpkp5DeBdIsssjtgapFplg90DRRLbLBOwFvKBqolphgX9XfxiLmqiXWpVTatCkkKB3BG4MVuaKJbYl7RBqolxiWPZEXNVEuy8tbbTFWzWMS8xKgC9oi5rGJuuXWTeLsx6XVqxQJRAl6PKKfmX33NKSQkqDadjqWQm/YBbci4jGpVhTaT5noYXAV8VCUoLaKu/l5mFl5S/JMWuYqJelpMbGwJ8oq2aRiZCWk7kbRW9jVRL0tJ22AMUuaqJelpHvvENmiiWmpL9rFHIvpJ2pK+9vlENltJYRI7biK3JUSdEgPZiraLKJK3I33CQYhsnSSoke75RGosokiJLuERcnSPTIEfZO0Lk6Ryaee1G8LjSi9L4aTMUWZrJqcogy7zbYk3HSHndV/WSm24Ftzfa474rrtJIW9K1ip6BbbTFrk6RDIixumwhcaTljfEVTHMRCVcoOmnF3QJrrbrCb/XKbcu3T+WOjumkW0IzNBzpwtVcaU0SVQXLyTJeRNCbbS2CpwIS24DfcAjTuQQFk2tq"
        data .= "I58TRnKi7cT3uzWIpYPNYzq7Jpq/S/A6yCCAQdjyMeKz9cRw3M2sZbUXMdrHzdCM5PsvhxjUtKm1uIAAeSCn1SLCxB3IBtHrYVVp0XSb2/Ox+c57PAUcyjjaUU6id1dXV1+suFvO+/Gxw7M7LyvZo1yo45kMUqmpxa1POU6cllBaUE/3NTSSkgdpUG7bc49GEo0YqFtj82zjKMyzfEVMX3mub3cbNbeFrqy53a9ZruXOCsSUWrrqk7OztNWxYNmTmy2pw8/roPIeBjWUk1Y83Ksnrxrude8dPR2v61y8mZUZVSdUr7SU1dUvLzEwkOjqtSmwVb23F+fbFniHGDdrtHp/UFOtiklPTFvpdq/rNgxTX8v6BicYLw7SJ6mNyDSJdaZ9aV9a6Ni4FI7FiytwN1HlyGNGNapS7yTTvvsepisZleDxf0OlCVPQlH0rO763X3uPLjy4GxY0y4zUy4wHN5lGnrp7lPda6ldwp1ClLCesAF9Om43PIkWHbGNOvh69ZUr3uermeWZzlWVzxyjocGrdVd2v4W6vnYxGVGaWPsMNyVYxxmCZ7D2I0zTM0KlUVOqlH2RqSo6zdCidFrH1kr5bCNMXhqMoPRG0la1keL2f7Q4/D4hLG19VGopKWuV7NK6e/B3tw4p+Rkalxd5dybzkrJ0WqTfVrKUvoQhCHLG2oXXqsfEA+Ea0YzjTSlxPHzHO8vljJuhF6b7bWXq8GYOp8YsoQU0rAThPYuYqAFvcEG/xjY82WdR/Vh7/APY0fNrPKs5lBFMlGFSNNQElcsld1PLtzWe0A8h79zyHBjMdPFeitomzZJcPj1QSzjHHUmUy5suSp7qd3e0LcB5J7k9vbtzlK51YHLXO1SqtuS+Z2ieZemX3Jl9WpbiipajzJPMxrHZWPZcEkU3ZMG/qxdGTiVHpPe4EXM5RKr0nva0WT2M3EqvSfbbbti6M5RKrsptuPOLJmTgVH5Pe+mLoylA8wCPBPz0cIAUbQJF7OUAECRYEhAC+6ACAFEAKBAkUD3QJHAQJFgSLEgBEgBADk2HMXgSOQO+BKHgHlFkWHAXgShwF9rxdIskSITEgeBAkcE3iyBIlEWLJDwm20Cw5KT3RKsCRKIui25IhG3ugSkTts7+sPlAukWWmNSAvUPrW03384GiRO20LW/LA1SLTLNjygaJFllm/MWgaKJbZZvygapFtlgcgIGqVy4wxYWt74ozVIuMMX5iDNUi6xL32tFTRRLrEsOwfGIbNlEvS8ta20VNFEvS0ruCR5xVs1UTo+XWcdWwHlniDL6nyAKqyR1U2DYsBSdDtx23QAB3G5jCpSU6ik+R62Fx08NhKlGK+1z6cn7jVpaUG1heLNnHGJkJeUPO3mYq2apF+Xkyfs290VbNVEyn0LOyRa9MknWuubS611rZTrQeShfmDvYjaKak+BpFJluXkbi5HxirZqolpqSA5iK3L6Sw1IkcxFLllEsNyPck/CIuSokzchfs2iuqxZRJkSFxv3RGotpJkSHemIciyiSIkO0JERdk6SRMhtuIi7J0jhIjkRC5OkcJE9oMRqGkPQSBbT8oaidIhkRb6sTcjScf/AKkORmKMUTdNw9mRKqnHA4U0uTqbLimV2PJIJUQk76ey1iY6u8rRjdx26mUKtCrU7uEk5dE1cq0XJ7DGV1aFZzRxbTlS6kOIlZMIUrrtSSklSSL2AJ5A7kbi29Y4nv1ammevmGU4vLFF17el0d/z8C7nvmXh3LnIlyawFMtuN1TVT6aqUeNmVLQrWu97gpSFeIVpi9Ciqtf0lw3PFzHN"
        data .= "Mbg8G1CpJX2Vm9rrz6HBcGY2r+ZU9IYT+hXpqosyvVMqlW1LLyU73UkD1SBzPLyjqnRp4ZOd7Iyy3NMTm9SnhXByqJWTV3dLquXi+HkT44nM5cm8UU6o06SnqO682TJvGWCi6okpUixBB7PV573tuIUlhcVTabT6ls1rZ/kONpzpqVNtbO3F8Gt0/YbXnbJzGDjRcV4kohpqq/TGH5thlqyGJooBfSE80gKKSR2Fy0c+EkqqlCLvpfu5HudoG8vVDEYiGh1YxbSWylb0lblZ225XsXsFZVYrqc9K1Gboz7UuoIeb1NkFxJAKfIHbnaIrVbJxityMHRpuUa1SaUVvxV36uJquZ/DnnRijM6dnJTDDS5ebeSGZxE4jqg2lKUhSrkKBsBcWve9rx14epTpUFFvgfH5xh8ZmGa1K0Y7Se2/JJJX9S3Om4rylzWqmAWsH4g4kZ1imMsJTMFdOaTqAH1VPBSVqRfsUo32veOWNLDxq64w3PYxeNz/EZcsJVxj7tLfZJ2XJyVpNeb8zgONMqso8Kam5niFaqLqDtL0yideSe0akv6AfNQjtU5S4o+JxGEwlL7WIu/BX/G3vOczqJFEytFNfddZB9Rx9oNqUO8pClAfExY8yWnV6PAymDcv8Y5gVAU3CVBfnFggOOITZtvxUs+qn3mF7GtDD1sTK1ONzv+VXChRsIuM13G7zdSqCCFtyyAfR2Vd++7hHebDw2vEXPo8Jk8KNp1d37l8zp70nbcj5RZM9VxKj0kexMaJmTiVHpT9rFk7mbiVpqWQ4tS0NhAJJCUk2HgL7/EmLpszcSm/JntT8osjNxKr0pGhm47lR+UG+ob+MXRk4lV6U7IsjNwPJojwj80FEAKIEi28PlABAkWBIQAsAAEAKBADgIEigbcoFhwECRYkAASbAc4kCwAAQA4CBI9AtBFkOA7IsSOAJ7YlFkh6E+EXLEqR/tgBwTeJQJEI7ouiyRIkePzgWHJRAmxKhHh8oukWSHpRfmIkmxM03fciBZIsNtb2tA0SLDTdoGiRcEo6w4Wnm1IWk2KVpII90OJqkTss3PKBpFFtlnkAIGqRdlZRx1QaaaKlHkEpuYhuxokW2GCBcRU2SMnSqJVKoHTTqa/MejsKef6hkr6ttIuparDZIHMnYRVtLibwpznfSr2JmGlEBu4sCTygWSLkux9kD4xDNlEvy8sAbARVs1jEvy8tte3jzirZqkbtUco61RMrqNmpMzTBlKzOvS7DCT66NBI1HzKF7dmkd+2KqxdRw6HoSwVSnhIYhvaTa9n5Zh5aU5AJ+US2YqJkJaW2BI2PfFbmqRkZWT1b27Io2apGRlpPflFGzVRMst6oVHqTUJ15/qGUssdc6VdW2m+lCb8kjew5CKbR4GkYJcC1LyVxyt3RVs1US01JdtvHnFWyyiWWpIbXTFHIuolhuRB+z8ohysWUSw3JXF7X8/fFLotYmbkr7hMQ5E2JkSFjytFdRNiRMiAfq84jUWSJlUxTKghaLEpBFj2EXHyMRqCSJpGQkvTG/pFDvo+sdcGSNent032vaIcnbYNO2wwU8D7MTqJ0i+gdhR8RDUTY03PeXcOX7tMTMOtN1CYRLzC2VlKi0QpS0gjcBQSUnwUYvGeh6lxN8Ng4Y2p3U36PF+K6evn4HFFYDwaqVTKN4bk2Ut2LS5dkNrbI5KStNlJV4g3iVXrXvqZ7ssqy2VLu+6il4JJrya3T8eJqOPKtiCq4jd++StOz70uAy0+8lIV1Y3SPVAHI7m1yb3j0MOoKknFWueHmNXE1cW1Xm5NbJu3Dl"
        data .= "wSNAx7iGvVxMvlrhmUfqXWTXpbsjJy5ecS4lBSCkJBN9KlXHda/IW6YONN65bHxucVamJrwwuHi5y3bUVd+xes13BeZeJcrcQfT+FZ4ys82C2tLjAPaLpUlQ23HnGtaFHEU9M90eZl2c4zJcV32Glpmtt17mmd5kOkVmX6CEzOWTKqoEWUtNSIYK/a0lBUB+11H91HkrJ4yltPby3P0ql/KrOeGtLDLvP8Xo362te3hf1nJF8S2ZEpmMrMycnZeo1ApcQ3KzyVrlmELsClDYWNIFk237Lm53j0/o9GnS7uCt+eZ+eY/tFmOLxzxVaWqTvs76Vfklfb83uZaoccee86ClibpUrfkWKaDb8cqjNUKaOaWf5hLg0vUa3WuJ7PmvAoncyZ1sK7JNDcvb3tJSYuqVNcjmnmuY1ONR+rb4GHlcO5u5ozImZekYgrzhP7OW3pgDxKzcDzJizcI+BhGnjcW7pSl7Wb1hPgmzqxAUPVqUk6KyrdSp2ZCl28EN6t/AkRTvYcj0KOQ4+r9pKK8X8rnWcE8DuXOGUNz+LJ6Yrr9yOrcWGWQoW/uaSVHn9pVj3bGK942z2MPkOGpO9RuT9i/PrOoU/DdKociil0SmsSks0LNMSzQbQnyAsIJnrxpQpx0xVkTmSkBS3luOn0ovNhprqbgt2UVK16tiCEi2k31HcW3m71eBDi7mMflO9No1TKuJTekhb6vyi6Zm4lV+T8OYi6Zk4iVD6KepMpKytIU1NtKcM1NmYKhMAkaBotZGkAjYm9+y0SlJSbvsZuO5inpSwvpjVO5m4lR6UF+UXTM3EqPyh7tuzwi6M3EqvSo3tFzJxPHQjwz8tHCBIvvgAHhAkW0CQgBYAIAUQAoECRwgSKBAkW1okkWAFESAtADgOyBIoECR6R3QRYckRYD0pueUWRdEiERJJIBEgehEWSLJEqU+EWLD0pudoEokQjaJRZIkSnui5JK01fe3xECUidtG1oGiRZabsL2gapFlls8zA0SLq3ZmemVTU4+466s3W46sqUT4kwSSVkaRROy0eQEDVItstcrH4QNUjIU9T0k+mZlnVIWk+qpCiD8RFWr8TVK5dcImptybEs211jhX1TKbJRc3sATsByEVSsjWMbGzYTzDxfhHCtawdh2oCWlMQpabqqkNDrHW29dmwvmlJ1nUBz5Ha96SpxnJSfI7aGKr0KM6UHZTtfrtfby3MfLy/YBEtlIxZflpchI/TFWzWKL8tL7i6Yhs1ii/LS3K0UNooz4xBiCdw7LYSmao6unScw4/KyiiNLS1gBRHnblyuSe03zslLVzOnvKkqSpt+it0h0rKgGwFohslIyErKXINvlFGzWMTJS0rtsIo2aqJkpWTHMpijZqkZSSlGA0rrULK7Dqykiw779+0UbsaJF5iTv2XijZqolpqT2AtFGy6RZalCdwIo5Fkiy3I/tYq5MtYsNyR9m/uirkWSJ25C/ZFdRNiduQFt0mI1ImzJUSNh9Xz3iNROkkTIb7p+UV1E2HJkewiFybDzIFJ0qRbbkR4QuLMPQO5NvKFybHNeKzFFLwHlX9K1KV6xb9VlpeVJ2CXFKJJJ7PUSse+OjDUnXnpXQq8csulGo+DaXtPL9TxXWqhPKm01B5pOr8G224UhI7OXOPThRpxjaxNbHYmrVclJrokzeclcv8AHGI6vLY+/qcSuJKY/VESM83UHWkoQ2r9lmNKwQsNiwsBuVbcjGdWVKEdGq235Rx4h1qzUnDXdq97cOvqPT+XWR2QWHna3WmsCUqkVVdIWimzlNkEMEruFlB6sAHV"
        data .= "pA32O/baPNqzqVY6ZNtHs5K8LlGJliKUIqelpbcedtvJHPsR8H/D3iqrzNdruWzL85OPqemn0zswguOKN1KIQ4Bck9kbwxFWEVFPZHjYzLMDjsVPEVaacptt7tbt3fMw6+BPhkvdOXKxfsFZnPzuxosXX6/A43kGVfs/fL5jU8DvDOx6yctQT3rq82f+utFvpVZ8wshytf1fvl8y7KcJfD3TSDLZU0025B8Ld/8AaKN4nv6r5mkcny6PCmviZyl5S5b4cUF0DL2iSSk8lytKabPxCQTDvJPizohg8NS+xTS8kjJuyI5BPyiUzdxKzslY/Vi6ZVxKzsn4ecXTKOJVekyCbCLplWiq9KG3LsjRMq4lR6VuCLRdMo4lR+T7h8IumUcSo9Jm31Y0TMnBlN+Tv9n5RdMo4lR6TI7IumZuJVelD2p98XTM3AqPyRP1UxdMzcSm9JHlpi6aM3A8UCPFPyQcIEiwAsCQgSEAKIAIAUecAOAgShw8IFhQIEi2iQHOJAsAKBbnAkcL9sCRwEQSkOSL7RZEj0iJLIehO17RYsSpG0SgPSm/ZEkolSm0XLkiUxIJUItAukPA7BF0SSpbBXZJuL7G0SSkTNo22gXSLDTfbyvA1iiy03ve0DRItNN77CBqkWmmrG14GiRbYZAG/wCWBqkXJdnvEQapF2Vl1LWEpG5Nh2RW9zVIutS6kqKFAXGxtvEGqVy+200QjqWlD1fWKlA3PeNhYeHziDVIuSzNrKKd/KKs1ii/Ky/IkRVuxtFGQl2DsCIozWMTIy0sbC0Vb3Noo7nwo0vKGv4axpg7MYSKKhUKWhVEenNIUhSEuk9Uo/VWFFs2BuoC1iARHJiHUUoyjw5n0OTQwVSlWpV7amvRv4X4ePA5dKShPNPd2Rs2eRFGSlJUmw0++KNmqiZKUlDsdO8ZtmqiZOUkybHTGbZrGJk5WSIABT74o5GsYmRYkVWsU/GM3I1US4xIG/LtijkWUS2iSC1kttBIJ2SDew7oq5WRZRdiwzIk/ZHPuijkWUSy1IH2bX/X9EUcyVBk7dPJ7Iq5FtJO3IHnaK6kW0kqJDsKYjUSokqace0fGI1onSSNU8IcSpaNQChdN7XiNZKjvublnXVsN4vxPKVXC8sG2fopltxPV6CFgq9UjwSUju2FtoazvzCrRr1lKnwsjT/own7HxhrOHSalndkfR88Mt57AFZfXLpf0uS042jUZZ5JuhdjzHYRfcEi4veN8PiZYeqpo5cbgoY3DulLa/B9GecsG9H/ndKVxul4rxtQBRmljVOyxecmVN35JQpCUg27VKNv23I+pUzLDON4p39x5uFwOaUvQnKLiue7f4e/3nqbDOCqLg6gSuG8PyQYlJNoNstjc+JJ7STuT2kkx5Mqspy1M9xU7KyLa6f2FPnBTGhkLlP7xFlMaSJynG5NoupbDSQOU08tG3hFlMjSQOU2/NMXUyNBXdpu31flF1MjQV3KdvumLqRGgrO0625T8oupkaCs7TbcxF1Mq4FZ6m25jeLqZV0yo9TrdkaKRRwKj1O2tp7IupFXAqPU65uUxdSKOBUfpwtbTaLqZR0yo/Tu5MaKRm6dio9TgCSUW8ouplHTKj1O8POLqZm6ZVfpx5lMXUjN0yq7TTyAtvFlIzdM8GCPMPxgUQJF84AP15QJFt3QJFgAgB6Q0d1LI8LQJ2HhEv/fD8IE2QoQx2LPwgTsOCZf2lfCBIoTL+2r4Q3J2HBMtfdaobjYUJlO1a/hE7k+iOCZI/aXEekLRHBMl3rh6RPojgmS71Q3J9EckSPaVQ9In"
        data .= "0SVsUzbUF/OJ9Mt6BO2KJb1kq+cPTLrQTJNDA9SXJ/dLUIla7lv0Y8OUz7Eiz73HD+aLJT6/AXh0+IvXS4+pIy/ndf6Yuk+pbbohC7qPqstp8k/piyAIQb3t8IuiUibQCfVTYW74lbEpD0sknl8YlMtpJ22bDb8kTcskWGZfe8Tc0USy0wTbb5RFzVRLTUv2AfOFzWMS0zL9w3g3Y0US2xLWNrfCFzaMS3Ly4irZqol1iWufqxDZrGJdYlb2AERc1jEvS8pvsmIbNVEvy8oAeXyil9jaMS/LSm3KIcjVRMjLSd06jzvyijZqomQlZO1gkbRRs2UTIysnysOzsirkbRgZKVkrfWT8YzcjVRMlKyV9tPlFHI1jEykpJW7Io5GsYGTlJHtKflGbkbRgZmXo5DbSmnEOFwE6GySU2Nt4yczWMdy/JyAG9oo5GyiZKVpxWoJuE3PM8hGbnsaKFzYKdhTD7rIVO4wl2l2+q3KuLA99hHPKrNPaJtGlBreRkWsIYR7cbp8vo5f6Yzdap933l1Rpfe9xaZwjhDkcag+VPX+mKurU+77y3dUl+t7jIy2FMu7fhsWP+JRKn84jN1a3QuqVDnIytGwBl5WZ5qm0zEVTmZl9WlmXl6cVrcUewJSCSfIRlOvWirtJLzJcMJGN5TsjrNA4AsU1aXRNzDU9KtrTdKZlTSV2/cXuk+BsY8yedUYu17+04J5nk0HZVb+p/I2mjdH7SZJSXKpKVScUOaDUGW0H3JTq/jRzzzu/BpepmEs0yx8KtvU/kbNJ8GGX0umzmTLD9u12uzI/0H0xzPNqj/rfcvkYPH4B/wDmJfur/SRz/BLgqeaUiUyuRJk8ly9ZeJT5a3lD5RaObzi96l/UvkaRzHLY8a8n6l/pNfm+j1ZWSqRcqbe9whybYUPK+kRus8iuNvedMc3ydcaj9j+RreL+DCewNILq1XoNYflWwSt6RUl/SO8pbQVAeJFo3pZtCs9MZK/jsdVHMMlry0xqb+O3xRobdGyZZYclUYgqIacI61oKWErI5XGje1z5Xjt7zE9Eej3WCve400DItKb/AEhOKJ7PX/kxPeYonu8H1ZE5SckED1UTS/N5wfmideKGjBkDslkui+mmvn/0lz+iLKWK6i2E6Fd5jJ1J2pLg8nHj+RUXTxXX4EWwvT4lZ1jJ0/7xfHkXf5UWUsV1+BGnC9CJ1jJtINqa8T2BSngPyxbViuvwIthVy+Jj5w5bpBTJ4al1bbKdnpn8gT+eNYvEc5e5Ff0HJfExc4/htO0phmlXvtrdmVflIjWPePjJ+4q9HJL3lB+XExcS1Fo6Ln+/FP8A7RyNU7c3+fJFHG/BIrO4RnJ02cnqOwLcvTWRb8UkxdVlHk/YyHSb6DRlo27u7jSgtfup+5+SYt9Ja/VfsCw6f6y9oi8q6WfrZiUIeU0f0RKxUvuMfRo/fRC5lNQj9bMyiDyeiyxc/uMh4WH30QuZQ4bV9fNWjDf27/60WWLqfs2VeFp/fRCvJ7CRNlZuUgeQB/14ssZW/Zsj6JT++iJeTGCFfWzkpY8mkn/rIt9Nr/sn+fUV+iUf2iIHMlMvj9fOqnf83R/OxZY3Efsn+fUQ8HQ/aL8+sicySyz+1nVIe5tA/wCsi303E/sn+fUUeCw/7RES8k8qN+szlk/C3Vj/AF4t9NxX7J+/5FXgsN+0JJLIDJ6dV6+d9PZTfdTs2yj5aiflEPMMZH+qfsYWAwr/AKxe4uK4aeH5KLu8RlMUe0NzbPyuYp9ZY/8AYP3kvLsD+2XuPj+BHoH85jhAkB3QJFgB"
        data .= "bdkCQgBeUAKBADgIFhwECUKBAkXtiQKBAChCu75QuTYcG1ctJ+ELk2HhpfIIPwiLk2FDbnsH4QJsODLv97V8DDYmzJESswq1mF/imLJoskyZqSmSNpZz8QxN0W0smRT51WwlHPxDDUi+h9CZqkz6j/abn4kW1x6ltEuhaaos+R/aTx/eWhrj1LKnJ8iy1h+bPOnTB+EO8S5mipvoWmcOzJ/8UzR8nE/oh3q6ouqT6MtMYXWTc0ScPlMoH+rDvV1RoqL6MuMYUO18Ozh851v+TEd7/eXsZoqP91+0vS2Ex24SmT51BH6Ijvf73uNVRX3X7S21h2QZ3mMKW/8AvKsgfnh3knwl7jRUo/d95Yak8NNfsuG5c25j6aB/IYXqPhL3GihSX6vvJ25nBzH1sLtk9wqC1fkETas/1vcaLuV+r7y1L1vB7ZsMFA/+lKP5ojRV++aRlSX6pflsRYQSb/eO2fDr/wCiIdOr982jKl90yErinCSSFDAbBHioH8qYr3Vb75tGdL7pcbxXQXCEymCZNs8h+AQo396YjuprjNmqqQ5RRInEiV/sFPYZP7WQYP5URPd9X738y6l0XuRIisT7pGmZ0/uJZtP5AInRFF02yRt+fe/ZJ15V+wrNvhC0VwRok3xORYiz2zBywxnN4axFSpGqMNO6mnXkKadcZVughSCE3tt9Ui4MX0alsz52vmuMwOJlTqJSS9Tty4be42bDHFzlTNpCMV4Yr1KWDbXIqZnknxIUWCkeWqMZU8QuFn7V8zrodocHJfpYSj5Wl/pOiYazg4eMSaG6dnjS5R1f+961IzUooeay0pofjxhKWIhxpv1Wf439x61HNMpq8KyT/vJr32t7zpWFMv5zGSOtwDX6BiFFrldExDKzG3kly/yjnnjKUPt3j5pr8D2KNKOI3oyjPykn+Jm5fJ7H0nMNpqmEKm01rAcdZklPaB32Tz598V+mYaXCa9p1LCV0/Si7eVyJWGqtIKKZylzDQSebrCk/lAi3ewlwY7qUeKL/AKLJreCpCXcbb0IBS66Fq1aQFG4A2KrkC2wIFza5o5O25eEGluZCTke0pijkbqJmaOJunTKZuQfUy6i+hxtRBFxbn8Yyk0+Jpoi1ZmRk5Cw2TGbkaxiZFiSvta/vjNyNFEuMSQP2Yo5FlEtsyAFjp/XujNyJUS2zIcvV+UUcyyidW4f+FLGGdUymqO6qZQULs9U3W7l23NDKT9c9l/qjvJFj5mOzOlhFbjLp8zzMwzOjgVp4z6fM9l5V5J5c5O0sU/BVAQ06pNpifeAXMPn9su3L9qLJHYBHyuJxdfFSvUfq5HyGKxuIxcr1H6uSNvTHMcpIkRAJEju/LEAkTziAPQO6IBIiAOYZ2cJuWecDLtTRJoo9aIJTVJJoAOK/86jYODx2V49kejhMyxGFdr3j0f4Hq4HNsVg2o/aj0f4dPgePcwsjcd5cYjcw3XKKt5YuWJmSSXWX03+slQHyNiL7gR9RQxlGvT1RftPusJWjjaWumn7N0YljLTGc1+xYXnfDWwU/6Vo1+kUl+sdqwteX6rJZzKXFVOkV1OuS8rTpVsXcmZ+faabQPElWwiFiqTdk7vyLSwdWEdU7JdW0jmePc+uErLdTn358WOA2S3+yS9NrBqMwgjmFNSiXFA+EdlKljKv2KMvWrL3nk4jNclwi/TYqmn0T1P2RuziuPOlN4K8KdY1hisYtxU8L9UqmYcTLMLPiuaeQtI/wZ8o9CnleYz+0lHzd/gvxPBxPbTIKP9G5zfhGy9smn7jh+PemExHUJdctljkdI01w"
        data .= "qsiarlYXO3T39W02zY+alDzj0KeT2f6Sd/JW+LZ89ie3teath6Cj4ybl7ko/FnrnIWXzUnsqaVWc6JtpeIqiyJudlmJRLKJML3QwEje6E2vck6ire1o8utKkqrVPgvefe5XHGywMJ4t/pHu1a1r8F6ufibU7IG3KKKWx36Ss7Ic/V90XUhpK7shtyi6kNJWcpxUdCEFR5Cwi6nYjQNXhuqL2bpUwb8tLKj+aLKpHqO7l0I6hgjEki91E5h2dbXa+lcosEjvtaLqrBcyJUJxe8Sk7g2vK+rQZw+Uqv9EXVan1RV0pdCs7gjEqjZOG58+Ums/mi/f0vvL2lXQn0ZArL/FjrgQnDNQGogXMk5YfxYusRS+8vaV7io+XuEq+VWOKZPvU9eFpx4srKS5Kyy3W1eKVJBBEWjiaLX2l7RLDVYytb2FB3LPHKthg2p798g4PzRZYmh95e0zeGq/dZA7lVjxX1cGVLbl/Ya/0RZYqh99e0q8NV+6yFzKLMJZsnBtQ8Ly6ov8AS8Ov1l7SrwtX7rIHMm8xl8sFzx/wJiyxmH++jN4St90+WQEaH88WF/XeAFgSECRYAUQAoBgByRAlDgIFkOt4wJCAFtaAFAgSPQpSN0qI8oEoeH3ht1hgW3HB972z8IE3YvpD/wDfIWQuxyZh8H9kPwhZEpsnam5obB4/KJsi92TonpscnyN+4ROmJdNkzVQqHITB+AhpiWUpFhuqVFPKbV8BDTEvqn1Jm6vVgbCcUPh+iLaYdC6nPqWG61WBt6cr4CGiD5FlOfUsNV6tW2n1/Afoie7h0NFOfUnRiGuDlUF+Hqj9EO7h0LKpU6llnEeIBuKkvw2H6Id3T6GkZ1OpKKrVH9330r/dsoP5REqEUy95PiPbffXa7TIHhLoH5oskXVy02UqZCOoAc1XLgSALW5WA+cOZokTMsAAbWibmiRcYluVxv5RFzWMS4zLjmoC/jENm0Yl1iW7SPeYi5rGJkJBDzD6JiXWULbUFIWk2KSNwRFHbmbKPIvNNOOuFxxRKlG6lHmT37xF1Y1jEuy0sNgBFWzaMTISsra23yirZrGJzPiqy4fqeF2Me0+UUXKYQ1OKSn+4KOxP7lZ/jmL0ppPSzw8/wTnQVeK3js/J/J/E89x0Hx4hP6mJAqHFtLDjaylSTdKgbEHvhxHA3PCXEhxA4E0pwfnVimnto+qxL1x8Ne9GrSfeIwnhMLU+3BP1I76Ga5nhv6KtJf9Tt7OB1DCXSlcaeFEpZdzPl6q0jk1VaLLL+K0ISs+9UcVTJsvqfq28mz2KHbDP6O3e6vOK+SZv9B6Z7PNlSUY0ydwNV2wPWLck+w4rzJdWn+LHPLIMP+pOS9f8AwepS7fZkv6WlCXqa/F/A3/DfTQZSvtBnGnCEwyTbrXKZVWXNXjpWwi3lqPnHPPIsUn6Fd+u/zPSpdvsG/wClwnsafxivibth/pa+Aeq6W8QZNYupaz9ZaabLrbHvbmQr+LHPPJ82j9mon638j0qXbns7P7dKcfUre6X4G7UPpGOi3qoT6fi2o0wq5+lUSpm38ElYjnll2eR4JP1xPRp9reyU+M3HzjP8EzbKRxhdGNXregcQVNZvy9LVNy9v4ZpNowlhc7jxp/D8GdlPtB2TqfZxC9epfFGxSGeHR61Ij0Xikwe3fl1+L5Vr/wBoRGLpZuuNJ/us6o5n2ZnwxMP30viZun4y4KKkAql8TWEXx2dRjenr/Ioxm/rJcaT/AHWbxxOQz+ziYP8A64/MzNIq/CdLzrU0M7cNTiGXEqXLO4rlChwA30q0KCrH"
        data .= "lsQfGM5PHtW0Nepmjlk84tLERXlKJ3GmcdeXtLpzFNpOYGXsvLMNJRLsy9VaShCALBKQH7AAR5EspqSk3KMm/L/Y8Z9n+z05OUsS23/fh8h7vSC4FYv12bWAG9I9bVW2Rb4vw+p5v9SXs/2H1B2aXHEfxw+RUm+kfyrk09ZOZ+ZcS6bXu5iOVSP4z8SslqvhTl7H8irybspD7WJXrqRMNUelY4eqbcTfFnlegjmlvFMitQ9wdJjSOQ4mX9TP2P5FHguxUOOJj/8AJH8Ga5WumY4XqQkrmuLvCFh2SRRMfJtC42j2cxcntRl8CjfYKl9qtF/9Un8GafXenp4PKYFIXxTOTSx/c5DCU6q/74SoT846Idlsa/6n2tfMxlmn8nlHhK/qqP8ACxomJ/uibhbpYUafi7MGr25Cl0ZLV/4Z5qOmHZLFvjGK838kzCfansNQ+xQcvKC/7mjnGKvukjACdf3tZTY7qXsCq15qVv56FPW+cdkOyFT9aUV5K/yOafb3s/S/ocF7VCPwTOX4z+6Lc0aoFDB3DhSZNX2VVrEj877yENs/C8dtPspQj9uo/UkvmctT+UutH/w+FjHzd/gonKcW9Ovx24j1/Qk7hLD4V9X6Jw71hT5elOPfOO6n2by2HG7838rHlV/5Re0dX7DhDyj/AKnI5HjjpI+O3MLWnEXFFitpLn10UeeFOSR3WlA2LeEd1PKctpfZpL17/G54uI7V9o8V9vFT9T0/5bHJMT40xjjWc+kcZYsqdXmL/s9Tn3Jhe/P1nFEx3Qp06atBJeR4lbEV8RLVVm5PxbfxMZFzEIA9F9Gnw1qz3z2axNXqf1mHsIlufn9afUfmLn0djxupJWRyKWyD9YR5maYr6Nh9K4y2+Z9Z2Qyj6zzNVJr0Kdm/F8l+Pkj6kuSI7E290fKKZ+0pXK7slb7Pyi6kNJWelFKABuQBYeAjRSGgrOyFtiLRdSGkrOyCfZt7o0UhpGIdn5P+1J55ru6t0pt8It6MuKFmuBMMZ42YN04nnVWFh1rxc/0rw7qlLiidVRcyN3MPHg/+UT34iP0RKoUfuka6nUhGPsxX3QzLV+ZWtXJCGkkn3aYuqFD7o11XwZUfzFzDbUUHEkwkg2KS2m4+UXVDDv8AVKudXqVXcy8xOf30P/iI/RF1h8P90o6lXqRzGbGYxkUyX3wKTocK+tDKNZuALE23G3KLLDYe/wBkprrXvqKLuZ2ZIv8A7qX/AODR+iLrDYf7pDq1upXOZ+Zbig2nFbwKjYFSWwOfeRYRf6Nhvule8rX4lnF2LM28IVIUqo43ZecLQcC5CaYmEAHkCpu4B8Oe/iImOHws1dR+JNV4ilKzl7LM+QAAEd5/M+woCRACjT3mBItkd5gBw6vxhuTsL+D7r++A2FGjsSPiYE7DgQPsj5wJFFu0QJHC3sn4wAoKPZJ98NxsKC2P7mfxobk7D0ra7WL/AL+I3LDg4z/xcfjQ3JHJdZ7JcfjQ3J2HB1oDeWHxhuLocHmh/vcfGFmTdDm32gq5lU/GFn1LKxZammAP7SR8v0Qs+pdNX4FlqfYT/wCL0fEfoidL6l010LKKkyNkyCB5EfogovqaKS6EqKkon1G9PkE/yYtpLqRIJ2YOyXVjyUB+QQ0onUxyX5pe5mXfe4YskkWu+o9KVK3Wonz3iblkupM0yT2e+LXRdIstNXPL4wuaqJaZY/2wvsaKJbaYubAe60LmqiW2GBsABENmiiW2GO4fKIuaxiXZaXJIHf3m0Rc2jEuMS5PMfCIuaxiXpeXv2WiLm0Yl6XlxttFWzaMS"
        data .= "/Ly/YBvFWzWMS/LSxvsPhFbm0YmRlZUbG14q2aqJkHsOiepWiq0oOyM4FtEPs6m3gANSbEWVbULjxHfFNSTL6KdROElfqjnGbvC7hDEGD5uYy/wqxJ1pkByVEu4W0vWO7ZBVoFxexsNwNwLxpTruMvSex4+Y5Dh62Hk8PBKa4W2v4dDz7W8ks3cPalVXLmrpQn6zjUkp1A/fIuPnHWqtOXBo+Qq5XmNH7dKXsv70axMMTEq6WJllbbiT6yFp0keYMacThacXZjDEkCQAQARIEgAgA3gSEAJ4wICACAD4QAeUAF+2ACAOw8Er/Dw7mzN4e4l5SUNCrFCek5acnVKQ3JzRcbUh3rE2LR0pWkL2sVb2BMc+J73u70+KPe7PPKnjXDHpaJRaTfJ3Vnflz3OcZkYapmDMwK3hSiV6XqkjTqo/LyVTlX0ONzbKXFBt1KkEpUFJsrbvjaDcoJtHk4ujDD4qdOElJRbSa3ur7PbqjoPB7g/J7EWOapXM7J+Wbo9BpCp0y848UNvL6xCBqA3WBq+oN1KKRY8jlXlUUUocWepkNDAVcTKeLa0wV9+D3S9flzNEzWxDhrFeZFaxDg2ht02kzU+4unSTTIbS0zeyfVTsm4F7DYE2jSClGCT4nm42rRr4uc6UdMW9l4GvRc5Q8oAOUAZfDGAMd42d9HwZgqr1dwm2imU12YN+6yEmM51aVP7ckvNm9HDYnEO1KDl5Jv4HV8s+jw4ucw69T5F7JGu0mRmZtpE3P1eXTJiWaUoBbpS+UqOlN1WAJNrAExxVc1wNKLetN+G/wPbwfZbPMVUinQlFNq7e1l13twPrFlrktlrkzhwYUywwXIUaR1BTrclLpQXlhIT1jiubiyAAVKudhHxtXEVa89VSV2ft2DwGDy+l3eHgorwXHxfV+Jm3pPnYHbtiqkdekruSQvsIupE6Ss7JptcJBjRSJ0lZ2SN9hF1IaCs5Jbbiw7f198aKRGkrPSY7UxdSJ0lR6THsxopEaCo9KD2fjF1Iq4CU2dq+H54VOiT70rMJBCXWVlKgCLEeUXumtyY6oO8XZmPnmn5yYcmppxbjriypxxaiVLUTcknmTF1KxRxbd2UnpLs0j4RopFXArOyQH2YspFXAlxLL0B+aZew/KOsNGVbD7bpvZ0Jssg35E7+/kOUWjJ8xUjBv0UY1qiPTnW9SptPVNKcX1r6EXA5gaiNSu5IuT2CL67GMopFFyRSAbouSNjflGimQ4HydEdh/MoogSLAC7wACAHC8AhyQe0QLIeBAsLaAFAEAAEAKBAsOSm/dAkUJgSPCYAcBaBKFAMCRyBvAsTtp2F4F0rFhlHKJuXROhBPKJTSNEiyy0kW1EgdthC5dIyDH0OEgKlXlHtOsRHp9TRaFyLbLlCTsZB4/4WItU6mi7voWmXMPc1Ut0+bsTap1NF3fQtMv4a5GkO/wx/TEWqdTVd30Lss/hfkaE5sL7vn9MQ1V6mi7voW2JvCiQB977n8Mr9MNNXqbR7voXZeewmCP9zqz/hT+mIcav3jVd30MhKT2E1H/AMHiLJJup3u98Vaq/eNU6fQuy9VwiLE4ZPvVEaav3jaLp/dL8tWMIix+9f4kRDhV+8bRdP7pflq5hEW/3Kp94TFdFX7xqnT6GRlcQ4SBAOE0H94mKunV+8bJw6F9jEeF7WawoyD3qYQf0RXu6v3jZOHQvS08JmQdqUlh2WRLsKSl51NMQQgqvYH1u2xiHBp2bftLKcE0ufkDFVdecS0yZdGogA/RzIF/M8onTb/lmyf5sWVvTzb62FTSFaVlJWyh"
        data .= "ISbG1wU8xEJRNIttXJ2EPPGzjqlb7ajeD2NYxuZCUlt9hFGzaMTJyksO74xRs2USzM4Yodda6mt0WUnG7fUmpdLgt5KBimtrgyZUKVVWnFPzVzCVLhdyDxJcVPKikJKvrGTl/Rj47tFMSsVXjwkzkqZFlNb7VGPqVvhY888cPDvlLkphei1bL+iPyU1Uai424hc846jq0t3Ng4SQblO9478FiKtabUuR8f2nyfL8toQlQjZyfVva3iebo9E+NO98O/AXiniKyy/qi0LH0jTrz7ssmTnJNar6An1taT2lVraeyPPxOYQw1XQ43Pqcp7L182wX0iFRR3as0+Xj/sbNP9E1xEN3VTMW4Smk9gM7MoUfcWLfOMVnOF5p+75nXPsLmy+zOD9b/wBJhZ/oueLuVP8AYWFKTO93o1cZF/4Qpi6zfA8216jnn2Lz6PCCflJfjYw070b/ABoyIu5ko84OwsVqRcv7kvk/KLrNcvf6/ufyOaXZLtBDjQ/ij8zFzPAdxgSpIcyBryrH+5NIc/0VGL/WeAf9YjB9m89j/wCXl7jIy3Rtcfs9TWqxTuDrMSalX06mX5PCsy8lYvzBQk3EZvOcqjLS68U/NHn1MBjaM3CdNprlYid6OPpAmVaFcEea5Nr+pgCoKHyZifrjKX/Xw/eXzM/ouJ+4/YzmGP8ALvH+VGLpzAGaOB6vhuu08tifo1dpzspNy+ttLiNbTqUrTqQtCxcbpWkjYgx20q1KvTU6UlKL5p3XtRjKMoStJWZu2XHBNxiZw4SlMfZU8LWYOI6FUA56BWqLhCcmZSY6txTS9DzbZQvS4haDYmykkHcGOatmWX4eo4Va0YyXFOST9hpDD16kbxi2vI2iR6L3pFaj+wcFGZSb/wB/wlMtf6aBGDzvKI/18fai/wBDxT/UfsM3T+iA6TKpKAluDXGKbnbr5Ztr/TWIzfaDJY8a8S30HFv9RmyUfoKelZrgSZThKnWwrtnMUUhi3mHJtJjGXafIo8a3ul8iyy7GP9T3r5m3UH7nX6UesLCahlPh+lA8zP4yklW/gXHI55drskjwm35Rf42NFleMfL3m84d+5fukIq+ldYzAytpSftJmcQTzix5BqSUD+NHLPttlMeEZv1L8ZGkcoxL4tfn1G+4Y+5TOIGb0/flxXYOkL/X+jKLNzdvLWWb/ACjmn25wi+xRk/NpfM6IZKn9upbyV/xR4V6RHgvm+ATijq3DVOY9TiY0ynyU0mtJpnogfD7CHSA0XHNOkqKfrG+m+3KPpspzFZrgliFHTdva9+DPNxuHhha7pxlddWre67+JyPAktRJzG9GlMTNldNdqsuioJDhQSwXUhwahun1Sd+yO+q5KnJx42djnp6e8Wrhfc/RjgjoC+jrwOtD8pw5UioPJ5u1uu1GcCvNt10t/BMfktXtXmlXbvGvJJH6BTwvZuH9Q35tv/uG5zcCHDNkBUqfWMEcOOBqZLzyChK6ZhiWSUOote6ghJ3BB7bkK3icNmuLxaanUk2urfzPsez8cnrQlCnQipR/uq9n47v8AKNfP0dLMpl5OlyzTaBZCESYASO62qN9Tb4n1a0pWSsVZh0n6rTIHd6Ij9EXTJFXIS0qw3M1OnTBQ6LtqQ2hCVe+0aNTSuX0aUm0V1/eqOdFmD/holOXULT0IXF4P7aA+f/STF06nUlKHQiW9gq11Ybf3H/Glfpi67zqTaHQicmsCjnhR4+c0rb5xZd794m0OhEqpYEDfVnB67FV7mYN78ud79sX/AE33ibU78CByp4ATscGLPnMH9MWSrfeJ/R9C"
        data .= "BytZfo2+8k/w39MXUa33iPQ6ESsQZfJ2OBf44iyhX+8LR6ECsT5fIFhgBP8AFMWUK/3yHo6ELmLcvUnbL1v8VH6IsqVf75HodCJeNMvU3/8Ai7ZP+DbP5osqVf74vD7pC9jvAASQnLeVB7CqWaI/JFlRr/f+JDcPumMnccUNZtJ4SprI7D9ENqP+nGsaM+cn7WVbj0MRPYseWT6MiUa8E0GXHzN42jTXO/tZm7/lGHna1VXtkTgH7iVbb/0RG0Yw6GbTPjmO6PXP5YFH67wJFEALbwgD0JiTgXdoHBLI8Uiccrcr625OqVTB6pEJMnQpucm5GWn+t13VrmJUDTpACXmzfe0cyxF8R3dtuvit7H0FXInTyRY7X6ezcbcISlKKlfxa6c0Z7J/o45nOLh5wDnlh3MNS5nE+Nfoqu0BEgFPU+mCfl5JdSaOv8Mhp2aYDibJ09eg3tqIrPFaKsoNcF77XsdGD7OPGZdRxMJ7znpatuo6lHUutnJX80aRP8KtPkaBnpWhjJ5RyfrMtIyzZkh/8Jh2qqkStR1fgrAa7DVvt4xoqzbgrfa+VzjeVRjTxctX9A0uHG89Pq6nV6T0XIxDgTJXMCiZrOLkcxW/SMaKcpYH3sSvo8xNdePwn4ZJl5GfUNWj1pa32rjH6XaU4tcOHj+bo9WHZfvKGFqxqbVd57fYVnK/HfaMunAo4O6Oih4g4ys1uF1zGeJahL5a0KdqLD+GsONTVRqxYmJRoMtSy30I1q9JJ/ZPseMTLFNUI1LLfqylHs7TqZzicFrk1STfoxTlKzirJXXXqcDz3y9p+VWbVYy+pchiWVZpjrbYl8X0huQqTai0hSg8w066ls6lG1lqunSTYkgdNOTnBPb1cDwcdh44XFypRUkl95Wlw5pN29vA7jk7wJ5S5p5b5Xons76zR8dZuIqicJ01eGGnqSJiUnHZZDExMiZS60XVNpAWllYSV77COeeInCctto2vvue5g8iwmKw2HvVcatbVpWm8bxk1ZvVdXtxs7HKafkK3M8MGIuICbrrrM5QceU/DppHo4KViZlZt9Tpc1XBSZUJ02N9ZN9t9nV/TKHVXPLjgE8snim94zjG3mpO9/UelJHohWKnmXlhQafnI+vDWM8Iqq2Ka8aOkqoEymRlZsy3VhyzhX9ISSEElJUXuW0cv020JNrdPbx/NmfSLskpYnDxVX0KkdUnb7L0xlbjvfVFLhxNDyH4BaLmvj3OHCk1W8YVBGVtUTJy8lgvDLNQqNVBn3JTWll2YaSnSEdYr1zZOrnbfSpiXCMHt6XV+BwYHIYYuviYNyfcu1oRUpS9Jx4Nrz4lDh14GKZxF5p5oZY03HdQw1M4Jp7yqI1imlNy783P8Ap7UkxJTaUuqTKrW88htRClhCj2gXiauIdKEZWvfp5X2KZdkccwxWIoqbg6adtSs29Sioy39Ftuz3dmYvFfBizg/NjKDKnFWYjdAezKoUlO1qer8oGG8PPPVKbknG3AVjV1ZlrnUUbqIOkC8TGvqhOSV9Pv2uZ1cm7nFYahOenvUm3JW0tylFp+Vudi3xH8HeGcl83sHZaUiu4zYOJ6gJSZYxlg36OmJZPpCGUzLK23nZecYcCytCmnTbQQoA2JUq7qQcnbbo/wA2L5hlFLB4ulRi5em7elHS1uldWbjJPlZ+Y6i8HGEZPOXOSgZg5mz1OwTktUpxiu12Qo6Jmengip/R8s2xLKdQgOvOFJ9ZwIQLkk2Fzry0QcVvL5XJhk9JYzExq1GqdBtNpXb9LSrK6V2/GyMlKcEGHavxP5W5QYZz"
        data .= "RmZzCWbUlJVDDuJHqOlmbYlX3XWVIflutUlLzbrDiFBLikmwUFWNhH0hqjKTW8eRsslpzzPD0IVL06yTjK1nZtrdX4pp87EWfvA/PZBZUVnMup4y+kG5XH8nRqC7Lylpar0ubp709LVJtzVcBaG0jRY6VFSSboIiaWIVWajbl7He1icdkssDhZVXK9pqK22lGUXJSXmlw+Rm+IDgnwTk3kRTc26Nj3EdVenpGmzLVRZwr1mH59U00lbktLVFl5zS8wVFK0TCGSsoXpGwBiliJVKmlpc+e/s+RtjcmpYPARrKbk2ou+n0HdXspJvePPUlfkee20A8467niWLLaPCCLJE7LV+Yhc0SLLbVzaJvY0SLLLVhC5okWmGbcwLxDdzWKLbLFrBSbd1xC5tFFthm5vC5rGJcYYJN7RBtGJdYYHdEXNVEvS7AUbKJ9wiHJmsYoyMpKyhsC84PJofyoo3I2jFGZlaPIpkE1JanupU8WxYoCtQAPK97W7Yo5SvY1jovYuyjOHU2C25w+S0D80VbqeB0RjEysmMLoR1fos+QSLpLyQCfhFG6nVG0Yw6GTlFYRtc0mbO3MviM33vVG8VDoZOUdwcbXocyfOYir73qaxjDoZOUmMGA/wDg++fEzB/TGbVbqbJQ6GUlJvBYA/3NPf8AOVfyoo1V+8bRUehlJOdwYk/+DLn8Or9MUaq/eNoqPQ3JnH+CU4DZwbIYI6tSpovz0ypQKnSCdAB52AP63MZONS/E7VWh9HVJR53bLWCaVTsYVxjDuG8FKmJt8nQgOAAAblRJNgB3mM2qnUmjSdaahBXbPIXTEJZw/iDCGAhTW5aYp7tSM4G1ApWq8ulJB7tlfGPYyiMlrbfT8T4Dt+nSq0aL4rVf+E8WR7J+dn066MhDdO4SaK56MyVTNQn3dS5NCybTC0cyf2kfKZrvjZer4H7L2NjpyKD6uT97R6Mlpp1YABbA/aybafyCPKZ9ZG5kJf0hwWLhsfZsPyRk2aWLbMuT4xm5EWMpQ6LMVepy1Jk0Xdmn0NNJvzUpQSPmRGU5qKbfIrOUadNzlwSv7D3rQaRKUCjSlCp6AliSlm2GUjayUJCR+SPkJyc5uT5n5NVqSrVZVJcW2/aXk+XyipQ/OJ09X/8AVhzW/wDwL/3FT4/YOy3/AOho/wDV/mkfL5j/AONl6vgj7BdAjv0TmVO3/wA+/wDv2oR+f9qf/wB9W/6f8sT3Mt/8FD1/FnsRI8I+fO4kT4RDBIm0VA9N4gEiRADZGdk6g0X5KZQ6gLKSttVxcGxi86c6UrTVma1qFbDz01ItPjv4n59fumSifRXSUJn9FvpPL2lTN++zkyzf/oo/VexktWTW6Sf4P8T5XNVbFepHz2BsbiPrDzD9gmUmKRjrKzDONw5rFZw/JT2u/PrmEOX/AI0fz/iId1XnDo2vYz7eEtUE+pgeJ3CycT5QVBaWgp6nKROM+Gk2X/EUuNMFU0YheOx7vZ/EdxmcFylt7eHvseRXZS/IR9ApH6YkV3JS3ZGikWSGPPTqpQSCplZYCrhoq9UHyjVVJabX2NLycdPIouyluQ+UWUiLFZyUufCLqRZIhclmbeuyo+Sx+iNFItpIlsSI3VKOn/DAf6sWTZKSIlopif8AxWo+cx/RF05dS2lES3KOn61ACvOZXF05dRpXQhXM0BP1sKNKv3zbn5jFlr+8LLoRKqdAQdsGyx85hw/niyU/vE2XQyFPThh5tSp6jURgFNkpdfWpQPftt8/dFW6iezZOlMkLWCAPWTQve2s/lhet4hxiJ/uETuRh/wB8"
        data .= "oTFv03iRpiIX8Ao+3h8f/h4hav4+0aYh6fgNHKdoQ7rU4fpibV+j9otEPprAyNhVaMPKRt/rQ0Vuj9otEv4ilMO0alyNTcxFIsNTzOttTcmkdgO179hEW7up0bJlTUUn1Pz9C0fXn8iijygBQR3QAoIH2Ygk9EVvpNuJbEWHarl7U10ZWDapgNrCbWBhLP8A0VISjUu0y0/Ltl4rTMILKXUuKWodYVEpKTpjmWEpJqXO978z6GfabM6lOVKVu7cFDRvpSSSTSve6te93v4bGGyd49M78jWsuGsBStFaTlpPVeYpaZiUdWmpN1Is+lS84nrQHWSGEAJQEEXJ1aglSbTw1Opqvzt7jLB59jcCqHdJfonJrZ767XUt91tyt7bGvzXFBj2dpGaFHdo1HDWbVSYncSKTLu6pdxqfM6kS34SyEl1WkhfWHTtcH1ouqMU4v7v8Awc7zOvKGIjZfpmnLjtaWrbfr1vsbjTekSz8o+WM5lNSZOgy9KnsuZTBj6m5N4uiSl3ptxL6VF0hMwpE9NMqWBpLTykhAPrRm8LTc9T43v+fYdke0OPhhnQikouCp8HwTk78ePpSTfCz4EdN498xWeIDMHiEr+WODK3OZmUiZpuJ6BVJOc+jlS77su6tLaWppDyTql27EunYq53BB4aPdxgm1bgRHPsSswrYudOEnVTUk1LTZtN2tJPkuZynMPGVPx3jGcxVSsBUTDEvNlvq6Hh1MwJOV0tpQerEy6876xSVnU4r1lKtYWA2jFxjZu55mIrRr1nOMFBPlG9l5XbfjxOvZb9INmdlZllhXAGF8ssDqqeB5aoM4RxrO0uZeq1K9MfcfdcaKpn0cOBbp0rLBKbCxuLxjLDQlNtt78Vy+fvPXw2f4nC4anShThqp6tM2m5R1Nt230332enY5zTs7cW0/IyrcP7UnIro9ZxRJ16am3EOGbTMyzEwwhKVa9AbKZlZUCgqJCbKFiDp3cXUU+drHnxxtWOBlhbLTKSk3zuk114bvkdekuk/4kKfSZqhSdOw23KTb2GnHGUyEx6v0KiVSylJ6/UlL4kpX0gX/CdSnT1Y2jL6JSbvvz9/8Azsesu0+Yxg4pRs+75P8Aq7W5/raVq622saxgPjOxZg6t5j1Ot5TYLxRJ5pT6JvE1GxFKzxlUuInFTiOp9Gm2XEBLqrjUtWyQDfcm8sPGSjZtaeFv+Dmw+c1aM67lThNVneSlqtx1bWknx8TX8OcRuJcGIzBk8FYPoNIksxKYJCfkJJqZ6umMJnGZtKZMrfUtBSthCQXFOHTftsoWdJS03fD87mNLMatFVlTioqqrNK+yupejvfiubexs2bfHVnNnfm/gnPDMOkYanq5giiSlMl+vo3Wy9VQy888p2dZdWtDzjq33S4UhCVarhKTvFIYenTpyhG9n+djpxeeYzG4uliaqi5U0lwupWbd5J3Tbu78CvmfxiYuzIXgan0vLbCeFqJl7Un6hh7DuHJWaEqiZfeaeecWZiYddVrUy2NIcCUhNkhO5KFCMNTbbb6lcVm9XEOko04wjSbcYxva7abvdt72XPyHYY4xcxqJnFj3NyoYTw3V2szZqddxnhOqyLrlKn0zM36WW9AdDqA29pW2tLocQUj1zveXQi6cY3+zwfMtSzfEQxdau4xkqt9UWnpd3q632fDe66l48auabnEPhDiJk8OYclJrAjUpL4Sw3KSDrdKp0rLlSmpZLYd60o1LWpRLpWpS1EqN4j6PDunTu9+L5mv1zivrCni1GKdOyjGz0pLgrXvbi+N/EgxZxcZs474a6Xws4"
        data .= "nFNmcPUXExrNLnFS7np0uoofSJUOdZpMukzLy0oKCoKcNlafVi0aEI1XUXFqwqZriq2XRwU7OMZak+a47Xvw3b4eszuLeM/GWLMoKtlFI5WYIoKMSS9OZxVWsP0h2XmqwiRUlUv1qOuMu2rWhKlKZabKyLk7kGI4eMaildu3DwudFXN61XCSoKnCOrTqaTTlp4X3svGyVzkjLd943PNSLLTZ7IF0iy03pAvA0SLLLPaRA0SLknJuvq0tJB8CoD8sQ2kaxiZaVwxWnQC3T1kHtFv0xV1ILmbxpy6F+WwdiJVtNJc+X6Yq61PqbRpS6GQl8CYmWbJpCvetI/PFe/p9TaNKXQvy+XuKlWCaV/0yP5UV+kUuptGnLoX5bLnFhsPosDzfR+mI+kUuptGnIyMtlpis2HoCB5vp/TEfSKXU1VKRkZXK7FJt/YzI8C8IzeJpm0aUjIymVWKFADQwP8N/REPFUzaNJmRk8pcUK5Klh/hT+iKvFU0bRpMyUplDiY2JdlB/hVfyYo8VTNlSZk5TJ3EqrXmZO3Z+EV/Jin0un4m0abMnKZOYg2vPSY/fq/kxR4uHQ2jTZk5PKKopP4eryyR+1StX5oo8VHkjVUzJSuVjbfrPYmYQPGXXFHiX0NVTMAxjjh0aI63idwSCOYFeljb/AKWLtYp/1T9j+RyrMsqX/mIfvR+ZdYzL4a2rD+uewT765L/zkVcMU/6p+z/Y0WZ5T/aIfvR+ZuWUnFBw7ZVYhexHT+I3Asw65IOS4Q7X5YJSVWIV+y72UkbdouLiKuni3/Vv2P5HbhM9yrC1HNYim9rfbj8zw10ouY+Esxc5KNPYQzDpuJmhRFPzdQpc42+2H3Zh0qSVNqUAqyUqtzsobbiPayuFSFKWuLTufmvbXG0MbmFN0qimtO7TTV230PMsemfGn024CM0eHfB/CjhGg4w4gcH0epNMTS5unVCvyrLzKlzbywFpW6FA2UDYjkY+UzKlip4ybjTbW3BPoj9j7MZhleGyOjTq14Rkr3TlFNXk3wbO4SfEBwmIsF8VGAR/61SX89HmvC439lL2P5H0KzjJf7TT/fj8zJy/EVwiJFzxXYA/yukR/wBdGbwmOf8AVS9j+RdZzkn9pp/vx+ZcZ4kuEBJF+KzL/wDyxkf52M3g8d+yl+6/kT9cZJ/aqf78fmbLlhxUcG1Jx5SarMcWGXCUys4h+8xjentoug6hdRdAG4Ec9fAY+VJrupb/AN1/I5Mfm2S1MFUgsTDdW2nF8dup6LHSUcG//wBbnKAf/mVTP+0R4/1Jjv2U/wB1/I+JUMl/tK9qHDpKeDkcuLvJ8f8A5kUz/tEPqTHfsp/uv5EqOR/2le1Hwl6ZbMvB2b/SS5j5i4AxfR69SKh9D+iVagVJqclH+ro8i0rq3mlKQvStCkmxNlJUDuLR+mdnqFTDZPSpzTTWrZqz+03wPis4VBZjPuZao7WfXZfifULoYeNvhqyk6NrLfLrMHiayxw7Vqf8ATHpdJxHjSTlJtjrKxPOp6xpx5K06kLSoXSLpUkjYgx8Z2hyzFYjN6tSFKck9O6i2vsrnY+jyl5Usuh31W0t7q8VzfXwPVA6RPgwmAAeO3JVg/tMf08/lfjw/qjHr/wAvUf8A0v5Hf3+TQf2r+c4fgx46QHgzWLt9IZkwPBWOKWPn6TEfVWP/ALLU9kvkFjskXGK/+REjfH5wb81dIbkt7swaSPyvxDyvG/2Wp+7L5EPMci+7/H/uSp4/uDLl/wB0LyX/AP1EpH8/EfVeO/stT92XyI+sMk+6v3v9xV8ffBg8"
        data .= "2ptfSH5L6VJIIGYlI5H/AA8Sssx8Xf6LU/dl8i0MyySEk1Fbf3v9zGS/H5wQ4Qkm6TTuPrKR1AubS2PqSuxJuSSX46auX5li6rqTw00/8MvkenWzXKs1ryr1XBN9aiXuufHb7ofzhynz24u8JZgZSZwYdxlKIy5l5CbnsN1iVnG2XW5+dc6tapda0pVpeSbE3sR2Wj7rsphq2EwE6dSDj6Te6a5Lr5HxPaT6I8ZB4dxa0/qy1b3fM8CR9QfOn6NeB7pHOFin8GeVNJxrxl5eUesSGXlHlKrTKnjemy8xLTDMm004hxtx4KQoKQbhQBEfk2Y5Pi5ZhWcKEmnJtNRlZ7vwP07L62TPA0nUlBS0q95pO9t7o6TW+kU4K6vRpulTPHTlY43MyzjTiFZiUuygpJBH9seMcccnx8ZJrDy/dl8j0qOJyOlVjNVKaaaf218zh54vuCk8+KjK4/8Ar3Tv56PSWX4/9jL91/I+zWd5F/aqf78fmZDCXETwr5g4gYwlgTPzANbqs0F+jUykYrkpmYe0pK1aW23SpVkpUo2GwSTyBiKmExdKGqdOSXVppfA6KGaZTiaqpUa8JSfBKcW/Ync3Iy2HOZEoPxIwTZ6KURqpbCw2PoflZESnItaIxbOFQNlSIPZdts/ni6ci1olZ6VoKzdFRpyPKWbP5VRZORKSKj1OpS9xieTSLfZlWR+eLqUuhNrlR6hUl3deMGgP2vVp/IY0Un0Gkx89hnDpuXcSqd/cvNn8qovGpNcidJi5uiYXaBImppW29nWAP9KNVOo/yxoMStvDDyVKkuteCTZRRPNbHuNgY2vUXH4DSihMsSPJqUeT+6fB/1RF05dRpKcxKtlKS22oED1ypV7m53GwttYdvI99homxpKjsn2ERdSI0DZ6izMo0y++gBEw2XGiHAq6dRHIHbcHY2iynfgUSjJtLkUnZLblF1ItoK65IX2EXUiNA+enanP06WpU3OLcYlCr0ZtRB0arXse7YbfpiU7BxbVj4mi/bH0J/IYogBRADki8CUhyUHsgTYekbWMCyHWsbwAAQA4QJFHnEXLWHJBgSPSIAcBbsgBQCYkukOAMRckUJV7JiLgcGl9qT8IgmzJ2mlgfUPuETdF0iyy0oC5SfhC5qkWWW7mF9zRLctNNk2g2apFppG1gPjC9jRIsstW58/KF+ZokW5dCgkgbAjcRF7sulcstNEwuzVIuMoUCEgn4wNYouyvXIIDbik+IVEWTNoovMOzdwkTLlv3ZiLI3imXJd6b2HpTm/7cxFomsUy8w/N2H9lOfjmIduhtFF2XenRYmbdv+7MRZG0UXpZ6cAF5t3+EMVaibRRfl350WKpt2//AN4Yq7G6iX5d+dH++3f4QxFom0UZvCtKrWJa1KUGnzS+um3ktN6nTYEm1z4Df4RSTSR0UaUqk1BczI1WkV3DNbmaDVJhaX5V4tuhDpKSR2jvB5jzinotG0qUqVRwlxRJKvzxsBNu/wAIYh2LxiXWqk6w4lp6pLSpQunU6YrputkapJFuYr7tPbBE64twi6Uhw/E7xChq5Gqsh8jjacS0S+XtdttDxsT+aDops0TPnRjmnmkY0rFKKdPotUmGtPdpcUn80e/B3gmfiGMp91i6kOkmvYzFe+LHOHOJAkABgAiSRPGBAecCRPOBAQAQAQAQAQAQAecAB8YAOUAEAJAGwVbLuoUjBMljl3ENGel55elEnL1JK5ls7/Xa5i1t+dri/OKKactJ1TwkqeHjWcotPknv60a/FzlCADlAAYA9cdCdhj6f43papdXf6GwtUJy/"
        data .= "s6g3L3/6e3vjwO0k9GWNdWl+P4H23YCj3vaFS+7GT+C/E+wTkvtaPz9Pc/dUiu5L3FxGibLpFdyWHK21o0TLKJXdlx3RomXUSu5LgdloumXUTFTtdw5JvqlZyvyLTqNltuTaEqSbciCbiN406sldRfsHop8TVcT5r0SnFUtRGxOPDbrOTYPnzV7tvGOyjg6kt57fEpKpFcDQ61imuV9wqqE8ooPJlB0oHu/THowpU6a2Rk5OXEqyU/O058TEjMraWO1B5+B74vKMZKzRCbXA6FhLETGJpGzlkzTQHXNjt/bDw/J8I86tT7qXgdVOSmjIOSpO9ozTNNJA5J+EXUhpIHJNPdFlIOBXckwOaYspEaCF2TAG4i6kRoIXJMX+r2xKkNJ8QI+nP46FEAOHiIAcmILI6zwScIeZfHdxOYX4WcpZmTlq1id95LU9UtYlpNplhx9150oSpQQlttR2BJNgNyIrOShG7LpXdj1b0hv3O5xYdHZw1znFBjzNLBmKKHTKrKSdVlsNmbL8oiYX1SH1dcyhOjrS02d73dT4xnTrwnKxLg0rniPKLKLMjPrMmkZP5QYSma7iWvTXo1IpEopIdmndJVpTqIF7JJ3I5Rs2oq7IRsvExwj8SHBtjSSy74nMpKjg+t1GlpqMjT6mWyt6VU440HR1a1CxW04nne6TFYzjNXRNrHo/pHuhGz96NLIXC3EBmpmzg6vU3FdbZpknJYf9K69lxyVdmQpfXMoTp0tEbEm5HZvGcK0ajsizjY8WpWbbJT8I0sCRLh9kfCJsB4dX3D4QsiUKHljkB8IWLK44Pr7h8INIk9r8UfQj8QHCnwGYd4/sYZtYOqOHMSU+jTcrRab6X6c0mpModaC9bSW7pCwFWUdxteMY1YynpB4rDpJ3+RjQlD0rSdzf8aJLI2nJjLSfznzdwrk9Q51mVnsV4jkaNJzU2o9Uy7NTCGELXpBOkKWCbAmwNgYrJ2Vy6slc+kmdH3LDxlZL5PYozcOc+Aa8nC9Am6q5RqSue9KnES7SnVNMhcuElwpSQkEi5sL7xisRFuxMakbnzQYMqBvLqP76N9zpSR9Psj/uXbi+zhyfwvm4c3sBUNOJ6BKVVqj1Vyf9Kk0TDSXUtPBEuUhwJWAoAmxuL7RzuvFOxR4iEXax8/M28t3Mmc3MU5QV4sTc7hTEc9RpyalHFdU87KzC2FrRqAOkqQSLgGxFwI2V2rnZC0opmIYdppP/AHvP8IYWl1NkkXWX6aB/3s/jxFpdTVWRdl5ulpsDSh8YWl1NVYuy8/SkjekJPwirUuprG3QvsVKlAXFFbv4pBH5IjTLqbRt0LLVSlSLop7SNtrMJiNL6msUWWpxw/UKU+AlkROk2SZYbfmFb9erfsCQn8kLJG0UWWUOK+utRPiq8RdG0Yl2XYtEG0Yl6WZFxeKtm0Yl+Wl+3wiLm6iZnD87PUOqS9ZpjxamJZ0OMrtfSoG/bzije1jopOVOSlHijK1usT2Kq9M4gqKUB+ac1uBsWSDsNh3bfKKfZRtOTqzc3zHsMpQkqJsBzJ7Ihu5eKMRMzJnJpT9tr2SO4RtFWRS92SNDaBoi2zsm8DVcS1LjfaDNYm54PxlLNtt02rnRpASiY5i3Zfu84469B/aidVOatZmfdx/QJKaRLNa3067OOoHqpHf4+6MFh6klc21xTPndx31hqt8VuLJuXdC2kOyrTakm4siUZTt7wTH0OXx04OK8/ifi/aup3mf1n5L2RSORR3Hzp9luFVqnHhzwG1TZxmYbawhTmi4wsLSVplm0qFwbXCgQR33j4"
        data .= "HGt/S6l+r+J/RGRqH1Ph9Lv6Ef8AKrnUZJjuEcEmeukZWXZAHKMmy1i6wyAbDvjNsNG3ZQT4o2ZNDqCl6UiotoWonYJUdBPwJjlxC1UZLwPNzWl32W1Y/wB1+7c9fJj58/JSRMCxImBJIkQBImIYHp74gEidv6IgD0RAJEwBrea1Wq1Lw62KStaC++G3HW/rJFibC3K5Eetk1GjWxT7zkrpfnofTdlsLhcTmD7+z0q6T4X/2Pk791bUOZVhPIPEE6P7IYViCWmVdpUtumq/KhXxj67sTOHf4qMOHoteV5HwvaLuniL0vs3lbyvt7j43mP0A+bP0Q/c0GLU4g6MuVo5fB+gcdVaR06vq6upmbf5xf3x+SdsqenOm+sU/ivwPp8pvLCW6NnvHG1XapGDarUg8kKYpzyketzUEGw95tHy1OLc0j38BQlWxtOFuMl8TyI7LqGwQfGwj20z9hSK7ks4eTZ5d0aJmqRC7JOqv+BVbxSYumWSK7lPmOSZdZ29iLpmiRC5Tpo/VlXPc2Y0TLpEK6VPchIvH/AARi6aLpI1jMzERwHh1dRmGFJmHrtyTbiSNa7c/Icz7h2x2YSi8RVsuHMTkoRucCfmH5uYXNTLpW44sqcWo3KiTckx9GkoqyOPiNiQEAEAWKVVJujT7dRkl6Vtqv4KHaD4GKzgpxsy0ZOLujq1EqMpiGmN1SSI0rFlovuhXakx5M4ypy0s9Km1UjdCzq5GTTqnJppod7iwn8sTHU+BdqK4jFS7bqA42QoKFwpJuCO+JvvuTpuRvyS21FC21JUnmFCxEWuNBAuU8PhFtRGgiVJ9wEW1DQfCsR9YfxgKLQAo8Ihkjh4wLH2t+4++FJNVxxmdxtYip49Ho0k1hPDb7iLp9Ie0TU6sE/VUhpEom/szCh278uKlZKJpTV9z2TwM8Q+F+m54HOJvIXFdabmGZnH+JqJQnXzrMrSJxSpmjTXm0snT4yottYRjOLoziy6epHzM+5v8rODzDfHzVcPcYOIqlQM4MJYrkZPKego9JCZmptiotVFl4NNLb/AAfVsj8KpAuTYne3RiHJw9HgUha+57M+6e8FdGXVaPP4uz4zIqUjxByWWrCMtKAwqc9HnJT6RfKVLDbCmL61TY9dxJ9Qbcr44d1OXAvKx6M6YvhOyH4quEfKpvisz5lMuMr8GYkk65jbET0yhuYclxTX5duUldaVAvuuvtpHqLISFkJUbJNKUnGTstyWeUcyfuejou+Mrg6qed/RWZu1OcrdPlJj6DnG8RLqEjVJ1hAWqRm2n0B2XdX6oBGgo61CyhSSAdFWqRnaZFkzxZ0JvQkyPSNU7EPELxD5gzmD8ocITS5aenpFxtqaqky20Hnm0PPJU3LsstqQpx5SVfXCUi+pSNatbRsuJCVz1tlp0Vf3Ol0gNVrPDtwNcUGJpHMWlyLz0pOInJ1wTHVmynktT8uhqdaSTdQl1pOn1goJ9aM3Urw3kti1kcN6KnoQctsz+kGzp4IuPSkVR6cyyobUxKu4cqy5VEyXH2+qmUKKSVNOsOocSCAQFi9iCIvUrNQUo8yTpPFN0S3Qv8C+VGcOHM+OJJt3OBVHxHU8scGu4uUF0ttLcyuisONMp1OPOIEupRfIC1L0pTYalVjUqzastgd66Yxtbv3NllW02gqUrDWAAlKRck+gs7RnT/p36wjlK+g56KPo1+GDDuc/S15w4oncRYgdalXqdQ35hEozPLaLqpSXak2lPultKVhT61hCtIOlGoA272pOVoIlXODdJn0XfRl4Z4P5Ljp6OLi+p81TJgNu"
        data .= "nAmKcTMGbqDCn+oWZNt8NTSXml3K2HUqUUpWQUlISu9OpU1aZIsmzxNwFJ//AI4cmv8A/q2Hf/ecvGs/sM0tsfrBxlnpJ4U4wsGcOVbdbEvjzAddqMgh4AhyZpsxTwpoA8ypmedWR3MeEeel6NzG21z89L/RaTLfTpf9z4TRnPvaXmIJ5KdJ0/ewU/SP1uVxJXavy6wW57R2d5+h1HYp/otR+hfBGd8nizi9xxw9UR1HouAMDYfnZ1tkAJamqk/UbNEDtSxIsqHcHtuZjjatFM5HG0E+p8POGHoy8nOPvpFs/wCt8RHELTMF4Rw3mvXUu0xitSkvVqw8qozKilkPk9UyhIut4oVuoJSL6lI65VHCCsj0JVZU6UdKu7HojKDo0fue/jexVWOHXhMzuxcjG1KkXX0VCTqE5+HS0oIU836bL9RNISpSbhqxUk3SQn1hm6laKuysq2LpLVJbHi7LXoYc9cddJbX+jtOIpdlWFXTN4gxkmVUphijlDTrU4Gr3K3G5hgJZ1bOOaSoBKljR1UoajteJhGgqvU944h6Lb7n+yNzKkOETN3PivHMedDLBdnsSTCXm33gnqw44xL+hyylaklKHbGyk8wQTj3tVq5zRr46ce8jHY4Tm50HGFuGvpKcpchsU1uq4mynzQqz7MhU+uDE+x1LRU7KvLbTpDidTSg4kJC0qNkpKVAW71uDfM6qeNdTCzmlaUT0fnJ0KHRMcLOaqMe8R+bk3hnAM3RZeWoGHqpipSZmoVMOvmaeKkp65TSGlSgCWwAFKUVGxANO9m0ZUsdja0LU43l1tyOfcLPQf8KeI8LY04v8AiezImqHlCzXqpMYEkpGqFnrqC1Nutys9MzLiVKKXW0oLaEALWFIVqJWERMqslsmdFbMa0ZRo0o3ntfz6WNwleh76LPjlymreIujhzpnmMQUMdWET85NOyxeKVFtE0xNtomGkOaVBLyPVFlEJc0lMVdSae4+scdg6iWJhs/ztbY+WWK8A4ry8xhVcBYxwKZKrUSovyFTknidTEwystuIO9rhSSNu6LuS+8fTUnGpBSjwZGw2439fD8un90sfnMVbXU6YxLsvMtosTRZLb9ukxFn1ZtGJeYqjKdvoOT/epBiunxZtGJkJWutC2miy3uRFXB9TZRMjKYgsdqRL+4RVw8TaMBa7js0mmLWGGGVKQbL9gdqt+6JhR1yLTapxu2YGn41qdWpqmpevrmGHE6V+vckdxJ3EdEqMIvhYpCopx2dyNiallP+iiYbLoFy2FjVbyi1na5onG9kx1XrclQZIzs6vwbQOaz3CEIObsi1SrGlHUy5QKvJ1ynon5JdwrZSTzQrtBhKLg7M1o1I1YakZVgRRnSi2wN4M0RZaG4ivI1R8/M+6h9J52Yqmwq4+nppCT3hDikD5Jj2qKtRj5H4fndTvM3ry/vy9zsajGp5Z9ZMK8F9EomHKZibI7MKuZd1xymy65w0R0O0+bfDSbrmJJ27Thvz06Dz3j4eeYSlNxrRU1fnxXk1ufvNHs3Sp0Y1MFUlQnZX07xbtxlB7P1WMbjLjJzi4TcZ0DLriTwHT8VnEbim6FVcAdYJuaKVoRpXJPf3RSnEgBDliTZIPZanl+Hx1OVTDy06eKlw9q+Ry4ntBmGRYinQzCmqmv7Lp/afBbwfPdcH5HYMveM/hrx5UDh5GZEvQ6yghL1AxW0ulzraz9jqpkI1n9wVR51bLsZSWrTddVuvce3he0OT4qejvFCf3Z+hL2St7rnX5LqphtLzLiVpUnUhSFXCgeRB7Y86Ta4ntbNXL8prZd"
        data .= "S40ohSVApUL3BHbGUijimrM9h4LxAzivCtPxCyQRNSqVrA+yu1lJ9yrj3R8/Ug4TcT8exuGlg8ZOi/1X7uXuMumKHMPSPCBJImAJE98QCRPlEAenwiGClijEWEsJUV7EONq7TqZTpdN5ieqs02yw0O9S3CEpHmYtTjUnLTBNvwJ7x0972PKmeHTCdH7ljIVhzB2IatmdO0GScm6tKZWUd2qNSbCEkqddnEFMo22LG6i9sByj3sLkOb1nHWlTT2WtpX8lx9xm88dG+mblbor+/gaBw/538b/Sj5dtZscNrWFcjctZyfflZXEldYexBiGdUyvStyXlnEtSbaNQUnUpTtlJIF9JEduKo5fkdbuq7dWolwVoxV+r3lw8tjWjneb4qGqlJQXC9k38LHkX7oH4DMG8NGQGBM3Hs1Mb48xhVsYOU+uYrxviBU06tpUo46lllhISzLNBTaiENoFtgVG0e52UzWrjcXUpaIwgo3Sirc+b4t+bPDzenPu4znJyk3xb/KXqPlDH3R4J9xvuWJyj4m4V8ycI1EqUumZgNzgSHCLJmJFlF/jLH4R+a9t5Tp46lKPOPwb+Z9b2ex+Jw2GnTpva9/cvkfQzP2Tw/hXByJampV6VPTAbQC6TZCfWUbfij99HyNCrVnPfkfoPZuvjMZjnKf2Yq/Dm9l8/UcUXMTl7JPyjvU5H3yuxuuoLP12x5xonIuhFN1LkJlofvf6Ismy6GlmqnlNN/if0RdXNENMvWD/v1of4OLXLbHJc3eIp7C80vDmC6hLzc6glMzNhoKaYPsp7FqHb2Dx3A9fB5c6q11dl0Mp1UtkefMyc2lS7prWN6+/OTbiT1LS16lqHckckp+Aj6DD4ZW001ZHBiMXToRvN79DXsvc0pTGU07TZyXTKzQUVS7YXcOI7gT9odvx746K2HdJXW6OfB46OJk4tWfIgzEzVThSqy9JpbaHnUOJXPA/ZR7A7lEb+G3fE0cP3kW36iuMx6w9RQju+fkbbTKlJ1ins1OnvBxl9AW2od36Y5pRcZWZ6EJxqQUo8GTxBYIAlYn56VaUxLTrraFm60NuEBXmBziHGLd2iVKSVkyNSlKJUokk8yYkg2TAWOU0CcRI1wvO05RsoNka2vFN+zvHwjmr0O8V48TpoYiVN2fA66cPsT7KZ+UpFRmG3k60PJmEELB3BuEm4PfHla5J2bR6iae6aK72FZ0j8FhyeB7NTgP8AqCLqouqJ9HqY2t0eYocmalV5UyksHW2y8+dKQtxaUIBJ2uVKSkeJEXjNSdluytSpRpR1Tkktve7L3nwOJsRH2h/FQE9sCQQbbiATHarwJP1PcA+TuRXRv9ClhLL7ifzVl8tpPFGFlv4xxM/OolJiTqdabUvSha0qSJhlDrbKSUqAMsCQoA382blUrbHRFKMNzR+iFwB0KnBdnNVsC8CHH4/i3EeZUuxJOYWrOMJSbE45Kh15tbSGpRk9alCnwPWPqrULXtFqrrTV5LgI6VwPLfEhwljho+6pMq8cUWm9RQc1MRNYpkFITZAnHJeYankX7VmYbU8e4TKe+NIy1YZroQ1aZyr7r9QtPSA5eOFBCVZOywSojYkVWpXF/ePjFsN/RvzJlxPWn3VnNTDXRY5Tyrb6ktu5nUnrUBVgu1EqRF++MsP/AEjLS4FH7jzmH1cKebkop5RaRmFLLQ2TslSpFAJA7yEp+AhiftIiJ0foV8Q5dTPQOYqZdyucx3LUZ3GrOLcE012z9aPXTD65AW31uyrjKAnmQtI7YrVv33sJPJ3CB0r/AEYdA4gKNXuCfoQM"
        data .= "WPZkSDU27RE4Km/S6ilHozqZgttNhalDqFOhXqn1SY1nSqW9KWxJ6h6Kvi4/r1OmPznzlmuH3E2Wk+nJmkU6p4ZxfLlqfS8zOgB1aShBSFNqbAuL2T5RnUjopJXuD4y9MXUp2o9KZnw/UJhbzicyqk0lbqiSENuaEJ37EpSlIHYABHTT/o0D699L5KVGo/c4WUtPpMm8/NzGH8v25ZiXbKnHHFSTASlKRuVEkAAbkxzU/wCmfrJXE1Ko9My3SuG7B+VXTw9FTjASNUT1MhiGqYSadZq81LNpSub9BqHUrlHwl0FSm1knrFlASDoE916V6cibdDA8bHRD9F1xO9GnXuko6OiQqGDW6XhmexBJy6pia9BqLUit1M3LOy02pS2HQWHkILSko1oFgtKgYmNSpGemQTd7Hyi4C5kHjfybGlO+auHrbf8A9yl43mvRZtyPuB90BcT8/wAGvG5wccR8q4sS2G69iRysJaB1O05w0lmcbFuZVLuvJHiRHLRjrjJFaUdSaPYrnCvg5fSKNdIp6ZIfRicklUIz/Wp6vrPThMic1f8A+sVI18tEZ39HSU1PRp8TyL0AfE7P8Y3GRxicRU2tZl8R4iw27SEughTVPbNXZlGzftTLtMpPiDF6sdMUjfEQ0QgjknBx0VPDPxKZk8SvG/xmVCpzuEcKZw4ul5bDdLmnWErZkphyZmZl9bFnl+qvShttSDdCiSrUkCZSaskbTrTpxjCHFpHU+iL4xOjbzV4xDlBwGdHxO4RdRhydmZ7H1ZfSublpNsoGixXMLSlxxTaT+GF7i9+UROEoxu2RiKVeNLVUlfwO38MmI8Os9OVxNYUnH2xVpnAWFJmnNqUNRlmpRlMwQOdgt6Xv5iKtfo0ylRP6HB+LPjB0l2B85pDpOc18DVekVJ+u1nM2edoUmlkqdm2JuaU5IBpNrqCmXGQgC/YByjaKjpTPcwjg8NF8rf8AJ6a4X+FPpCuGzpSsiqpxyNVp1Vcxc+3R6pV8XMVb0wtyyy5pWh9xabBaL6gk+sO+KS0OD0mFWthquDn3XJdLGd+6eqvVm+NLAtManliWbyvYdQyTdKVqqM8FKAPaQhAPfpHdEU4px3NMlV8PJ+P4I9TdIExW8x+gAwlWsmA5M06TwXhOcqLMinWRIsNy6XQUgcmnAlS9vV6pRNtJtWNte5yYK0M3anxvL2nn/wC5jKFmFP8AEPmJjNLUwcNSuCkSU691dmlTzk2y4wm9rFQbamDbmArxiZqKWx3584KhCPO/ut/weVulRrlDr/SK5uzuF3WVyacYPMqU2lKgX2kobf3t/fUOX8YmK9E9nK4SWAp6uhwiXSo80pA/cAfmiT1IxLsuxci4A90Q2bxiX5di/YPzRW5tGJkJaWVeyUn4RVs2US26tunSpmphJShPLbcnuEQk5OyNG1FXZyvMDGUxX6guSZXZhtVlAHZRHZ5D5nePToUlCNzxcViHVlpXAwcnMTErdUtMLbKhZWhZFx3bRu0mc8G48GSsuutOh5p1SVg3C0mxB77xNti8W07ouzlTqFUUhyoTi3VISEpKzyEVjGMeBrKc5u8ncyWD8SP4cqYeuSw4QmYbtzHf5iK1aanHxN8NWdCd+XM6zJOtTDCH2VhaFpCkKB2IO4jz3dM+gi043RdYEVZsi0yN+UQ+Bqj5vYyn/pXGFVqmq/pNSfdv36nFH88e7FWikfgWLn3mKqT6yb95Ql2FzMw3LNj1nFhKfMm0S9kYxTlJLqfbfLXNfCNWlWadVEJkZlpAToefCW1gD7KiBbyPuvHwOJwdWm9U"
        data .= "d0f05RqQcUuBw3pBsoMeVfMrAHEhk7mTTKdWaNOy9IodJnKciZbXMOuuLcmda9SbIZ1LUC2SEsaknVYDsyqtBUqmGqwbTu2+Hq9vjzPj+1OV46rjsPjsJVSqRajGLV9222+a2V29uCutz0F1/D5nlRpbBuamEaDiSZZYSypyv0dq0w5pAU60FghsqNyACCL7crx5sqOOwb107peD4eZ9XVweDx1JU8VGNRpc4r2rp6jybx34Uw9wd5k5bYU4Xsx6tlgjF1SmBXVpxNNLpcnLocYSH1S7zimwB1rhsBb1CABHr5ZUlmFGrLEwVTSttldvfa5+e9paFLIMXhqWX1XQVRvV6UtKSa3s21zfsPSeHcJcc0hRpbEeUnFFgDMOkzrCXae/i/CPVJdaULpUmZpjgS4COS9G9+2PFnVyxycatGUGvuv8JI+op4ftDGmp4bFU60XutcLbf4oPfzsSY86UXi14DsJ0xXEhw34eqtMqlU9DpszgXHb7SlPlJWQmXflSoj1T2jdQ74mjk2X5pN/R6jTSu9UVw80z5ftDi8xy+Ua+Ow1N6trxk3d+TV+B6ClOO3iLpMu3MY/6PDO2UDiAvTh+p0iqEX3tZM6gg+BAI7RHmPLcG3aniKb81Jf9rPNWY1lxwL9if4GvZpdMJlrkVhlOMM8OGHiNwnS1zKZZFQreDpFthb6klSWwsVEgqISogc7JPdG1HIa2Jnoo1KUn4N/6SlXOo4eGqrhHFdXGyNHy+6cei4kXMTdb4Us4zITSw5QZqmU2UIdYVujrevm20puLHWCRvy2ue6t2YnFLRUhfne/usmerLE1KlGNTD4KpK6vvBJerd3XqMtnZ0vOYGTmVM5nZP8E2MhhmSdZbeqNVzBorCgt1YQ2OpYfmHVEqUPqoNhcmwBMc+HyCnXrqj30dT6Rly8Wkveedis3xeDpd5VwTjHq9vwLORvGTx+8YVIkaxkphDJfAyanTEVGXkcd45qVSnUSy/qrLUnKtJKiClRQXEqSFDUAdoYrLcuy/+m1zs7XjGKV/W38DojiM9q4eNeGEjGMuDd35bKxqfSO0zpAeG7g6xVxGY46SaWbqFNMm1T8IZfYHYkGHX5ibaYsJ1912YIShxa9tJIbjTKZZZjMwhh4YXZ3vKUm9km+CSR5WY187oYWVWo9K8IpLfxd2Zro4+Bjgq4oeHfCuf3EHmjJZ3ZgTMol7E1QxFimZrTNKm3B1noCpd55bba2kLQlQUi6iCoeqUiMs2zPMsFi50KFPuocrJRuut0uZbK6NPEUFVnS76XNtuST6Wd0vYenuJrgfwHnhwi4q4WMpcTSOBWMQU1ErKTdMoCly8mkPNuKAlmnG0kLSgtmxFgu9jax8bB5pWw2Phiasddnfdq79dmeljpYrEYKWGjBQT220r8F8TmvQqZG52YO4PZWnZ74wkqvR26i9L5btyVDEoPoJpakMTaigIK/Sd30awV9WpClKUpardnaPGUJ49ugrO3pb39LmvVw8zhyrH5jhsGoSktK2jbStvZffxOU/dOuXdJk+j/w1XqbK6XZLNSQK1C+za5CoII3J+0UfCO3sZiJyzWUZc4P4xOHtBjsRi8HGM3dKV/cz4M+Mfp58cfX77lFmqXV6xnbgirpKyZagz0qgOFOnSqfbcO3fra+EfA9uXOnGhOP95fA+m7PY2vhe8jTfG34n0WzbrlOqOL35agACSlD1LJ1FWtQ+srfvO3kAY+Mo1KihvxP2/JKNelgYyrfalu/DovZ7zVXJuYHJY+EbKcj2UROT00n7Y96Ysps0SREuozg5"
        data .= "LHhsI0UmaJELlRnLW60AeCbRZSZpFI5pxCZqPYUoH3uUyZtUai2RcHdlnkV+BPIe89kerlmF7+rrl9le9mdaahGy4s8nZgZnyGEm1U6naJioEbIvdLPiq35PyR9fRw7qO74Hh4vHQw60x3l8PM5HUqnP1idcqNTmlvPOm61rPy8B4R6UYxirI8Cc51JOUndjJSbmZCZbnZN9TbrSwptxBsUkciINJqzKxlKElJcUJMzMxOzDk3NPKcddWVOLUblRO5MEklZCUpSk2+JsGEsz8SYOkF0ynIl3mVL1pRMoUrQe21lCwMY1MPCrK7OvD46thoaY2a8TomWmZYxol2RqjbLM836wQ0CEuI7wCSbjt38Y469Dut1wPZwWN+kpxltJG2xzHeEAY3GGJpDBeFKli6qH+x6ZIuzTwvYlKEFVh4m1h5xenB1JqK5nPi8TDB4WdefCKbfqVxsjjCiT2C2cfJmgmmu0xM/1xOyWS31mr8XeDpyVTRzvYiGLozwaxN/QcdV/C1/gbBwrcT85jDK+j4jcm32pCoMkqaadUfRHQtSHEgX+rrSrb3+fNmGAUazS4r3mnZ7OaeYZdTxDW0l7GnZ+9Gx8YXEdXsjOHKt5mYfxGsz6mm5air67UFTDywlKh2HSnWv94Y5cuwccVjI0pLbn6jftVm0clyGriqdtWyj5t29yu/UcM6TDikmpzhhwjJ4SxPMIXjt6UqjITMkqTKNJRMAmx2IdUxbxSruj1MkwNsdNzX2Lr1vb4XPkP5QM9pPs7h1h3Z19Ml10pKX+bT7GfLgm53j2D+c2O7IEiJPjAg2LKjFWFMD5pYcxnjvBX3y0Sj16Unavh3070b6UlmnkLdleuLbnVBxCSjXoXp1X0m1oiSbVkWWzPdvTCdPnijpW8nsK5IyHDp/U6o1AxEusVFtOMvpU1J9LCmWB/acv1QbS6+bevqLg+rp3xpUFSd73NJT1Hifh8zoxVw5Z6YPz8wOu1XwbiWSrMgkuFKXHJd5DobUQD6qtOlQsbpURYxtJKUWmQnZnvnpF/uiSp8bOJ8pM3MteE5vLnH2TmNPp3DWJnccfS7bjaggvSbkv6DL3bcWywVHrPqtqTp9e4wp0NCabumWlPY3jjS+6Zsv+OHhAxJw/5ndHzTmcU4hw65TWcVN4vbdbpbyihXpMuhyRLqQFoSvqusF7aS4ecRDDuErpkd5fkcv6Vrp3/wDunnC5hHhr/rV/vI+9XE8rV/pr7+PpP0rqZGZleq6n0FjRf0jXq1qtotY3uFOj3cr3NG7kHQ59OmOijysxhluOFz7/AL76sQNVL0379vor0Xq2A11ej0KY13tfVdNuVu2Jq0e8d7kRkc/6MjpkeInoxMyK7WsuqNI4jwfiudExiPA1YmVoZedBOl9h5IJl3wk6CvSpKk2C0K0oKZqUo1FuWTPbtS+6ssnsDSVWxhw6dF9hfDOOq60r0+vTNclwhxwnVrfMtJNPTY1AEpLjZPPUDGX0ZvZyJujy5wEdPLmlwncYWZ/Gjnjlmc1MT5oU1uVqaTiYUhMqUOoUjq7SswOrQ22hpDYSkJSlIubRpOipRUVtYakeT+MTiRTxXcVuOeJZOE/oFGNcTzdXNF9P9K9C69wq6rrurb6zTe2rQm/cI1hHTCxRyWpHsni/6eNfFd0b2E+j+kuGI4dcwtTsPyzeM28dGaLyqYwhoLEqJJvqy4UardcdF7XVzjCNHTPVc2Vr3TOx5JfdQr9ZyQp+SnSC8E+G85U0xptIrc5NMJ9NU2nSh6ZlJqWfaW/Ym7qCi5J9QXMVdDe8"
        data .= "XYWOTdJT90SZqcY3D4rhJ4fch6NlDlvPMNy9Tp1LnRMzU3KtqCkyqVNsstS0uVAFTbbd1BISV6CtKtKVBRldu7M5uyVjxLw+ZojJjOvBWdQof0n96eKqdW/o30nqfS/RZlt/qes0q6vV1enVpVa97G1o0krpo6o+krnrnpf+mGPSwzOXkyOHf7wfvDRVU6fvt+lfTvTTJn/ikv1Wj0X9tq6z7OnfKnS7u+5pShoOry33RlmmOjUHASciCa8MA/ekMyPvwOr0PT1Gv0P0S/WeifgdXX31fhP2sV7ha9VyyoR7zVc530PnS+J6K5zMHVw9/f0cdilD/wALPov0H0L0z/7LMdZr9L/a6er7dWyrS1m1Sj39le1jpHAp0+GYXB/mdmbOVfJSUxNgTM3HVRxS9hN2t9VMUibnHSpwNTJZUl1Jb6tC0qaAWWkqHV3UFVnS1JGlTCRqpb2aOp0P7ozwDlBmlT6zwvdHRgzA2ES89MYto9CmpSnzuI3lMuIZ62Yl5EJaQ2tzrCOrcWpSEjWkFQNHSdt2T9Ac4+nO7/Piecc5+lfzexn0jEx0jOR+GU4FrzrMmymhvVQ1JhxlmUalnGH19Uz1zTqW7lOhJTcFJCkpWLKNoaTtp4OCw/cy3R7Upf3TtgCqy8jjPH/R+U6extTZYtSlXl8StBKFEHV1Tjkmt5hBJPqAq5ncxn3Xicv1TLgqm3l/ueWsX9Mdnbm5x6YK41s3cGSNSlcAzalYdwLTKgqUlpWXUlaVIS8pDp6xZIUt0oUVFAACUpSlNtCUbI9CGX04YaVGL3fFmB6THpED0jedlEzk/qNNYP8AojCrVG+jnK59JdbomZh/res6hjTfr9OnSfqXvvYQo6drnTgMH9EpOGq93fp8zp/R19NdnPwOYGVktijL+Rx3gRLji5GizU8qUmKcXCS4ll7Q4nqlKUpRaUgjUokFOpV4cEyuMymli5609Mup2nOD7onrSssprLnhB4XaTly/PIXrrLk42/6IpYstxmXZYabDvc4sqF7XQYro6syoZBF1FOvPV4HzrdxDU6jOO1GoLS/MTDqnH33rqW4tRuVKJNySbkkwaR9LGCWyLctWZpNtLDP4n9MV0o3jBGRlq5OpsQ01+IR+eKuETaMEZCXr1QBA6tr8U/pirgjaMEY/GubL+DZNsIaaW+6sAICd0p7TzjWjhlVfgY4mvDDRXNs0vFmaMxXaV1oqy3nnDpQ2Rp6q43OnkNu2O2lh1CXA5KuKUqd4vdmkpjsOFE7XKINEdayI4V8RZ/YDxDinBuI5ZNSoTiEoozzJvNBSCoWc1eoTpUACmxI3I5xjVrqlNJrZnr4DK6mPoTnTlvHl19ZzMtOMrU06hSVJUQpKhYgjsI7I3POs07ErQ3vAujpWHMSYJwzlrKTwxo9PVhc2pD1A+i1tmVbufXD5UUOA7G1gQTa1t45J0p1KnCy6nr0K9GhhVeV5X4W4evgy5Ts08MPbP+kMHt1tXH8UmM5YeodMMdQfG6Nin6m1JUKZrTbgKGZNb6VjkQElV4wtvY7KlRQoyqLkm/cfNhRKlFSiSSd7x7p/P/EyeB5T0/GtHkbX6+qS7dvNxI/PETdoNnTg468ZTj1kl7z6fs84+fP6LSH+gSj86zPushTsuFhlR+xqsCR3GwtfnYkdpiLu1i2iLmpPivxLiYg1G5wKpWdeXMplLmbhCSrUsqfl9FZmZNtc7TpRtxLryGXVgqbU4lHUhQOpIdJ9YJsOeFCVGv3tGWl77cm+Tt4cfE8zN8vo5rh40KkE7tXbW8Yp3dnybtp2"
        data .= "635HVsJ8TVaw9UJSmtYekpXD8pLolZakyDIQJZlACUaD+1SALbCwtYc44auVQnTbUnr43fM9em404qEVaK2S6JHOuk8peDc88scOYywdmpVJPE+Ep/03CknR5RLnpE+84yhgOlRSWlJcSmygboClKKVAbTklPF4avOFSmtMtnfpve3X87ny/a/K1mWCjUhNqdN+ikuMpNJLw358t2ZFzOHPTFeAqDhXNbNCdrs1SpFtEzOEJa9KmALqeUG0pClXNgSLgAdpJPbTweFoVJSpwtf8ANj1suwLweFjCrLXO28nzfP1flnFuOvDOP86skUU2ZzHfTJ4Zm1VcSVUcdmGnVNsuJCEpudKiFEABJ1EgR3YNUqFa6ju9ttjxO12VSx+Vt05KPdvW7q97J7bee2zubdlAjHyMt6Qcz3JU1xcolc8iUlw0honcN6QbXSmyTawuDYWilTRrejge9lSxyy+n9Mt3lt7K1vC3hwfiYDimytpGbOTs/Ra5iOapkvIE1FT8owHVK6ptZ0FBI1A35Agkgbxph6jp1U0jh7SZbSzPKpU6k3FR9K6V+Ce1ufzNk4UVZuZP4Gw7VcU4zmpjE8kEzC5lzTqliRtL3SPXCU+qrVfUSrexAjHFwo4hyjb0Wa5NhMZRymFLGzc5tb35X5err1PoxhTiY4cOJLJqfwZjPA1DqOJHqUsfeRieVbckatOhB6tpBeCm1JW5pACvWSDciydUfCYnLcwwGJU4Sei/2lxS8bb7Hyuc5dmdBSvHvKflf2r8eB1Hgm4RMC8FfDvQsi8DJa1SaFTNcqErLpZFRqLvrTExpA9UKXshP2G0IQNkCPJzLMKuZYuVafPh4JcF+eL3Pl8PCOHoqmkv9zqtVo0rXKRNUOpLcXLzksth9KV6SULSUqsRYg2J3G4jhjJxkpLkaSakrWLNPkZKmSTNNp0o1Ly8u0lphhhAQhtCRZKUgbAAAAAcgIhtyd2RwPCP3SRQzVejArU/ov8ARmL6PM37rvFm/wD0tvfH0/Y+WnOorrGXwv8AgedmqvhH5o/Ovzj9cPmD6Ifc4matRwJxO5g4Uprmhdfy3c0OaraFNT0qLj9tpdXbu59kfH9s6KngKc3yl8U/kfadhcJSxmcuFThGOq3WzW3vufV108xcx+fLgfu8eBC4N+2Lo0RC6N72i64miIXEj9MXRoitU52UplOfqE6sNtMNqdddUfqoSCSfgI2gnP0Et2y6aSPAWfPENVsXY0qbtCJa6yYUgzJNyhI9UIR2AAC2rv3FucfoWAwEKFCMWfL47MpOo40/b8jkq3FvOF11wqUo3UpRuSe8mPU4HjNtu7EECBYAIAIAinMZs5ftJxc/OGXTKPN/hUi9ipYQLjtF1b+F4d33vo9TOrjIYCHfydkre92/E6fh7Pl+ZqDMpX6Sw204sJcmGVkBu/2rG+3vjhng0k3FnvUc1cppVI2XU6UCCLg3B5ERwntHDOP/AB05hjJE4Zk1kP16dQysJ5hhshbivLUG0n93Ho5ZT14jU+R8V27xzw2S9zHjUaXqW799l6znWHM16vU+j7qlMpyiucpjxpE26pwJ6qWWsLCjc8i2vqgBzJAjrnQis0TfB7+v87nz+GzSrV7B1IQ+1D0G+kW7+9PSvE0LJniaq+VmWkhhFpTyW2May8844AbOSQSC+yD+6CDb9vHTiMHGtWcv7tvXyPDyftJVyzLoUFeyqxl/0/rL229p1bpHMdYdmsJUHBEriEvTip304yDDoKEt9WUpecHYfWISNrhSj2b8WVUpKpKdtuFz6f8AlCxuHlhK"
        data .= "OHjO8r6rLpbZv27dbvoeUKpXa1W0yyKxVpmaElKplpNMw8pYYZTfS2gE+qkXJsNrk98e1GEY3srXPy2pWq1tOuTelWV3wS5LojQo8k8EWBIDaADfugSPDltrfOBNxQ9t9X5wJ1CLcU5sdoEN3Gg2NxAgeJh4CwX8oFtUhErWkWSsgdoBgQm0LqUeaj74EiiBIogSLACpUpBulRB7xAcCUTsz1ZaK7gi24hZF9crWGKc1tpSeaRa5PZEore6MxQ3ELlAjXcpJuCeUUlxO2g1oMqxy3ip0oczUGvo1VQR9VKVEA+HZE2d7FlUXd6zIU59M1KomUcloB2g1Zm9OWqKl1LExNJkJJ2dVyabKufyiEruxrKeiDl0FwBiSZn6OWpo9Y6w5p1E72tcfn+EKtNKWxGCryqUrPijYGqu64stNqQFItqAG4jPQkd6qO9kZamVBDxDL4AUdgewxSUWlc6Kc77MwuEcXJqOZ9UpKnbsraDcuL7amjY287rMa1KdqCf53OPC4rvMynDly9X5Z0GXb2AtHLc9xcCxMzkpSpIz8+8G2kqSFLPIFSgkfMgQScpWReU4Uo6pPYyku2DyEUudMS/LtEjeK3Nol6WavYEfKK3N4l+WauB57RFzaJWncZUSQm10licadnW0Arlw4LoBJtq+B2jSNGc1d8CrxVKMtCd5dDmGMa47Xq25MLd1JQSlB799z8fkBHp0YKELHj4iq6tVsxzUamaJ0jwgaInbG1oF1wNsyozjzHyXrjlfy4xK5T332w3Mp6tLjbyL3AWhYKVW3sbXFzYi8UqU4VFaSO3CYzE4KproyszF12tTuJK7O4iqQb9In5tyYmOqbCEa1qKlWSNki5Ow2EWitKSMpzlVqOcuLd/aRMiDJJkCJNETtjbeI5l0bLM4z6jJTFUjMvWekcPTi5YntT1KrD3KI+IjmqUv00WubOuridGU10+MYSt7GeHI9E/GTaMkJT07OfCUppuHMSyIV5ekIv8opWdqUn4M9LJ4a82w8f78f8yPpYyI8E/oJFlrnFTVEwgWHQJFEAMdlZeYW04+ylSmXNbRUPqq0lNx7lEe+FyHGMmm+RKIFkQ1CmyVVYTLT7IcbS827oVyKkKC0E+SkpPmBEptFZ04VVaW6un7Hde8sjeINRJiUl51oMTTKXEa0qCVC41JUFJPuIB90E2isoxmrNE6YFhRbt+cAd14ZeObNTJavU6h4nxFM1jCYfS3OU+dPXOSzJNiphZ9ZJSNwi+k2tYXuPDzLJcLjISlCOmfVbXfj8+J4eZ5FhMdTlKEdNTk1td+Pz4n0lotXpmIKTK1yiTzc1JzjCH5WZZVqQ62oBSVA9oIIMfns4SpzcZKzR+azhKnNxkrNbMupipU8d9PxQ/pvoms1AhGpyUFGmW/DRWJLUfxNUfQ9lZac9o/9X+VnFmSvgper4o/NP74/Yz5Q9edB7iL6E4/aLTest9L4fqcpbv0sF+3/AEN/dHznaqGrKJPo0/fb8T7PsFU0dooR+9GS91/wPteo3Pvj8yR+9JEa94si6InB4xZGiNOzXzcomVsrLemyqpuaml/g5RtwJUED6yySDYDkO8++3o4LA1MY3Z2S5/gJTUDjPFdxS0D+o2KZg2YebqNaX1a2XE2Ww2CdRNri9wO3lzHrCPdynJ6sMZqq2aicOYYxUcN6L3ex4uvc3Jv43j7I+RCAFgAgAgAJAFybecAcn4psRiXpFOwqy560w8Zh8A7hKBpSD4EqJ/eR14WO7kfH9rsVpoU8Oubu/JcPa37ixJ57yNOkcLrqL5UiZpjy"
        data .= "6oq11BTaShJH7pxC/iIh0G3KxpDtDTpU8M5vaUW5dbrZe1pnqXKvNGjvUNmi4iqzTMwzZEu68uyXW7er63K4G3kB4x4uIw8lPVFbH6VgMdTlSUKkrPl4nJ8zGMzOPMP5X8PVEk51zDc3NTVZQ9VWJdTzaXlsyxb6xSSsKSkrNvVBUjURdN+7DQp4B66r42t+J8LneKxXaxfRMvin3bk5bpXSbUbXe91u+Sur8jzpjKczEyrw7VeHXGeGF0icYrqJqrMvthL+pDVkNKI+s363WJ3IOoEbG8enGNOrUVaLvtZHwtevjMDg55bVhpetSl12WyfVc17UaUHFBstX9UkE7dov+mNzyru1iSdnp2pTKpyoTbj7y7anXllSjYWG57gAPIRCSSsiZznUlqm7vxIokqaYI8c8UIEhAC28PlAkIAPGAF8zABAAIAUQJHCBIogSKIEi8+yACACAFESSh6FKSdSSQfAxJZFtqrz7bZa68qSoEetuR74aUaqrUStcc3UiikOUw6hqcCkkDs7vzxNvSuSqlqTgbDg2cbcpiZZUwjWhZARq3tz5e+M5rc9DBzTpWbLOL3mmqA4hayC4tKUpH2jz/Nf3Qp/bNcW0qG5Qy0fKKo/L9YAlbN9J7SDz+ZjSqtrmGXyaqNeBksI11U3i+eacUQmZuWwf2mw/i3+EUnG0Eb4Su54uSfP8P9jcFLDMut0uhsJQTrI2TYc/dGJ617Js51gaeblMeyE4ibLSPTR+FeN7pUbWPmDYnsvHVVV6TR89hJqOMjJO2/M9BUx1iclmp2VWFtPNpW2sdqSAQY8mV07M+2pyU4qS4M0niJrhkMOSlAZXZc5Ma3Lewjff98R+LHXgoXm5dDyc8r6aEaa5v4f7nQMv64jEuD6fX1uC78qkvKvsFj1V/wAYGOStHu6rie3gq6r4WFTqv+feUMlcwDjxNZLruoy1TWqXB7Jdf7GP4qo0xVHunHy95llOO+md5flLbyfA6HLtWMcje57cWYfHOKV0OWcbl3dOlHr2O6lHkn88dGHpa3dmWIrd3E8+yuKXJ3M95TzxUh4Kl7k/aG9/xr/GPZ0WpbHxkMW5Zq7vZ7fn1m5p/XeMz3VxK09iGQpVTlKbMupSuaUoXKraQBe58ztEqN02ZVcTTpVoU3xkQ4wxU1h+kOOyq0qmFI/BW3CSdgTExWqVimOxiw1BuP2uRi6DmS9UsVSkhNKShhbKkFY2ClqCVJJ94t++MXdO0LnHh81lVxkIS4Wt63Z/7es3xrnGR9CidHlAuuJO1ygXRM2IGiJ0cv6Yg0Rr2cFQdpmV9afadKCuT6okHmFqSgj36oskm0efnE3Tyuq10t7Xb8TzDGx+Zm98MMp6bxA4TZ03tWG3PxLq/NGOIf6CR7XZ2OvPMOv7y9259GmRtePEZ+9riWWoqaIlTAuOEAKIAUQAo8oEjhAlDk77wLEzUpNOsOTTcstTTVg64lBKUXO1zyF9/hAWYggBw7hACiIJPVvAtx1UXKait5P5wPTAoyZgmkVhCS4JAKN1NOJHrFvUSoKFykqIta2n5fOslnip9/Q+1zXXxXifK57kM8XP6Rh/tc118V4/H4+tczOKrIXKXDrOI8UZhyLqJuXD1Plaa8mZfm0H6qm0IJuk+2bJ8Y+Xw2WY7FVHCEHtxvsl5nyWFynMMXUcIQe3FvZLzv8ADieV+lT4ksHZ9dGnmlT8tUGZkZrCynZmYmRpcaU0428UaAfVUNAuT7tiDHrZNg62Bz2jGqrPV8djtzDszUw+TV69eW8YtpLw6v8AA/OdH6+flB6B"
        data .= "6LDEX3r9IDllUus09bWnZS/L+2JV5i3v6y0eRn0O8yisvC/saZ9J2Rq912kw0v7zXtTX4n3pJ7bx+TH9FJDDvyMWRdGh565+4EyFwwqv4snA5NPJIp1KZWOum1jsA+ykbXWdh4kgH0cvy/EZhW0U1tzfJfnoY4nFUsLDVPjyXU8XYx4q147rM3ieuUR/0x79hZS8C22B9VAOxCR5ePMx93h8sjhqapwey/NzyHm8ZJtx3OWYhxHVsUVBVSq8xrWdkIAslsdyR2CPThTjTjaJ5FatUrz1TZi56oyNMYMzUJtDSB9pZ5+XfFznqVadKOqbsjX3s06CibQwxLvONlVnHiAkJHeBzPygedLNcOppJNrqbMy62+0l5lwLQtN0qSbgg9sD001JXRrWPcy6dgip0umvIDrk8+tLjaVDUlAQbHwusoHleNIQcot9Dy8wzSlgK1Om93Jv2W+dveZSq4spVIws5i6bcIlW2A6bc97ADzuQIrGLnKyOutjKNDCPES+ylc1HiCxw9hXDlPapj4ExNVBt1FjzQ0Q5/paPjG2Hhqk7njdpMfLB4WCg93JP1R3+NjnXEJiiiYmxVKO0ZKV9XTmy6/qJKtY1pRzsAEqB27VG/KOnDxlGDufM9pcXQxWLg6W9oq7890vUn7W7mhKWpQSlSiQkWSCeQvf88bnzrbZ1PEWaNWk8F4KmULeaKULVMvJ5qDYLF0nkTpKz4Ei8csaS1zPrsVm1angcHJXXG78vR28bXfsOcUDEmIcKVRFbwtXp2mzjYIbm5CaWy6gEWIC0EEXG0dMoxkrSVz5SnWq0Z66cnF9U7P2orTc5N1Cacnp+acffecK3nnllS1qJuVEnckntMSkkikpSnJyk7tkcCDN5cU3BVYx1S6VmNXJmmUSZm0t1GoSjYW5LoO2sAg3ANidibXsCdopUc1BuKuzpwkMPUxMI15OMG92uXibBxB5TYTyjxomj4GzUo+LqTNMB+UqFKm23FNgn9jeShSghY27bEEHbcClCrKrC8o2Z1ZrgaGAxGmjVjUi9000/U7cziIjzT5IPfAkIAXlAk9uZUcbvRcYTytw1hXMHo5vpyv0ygScrW616Y0PpCcbYQh6YsVXGtwKXY+1Hnzw+MlNuNSyPvsHn/ZGjg6dOtl+qcYpSd1u0t363ubB/X+9EV/5L7/Pmv5UV+jY39qdP85OxX/pvvQDj96Irs6L7/Pmv5UPo2N/aj+cnYr/033oP6/3oiv8AyX/+fNfyofRsb+1H85OxX/pvvQo4/eiK/wDJff58z/Kh9Gxv7Ufzk7Ff+m+9AOP3oi//ACX/APnzP8qH0bG/tSf5ydi//TfevmcD44s/uEXPL71/61bhg/qb/Rfpv09+HQv6R6z0fqPqk26vq3ef99jpw9KvTv3krnznaDMslzDu/q/Ddzp1avG9reyz9pwMR0nzosCRYAIAIAUc4kD0xJdDh4RKJCJAoJBuO/nBEolfnpyZaSzMzLjiUE6AtRNosklwNHOclZsmo9RfpFQbqEuAVNk7HkQRYxMlqVi1Oo6U1JFvDVZNLr7VTmVkpKyH1EX2VzP5/dFZx1RsaYat3VdTfrNtxhieSm8PLlaJOIeW+LOdWrdDY3USOy/L3xjTg1O7PVxeJhLDuNN3b+BoYJBBBPgY6jwzuOTuLpVeApZNVcLfoaVtl0m4KE7jysLDfujzMTSl3r08z67K66eCTlyv7jUM+MayWJapJU6kOhUuzKoeWtNrqW4kKAPkkj3qVHTg6ThFuXE8zN8XGvUjGHBK/t/2/E2fK/G9BZyTqUhU"
        data .= "Zj0dyRaebcDIstaVglJBtYKJOkE9ovGNejN4pNc7HoZfiqSymcZO2m/v4et8DQstswJvL5+fqEi6oOvMtJbb03SvS8hSrns9UKH74x2V6KrJJ/nY8fA42WClKUeLS+K/C56ulqjJKpCa406FS62A82sfaSQCPjcR4Gl69PM/RYVIygprhxOSY0xOaxOOPLesw0VLUu+xParyHZHsUaagjyMTXU223sjirM8y3XU1FlKkNpmQtFlXUAFXHPmY9Cz02Pi41IrEKa2V7nTJHFEk9LKXM+o4lN9I5K8o5D6qni4ON3szQ8V1WbmsQidd5o0lAv7/AOiOimk4HzmNrTnitT5F/MuQdoFQboK56WmQWW5hL8o9rbWlaApNjt2HcEXBBHZEUN9zfMr05KndPnt48DW5dxbL6Hmz6yVgpue0R0W2PNi3GSaOs4axaGW0StV1abAIdIuU+BjhZ9nhsZpWmobUy4082HWnEqSoXCkm4MD1YtPdFlrltA0R1nE+WeV8nwlYYzWoFX63E0ziSYka5LiYv1aCHVNpKL+rZDbagRz643vYW54zm8Q4PhbY9ephsMsqp14P03Jp++3wXtOZoFxaNzzzSuIia9Hyrm2tX7PMMo/jhX+rF4/aPH7Qy05XJdWl77/gedDGp+dnT+DOT9N4lcMN6dkOzLh/eyrqh8wIwxTth5H0fZKOvtDQX+J+yLPoO0NrR4jP3KPEstDblEGiJEwLjhACiAFEAOHOBYUQJI5+oyFKlFT1Sm22WkD1nHFWH9J8ImMXJ2RE5xpx1SdkdKyNxpl5/UuxaxUcSS5cqUlplJcs364htenSu/1gpQ9UgEWB77Z1ITjNJo6cNVoyoyafE5HiTMXDGF3TKzs0p2YA3l5dOpQ89wB5Ex0Qozqbo86ti6NB2bu+iJ8OYsTWp2Zo9QpMxTahKKHXSE6godSk2IVYgEcxt2XHeIipScEne6LUMTGs3FqzXJmZEYnUKPOBIogSa/nXW6/TuH7MClUaouNN1LBlRYmmRul5PozlgUna9+R5jshCjSq16cpq7i014bnlZ7HXkuJj/wDxz/ys+U0fTH84HRuD/EP3p8WGWeI1L0ok8fUhx03+wJxrWPem4jizKHeZfWj1jL4M9TJKvc5zhp9KkP8AMj9ESj4/OPxw/pyxi8YYtw/gTDk5izFFRblZGQYU7MPOHkkC9gO0nkANyTYR0UaFXEVVTpq7ZEpxpwcpPZHzGzfzOrmcGYlTx9XXnCqdmFGWYWvUJdgH8G0nuCU28zc8yY/UsFhaeCw0aUOXvfNnx2IrSxFVzlzNVn6jJ0qUXPT74bbQPWUfyeJjqOapUhSg5SdkaFXcxq1PzShSn1SrA2SlIBUfEns8hA+er5lXqT9B2Rg5yfnag7189NuPLtYKdUVG3vgcE6lSo7zd2QwKi1/MXEWFcHvSdNqBa1qCWVW9ZBVzCT2bXMa0Ya6iTIxWZ4nB4FxhK3Q0DG1emapXWqkHVEhltbalKuST61z43Pb3R2UYKMGmfNZjiZVsSp35Jr4mxY2zImajgVWCW0aEpmGHVqUqx0qSpZbtz2VpPxjOhS0y1PxPTzDNJVcveGXWL9qbt7bMxGYWMk4qpOHpZaD18hSg1MrUTcq1FI25fVSlVxz178o2pw0N+LOHM8csZRoR5xjZ+23wSfrNXjU8kIAlenZuYl2ZV+YWpuXSUsIJ2QCSo28ySYiyLyqTlFRb2XD4kUSUCACACAK05VZGR2ffGr2E7mKSqQhxZnOrCHFmq+ceUeSHLtgSLABAkIAIAWACAFgBRAkU"
        data .= "QJFF4EiwJFgAgA5RIHCBKHJ84ksh0SiQF4kCiJRKARZFkPESSOECBfOBIsSgZSkYsqtIo83QpYoLE4khYUDdNxYlNj2jaIcFKSl0OqliqtKlKmuEii4424lGhopKUWWSonUbnfw2sLeEXMW07WLknN6aPNyPpCWtZQsi6rvWNgi3La+q57jENekmbQn+hlG9uHr8PxKcWMTrWFMeVqsYOk6cZ0hmXYEuWx9kIFrb8trcu+OR0acajkkfW4HFzq4OMb7JW9hhsaVpC6S7TpB0alizrt/VSnt37b8tu+NYW1HNjq96DhB8ePkaCPGOlHzqsbZSXVfRbTryxs3uoHsH9Ecsl6ex7FGX6FNmuT00qdm3JlX2lbDuHZHVFaVY8qpN1JuQk1MuTbvXOqJOkDfwFomKsJzdSV2RxdEI3PD876fTG3VG6kjSvzH6g++OOpHTKx7uGqd5RTMi3tGbOlGboWLpymAMTYL7PKxPrJ8j+aB3YfGTpbS3RttIrMjVmiuSf1W+ug7FPmIk9ijWp1leLMgmIR0I5zxQzXVYClJVJ3eqiL+Qbc/ORGkOJ8/2nlbARj1kvgzgsaHwZ1Hg3qKKPn7Sau4Lty7L5cPclTZQT8FXjHER10Wj6XslNU88pzfJP4W/E9fYxzVnnqgiUwvNFtlhy6nwP2ZQ/wBX8scVLDJRvM/WMRj5OdqT2Xv/ANjcMB5gSGLGBLPgMTqE3cZvssdqk+HhzHzjmrUXTd1wPRwmLhiFZ7M2ROwjA7kO5QAogBw8IAUQLEVQqEpSpF2ozzoQyygqWo9gH54mMXJ2RE5xpwcpcEcVxZi2p4sqa5ybeWGQo+jy+r1W0/p7zHq06cacbI+axGIniJtvhyRBScQVqiB1NJqb0uHk6XA2q1x+Y+PMRMoRnxRWnVqUr6Ha5VKlLUVrUSSbkk7mJKcRk/jWZwRpxGxNKE00QJcFX11WtpP7W3PwiJRjONnwM62L+hR71PfkdYyizsw9mbRyt5xuTqUsi87JrcsBb7aCeaPmOR7z5tWhKm9uB7uV5tQzCl0kuK/FeHwMdjHigy3wxOuUmnvvVKYQnd2TSFMJVfkV33/egjxiYYacuOyMMT2iy/DzcItyfhw9vyua1IZ64rxAlc9ScQNhvXu0iURZvwspJPxMdaw1Hoc1PN62IWqnPbyX4o2SezLpmLctK7QcQuty027Q5prWo6UPamVJ2vyO/L4dwwlh5QqJx3VzsrY2GJy+rTqbNxkvB7M+aHuj2j+dy1RKm7Ra1J1hhRDkpNNvIKTYgoUFDy5RElqi0aUajpVYzXJp+w+1GGOMip5TUcU3EFWl6jLqZHoLU2tSnWtvVIKbqKPA+4iPiK+R0cZPVBaXztwf+5/T0sZSox9ORxriM4qK1m3SVStQrUwqWQ4XHmy31TLaAL2QkHn4nfa1zePXy/K6OB3it/a/aeTmGZQq0Wk9ufkeeaHma2/UnJertBthxw9Q6P7mOwK/T+o9U+Rw+aqVVqorJ8PDzMNjjFSsQT3o0os+iMGzYH2z2q/R/TA4sfi/pFTTH7K/NzBwOAIEjGJlmZ1lhwK0LKFW7FDmIlpriVjOM725Gs5oPtCWlZYunWVqUEDla1rn83vjqwqd2zyM4ktEY8zTlKUs3UonYDeO08FtsFrW4rUtRJsBcmCViW3J3YkCAgAgAgAgAJAFybAdpgChO4ip8rdLa+tUOxHL4xjKvCPDcwniKcOG5iJ3ENQm7oSvqkH7KOfxjmnWnLwOWeIqT8CiSSbkxkYCjzjMqAgSLABeBIQAfrygBbwAXHOA"
        data .= "AECAFChAm4oUk9vxgTsOBT2EQJ2FgSLABABEgcNokkcmBYdFkSG0ALEolCxZFkOSIkDuUAKNoEgOUSgOEWRI4RJI6BYWALklX6tT5f0SVnFJaubt9kQ4p8Tenia1OOmL2JJ2uvz0p6MtsJJPrFJ2I7oRgk7lp4iVSGlopjzjRGCM7RJpDVGdE4i7aASL8lA9nx/LGM1eex6GHmlQergjDOLLjinCACok2AsI3Ssjgbu7iRKICLIsbRg2aD0iqWUPWaX3bkHl+eOasrSuetgZqVNx6GcRyjBnoIeIFjJYZqppFWbmFK/BqOl4X+ye33c/dA6MLW7mspcuZ0Nsgi4IsRzEEfSo5RxXTQRTKLJX/ZH3l2/chA/1o0hxPle1UrUqUerfut8zi0aHxh0vhTl+uzMect+xUl1X8dtP54pU+yfS9lY3zJvpF/FHo5sC8ZH6Mi3JTUzJTLc1JvqadbUC24lVik+cUaTVmXjKUHdcTrlYzApuD8Rv4QxHNImHpMIS5UZAamXFFCVEgcxYm21+UcDw8pLVE976dCnPu6nFc1wMLXM72WZgNYepgdQlXrPTBI1DwA3HmfhF4YR29JmVXM0namvaNnM8krphEhRVNzZ2u44FNp8drE+W0SsJ6W72Ilmd4ejHc12QzPxrIzSpn6YU9rVdTT6QpPkB9keVo3eHpNWsckcbiYyvquZ2Vz1qSEETmH2HFW2LTxQPgQYyeDjyZ0xzSa4xRhsX5k1nF0omnPy7UuwF6lIaJJWey5J5CNaVCFJ3XE58RjamIjpeyNcddbYaU+8sJQhJUpSuQA7Y2ONtRV2JKT0pPSwnJSZQ40RcLSrb+iIIhUhUjqi7o0iv47qjtYU7Rp1TTDXqtgWIX3qIPfEHg4nMKsq96bsl7/Exdar9Rr76H6g4kltGlKUCwHebd5gctfE1cTJOfIqtuuM3LTqk6klJ0qtcHmNuyBim1wEgQXKHXJ2gTwnZJfg42Tssdxgb0K9TD1NUf+SXEWKKriMqRMvlto30MtmwT+k+MTcvicXWxL3dl0PMCklKilQ3BtyjrPzV7CQB6uwnm3WHqFJzNVlUTZck21daXClaroG5O945Hs7H6jhM4rOhFzWrZb8HwH4lx9MYgkBTmZH0dBXd2z2rXbkOQsLxBOLzGWJp6FGy87mvwPOCBJHNTctJNh2aeCElQSCe+JUXLgVnONNXkxXJppKnW0KBcabC1IuBsb258r2MLMOcVdLilc1rLepPzTk8w8oqKnQ8VftlXv8AkEdWJikk0eVlNWU3NPrf2mIx+qaXiBappSR6gDSAq5SgXtfuvubeMbYe3d7HBmet4p6vV5EOGcEYuxmxU5nCuHpqfRRqauoVRUs3q9GlUKSlbqu5IKk3PZe/IGNZTjC13x2OWjhq+IUnTi3pWp25JczFRYxCACACAM9i3CFHwtgXDWMkY1p829X2JpyapjCvwtNLL6mkpd35rA1gWHqkRkqi1STVre86cRQp0MNSq609d7rnGztv58UaXO4qYbuiRaKz7ath/TGc8Ql9k8yeKivsmInKnPTx/sh8keyNh8I55VJT4s5Z1Jz4sgihmEAEAEZlRYEhAkBACwAQAQAQAfrzgBYAIAIgkUX74kChSud4E3Y7UYE3FCj3QJFC7dkTcJjw6kHeF0WuhQtB+0ItdE3Q4EHkbxJKFiUWQoi5YcmBA+BKD9ecALFkBUiJRKHCJLIcIEiwARIHCJRI4frvFiS5T5ibcSKXLSyn1POAMtJSSorOwsB9Y7jbvtFXFXubU6ktOhK9/iNqlKqdEqD1"
        data .= "JrVNmJObl16JiVmmVNuNq9lSVAEHwMSmmropOE6c3Gas1yexBFigsWLGdwUuW9IWgqKXdO2+yk/pH54wrXtc9DAOGtrmbOkWG0cp6yHiJLDk87RIRtOHsbolWG5GptEpQAlLyNzbxH54i56+Gx6glGotupz/AIqJ5uZq1FZZdCkCTccSQdiFKA/1Y1geF2pqKVWkl0b9v/ByiLnyp1jhHY1Yzqczb6lM03/dOJP+rFKnA+r7JxvjKkv7v4o9BNjeMj9AXAmEVLC78yYEh74kkUd8CRfCACANdqWYcnT60ZBMuXWEeq66g7hXh3gcoXPMq5lCnX0WuubKGOcXy8/LIpdImAttwBb7ib79yf0/7Yhs58wxsakFTpu6fH5GuStRnpNlxiVm1oQ8nS6hKtlDxiDzIVakItRez4kQgUAfrvAkWACAFgAEAeeKq11FUmWbfUfWn4KMda4HwdVWqyXiyvEmZ3jL6Y9JwTS3L3tJoR+KNP5o5Z/aZ9rgZasHB+CMz+vOKnWHjAkIEmq5oTTiWJSSSoaVLU4oX3JGw/KY68Kt2zxs3m1GMfWYd7Ec9MTc48h9OqZkUoUSqwFkpvbx+sPfG6pRSS6M4ZYqpKc2n9qNvh/uOwFOOSuIUJRuHG1JWjtUAL7eO0RiIp0yctqShilbmmUa+9MzFYmHpxaS6XDrCVXCT7N+23L3RpTSUEkc+KlOWIk5cfzt6jZso88caZMMYlk8J+jLYxXhqaolVZmmtQLD6CkrSQQUrSTcHlzBBvFatGFXTq5O50YDMsRl6qqla1SLg79H+KNNjU88IAOXOAMZU8RsSt2ZSzjnafsj9MYVK8Y7R4nNUxEY7R3ZgpqbmJx3rpl0qV49kckpOTuzilKU3dkcVKhABABABABGZUW0CQ8RAkOUALABABygAgAv4wAsAECQEQBREgUd8CRRtACwJCBIQAsAJAChShyUYm7JuxQ84NwqLamTqkh6ZpxPMCJ1MnWxwnfab+cTqJ1jhOtHmCInUidaJEPtObJX8YummWUkyQRcsPAgWFgSLAANokDh5RKJHCLEkstMPykw3NyzqkONLC23EndKgbgjxvDiSm4u6NpzgzixPndiRjF2MpGnIqLUi3KvzUhLFozWi9nHBqIK7G1wALAC2wjOnTjSjaJ24/MK2Y1lVqpakrNpWvbm/E1dh1DTgU4wlweyokfkIjRq/M44tJ7q5l6e7hOasiakeoWfacUU/G/5Yzl3y4O530ngp7Sjb1szMjQ6My4iblJcAjdC0uqP54ylUm1ZnbDD0ItSivezJJ2/2xkdSHpiSw9HnEkolTy5xUuc4zjnHZjErEutwlLEklKAfs3WtX542p8D5/NpyliEnyX4s1KNDyzsnCAxqqVdmbfUYl0/FSz/AKsZVOR9j2RjepWfgvxO7tDe8Zs+7NlpuU+Z1YpCa9SsAVeYk1p1NvsyDikrT3psPWHiIydSCdmzojhsRKOqMHbyME6y7LvKYmGlIcQopWhabFJBsQQeRi5lZp2G84kkX9d4AWAMHjrEKqLTBLSrmmYmLpQRzSntP5h/RBnBmGJ7ilpi92c+EQfNjhEEijaBIQAo3gSLACwACACAOAYsa6jFNSZt9SoPD+OY6o/ZR8NilpxM14v4mP5RYwO1ZQTHX4Akknm2pxB/hFH8hEc1T7Z9flUr4GPhf4mz/rvFD0Q/XeBIsCTn+YLyncRrQp8LDbaUhIGyBzt5739/hHo4dWpHzOZybxTV+BgxG555JLTD0o+mZl3ClaDdC0nkYhpNWZaEpQkpR4oYSSbkxJUI"
        data .= "AIAgnahK09vrJhy3ckczFZzjBblJ1I01dmBqdemp+7Tf4Nr2Qdz5mOKpWlPbkcNSvKpstkUIyMAgAgAgAgAgAgAjMgWACBIQAvl+SADaADygA8YAX4wAQAQACBIogBRAkUeECRYAWBIQAkAEAESAiQHlEgOUAESAgCRqbea2vqHcqLKTRZTaLTM8yvZR0nxi6mmbRqRZOLHcRc0FG8AKPCJAoiUSOG3bFiRwgBYAIsSL5RJJYkalPU9euTmVI33F9j7oiUIy4mlOrUpO8WZ2m43SbN1KXI/843+cRhKh909ClmC4VF7DOyU/JzyOsk5lKx2hJ3HmOYjBxlF2aPRhUp1FeLuWEbRBoiZMVLnKs0HutxnMp/vaG0/xAfzx0Q+yfNZk74uXhb4GvmLnAdv4Pw0mXrpLiQtbkuAm+5CQ5v8AxoyqcUfbdkdKjV6vT7r/ADO2tCMmfbI6bJcV+c0hhUYVYrcvpQwGmp30QekNoAsAFDa4G1yL+N94weHpOV7HoxzLFqloT+Zzhbi3Fl1xZUpRupSjuTGxw8S/hSmSFaxRTaNVaiJOVm59liZmzyZbUsJUvf2QSfdESbUW0aUoxnUUW7Jsy/FlX8mMC5kO4dyZZU/TpGUbl+tEyXBNPpv1j2sk7Em1xsSklIsRGdB1HTvPiUzjF4LB1tFHfb2vr+fUcnouZUymZKK40ktLVcLaTYt+Fu0fPzjY8Ohms1K1VbeHIweI6y5Xas7PEnRfS0k/ZQOX6fMxBwYmu8RWc+XLyKQgYCxAFECRRt2wAsCQgBYAIAPdAHCMwWupxtU0d82pXx3/ADx1Q+yj4rHrTjJrxMPFjkOu5FzHW4OdZJ/Yp5Y9xSk/nMc9X7R9Vk0r4Rro3+BukZnrhAApSUpK1EAAXJMCTl1beExVph9KbBbpI/CBXvJBIJ8o9WmrQSPj8RLXWk/HzK0XMQgAgBFKSkFSlAAcyTAGJqeJkN3Zp9lK7XCNh5d8c1SultE5KmJS2gYR552YcLr7hUo8yTHK227s423J3Y2IICACACACACACACAFjMgIAIEh7oAXnAB2QAQADnAB+u8ALAB4QJARAFESSLAC8+yBIo74EhACwAkAHugAiQESAiQEAJ7/AIxIFgBPOAD3QA9qYeZN0LNu7mIlSaLKUo8C0zUm1WDydPiOUaKa5msaqfEtIUlY1IUCDyIi6NVuPTFyUKIksOgQKIAIsiRREkiiJA4d8AbfkJizC2BM8cHY2xxJKmaNSMUSE7VWEo1lcu1MIW4NP2vVB9Xt5dsZ1oynSlGPFpndldejhcyo1qyvCMot+SabOydJjWMoHOJ1zGHDniemTdAxHQZSpuGiPJMuiaWXEODQnZtZ6sKUggKClquASY5MDCboWqrdPmfR9rq+DWcd7gJpwnFS9HhfdPbk9rtdeJwiUxvWWFgzBbeSD6wUixI8xyjpdCD4HzsMwxEeNmabi+pNVfEs3UWWFNJcc2bW5rKbADnYX5d0UUdOx5+Jqd9XlO1rmNiTA9ZdHZlbw249wnV5zODONeHKy3WQ3TpRutysoXmg0g6wH21ajqUobHs5R5WYVsbSmu5hqVuNm/gffdj8PlNahOWJr93PVstSjtZdUe0aJwX5DVmSRPUjHFdnGFD1X5epSq0q96WCI8iWbYyLs4pep/M/TqWWYKrG8ZtrqmvkXhwM5M8ziTEv/PJf+Yiv1viui9j+Zr9UYX70vd8hyeBfJfkcSYl/57L/AMxD64xX3V7/AJk/VGF6v2r5CjgWyXI3xLib/nsv/MQ+uMV0Xv8AmT9UYXq/"
        data .= "d8jDVTo2sgqzPLqE7jPGGtZGyahK2SO4f2NyiPrjFdI+/wCZwVuzGX16jnKc7vxX+khHRicO/wD9McZf4wlP+zQ+uMV0XsfzM/5pZZ9+ftj/AKRyejD4dj/8scY/4xlP+yw+uMX0j7H8yf5pZZ9+ftj/AKSxTui54bpudbl5vHmMmG1Kst4TkqvSO+wlrmKTznGRjdRi/b8ys+yeXRg3GU2/OK/7TZ6L0QPCVWnFNJz+xPKlPbOqZbB8j6NaOGr2jzKkr9wn5O/4nBV7P4akr93UflKD/wC0z7HQ18EstIhM9n7iOZmwr1urxNJMIt5GnrP69kcj7T5zKfo0LL/C3/3o4nkeqfo06ij5Jv8AAVfQi8OmIGETmBc0MSPMpUUPOqxCxMJKtjYFumpAIB3BvzESu1uLou1enZ/4bfGbLRyvLaDccR3iflBfFspVroO8r6NTl1BGMsVzpRb+x5KcbU4fIGQF41pdr+9np0peLtb/ADHRRy3IKtRRcqkfFuFvxNOneisyBpc2uQquJMcyz7ZHWMvzsqhab77gytxtv749KOd15x1RUWvC/wAz1odlcpqR1QqSa6pxf/aZvCPRG8K+IJNyZqmZuYcqpDmkJlJWWmUkWHNQYFj4RzYjtBmFGVowg/N2+ZyYrs1gqM0oan5zjH/sZmB0NvCHbfODM/8AxEx/NRz/AM5cz/ZQ/fOZZBh/uv8A+WP/ANZQneiT4KZQlCc9Mw1upXpW0afKJUkjnfU2OXK0axz/ADiW/cwt/ifyN4dmIT30O3/uR/8ArPlr0gWUWEsieLzGGVmBKxUJ+kU12TVJTlUQhL7iXZJh4lYQAnZTiht2AR9jltericFCpUSUne6XDi0fk3aXB/QM7rUOlud+MU+Nl16HGo7jwj2v0TvC1lVxM4Yxo3j6u12UmKHPyZZTSJphtKkPId3UHGVkm7R5ER4mbY2tg5Q0JO9+Ph6z9K7B5Rg82oV1WlJOLjwa5p9U+h65HRYcN3bjTGv+MpP/ALLHkfXOL+7H2P5n3/8AM/K/vz9sf9JwTibwH0efDimYoTWY2NcTYlZukUGj1iSIZX3PveilDNu0essXHqW3j1cFLNsZaWmMY9Wn7lff4eJ8rnS7LZPeHeTqVF+rFx283psve/A8b4mxdO4gm3Qz1kvJqcJZlC6FFKb7BSgE6yO02AvuAOUfSU6Maa8T84xONq4mT5R6fPqYiNTjCAOq594QyhYwPhPH+UtQlx6fJCXrdPbmtS2ZlDaTqUgkqQonWCNgdII53PNRnVc5Rn6j280oYBYajXwzW6tJX4NLpy5nIahVpSnI/DLuvsbTzP6I1nUjDieBUqwprcwFSrM3UlaVq0t32bSdvf3xxzqynxOCpWnU48CpGZkEAEAEAEAEAZDClHksQYnp9CqNYap8vOTrbL08+PUYSpQBWdxsAb8wPEc4iTajc1oU41a0YSlZNpX6eJUnpduUnXpVqYS8lp1SEuo5LANgoeB5xK3RSSUZNJ3IoFQgBRGZAecAGwgSFv1tAC8+2ADxgAgAgBYALwARBICAFiSRYAWBIsCRYAT9ecAEAEAHOJARIDziQEAESAvACQAQAQAeMAPafdYVdtZHh2GJTa4EqTjwOkZWt5BYmLdKzAqtco06qwEymbZMq4fMskt/vrge1GdStiY7xSf58z3MA8pr2hiHKD63Vvht+dztNP4QMnp2XRNS2I62804kKbdbnWClSTuCCGrERxvMcQnwX59Z9NDs9l0o3UpNPxXyLzPBjlCq2qr14/8AprX81EfWWI6L8+s1XZrL"
        data .= "vvS9q+Rbl+CrJkgBdRrh8TPN/wA1EfWWJ6L8+s1XZnLesvavkX5DgdySmLpcqNYSe9yoIH/VxV5niVyXsLrsxln972r5GQY4EMiVC66lU1X76on+biv1riui9houzGV/3vb/ALFyX4CcgSLqm6iq/K9VH5kRH1ti/D2Gi7L5V0l7S7L8AnD0d1PT6vOrn+RFXm2L/KNF2WyjpL2lgcBHDmwRqlqi7q5aaurb5CH1tjH09hrHspk75S9pYl+AzhrJ9eiVNQ7jVnNvhEPNcZ1XsNV2TyX7r9rPKXHplFgXJjN+m4Xy+k32ZKYw0zNuomJlTqutVMTCCbq5DShO36Y9TA4iriaTnU43t8D4btTl+Fy3MI0qCsnFPd33vJfgcRjsPmgiQe2ujv4T8jM48i5nGeaGFHp+eOIphllxFSfZAZS0zZNm1pH1is357x4uYY/FYavopSsrdEfpXZLIMrzLLHWxMLy1NcWtrLo/M9G0Dga4WsOzQqFBwXUZJ4f3WUxRPtK+KHwY86eaY6atKSfqXyPr6XZbI6MtUKbT8JzXwkdMwlg6gYM0Cj1ivOpQLJRU8TTs4m3daYdXtHFUqyqcUvUkvgj2sPhaOG+xKXrnKX+Zs2MVw/3z5xjpOxTHJrZItrt7+URpGseK53r+cNJOscmtjkVjxhpJ1jhWwOaojST3hapeManRpxFSo9VflJhAOiYln1IWm4INlAgjYke+KzowqR0zV14lZqnVjpmk10e5lhnTmRzGYtc99We/lRh9Awf7KPsRh9DwP7KP7q+RjJ/FtQqs4uo1WpPTUw6R1r8w6VrWbW3Urc7C3ujeFKFOKjFWXgdMNFOKjBJLoixRcfV7D0x6VQq3MSjukjXLvFJsfLyilTD0q0bTjdeJWpTo1o2qRTXidTw1ndl87LSkjXsxMwDNrKUzEy28y2ylRPOxdJCRfn4Xt2R4lbL8UpNwp07clu38Dw62CxKk3ClStyVm38DYKxjzLtmUDmHc5K3NTBWLtz2JAwjT2nUltw35baffHLTw+Lcv0lGKXhG/4r4nPTpYpy/SUIpeEb+66+Ikpme3RS5JPVhioEOXEwc1QkEWGw0to28xffyiZYPvLNK3h3X+7LSwqq7qNvDufm2Y+uY7lKo+JqUbpbTqv2Zc1mY46V7AC1lota3j2RtSw8oKzv6qSX4M3o0pU42bdvCkl+DMI597sy6qYmKJhJa3FFS1rxsolRJ3JJd3N+2OrVWirKU/3F8jrVavFWU5/uL5Hxo6ZSlSlO48MQTMjKyLLc7SKa+EU6f9Ja2lUNmzlzc/g+V9o+/7PylLLI3bdm+Ks+PQ/Ge2er6/nKTbuo8VZ8LcPUeWI9o+VCAPcnR55G5+Z5cI9cw5lnxFy2DKIvG82ioSCJJQfm3PQ5O5L6FhQbKSkaEgA2VcquAPEx2KwmFxqlUpa5WVnyW75dT9I7K5dmuZZDUp4bEd3DvHdJbt6Y/rJ3tbl7bmVqnQ3ZxsIW5Ss5cGzGkEgPuzDZP4ra41j2jwz405e75mk/5Pcyv6NWL89S/BmtT3RM8TEom8viLB80fZYqr4J/Hl0xus/wAE+UvYvmc8+wGdx4Sg/Jv8YowdR6MXi5kr+i4Ppk5b/i9dl03/AIRSY1jneXvjJr1M5Z9h+0MeEE/KS/Fo5rnHw55wZASTc9m7hqVo4f8A7Xacrkk66/vYlDbbylrA7SAQO20dNLMMJX/o5X9T+R4mZZPmGURUsXFQvw9KLb8km2zlFQxPMvgtySeqT7R+sf0RM8RJ7R2PnqmJlLaOxjFKUtRWtRJP"
        data .= "Mk845+Jy8RIAIAIAIAIAIAIAIAIAIAIAWMyA8IAL+MCRYAIAIAIAIABACwAQJFEAKIEgIAUd8CRfG8CRYASADeADygA8bRICJAeUSAgAiQEAJABABAB74AIAIA2zLfOzMHK18fe3WVKlNV3KdNXWwv8Ae39U+KSDGVSjTq8Uejgc0xmAf6OW3R7r/b1Ho3Kvi0wHjgN02vOii1FVh1U24OpcV+0c2A8lWO9heOCrhZw4bo+1y/tFg8XaNT0JePD1P52OtS1SvZSV7EcwY5XE+jU0XWKkfa+cVsaKRel6jcX1D4xDRqplxioKB/ZB+NFbGimXGKidvXH4wiLGimXWambbuJ/GERY1Uy5L1Mkj10/jCKtGqmeI+kxmPSc9qQvVe2EZcc//ALVNR7uVr/8AHfn+CPzPtq75rD/Av80jztHonx4RIPo50bDv0XwuU1d7ek1Wcd5c/wAKUf6kfNZnvi35I/Y+xnoZHHxcvjb8D0I1W7DdUedpPrlMeK4Lbq274jSW1jxXB/fIaSdYqa2L/XhpHeD01y4A6z5w0k94OFcP98+cRpHeDhXDzC/gYaSe8HJrluSoaSe8N9kmaVjXAcrL0ao0xiekgOtM/UWZUDeygVuqSDcm4F9/jGdWcaUNTTfkm37Fc3rVqccKpc10Tb9xQGXuIrX++XCo/wDXKn/z8c30ul92X7kvkcH06n0l+7L5GFpYdqda+gzVpGWVqWkzE1OJQwCkE/sl9JBtsQbG4tzjeclCnrs35Lf2G8q6jDVZv1b+w3uhULB0lTkS1adw1PTKSdcynGoaChc2GgINrCw5x51StiJTvDUl00X/ABOKeKryleOpL/Df8Taqfi/BdPk2pJvCWX7iWmwhK36/KuLVbtUpUvdR7ydzHHKliJSb11P3X/qOWSrybk5z9j+ZWZpuYMywKgzI5dIlHBrRMuyUolpKDyUXC2EhPiTaL95hk7N1L9Lyv7LmnfYdOzdS/m/mYnFVLxbU5ZVINUyz0EhXpNJrdKYVcdgV1iVeY7Y3o1aMHqtU8mpv8Gb0cRRhLV+k9amzAjLrEh3GJsJ/5Z07+fjq+mUvuy/cn8jp+n0/uy/dl8j5fdMbhadwvxXyKJ+cp8wudwbJzAcptTYm27dfMt2K2VqSD+D+qTcC3eI+uyKrGtgm0mrNrdNcl1sfj/bucamdKaTV4LimuclzPKMeyfGBAH0f6H6p+h8NVcaud8dTJ/zOSj5rOVfFL/D+LP2T+TyenJan/uP/ACwPVya+OWu23fHkaT71VDXczM/MtsnMPqxPmVjOTpMoAerMw567ygPqtti63FftUgmNKeHqVZaYK5xY7NsDllF1cVUUF48X5Li35HiviK6XnGNfD+GuHWiGjSpug4gqjaXJpY72mt0NeatZ8EmPYw+UwjvVd/A/Ls6/lHxNa9LLo6F96W8vUuC9d/UeOsT4qxNjWuTGJsYYgnKpUZpeqZnp+ZU664fFSiSY9aMYwjpirI/Nq+Ir4qq6taTlJ8W3dlCLGJu+QGXmEM08ejBmLa9MU8TMosyDsuUXW+CCEHUCN06j3kgDtjOpKUI3R6WV4TD43FdzVk43W1uvT4lLOPKauZN40dwnWXQ+goDslOIRpTMNEkBVuw3BBHYR2ixMwmpxujPMMDVy/EulPfmn1RqsXOEIAIAIAIAIAIAIAIAIAWMyA7YABAkUQAQAQAdsAHLnAB5wAsAAiCRYAWJJFgBYEgIEiwAkAEAEAESAiQESAgAiQEAEAJABABABAB5wAHxgAgDfsquI7MLKxbcnLzKanTE7Gm1B"
        data .= "SlISP/NqB1I93q+BjCrh4VfBnr5fneNwFop6o9H+HT4eB6Syv4oMvMyA3JMFinVFdgafPKUlSj+0VqsvwA38BHBUw1Sn4o+3y/PMFjrRT0y6P8OvxOiMYgZFh6FL/wAf9Mc7g+p7ikW2MQtf8Sl/4/6YjR4mikWFV1DqQG2GkEG+pvVf5mCjY0Ujc8mcwMG4crMxLY9o0vNyM4yEKedlUuqYUORAIJsbm9t+XdFZRb4HoYLEUac2qqun4XsQY9nsFS+JnVYAqa5inOALQlxtaS0o80DWASO4nvt2XJRdtxXdBVf0TujxB0iEz6VnTS13vbCzA/zmZj2cuVqD8/wR+Y9sXfM4f4F/mkcGCVK5CO5ySPknJLiIUqHMGJTQUos+hvAlUESvC5hltOxJnSo+Ppr/APR8I+dx6viper4I/Y+yjSyGj/1f5pHaZOdnZwH0OXdd0j1urQVWv5RxNJcT6VTLANYvf6Lmf4FX6Ii8eo1ig1kf+K5n+BV+iIvDqTrHXrHbS5n+BV+iF4dSdZC5V3GHVMvJUhaTZSVixB8otpTROsE1wWtr7IaRrFTXE/3yGknWWKdidMhPMTxl2ZgMupX1EykqbcsQdKhcXB5EXisqeqLjw8iHLUmrmaxDmqziGnfR6MGUGnnWFekU6TU25tfa5WRb9EYUsK6crucn5v8A2KU4ODvqb82YMVw/3z3x0aTbWdKyxz0enZRjLPGrTM5TXloak/8A4FTNvdYChLbQSZmXSE3F9RUSD3g7eVi8AoydeltLnvZc7v7MvgcNaglJ1YbPzt+DM6/kVh999bwquL29ayoIbwvTglN+wXqvLujnWZVUrWh+9L/6yqzCaXCPtl/oEGQtA/8AnrGXP/6MU7/91ifrKr0h+9L/AOsn6wqdI+1/6C9MZYVBNGXSpTHGPVtBgoaknKRJJZULbIIFVICezkbDsPKM1jYupqcKfneV/wD+sqsWtWpxj53f+g43Upueo9RfpNSb6uYlnVNvt6wdK0mxGxIO/dHuQ0zipR4M9NVFKN0Qiui31+zvi2ktrPA3SnzYneIKjO3vbBsuP87m4+gylWwz8/wR+SdvXfOKf/tr/NI81pRcXJj0JStsj4Wc9PAC2B2xXvGV719D0pwZ8ceF+GbLuewBiLBlRqHpddcqAmpF5saQtllvTpXa5/BXvftjzcbhJYqopp22sfbdmu1+HyTByoVableTldNc0lz8jdc4ulcrFUpv0RkXg96nvvIs5Va4lC3GiextlClJJHYpRI/aRhSyyKd6jv5HpZn/ACh1KkNGAp6W/wBaVrrySuvW2/I8q5j4ozGxZi6aqOalWqk3WkOFua+l1L65og/sele7YHsgADsAj06cKcI2gtj88xuIxuJxMp4qTc+eq9/Lfh5GBi5yBABACtuONOJdaWUqSQUqSbEEdogE2ndFqrV+u19xDtdrU3OqbTpbVNzKnCkdw1E2EQklwNKlWrVd5yb83cqRJmdF4c81cnMra9UZrOnh5kcwqdPSXUsSkzWX5F2TcBJ1trauN72N0kiwKVJ3CsqsJzXoysetlGOy/BVZPF4ZVotWs5OLT6pr5eTXPRcQTtLqVdnKhRKKmmyb8045KU9D63RLNlRKW9a/WXpFhqO5teNFdLc82rKE6spQjpTey42XS742KkSZhABABABABABACiMyAECQ90ALABABAB+vOACAFgAgA93ygSLACwJFtACwJCBIsAJAB7oAIkBABEgIkAYkB2wAkAHnABABABABABAByMAEAEAAJBuDuOVjAHQcFcTeamCZD6Ma"
        data .= "qDFSYSLNJqranC2B2BQUlVvAkgdkYzw9Obue3hO0GY4SGhNSX967t67pmeTxr5rI5UOge+Uf/nop9Ep9Wdn87Mx+7D2P/UPRxv5so5ULD/8AzV/+eiPolLxLfzuzJfqQ9j/1EieOfNxPKg4e/wCaP/z0PodLqyV2vzNfqQ9j/wBRIjjvzgRsKBh3/mkx/PxH0Ol1Zb+eOaL9SHsl/qOc5rZrYnzjxMjFWLG5VEw1KJlmm5NkoQhtKlKAAKiTutRuSecdFOCpR0xPDzLM8Tmlfva1k0rbbK278evU1qLnmm55uZD45yYp+GK1ihcjMU/F+H2avQ6hTZgususuJBU2SUpKXWyQlaLeqe0ggmkKkZtpcj0MfleJy6FKdSzjUipRad00+Xmua5GtUXFWKMNOddhzEk/T13vrkZxbRv5pIiZQjLijkpYnEYd3pTcfJtfA3/BfGNxF4InGpiUzKnp1lCwXZWpr69LwH2VKV6/vCgfGMJ4WhNbxPYwvafO8LJNVnJLlLe/t3956yyJ4wMOZ2Syac3VV0ytpRd6lTU5bXYbqaUSOsHh9YdotufNrYV0t7XR+l5N2lwebRUb6anOL/B8/j4HbZiRfksu2MYTOJ1+lTk2W5aWTNptoSVBV9+dwD4bd8c+mN7WPp3FLDqbe7ZgRiKrX2qp904P5UNEehiqjI1VSZcV1jkw2pR5qMwgk/OLWQ1kX05+2+cNJKmL9ODtX5RGknWOFd7ldsNI1jhXbndRhpGsX6cT2L+cNJOsX6eG/4SGknWb5lhxFYlwS0mh1HHeMGaMy0v0Wn4cxH6F1bqlhRV6yHE6TddwEgkqBvzv5+Ky+lXetQg5c3KN9vajnrUoVHqUVfq1f5G8UfjIpFLqkvUJnEGak62y4FqlJrMNHVugfZVolkqt32Ijgnk05waUaSvzUP/8ARhLCtppKK/6f9zruDuN2TxxIOVKh5buNtNPFpYqucctIL1WB2RMutqUmxHrAEXuL3BA8etkkqEtMqnspOXwTOOeD0Ozl/Bf4GRqfFBUp2mTMmzl5SFreYWhCZnPumLaJKSAFpE0NSe8XFxcRnDK4xmn3j/8Ahl/pIjh4pr0v4H8jmn03JX//AJcMof8A9TqX/wBtj1dEv29X/wCOf+k7NT/aS/dfyPmd0zcw1O8UVBdawVhyggYBlQZPDFdl6hLr/s2e9dTjDriQ4eRQSCAlJtZQJ+w7PvTgZXnKXpPeScXwXJpbH5r2ynbMoNyb9BcVb9aXkeSdgLAR7HE+Lbbe4QICALuGq/P4UxHT8UUsNmaps61NSwebC0FxtYWnUk8xdIuO2IaurGlGrKhWjUjxi016tyxjvGuIMx8aVTH2K5sP1KsT7s3OuBOkFxaiogD7KRewHYABERioxSRfFYmrjMROvVd5Sbb82YmLGAQAecAEAEAEAEAEAEAEAEAEAbXlZknmRnM5VhgCgelNUKmOVCsTTr6GmZSXQkkqWtZAudJskXJsbCwJFJ1Iwtfmd2Cy7F5g59xG6gnKT4JJeZqkXOEIAXntGZAdsCQ5QACAFgAgAgAgA9/zgBYAIgkURIFECRfdAC8oEhAkIAIAIAIkBEgIAIkBEgP15wAQAnhABABABABABAB+vOACACAEgAgDfcKVjJRHD/izD+JqK99+7lUkZnDNRShRR1CVFL7JINk+qtStxZVk73SL5tVO8TXDmenQqZd9V1oVI/prxcX4c17Hfx26GHyiylxznlmJTcrsuaT6ZVqq8US7al6UISElS3FqP1UJSFKJ7h2mwi05xpxcpcDDAYDE5li4"
        data .= "4bDq8pflt+CMRibDtXwhiOoYTxBKFifpc67KTrBUD1bzSyhabjY2UkjbuiU1JXRz1qVShWlSmrSi2n5rZlHnEmYc4EBAgkdnZx2Vak3pp1TLBUWWVLJSgqtqKRyF7C9udoW3J1SklFvYgK19iflF9MepfRDqIVrP2flE6YdRop9R8tOTcnMIm5N5bTrSwpp1tRSpChuCCNwQe2IcKb4stFRhJSjKzXidfoPHNnlRaFLUKaNMqSZUENzFRl3VOG/eUOJBOwubXNtyTvHO8Fh273PqqHa/NKNFU24ytzle/ua+BssjxW8VVTlG5+mZQS8ww6jUy8xh+eWhae8KDtiPKM/omFX63vR6UO0XaKpBShh00+DUJv8AEmHE/wAXXMZJo/yan/5yI+i4T7/vRf6/7Tf2b+CfzF/roOLof8CSP8mp/wDnPGH0XCff96H1/wBpv7N/BP5h/XQ8Xf8AyIo/yZn/AOch9Fwn3/eifr/tN/Zv4J/M2zLPpE+kTydceXltgZ+lpmDd9pvC8442s2tcocWpJNu21x3xyYrJ8pxtu+3t4r8DKpnPaKr9vCX/AOifzNyzH6RLpXKTN02q5kZT0516r0hmdp8zM5fImC7LODUg6gFaTvuhVlJvuBHPSyHI4RtTbS/xNfiaVcd2lwyipYS2pJq0Z8H5S4+D3OY17jE40cSVd+uVfJGVXMzK9TqmsHTbSSbW2QhSUp5dgEehTwOBpQUIy2Xjf4iOfdpoqywv8E/mVP66njBttka1/krPfzkX+iYP7/vRb+cHaf8Asv8ABP5jmuKXjGecDTGRLa1n6qU4UnyT7usiHhcH9/3ofzg7T/2X+CfzLA4kuNns4eHP8jqh/LiPo+B/ae9E/X/aj+y/wT+ZHMcUHGdJqCZrIJLRVyDmEp9N/i54xKw2CfCfvQ/nB2o/sv8ABP5kf9dZxicv6hjP+Ss9/OQ+iYP7/vQ/nD2o/sv8E/mVazxl8VOHJE1LEOUlPkJYKCTMTuHZxpAJ5DUp0DfuiyweEb2l70ZVu1HaHDw11aCiurjNL3yOKZn5o4tzexc9jLGLzaplxtLbbUu2UtMNpvZCEkkhNyTzJuokneOmFGnShpifHZnj6+a4l160lq4W5JdEa/A8sIAPCACAEgAgAgAgAgAgAgAgDL4LwFjHMSpv0bA+HpipzctT5ieelpVIUsS7DZcdWBzVpQlSiBc2B2ispRgrs3w+FxGLm4UYuTSbsuiV2/UjERYwCACACAM1h7MTG2E8N1nCOG8STMlTsQNtN1qWl16RNobKihCzz03Uq4vY33vFXGLab5HRSxeJoUZ0qcmoztqS524XMLFjnCAF7IzICBIeUALygAgAgA5f7YAIAW/jABAAIgkURIF8IEiiBIogA90CQgAgAgAiQESAiQEAESAvABACQAQAQAQAcoANoADAB+u8AEAJygAgA8YA33hq4gcV8MWbkhm5g+RlpuakmXmXJOcv1b7bjZQpJI3HMKBHakcxcRnVpxqw0s9PJ81r5Nj44qkk2rqz4NNWNNr1bqeJq5OYjrk2X52oTbkzOPrG7jriipaj4kkmLpJKyPPq1J1qkqk3dttvzZUiTMIAIEDVKUDZI+UXjFPiy8Yxa3Y3Uv2flE6YdSdFPqGtfs/KGmHUaKfUNTnsw0w6jRT6hqX7Hyhph1Gin1Nsy3zrx/letbWHJ1Dsq5crkJxKlslXtAAgpPiCL9t4znRoz4s9bLc3xeVtqjK8Xye6/C3qZvVL4sc86xNKlaLgmmzbzY1Lal6XMuKSO8pDp284yeFw6W8vej3a"
        data .= "XafOK8nGlSjJrpGT+EjKf1ynE/8A8kct/kzM/wAqK/RsN973nT9edov7P/BP5i/1y3FAP+COW/yZmf5UPo2G+97x9edo/wCz/wAE/mbMrMLjDaynGcD+VtJRTV1hNOYllUKY9IdWUKUXA3q+oCnTc73PKwJivc4TXp1e86/rHtP9D+k9wrXtbTO/Dja/AZjPjk4w8d4eoNAxBlDJLGH5RUtKTCcLzYWtn1NKVevY6QkAEW253O5LCYWLbUveilbtN2mr04Rlhvs7L0J8Paa7/XL8UQ/4Ipbb/wDxma/lRb6Nhfve9GH172j/ALP/AAT+Zn8D8cHGXl4qZOHMnqIfSwgPfSOXvpn1b20+kJXo+sb6bX2vewtz18twGItrk9ukmvg0UlnXaKfHDfwz+Zlq50inHLiKkTNDqeTmF/R5tlTT3o2VjLC9J56XG20rQfFJBHYYyhk2W05qUZSuv78n7m7ELOO0Ke2G/hqf6jVKLxQ8SFKqbc9PcP1OqTSNWqSnaHU0tOXBA1FmYQvYm4sobje4uD1zwlCUbKo14pxv7017i7zztI1/4f8Agn8zPf16OeP/ANSvCP8AivEf/wC5Rz/V1P8AtEv4P9BX677S/sP4JDJrjbzpkZdc3OcGeDmWWklTrrlOxElKEjckk1OwAEPq6H9ol/B/oIlnvaOnFylRslxeiXzON57cRGJ8+Z+TmKnhOjUGVkmtLdLoBm/R1uEm7yvSph5ZXYhP1gABsASSe3D4WFCLWtyb5u34JHzmZ5vis209/JWXJbLz57mgal+z8o6NMOp5Oin1FSTyItFZRS4FJRS4MWKlAgAgBIAPKACACACACACACALlAxFiDClWar2Fq7OU2eY1dRO0+aWy63qSUq0rQQRdJINjuCR2xDSaszSlVq0KinTk4yXNOz9qKcSZhABABABABABACxmQECQ/XeAF5f7YAP15QAbeEAEAEALvABAAIEiiAFECRRvAkUQAQJFgBIAIAIkBEgIAB4RICJAQAQAkAEAEAHwgA8oAL9sAEAEAH67wAkAHugAgA8oAOUAECAgBFEgXAiUrsRSb3Gla/Y+UX0w6mmiHUQqX7Pyhph1Gin1DU57Pyhph1I0U+oanOxPyhph1Gin1DUsfZ+UNMOo0U+pcw7iOt4Tr8niegTRl56nzKJiUfCArQ4g6kmxuDuORFu+IcINWbNaMu4qxqU5WlF3XA3TODiWzIzpr1PxPiSWpcjP01vSzOUeQDDrh23W5crVy2F9IubAXMZwoUaasmeljs3xOPrQqzajKPBxVn63x/DwJpLijzKlJVEu9J0uYUhNlPvyy9a/E6VgX8gIPD0ep6EO1OYQgovS/Fp39zS9xmZfPTPubYRMymXDbrbidSHG6PNKCh3ghdiIr3NDr70dsc8zycVKNC6f92XzMsriZ4nXcNsYQmcuA9TpaaXMMSy6LOaUOKABOzgvsPdc25m8fR8Pe+r3o2efdonTUHQ2W/wBmXzKQz1z97Mn5f/Es9/Ow7ih973op9d59/Z/4J/M3+n8f/FRTpFmns8MWXTiWGktpcmMo2XHFBIAupSkkqVtuSSSdzHBLKMHKTfez/wDkl8yjzjPn/Ufwz+ZbR0inFOhICuFDK9RHNSsnmbn4CKvJsG/66p/8kvmPrjPv2H8M/mY3F/HhxR4woL+Hn+GfANPbmE6VzFIysRLTCdwfUdQNaDtzSQeyNKWVYSjUU1Vm7dZtr2N2J+uM+T/oP4Z/M05viAz6Q2ltWR8kohIBWqj1G525mz4F/dHX9Go3+2/d8i3112g/YfwS"
        data .= "+ZV/q4cQ4/4Lk/4jm/5cX7ih973ofXfaD+z/AME/malmPnfmTiunOYRxJT2KckOAzLDEu604q24SsLUTbkbWHZF4UaUXdM8jM86x+MpPD1kob7pJp+Tu2aLqX2J+UaaYdT5/RT6hqWfs/KGmHUaKfUNS/Zhph1Gin1FBv2GKNWM5RSezFiCoQAkAEAEAEAEAEAEAEAEAEAEAEAEAEAEAEALGZAQJF84AN+6ACADsgAgAgAgBYABeIJFESSKIAUQJFgSLACQAQAQAe6JARICADnEgIkCefzgBYATzgA93ygAgA7OcAHu+UAEAEAHvgA84AT3QAQAQAQAQAQICAGlSuxHxEXUY23ZdQhbdia3PZ+UTph1J0U+ohUv2flDTDqRop9Q1L9n5Q0w6jRT6hqX2p+UNMOo0U+oal+zDTDqNFPqJqXb6vZDTDqNFPqLrX7Pyhph1Gin1E1L9n5Q0w6jRT6mw4KzRxhgMqbo00lcuokqk5lJU1fvABBB8iL9sVlTpy4s9LA5liMv2pyuuj3X58jZWOJHMaaeTLy1DpjjizZCESrqlKPgA5vFe5pdT1I9o8dOWmMYt+T+Zkv6sWef/ACdJ/wAUTP8ALiO6o9Tq+t87/Y/wy+Yf1Ys9B/wcp/xPM/y4d1R6/AfW+d/sf4ZfMP6sWev/ACcJ/wATzP8ALh3VHqPrfO/2P8MvmL/Viz1H/Bwn30eZ/lw7qj1H1vnf7H+GXzD+rHnt/wAnCf8AE81/Lh3NHqPrfO/2P8MvmV6nnznHR2BMVfBctKNqVpS7MU2YQNVuQKl2J2JgqNHqZ1c9zajG9SmorxjJfFnMpyenKhNuz044px55wrdcVzUom5JjTTBcz5aempNzlK7e7H0qqTdHqctV5NDRelZhDzQeYS6gqSoKGpCwUrFwLpIIPIiDhBq1yIaKc1JPdb8n7mVytaiSRz8InTDqV0U+oal+z8oaYdRop9QClX+rDTDqNFPqL+vKM7WZk1ZiwIEgAgAgAgAgAgAgAgAgAgAgAgAgAgAgAgBfIxmQECQEALbw+UAEAHjABABACwAfrzgBREEhEki++AFECRYAWBIkAH684AIAIkBziQESAgA98SAgAgBIAIAPGADxgAMAEAHlAGRwfh9vFmK6bhd2uyNLTUZ5qWNRqbxblpXWoJ6x1QBKUJvdSrGwBMRJ6Vc2w9JV68abko6mld8Ffm/DqMxPh6ewjiSfwtVHJdczTpxyWfXKvpdaUpCiklC03C0ki4UNiCCIJ3VyK1KVCtKnLjFtbbrbo+aKFvD5RJkHvgAgAgAgA8oEDVqI2Ai0UnxLRinxYmpfan5RbTDqW00+oa1+z8oaYdRop9RNSz9n5Q0w6kaKfUCpfan5Q0w6jRT6hqX7PyiNMOo0U+oa1+z8onTDqNFPqGpfYn5Q0w6jRT6ia189MNMOo0U+oal+zDTDqNFPqGpfs/KGmHUaKfUNS/Z+UNMOo0U+pncO5l40wxpRT6qtbKf97zH4RFu6x5e4iKunTfM9DDZjicJtCpt0e6/PkZ7+uGxvf/vZTP4Bz+ciO6p9T0P5wYrpH3/Mz2XuOM8s1MQsYWwFgqRn52ZKgy2lpSEqKUlRGtboSDZJ2J37IiUKUVds68JmWbY6ooUKak35/G9greOuIDCdbfoddyyXKT0m7oeYdpMxdChv7ViN7gi4IsRcQUKMldMtUx+dUpuE6Nmv7svmdKa4/ekKfZEwxR3FtqTqStGB0EEd9+qjzHlGULZr+J/Mp9aZv+y/hl8zjmfHE/nNxHzdPfzWxA1NJpTa0SUvLSTc"
        data .= "u22VkFatLYF1HSkXO9kiO3DYHCYRPula/jf4niY7HVMwknVaVuS/LOfal+z8o6tMOpwaKfUfLrbD6DMtqU0FjrAg2JTfe3jEaYdSVClfdnaePXFWQuLc6ZCocONPkmMPt4Tp7ShIy/VpU8EE2UPbS2Wm1X3CkEHcGMMNCSp/pHvdn0PaaplGIzCMsDZQ0RW229vilZPxRxPUv2flHRph1PndFPqGpfdDTDqNFPqAUTzHyiHGPJkOELbMWKGQQAQAQAQAQAQAQAQAQAQAQAQAQAQAQAQAsZkB74EhAC+6AD9eUAEAEAAgBRABAkURAFESSKO+AAeECRRAkPfABABABvAB5RIDxtEgIAB4RID3xICAEgAgAgAgAgAgAgAgAgBIAWAEgAgAgAgBUoccVpbbUo2JskXNgLn5RK3CTbIypfs/KL6YdS+mHUs1OlVmivNy9YpMxKOOsIeaRMsKbUttaQpCwFAXSpJBB5EG4iEoPgy86Hdu07rnv0fBlYqX7PyidMOpTRT6ial+z8oaYdSNFPqGpfs/KGmHUaKfUNS7/V+UNMOo0U+oa190NMOo0U+oa1+z8oaYdRop9RNSz9n5Q0w6jRT6hrX7MRph1Gin1DUv2flE6YdRop9Q1L9n5Q0w6jRT6hqXyt8oaYdRop9Q1L9n5Q0w6jRT6mXwRmFj7LLELOLcuMZVagVWXv1FSotQdlX2++zjSkqHxjOpQw9aOmok142ZpSm6E1OnNxa5p2Z2KndJ5x7SDPUq4o8bP7iynMTziSPxHUj5RxTybKKkryowb8Yr5HsfX2YS3qT1vq+PuaIMUdJRxw4ww5PYUrXEljJySqUquWnGvvoniHWljStBCniClSSQQRuCYiGS5PCSlGjBNf3Y/IzrZzia1JwbSv0v8zhmtfdHpaYdTx9FPqGpd/q/KGmHUaKfUNS/Z+UNMOo0U+oal+z8oaYdRop9Q1L9n5Q0w6jRT6gVL9n5Q0w6jRT6hqX7Pyhph1Gin1BJJ2IisklwZWUUuDFipmEAEAEAEAEAEAEAEAEAEAEAEAEAEAEAKfGMyA5dsCRYAPCAAQAQAQAcucAL74AIgkUeESBRAkUQJCAFgSLACQAQARIDeACJARIDtgAiQHnAAYASACACACACADzgAPiYAOUAEAJAB2QAc4AIAOUAda4PeIDBvDpjbEWMsW4KFZencF1Gm0S7SVCWnXkpCHFBXJCgFtqI30uHmCQaVqLqxSTtuj3+z+ZYXKcRUrVYam4SjHhtJ8H+D8Gc4wJV6PQscUat4mpXptNk6rLv1CS0369hDqVON2PtJBHvjaUIuLSZ5WGdCliYTqbxTTa6pPdetHSuOTPPDefmfc1irBLeqjyEgzTqdMFkoMwhsqUXNJAIBU4oC++kJvbkMsPRVOnZvc9ftJj8NmmZurSfopKK8bX39r28Dj+pfs/KNtMOp4Oin1E1r9n5RGmHUjRT6hqWfs/KJ0w6jRT6hrX7Pyhph1Gin1DUv2YaYdRop9Q1r9mGmHUaKfUNS/Zhph1Gin1E1LPJPyhph1Gin1DWv2flDTDqNFPqGpR+z8oaYdRop9Q1L9n5Q0w6jRT6hqX7Pyhph1Gin1DUr2YaYdRop9QK190NMOo0U+oal93yhph1Gin1E1LP2flDTDqNFPqGpfs/KGmHUaKfUNS/Zhph1Gin1DUs/Zhph1Gin1DUv2flDTDqNFPqGpXsw0w6jRT6gVL7vlDTDqNFPqJqX7Pyhph1Gin1HA374o1YzlGz2YRBUIAIAIAIAz2AMCuY7maowisy8kKXQ5qpKVMf"
        data .= "3UMo1dWkdqjceQud7WispabHVhcM8S5rUlpi5b87cjAxY5QgAgAgAgAgAgAgAgBRGYAQAsAEAEAEAEAEAL2wACBIsAKIEiwAogSECQgBYASACJARICACJAeUAESA7YASACACACAD9eUAHbABAB+u0AJACwAkAEABgAgBFKI5AxaKT4kpJ8RNS+xMW0w6l9MOompzsT8oaYdSNNPqBWvtT8oaYdRop9QK1+z8oaYdRop9RNa+xPyhph1I0U+oa1+z8oaYdRop9Q1L9mGmHUaKfUNa/Z+UNMOo0U+ptr1Oy3eyUZq8pUSjFbFeLc3KrWr8LJrbJSpKeVkqTzG91G/NMZ2/SWvsdzo5e8vUlL9Ipbq/FW/D/nkajrX3fKNNMOpw6KfUNSz9n5Q0w6jRT6hqX7Pyhph1Gin1DUv2flDTDqNFPqd74scV5MU/LLBeUmUUrJvGTlUVGoTssgFQU6ymwWobqcXfUoH6tkjbkOajBuUpSZ9PnlTK44KhhcNbZam14rn4vi/UcE1L7o6dMOp8xop9Q1r9mGmHUaKfUNS7/V+ENMOo0U+ompfs/KGmHUaKfUNS/Z+UNMOo0U+oal+zDTDqNFPqGpfs/KGmHUaKfUCpfs/KGmHUaKfUNS/Zhph1Gin1DUv2YaYdRop9Q1L9mGmHUaKfUTUvsT8oaYdRop9Q1K7U/KGmHUOFPqOjPgZNWYQICACACAFSpSTdKiDa2xgBIAIAIAIAIAIAIAIAIAXnGYFgAgAgAgAgA5QAsAHPl+WADt5xBIogBREkiwAogSECRYASACACJAQARICJARICAE9/zgBYATwgAgAgAgAgA90AEAEAJygAgAgAgAO29oAaVL9mNNMepfTHqGpZ+zDTDqTph1E1L9n5Q0w6kaYdQKnPZ+UNMOo0U+oFa/Y+UNMOo0U+ompfs/KGmHUjRT6hqX7Pyhph1Gin1ArX7MNMOo0U+oanPZ+UNMOo0U+oa19iYaYdRop9RNa+75Q0w6jRT6hqX7MNMOo0U+oal9qflDTDqNFPqGpfs/KGmHUaKfUNS/Z+UNMOo0U+oFa/Z+UNMOo0U+oal9iflDTDqNFPqGpfdDTDqNFPqGpfs/KGmHUaKfUTUsfZ+UNMOo0U+oal+z8oaYdRop9Q1L9mGmHUaKfUNS/Z+UNMOo0U+oFS/Z+UNMOo0U+oal+z8oaYdRop9Q1L9mGmHUaKfUTUv2YaYdRop9Q1L7oaYdRop9RQpV90/KIcY22ZDhG2zFihkEAEAEAEAEAEAEAEAEAEAEAEAEAKvkPMxmQgPb5wJBPL3wAvYPMQAg5+4QAo5j9eyAAcveIAO0+RgBV/VMCQVyPlEMlcBYkhip/OIEriA5+4QJ/WFTz90AhU8h5QJBX5jAAeXvgAVyPlAB2+6J5APsj3RK4gTsHlDqBR2eUTzAfZHuiQIeXuMAKv6pgBF8vfACjn8YATsHmIAQc/cIAUcx+vZAAP0QAiu3y/PACq+r74ARXL3wAJ5wADn7xAAe3ygA+0PdAAn84gBIAVfIeZgVQnZ74EsIEBEMhifZHuhyIDt90TzAfZHuiOQEPL3GAFX9UxL4AFcoABz+MEBOweYiOYEHP3CC4gUcx+vZDmAH6ILiBFdvl+eJYFV9X3xAEVy98SgCecQgA5+8RPMAe3ygA+0PdAAn84gBIADyHlEIB2e+JAQAJ5jzgAgAgAgAgAgAgAgAgAgAgAgAgAgAgD/9k="
        return data
    }
    throw Error("Unknown embedded picture.")
}
