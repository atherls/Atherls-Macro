#Requires AutoHotkey v2.0
#SingleInstance Force
KeyHistory(0)

; Public links on the About page. Paste full https links between the quotes.
; Leave a social link empty to keep its "Coming soon" placeholder.
youtubeURL := ""
tiktokURL := ""
communityURL := "https://discord.gg/3GA23RjUKz"

; Webhooks saves the destination and can send the current session without a capture.
; Reports include a PNG of the visible rewards. Keep one verified PNG per mode.
; Keep Auto Retry off. Only recognized final amounts count toward totals.
; Atherls Macro   /   Anime Dimensions | 16:9 Roblox client | Auto Retry OFF
; The Dimensions page records inputs. Tests runs individual checks from buttons.
; Modes > Infinite or Dimensions selects the filler for F8. Tests can run Infinite once.
; For Dimensions choose a map, difficulty and slot, use Join and record, and move only after REC.
; Record gameplay only. Results end the recording. F9 also saves. Use Tests to replay once.
; Leave Auto Retry off for both modes. Disable Auto Play for Dimensions.
; F8 uses Retry for consecutive Dimensions and Infinite runs, then Leave to switch.
; Infinite finishes at :57 or :59. A running Speed Raid always finishes.
; Dimensions finishes the current run before switching. At :55/:57/:59,
; Leave replaces Retry at the next rewards screen. Resets apply only to Infinite.
; A Speed Raid becomes due 30 minutes after its last result. If raid preparation
; and Speed Raid overlap, keep the pending Speed Raid for after the hourly raid.
; Speed Raid tries the lowest available portrait with three hover clicks.
; If Start leaves the picker open, try the nearest unused portrait next.
; Dimensions and Speed Raids post separate, verified reward screenshots.
; Loadouts uses the three rows in the in-game Bag, even after renaming.
; Verify the scheduled loadout before PLAY. Live readiness checks still use the mode menu.
; Find the dropdown at either HUD height and verify ACTIVE before leaving.
; Current skips switching. The daily challenge follows Raid unless assigned its own row.
; A new reward day begins at midnight UTC (7 PM EST). Hourly raids still go first.
; In-battle hotkeys, Retry and Speed Raid character selection do not open the Bag.
; F8 checks for Speed Raid only between runs. An accepted Speed Raid finishes before the hourly raid.
; The next mode equips its chosen row. Restore previous is a fallback for unassigned modes.
; Leave Shift Lock off and do not move the mouse during selection.
; Start in the main lobby. F8 starts a fresh rotation.
; At :00:00 through :09:59 F8 requests a raid now. Automatic cycles skip a used hour.
; Ctrl+F8 continues a visible, active Infinite battle after a clock check.
; F2 pauses or resumes a rotation. Change between 1920x1080 and 2560x1440
; while paused, then focus the same Roblox window and press F2.
; F7 finishes Infinite early. F9 stop. Ctrl+F12 exit.
; Group Finder -> first Easy raid. The game handles the return after a raid.
; Modes > Raid rejoin cycles App / Browser / Off. Test it in the lobby before F8.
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
settingsFile := settingsDir "\Macro.ini"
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
restoreMain := true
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
dungeonNames := ["Giant","Demon","Curse","Villain","Sword","Ghoul","Fate","Gel","Devil","Pirate","Alien","Level","Death"]
dungeonList := []
for mapIndex, mapName in dungeonNames
    dungeonList.Push(mapName = "Giant" ? "Giant Dimension (Titan)" : mapName " Dimension")
dungeonName := "Death"
routeSlot := 1
routeDir := A_AppData "\AnimeDimensions\Routes"
useHard := true
friendsOnly := false
useCamera := true
filler := "Infinite"
sessionRoute := 0
speedExpected := SpLoadDeadline()
LoadFillerSettings()
dimDifficulty := DimReadDifficulty()
capturing := false
finishRoute := false
mouseLive := false
turnX := 0
turnY := 0
heldGameKeys := Map()
gameKeys := ["RButton","LButton","w","a","s","d","Space","LShift","1","2","3","4","5","q","e","r","z","x"]
OnExit(ReleaseGameKeys)
OnExit(ReleaseActivityW)
try {
    MakeDashboard()
} catch as startupErr {
    MsgBox "Could not open the control panel. Line " startupErr.Line "`n" startupErr.Message, "Atherls Macro"
    ExitApp()
}

#HotIf !running
^F10::EditDiscord()
#HotIf

#HotIf WinActive("ahk_exe RobloxPlayerBeta.exe")
F4::DungeonTask("rec",false)
F8::RunLoop(true)
^F8::RunLoop(true,false,true)
#HotIf IsObject(rotation) && WinActive("ahk_exe RobloxPlayerBeta.exe")
F2::ToggleRun()
F7::FinishEarly()
#HotIf running
F9::RouteStop()
#HotIf
^F12::ExitApp()

StopLoop() {
    global cancelled
    cancelled := true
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
    ToolTip "Atherls Macro  |  " msg, 12, 55
}

Guard() {
    if cancelled
        throw Error("Run stopped.")
    if IsObject(rotation) && (holdRun || rescan)
        throw Error("Rechecking the current run.")
    if !gameWindow || !WinActive("ahk_id " gameWindow)
        throw Error("Roblox lost focus. Stopped.")
    WinGetClientPos(,, &w, &h, "ahk_id " gameWindow)
    if w != Round(scale * 576) || h != Round(scale * 324)
        throw Error("Roblox window size changed. Stopped.")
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

; Alternatives use | and simultaneous checks use +. Only named UI states can match.
MenuState(spec, y) {
    if spec = ""
        return ""
    for choice in StrSplit(spec, "|") {
        ok := true
        for marker in StrSplit(choice, "+") {
            switch marker {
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

PointerReady(tx, ty, tolerance := 2) {
    Guard()
    MouseGetPos &mx, &my
    return Abs(mx-tx) <= tolerance && Abs(my-ty) <= tolerance
        && !GetKeyState("LButton","P") && !GetKeyState("RButton","P") && !GetKeyState("MButton","P")
}

; Generate a fresh hover on every click, even when the last burst ended here.
RefreshHover(tx, ty, step) {
    if !PointerReady(tx,ty,Px(2))
        return false
    offset := Round(scale*1.5) * (Mod(step,2) ? 1 : -1)
    side := tx+offset
    MouseMove side, ty, 0
    WaitMs(45)
    if !PointerReady(side,ty)
        return false
    MouseMove tx, ty, 0
    WaitMs(65)
    return PointerReady(tx,ty)
}

; One attempt is a burst. Leave the cursor where it is when a burst ends.
ClickBurst(label, x, y, source, target, attempt) {
    Guard()
    tx := Px(x), ty := Px(y)
    autoButton := source = "@Auto"
    finderButton := target = "Easy|Finder"
    launchButton := source = "Easy" || source = "Party"
    ; A double press can close PLAY, refresh a list or switch Auto back off.
    singlePress := autoButton || source = "Play" || finderButton || launchButton || label = "Raid lobby"
        || label = "Create tab" || label = "Create Dimension party" || source = "@Map" || source = "DungeonParty"
    toggle := InStr(source,"+Public") || InStr(source,"+Private")
        || InStr(source,"+HardNo") || InStr(source,"+HardYes")
    if GetKeyState("LButton","P") || GetKeyState("RButton","P") || GetKeyState("MButton","P")
        return 0
    MouseGetPos &mx,&my
    if mx != tx || my != ty
        MouseMove tx, ty, 0
    WaitMs(120)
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
        if !ButtonReady(source,target,y) || !PointerReady(tx,ty)
            break
        Guard()
        stamp := A_Now
        if (source = "Easy" || finderButton) && !CanEnterRaid(stamp)
            return clicks
        if IsObject(rotation) {
            ; Keep these deadlines across F2 and retry recovery.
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
            WaitMs(85)
        } finally {
            Click "Left Up"
        }
        clicks += 1
        if singlePress
            break
        ; Give toggles extra time to change before deciding whether to click again.
        WaitMs(toggle ? 330 : 140)
    }
    WriteLog(label "  |  attempt " attempt "/" clickLimit "  |  clicks sent " clicks)
    return clicks
}


; Confirm the new page twice. During a teleport we instead wait for the old
; controls to disappear, then the caller verifies the lobby or battle.
MenuClick(label, x, y, source, target := "", gap := 2000) {
    limit := clickLimit
    deadline := RouteClock() + Max(12000, limit*(gap+burstSize*800+800) + 4000)
    tries := 0, sent := 0, nextTry := 0, missingSince := -1
    watchPage := source = "Play" || target = "Easy|Finder"
    stableSince := -1
    while RouteClock() < deadline {
        Guard()
        if IsObject(rotation) && LateLaunch(rotation)
            return "Battle"
        if (target = "Easy|Finder" || source = "Easy") && !CanEnterRaid(A_Now)
            return "Closed"
        reached := MenuState(target,y)
        if reached != "" {
            WaitMs(150)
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
        if MenuState(source,y) = "" {
            stableSince := -1
            if missingSince < 0
                missingSince := RouteClock()
            if target = "" && sent && RouteClock()-missingSince >= 450
                return "Closed"
            if RouteClock()-missingSince >= 5500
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
        WaitMs(140)
        if MenuState(target,y) != "" || MenuState(source,y) = ""
            continue
        count := ClickBurst(label,x,y,source,target,tries+1)
        if count {
            tries += 1
            sent += count
            stableSince := -1
            ; LaunchStep owns matchmaking immediately, even while PLAY is visible.
            if IsObject(rotation) && rotation.stage = "launch"
                return "Sent"
        }
        nextTry := RouteClock()+gap
        WaitMs(200)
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

; Test several independent color samples. Each screen has a required hit count.
Seen(name) {
    Guard()
    if name = "Rewards"
        return Seen("ResultHeader")
    if name = "DungeonSetup" && (!Seen("Tabs") || Seen("Options"))
        return false
    if name = "Tabs" && Seen("BrowserFrame")
        return true
    if name = "Finder"
        return Seen("Tabs") && (Seen("FinderTitle") || Seen("Easy"))
    if name = "Easy" && !(Seen("Tabs") && Seen("RowEdges") && (Seen("FinderTitle") || Seen("RaidArt")))
        return false
    row := patterns[name]
    need := row[1]
    tol := row[2]
    loop row.Length - 2 {
        pt := row[A_Index + 2]
        got := PixelGetColor(Px(pt[1]), Px(pt[2]))
        goal := pt[3]
        if Abs((got >> 16) - (goal >> 16)) <= tol
            && Abs(((got >> 8) & 255) - ((goal >> 8) & 255)) <= tol
            && Abs((got & 255) - (goal & 255)) <= tol {
            need -= 1
            if need = 0
                return true
        }
        if need > row.Length - 2 - A_Index
            return false
    }
    return false
}

Expect(names, timeout := 12000) {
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
    throw Error("Could not recognize " names ".")
}

ToggleRun() {
    global holdRun, rescan
    if !IsObject(rotation) || cancelled
        return
    if rotation.stage != "rejoin" && !WinActive("ahk_id " gameWindow)
        return
    if holdRun && !ApplyInterval(false)
        return
    holdRun := !holdRun
    if !holdRun && WinGetMinMax("ahk_id " desk.Hwnd) != -1
        desk.Minimize()
    rescan := true
    Status(holdRun ? "Paused  |  Open the panel to resume or stop." : "Resuming  |  checking time and game")
    KeyWait "F2"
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
AutoHUD() => Seen("Battle") || Seen("DungeonHUD") || Seen("RaidBadge")
LiveHUD() => Seen("CounterPanel") || Seen("On") || (Seen("Battle") && Seen("DungeonHUD"))
    || (AutoHUD() && AutoState() != "")

NewCycle(hourly, fillerFirst := false) {
    return {hourly:hourly, fillerFirst:fillerFirst, equipped:"", loadout:0, replay:NewReplay(), dim:0, speedOnly:false, sp:0, stage:"lobby", raid:false, dimension:false, sentAt:0,
        queueStart:0, recovery:0, joined:"", due:"", playAfter:0, finderAfter:0, autoAfter:0, data:NewReading(), finishing:false, resets:0, part:0,
        tapping:false, nextKey:0, resetAt:0, lastTry:0, armed:false, tickError:"", autoReady:false, checkAgain:false}
}

; Unwind the interrupted action before waiting. This also releases held mouse buttons.
ReadyToRun(s) {
    global rescan, holdRun, scale
    target := "ahk_id " gameWindow
    while !cancelled {
        if !WinExist(target)
            throw Error("Roblox closed. Start again from the lobby.")
        if !WinActive(target) || WinGetMinMax(target) = -1 {
            if !holdRun {
                holdRun := true
                rescan := true
                Status("Paused  |  Open the panel and click Resume.")
            }
        } else if !holdRun {
            WinGetClientPos(,, &w, &h, target)
            ; Only rebind between actions on resume, never during an input burst.
            if rescan && SupportedSize(w,h) && w != Round(scale*576) {
                Sleep 350
                if cancelled || holdRun || !WinActive(target) || WinGetMinMax(target) = -1
                    continue
                WinGetClientPos(,, &newW, &newH, target)
                if newW != w || newH != h
                    continue
                scale := w / 576
                WriteLog("Roblox resized to " w "x" h ". Rechecking the current run.")
            }
            if w = Round(scale*576) && h = Round(scale*324) {
                if rescan {
                    rescan := false
                    s.checkAgain := true
                    ; Re-read the active Bag row on resume.
                    if s.stage = "loadout" {
                        s.loadout := NewEquipJob(s.loadout.mode)
                    }
                    if s.stage = "speed" && (s.sp.phase = "restore" || s.sp.phase = "remember")
                        s.sp.bagDone := false
                    Status(FormatTime(,"HH:mm:ss") "  |  rechecking " s.stage)
                }
                return true
            }
            holdRun := true
            rescan := true
            Status("Paused  |  Set Roblox to 1920x1080 or 2560x1440, then click Resume.")
        }
        Sleep 120
    }
    return false
}

; This check runs only after a deliberate mid-Infinite request. It sends no input.
; The shared Auto icon and the enemies counter confirm combat, not the game mode.
MidCombat() {
    if !Seen("Battle") || Seen("CounterPanel") || Seen("Rewards") || LobbyVisible()
        return false
    state := AutoState()
    if state != "On" && state != "Off"
        return false
    ; Red header and a visible number on the ENEMIES LEFT diamond.
    return PixelSearch(&hx,&hy,Px(551),Px(253),Px(568),Px(260),0xFF5946,55)
        && PixelSearch(&nx,&ny,Px(554),Px(261),Px(565),Px(269),0xFF5946,55)
}

; Read the rightmost digit of the battle clock using the existing numeral templates.
; The ones digit rolls from 9 to 0 even across a minute boundary.
ClockUnits() {
    Guard()
    factor := scale / 2
    x := Round(1049*factor), y := Round(566*factor)
    w := Round(1104*factor)-x, h := Round(581*factor)-y
    pixels := CounterPixels(x,y,w,h)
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

VerifyInfinite() {
    Status("Checking Auto, enemies left and the timer")
    deadline := RouteClock()+18000
    previous := -1, candidate := -1, changes := 0, stamp := 0
    while RouteClock() < deadline {
        Guard()
        if Seen("RaidBadge") || RaidPanel()
            throw Error("Raid rewards detected. No takeover.")
        if Seen("Rewards") || LobbyVisible()
            throw Error("Use Continue Infinite while the fight is in progress.")
        if Seen("CounterPanel")
            throw Error("Wait until the timer is visible, then click Continue Infinite.")
        digit := MidCombat() ? ClockUnits() : -1
        now := RouteClock()
        if digit >= 0 && digit = candidate && digit != previous {
            if previous >= 0 && now-stamp <= 1750 && digit = Mod(previous+9,10)
                throw Error("Timer counts down. Skipping this battle.")
            if previous >= 0 && digit = Mod(previous+1,10) && now-stamp >= 380 && now-stamp <= 1750
                changes += 1
            else
                changes := 0
            previous := digit, stamp := now
            Status("Checking Infinite  |  " changes "/3 timer changes")
            if changes >= 3 && MidCombat() && !Seen("RaidBadge") && !RaidPanel()
                return
        }
        candidate := digit
        WaitMs(130)
    }
    throw Error("Could not confirm Infinite. Show Auto and the timer, then click Continue Infinite.")
}

ContinueInfinite(*) {
    if running || uiBusy
        return
    SetTimer RunLoop.Bind(true,true,true), -1
}


RunLoop(hourly, fromPanel := false, fromInfinite := false, speedOnce := false) {
    global running, cancelled, gameWindow, scale, inInfinite, finishNow, rotation, rescan, holdRun, raidHour
    global sessionRoute
    if running || uiBusy
        return
    if (!hourly || filler = "Infinite" || fromInfinite) && !ApplyInterval(false)
        return
    running := true
    cancelled := false
    holdRun := false, rescan := false, inInfinite := false, finishNow := false
    try {
        sessionRoute := 0
        if hourly && filler = "Dimensions" && !fromInfinite {
            try sessionRoute := LoadRoute(RouteFile())
            catch as err {
                SelectPage("Dimensions")
                throw Error(err.Message " Choose a saved slot or record a route first.")
            }
        }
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
                throw Error("Open the Roblox window in the lobby, then try again.")
            Sleep 400
        } else {
            gameWindow := WinActive("ahk_exe RobloxPlayerBeta.exe")
        }
        if !gameWindow
            throw Error("Focus Roblox first.")
        WinGetClientPos(,, &w, &h, "ahk_id " gameWindow)
        if !SupportedSize(w,h)
            throw Error("Use a 1920x1080 or 2560x1440 Roblox client.")
        scale := w / 576
        if hookURL = ""
            WriteLog("Saving results on this PC. Open Webhooks to set up Discord.")
        if fromInfinite {
            ; Save the intended cutoff even if verification crosses the hour.
            due := HourKey() Format("{:02}",infiniteMinute) "00"
            if !fromPanel && (!KeyWait("Ctrl","T4") || !KeyWait("F8","T4"))
                throw Error("Release the shortcut keys before starting.")
            VerifyInfinite()
            Guard()
            rotation := NewCycle(true)
            rotation.due := due
            rotation.replay.speedAt := FillerSpeedCheck(false)
            rotation.stage := "battle"
            inInfinite := true
            Status("Infinite confirmed  |  finish at :" infiniteMinute)
        } else {
            rotation := NewCycle(hourly,true)
            rotation.speedOnly := speedOnce
            ; Only a new hourly start may override a previously completed hour.
            ; Resume, error recovery and automatic cycles never clear raidHour.
            if hourly && RaidWindow(A_Now) {
                raidHour := ""
                Status("Raid entry open  |  joining now")
            } else
                Status("Checking lobby  |  Open the panel to pause or stop.")
        }
        StartActivityClock()
        SetActionArea()
        while !cancelled {
            ; A link launch can replace the old player. The usual window guard
            ; is restored only after a stable lobby or a live raid is confirmed.
            if rotation.stage = "rejoin" {
                if !WaitRaidRejoin(rotation)
                    break
                if rotation.stage = "rejoin"
                    rotation := NewCycle(hourly)
                StartActivityClock()
                continue
            }
            if !ReadyToRun(rotation)
                break
            try {
                Guard()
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
                rotation := NewCycle(hourly,rotation.raid && rotation.stage = "return")
            } catch as err {
                if cancelled
                    break
                if holdRun || rescan
                    continue
                if !WinActive("ahk_id " gameWindow) {
                    holdRun := true, rescan := true
                    Status("Paused  |  Make sure Roblox is open, then click Resume.")
                    continue
                }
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
        WriteLog(err.Message)
    } finally {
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
    pages := "Party|Options|Infinite|Easy|Finder|Tabs|Modes|DimensionMenu|Play"
    page := MenuState(pages,0)
    if page = ""
        throw Error("Waiting for lobby or menu. No clicks sent.")
    WaitMs(180)
    if MenuState(pages,0) != page || LateLaunch(s)
        return
    if s.stage = "lobby" {
        if page != "Play" && page != "Modes" && page != "DimensionMenu"
            && !(s.hourly && CanEnterRaid(A_Now) && (page = "Easy" || page = "Finder" || page = "Tabs"))
            throw Error("Waiting for the main lobby. Close the current menu.")
        s.stage := "setup"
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
            if s.hourly && RaidDue() {
                s.dimension := false
                if BeginLoadout(s,"Raid")
                    return
                Status("Opening raid lobby")
                MenuClick("Raid lobby",214,247,"Modes|DimensionMenu","",3500)
                ; This is a different PLAY in the destination lobby.
                s.playAfter := 0
                WaitMs(2200)
            } else {
                if TryDaily(s)
                    return
                maps := s.hourly && filler = "Dimensions"
                if maps && !IsObject(sessionRoute) {
                    try sessionRoute := LoadRoute(RouteFile())
                    catch {
                        holdRun := true, rescan := true
                        Status("Paused  |  Click Stop run, then record a Dimension or select Infinite.")
                        return
                    }
                }
                ready := false
                if s.hourly && speedEnabled
                    ready := FillerSpeedReady()
                ; Never start a new mode if the raid window arrived while checking.
                if s.hourly && RaidDue()
                    return
                dueSpeed := maps && speedExpected && RouteClock() >= speedExpected
                if ready && (!s.fillerFirst || dueSpeed) {
                    SpStart(s)
                    return
                }
                if BeginLoadout(s,maps ? "Dimensions" : "Infinite")
                    return
                if maps {
                    DimStart(s,ready)
                    return
                }
                s.dimension := true
                s.due := HourKey() Format("{:02}",infiniteMinute) "00"
                s.replay.speedAt := s.hourly ? FillerSpeedCheck(ready) : 0
                Status("Setting up Infinite")
                ; Aim higher on the Dimensions tile, away from the lower chat area.
                MenuClick("Dimension",120,236,"Modes|DimensionMenu","Tabs")
            }
        case "Tabs", "Easy", "Finder":
            if s.dimension && page = "Tabs" {
                if s.hourly && RaidDue() {
                    MenuClick("Close browser",374,70,"Tabs","Play")
                    return
                }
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
                    if !Seen("Tabs")
                        return
                    LobbyActivity(s)
                    WaitMs(400)
                }
                ; The page may have changed while waiting. Read it again.
                return
            }
            if page = "Easy" {
                Status("Joining first Easy raid")
                MenuClick("Join Easy raid",365,137,"Easy","",3500)
            } else if page = "Finder" {
                ; The heading alone confirms the tab, never a specific row.
                s.finderAfter := RouteClock()+4000
                if runNote != "Group Finder open  |  waiting for the first Easy row"
                    Status("Group Finder open  |  waiting for the first Easy row")
                WaitMs(300)
            } else {
                Status("Opening Group Finder")
                MenuClick("Group Finder",329,72,"Tabs","Easy|Finder",4000)
            }
        case "Infinite":
            MenuClick("Infinite Mode",357,172,"Infinite","Options")
        case "Options":
            if Seen("Private")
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
    if LobbyVisible() && !Seen("Tabs") && !Seen("Modes") && !Seen("DimensionMenu")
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
        departed:false, gap:0, last:0, stable:0, samples:0, manual:false}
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
        holdRun := true, rescan := true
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
            Status("Checking Roblox after raid rejoin")
        }
        if RouteClock()-r.since >= 90000 {
            r.manual := true
            holdRun := true, rescan := true
            Status("Paused  |  Rejoin at 1080p or 1440p, then click Resume.")
            continue
        }
        hwnd := WinActive("ahk_exe RobloxPlayerBeta.exe")
        if !hwnd || r.exclude.Has(hwnd) {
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
            gameWindow := hwnd, scale := w/576
            Guard()
            if RaidPanel() || LiveHUD() {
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
            if !LobbyVisible() {
                r.samples := 0
                ; A reused HWND must lose the lobby for a sustained interval.
                ; Browser focus changes or an unchanged Finder do not qualify.
                if Seen("Tabs") || Seen("Modes") || Seen("DimensionMenu") || Seen("Rewards") || Seen("Auto")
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

; A Dimension route contains combat only. F8 owns the lobby, results and retries.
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
    ; Keep the first timestamp through Leave retries, F2 and character restore.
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

; On the first launch a cooldown started outside the macro may be unknown.
; Allow one full cooldown before leaving to check again. Replays retain
; the original deadline. A real Ready label is still required to enter.
FillerSpeedCheck(ready) {
    if !speedEnabled
        return 0
    now := RouteClock()
    if ready
        return now
    if speedExpected || speedBlock > now
        return Max(speedExpected,speedBlock)
    return now+1800000
}

; When the deadline has passed, allow for the lobby and its label to load.
; The timer can request a check, but only the live Ready label permits entry.
FillerSpeedReady() {
    global speedBlock
    if !speedEnabled || RouteClock() < speedBlock
        return false
    due := speedExpected && RouteClock() >= speedExpected
    if due
        Status("Speed Raid due  |  checking Ready to enter")
    attempts := due ? 9 : 2
    loop attempts {
        if RaidDue() || (!Seen("Modes") && !Seen("DimensionMenu"))
            return false
        if SpReady()
            return true
        if A_Index < attempts
            WaitMs(650)
    }
    if due {
        speedBlock := RouteClock()+60000
        WriteLog("Speed Raid not confirmed yet. Recheck after a completed run in at least 60s.")
    }
    return false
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
    if dailyEnabled && dailyChecked != DailyKey() && DailyDue()
        return "Daily Raid Challenge"
    if speedEnabled && s.replay.speedAt && RouteClock() >= s.replay.speedAt
        return "Speed Raid"
    ; Ctrl+F8 can attach to Infinite while the hourly selection is Dimensions.
    if s.stage != "dim" && filler = "Dimensions"
        return "Dimensions"
    return ""
}

; Retry is a vote. A second press could cancel a vote that was accepted.
; Only repeat it if the small zero in "0 Players want to retry" is still
; visible. The initial vote does not depend on the tiny caption.
NoRetryVotes() {
    top := SpPx(547), bottom := SpPx(549)
    return PixelSearch(&x,&y,SpPx(471),top,SpPx(473),bottom,0x636363,53)
        && PixelSearch(&x,&y,SpPx(475),top,SpPx(477),bottom,0x636363,53)
        && PixelSearch(&x,&y,SpPx(474),top,SpPx(474),bottom,0xEEEEEE,38)
}

; Called only after the pointer, header and button have passed the hover checks.
CommitResultClick(s, source) {
    v := s.replay
    retry := source = "Rewards+RetryButton"
    if retry && v.action = "retry" && !NoRetryVotes()
        return false
    Guard()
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
            } else
                counts.infinite += 1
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

DimStart(s, ready) {
    now := A_Now
    if CanEnterRaid(now) || Integer(SubStr(now,11,2)) >= cutoff
        return
    s.due := SubStr(now,1,10) Format("{:02}",cutoff) "00"
    s.replay := NewReplay(FillerSpeedCheck(ready))
    s.dim := {route:sessionRoute, phase:"menu", mapped:false, sent:0,
        openingRun:ready, started:false, progress:0, endAt:0}
    s.stage := "dim"
    Status("Dimensions  |  " RouteTitle() "  |  stop replaying at :" cutoff)
    if speedEnabled {
        left := s.replay.speedAt-RouteClock()
        WriteLog(left <= 0 ? "Speed Raid ready  |  finish the opening Dimension first."
            : "Speed Raid check in " RouteTime(left+999) "  |  wait for Dimension rewards.")
    }
}

DimBattle() {
    ; A loading screen can look like the dark timer diamonds. Require digits.
    return Seen("DungeonHUD") && !Seen("Rewards") && !Seen("Tabs")
        && PixelSearch(&tx,&ty,Px(529),Px(275),Px(551),Px(289),0xFFFFFF,55)
}

DimSetup(s) {
    d := s.dim
    ; Allow one opening Dimension if a fresh rotation found the tile ready.
    ; Before launching any other party, check for a newly due task.
    task := FillerNext(s)
    if task = "hourly raid" || (task = "Speed Raid" && !d.openingRun) {
        if Seen("Tabs") {
            MenuClick("Close Dimension browser",374,70,"Tabs","Play")
            return false
        }
        if LobbyVisible() || Seen("Modes") || Seen("DimensionMenu")
            return true
        WaitMs(350)
        return false
    }
    if Seen("DungeonParty") && d.mapped {
        ; Record the phase before the button press in case F2 interrupts it.
        d.sent := RouteClock(), d.phase := "loading"
        Status("Starting " dungeonName " Dimension")
        SpClick("DungeonParty",779,496)
    } else if Seen("DungeonSetup") && d.mapped {
        ConfigureDimension()
    } else if Seen("Tabs") {
        if Seen("DungeonSetup") || Seen("DungeonParty")
            throw Error("Unconfirmed map. Close the party menu to retry.")
        if MenuState("@List",0) = ""
            MenuClick("Create tab",277,72,"Tabs","@List")
        FindAndOpen(dungeonName)
    } else if Seen("Modes") || Seen("DimensionMenu") {
        d.mapped := false
        MenuClick("Dimension",120,236,"Modes|DimensionMenu","Tabs")
    } else if LobbyVisible() {
        d.mapped := false
        OpenPlayMenu()
    } else
        WaitMs(350)
    return false
}

DimNewFight(s) {
    d := s.dim
    s.data := NewReading()
    s.data.mapName := dungeonName
    d.phase := "fight", d.started := true, d.openingRun := false, d.progress := RouteProgress()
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
            PlayRoute(d.route,d.progress)
            d.phase := "waiting", d.endAt := RouteClock()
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
    if LobbyVisible() && !Seen("Tabs") && !Seen("DungeonHUD") && (d.started || RouteClock()-d.sent > 15000) {
        WaitMs(700)
        if LobbyVisible() && !Seen("Tabs") && !Seen("DungeonHUD") {
            WriteLog("Back in the lobby without confirmed Dimension results.")
            return true
        }
    }
    if d.phase = "waiting" && d.endAt && RouteClock()-d.endAt > 30000 {
        d.endAt := 0
        Status("Route ended  |  waiting for rewards. Finish manually if needed.")
    }
    WaitMs(180)
    return false
}


RunStage(s) {
    global inInfinite
    data := s.data
    switch s.stage {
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
            counts.runs += 1
            if s.raid
                counts.raids += 1
            else
                counts.infinite += 1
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
    if LobbyVisible() || Seen("Tabs") || Seen("Modes") || Seen("DimensionMenu")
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
        if !data.reported && (IsObject(data.png) || RaidPanel()) {
            Status("Capturing raid results")
            ReadFinalRaid(data)
            if IsObject(data.png)
                Report(true,data)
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
    ; Always check active indicators first. Never toggle an uncertain button.
    if Seen("On") || (Seen("AutoGlow") && AutoHUD())
        return "On"
    if Seen("CounterPanel")
        return "On"
    if !Seen("Auto")
        return ""
    ; The dark red diamond must also contain the bright AUTO lettering.
    if PixelSearch(&tx,&ty,Px(212),Px(262),Px(230),Px(265),0xFFFFFF,49)
        return "Off"
    return ""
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
        throw Error("Use a 1920x1080 or 2560x1440 Roblox client.")
    scale := w / 576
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
        if Seen("ResultHeader") || LobbyVisible()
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
                    ToolTip "Atherls Macro  |  " tip, 12, 55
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
    f := SpFrame(929,318,1036,337)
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

; Called from the main lobby only, before committing to a filler or Speed Raid.
TryDaily(s) {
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
    if RaidDue() || day != DailyKey()
        return true
    if BeginLoadout(s,"Daily Challenge")
        return true
    s.daily := {rewardDay:day,phase:"open",opened:RouteClock(),tries:0,reads:0,message:"",
        sent:0,launched:0,battle:false,result:false,left:0,offAt:0}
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
            SpClick("Modes|DimensionMenu",948,293,950)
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
            NoteResult(totals,5,[-1,-1,-1,-1,-1,-1,-1],NewDrops(),RouteClock())
            WriteLog("Daily Raid Challenge complete. Back in the lobby.")
        } else
            WriteLog("Daily Raid Challenge  |  Battle not confirmed. No second attempt today.")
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
    x := SpPx(l), y := SpPx(t), w := SpPx(r)-x, h := SpPx(b)-y
    buf := CounterPixels(x,y,w,h)
    Guard()
    return {buf:buf, x:x, y:y, w:w, h:h}
}

SpColor(f,x,y) {
    i := SpPx(x)-f.x, j := SpPx(y)-f.y
    if i < 0 || j < 0 || i >= f.w || j >= f.h
        throw Error("Sample outside the game panel.")
    return NumGet(f.buf,(j*f.w+i)*4,"UInt") & 0xFFFFFF
}

; On the mode tile, the centered gold countdown is wider than "Ready to enter".
; Reject missing, clipped, or uncertain labels. Check the live game even after restarts.
SpLabel() {
    if !Seen("Modes") && !Seen("DimensionMenu")
        return ""
    f := SpFrame(605,598,771,628)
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

SpReady() {
    if SpLabel() != "ready"
        return false
    WaitMs(240)
    return SpLabel() = "ready"
}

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
    tx := SpPx(x), ty := SpPx(y)
    MouseMove tx, ty, 0
    WaitMs(100)
    if !RefreshHover(tx,ty,step) || MenuState(source,0) = "" || !PointerReady(tx,ty)
        return false
    Guard()
    ; The :55/:57/:59 cutoff or a cooldown can pass during the hover. Check
    ; again immediately before pressing Retry, including after an F2 pause.
    if IsObject(resultRun) && !CommitResultClick(resultRun,source)
        return false
    if IsObject(launch) {
        if launch.HasOwnProp("rewardDay") && !ReserveDaily(launch)
            return false
        ; Commit the attempt only after all hover, focus and page checks pass.
        ; F2 during the click resumes the loading check instead of pressing again.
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
    best := 0, longest := 0
    for x in [1014,1013,1015,1012,1016,1011,1017] {
        streak := 0
        loop 333 {
            y := A_Index+196
            c := SpColor(f,x,y), r := c>>16, g := (c>>8)&255, b := c&255
            if r > 60 && r < 225 && Max(r,g,b)-Min(r,g,b) <= 33
                streak += 1
            else
                streak := 0
            if streak >= 9 && streak > longest {
                longest := streak
                best := {x:x, top:y-streak+1, bottom:y, len:streak}
            }
        }
        if longest >= 20
            break
    }
    return best
}

SpReadThumb() {
    if !Seen("SpPick")
        throw Error("Character selection changed.")
    return SpThumb(SpFrame(1008,194,1021,534))
}

SpWheel(x,y,direction,n) {
    Guard()
    MouseMove SpPx(x),SpPx(y),0
    WaitMs(90)
    loop n {
        if !PointerReady(SpPx(x),SpPx(y),Px(2))
            throw Error("Release the mouse and disable Shift Lock.")
        if !Seen("SpPick")
            throw Error("The character list closed.")
        Click direction
        Sleep 36
    }
    WaitMs(400)
}

SpDrag(bar,toBottom) {
    x := SpPx(bar.x), y := SpPx((bar.top+bar.bottom)//2)
    goal := toBottom ? SpPx(529) : SpPx((bar.top+bar.bottom)//2-Max(3,Round(bar.len*0.38)))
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
    MouseMove SpPx(999),SpPx(350),0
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
    bright := 0
    loop 21 {
        yy := y-55+A_Index*5
        if yy < 201 || yy > 526
            continue
        loop 21 {
            c := SpColor(f,x-55+A_Index*5,yy)
            if Max(c>>16,(c>>8)&255,c&255) >= 105 {
                bright += 1
                if bright >= 9
                    return true
            }
        }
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
    f := SpFrame(248,194,1021,536)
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
    MouseMove SpPx(1002),SpPx(350),0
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
            ; Use three short clicks, each with fresh hover motion. Recheck
            ; the selector and cursor immediately before every mouse-down.
            for step, offset in [-3,3,0] {
                if !SpClick("SpPick",again.x+offset,again.y,110,step)
                    throw Error("Speed Raid portrait click blocked.")
            }
            WaitMs(170)
            return "clicked"
        }
        if !IsObject(bar) || bar.top <= 201
            return "empty"
        old := bar
        SpDrag(old,false)
        bar := SpReadThumb()
        if IsObject(bar) && bar.top >= old.top-1 {
            SpWheel(985,368,"WheelUp",1)
            bar := SpReadThumb()
        }
        if !IsObject(bar) || bar.top >= old.top || old.top-bar.top > old.len*0.59+1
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
    for mode in presetModes {
        for n in [0,1,2,3] {
            item := controls["preset" mode n]
            active := presets[mode] = n
            try item.Opt("Background" (active ? "FF9DB0" : "303137"))
            item.SetFont("c" (active ? "2B151D" : "F2F2F5"))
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
    if DailyDue()
        return ""
    now := RouteClock()
    dueSpeed := filler = "Dimensions" && speedExpected && now >= speedExpected
    if speedEnabled && now >= speedBlock && now >= speedExpected && (!s.fillerFirst || dueSpeed)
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

SpHaveBag() => BagButton(SpFrame(575,105,755,155)) >= 0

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
    f := SpFrame(575,100,950,385)
    buttonState := BagButton(f)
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
    active := BagSelection()
    if active < 0 {
        if SpHaveBag() {
            if p.tries = 4 || p.tries = 12
                WriteLog("Loadout list open. Waiting for one clear ACTIVE label.")
            WaitMs(350)
            return
        }
        if Seen("Modes") || Seen("DimensionMenu") {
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
            WriteLog("Looking for the loadout arrow at the top of the Bag.")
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
        p.bagDone := true
        WriteLog(p.mode "  |  Loadout " active " is active.")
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
            ; recheck the same row without advancing to PLAY or pausing F8.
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
    initial := (SpRememberPreset(s) || HasLoadout("Speed Raid")) ? "remember" : "open"
    s.sp := {phase:initial, mode:"Speed Raid", target:PresetSlot("Speed Raid"), changeAfter:0, budget:0, tries:0, last:"", saved:0,
        pick:0, failed:0, tried:Map(), view:0, positioned:false, previousSend:0,
        captureUntil:0, warned:false, bagDone:false,
        sent:0, started:0, left:0, battle:false, result:false, cooldownSet:false, launched:0, autoOff:0}
    Status("Speed Raid  |  checking entry and character selection")
}

SpSkip(s,why) {
    global speedBlock
    speedBlock := RouteClock()+120000
    s.sp.phase := "cancel"
    Status("Skipping Speed Raid  |  " why)
}

SpFinish(s) {
    global speedBlock, speedExpected
    p := s.sp
    if p.battle || p.result {
        counts.runs += 1
        counts.speed += 1
        SpMarkComplete(p)
        speedBlock := Min(speedExpected,RouteClock()+90000)
        WriteLog("Speed Raid complete. Checking raid entry and " filler ".")
    }
    return true
}

SpCleanup(s) {
    if SpHaveBag() {
        SpClick("@Bag",995,134)
    } else if Seen("SpPick") || Seen("SpIntro") {
        SpClick("SpPick|SpIntro",994,140)
    } else if Seen("Modes") || Seen("DimensionMenu") {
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
    ; A slow teleport may overtake the fallback selection, including after F2.
    if (p.phase = "pick" || p.phase = "start") && p.previousSend && !Seen("SpPick") {
        p.sent := p.previousSend, p.pick := p.failed, p.phase := "loading"
    }
    if p.last != p.phase {
        p.last := p.phase, p.tries := 0, p.budget := RouteClock()
    }
    p.tries += 1
    ; The lobby made the scheduling decision. Do not preempt selection, teleport,
    ; battle, results or character switching at any clock boundary.
    setup := p.phase = "remember" || p.phase = "reopen" || p.phase = "open" || p.phase = "pick" || p.phase = "start"
    if setup && !p.sent {
        if p.tries > (p.phase = "remember" ? 24 : 12) || RouteClock()-p.budget > 90000 {
            SpSkip(s,"setup could not be confirmed")
            return false
        }
    }
    switch p.phase {
        case "cancel":
            return SpCleanup(s)
        case "remember","restore":
            restoring := p.phase = "restore"
            if restoring && (p.tries > 18 || RouteClock()-p.budget > 100000) {
                ; Avoid an unverified equip or running the rest of the rotation with a wrong main.
                SpPauseRestore(s)
                return false
            }
            SpBagStep(p,restoring)
        case "reopen":
            if Seen("Modes") || Seen("DimensionMenu") {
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
                SpClick("SpIntro",894,462)
                WaitMs(500)
            } else if Seen("Modes") || Seen("DimensionMenu") {
                if !SpReady() {
                    SpSkip(s,"the game did not confirm Ready to enter")
                    return false
                }
                SpClick("Modes|DimensionMenu",689,510)
                WaitMs(450)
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
                    if SpNeedsRestore(s,p) {
                        p.phase := "restore", p.target := p.saved, p.bagDone := false, p.changeAfter := 0
                        Status("Speed Raid  |  restoring the previous loadout")
                    } else
                        p.phase := "done"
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
            if !p.battle && !p.result {
                SpSkip(s,"teleport did not reach a confirmed battle")
                return false
            }
            return SpFinish(s)
    }
    return false
}

SpPauseRestore(s) {
    global holdRun, rescan
    s.sp.tries := 0, s.sp.budget := RouteClock()
    s.sp.bagDone := false, s.sp.changeAfter := 0
    holdRun := true, rescan := true
    Status("Paused  |  Check your loadout, close Bag and click Resume to verify.")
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
        StoreWebhook(url)
    } catch {
        WriteLog("Credential Manager could not update the webhook. Settings unchanged.")
        MsgBox "Windows could not update the saved webhook. Check Credential Manager and try again. Settings unchanged."
        return
    }
    if !(url == hookURL) {
        totals := NewTotals()
        controls["latestMode"].Text := "Waiting for a result"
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
    win := SessionWindow(totals,RouteClock())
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
    controls["delivery"].Text := msg
    WriteLog(msg)
}

KeepResult(data, raid) {
    mode := data.isSpeed ? "Speed Raid" : (data.mapName != "" ? "Dimensions" : (raid ? "Raid" : "Infinite"))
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
        pixels := CounterPixels(x, y, w, h, useWindow)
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
EncodePng(pixels, w, h) {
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
        DllCall("ole32\CLSIDFromString", "WStr","{557CF406-1A04-11D3-9A73-0000F81EF32E}",
            "Ptr",encoder, "HRESULT")
        DllCall("ole32\CreateStreamOnHGlobal", "Ptr",0, "Int",1, "Ptr*",&stream, "HRESULT")
        if DllCall("gdiplus\GdipSaveImageToStream", "Ptr",bmp, "Ptr",stream, "Ptr",encoder, "Ptr",0)
            throw Error("PNG encoding failed.")
        bytes := 0, got := 0
        ComCall(5, stream, "Int64",0, "UInt",2, "Int64*",&bytes)
        if bytes < 32 || bytes > 4194304
            throw Error("Unexpected PNG size.")
        ComCall(5, stream, "Int64",0, "UInt",0, "Ptr",0)
        png := Buffer(bytes)
        ComCall(3, stream, "Ptr",png, "UInt",bytes, "UInt*",&got)
        if got != bytes || NumGet(png,0,"UInt") != 0x474E5089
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
Multipart(payload,png,boundary,chart := 0) {
    nl := "`r`n"
    head := "--" boundary nl
        . 'Content-Disposition: form-data; name="payload_json"' nl
        . "Content-Type: application/json" nl nl payload nl
        . "--" boundary nl
        . 'Content-Disposition: form-data; name="files[0]"; filename="rewards.png"' nl
        . "Content-Type: image/png" nl nl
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

; A report session starts at launch or a change of webhook destination.
; Store a rolling hour of deltas. Lifetime totals need no screenshot history.
NewTotals() {
    return {start:RouteClock(), runs:0, modes:[0,0,0,0,0], sums:[0,0,0,0,0,0,0],
        reads:[0,0,0,0,0,0,0], misses:[0,0,0,0,0,0,0], drops:NewDrops(), history:[]}
}

NewDrops() => [0,0,0,0,0,0,0]
ModeNames() => ["Raid","Infinite","Dimensions","Speed Raid","Daily challenge"]
ItemNames() => ["Raid tokens","Snowflakes","Trait rerolls","Truth Seeking Orbs","Boss Rush Tickets","Auto-sale gold","Gems"]
ChristmasNames() => ["Shrine Maiden Accessory","Rukia Accessory","Shrine Maiden Mythic Card","Rukia Mythic Card"]
ModeNumber(data,raid) => raid ? 1 : (data.isSpeed ? 4 : (data.mapName != "" ? 3 : 2))

RunAmounts(data,id) {
    if id = 1
        return [data.tokens,data.snow,-1,-1,-1,-1,data.gems]
    if id = 2
        return [-1,-1,data.trait,data.scanned ? data.drops[2] : -1,
            data.scanned ? data.drops[3] : -1,data.saleAmount,data.gems]
    return [data.tokens,-1,-1,-1,-1,-1,data.gems]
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
    if id = 1 {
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
    if data.isSpeed && data.tokens != -1
        return "**Raid tokens**  " DeltaLabel(1,data.tokens)
    return "Verified rewards"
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
    stamp := RouteClock()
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
        currency := TileCurrency(frame,tx,ty,tw,raid,data.isSpeed)
        if currency != "" {
            value := StackValue(frame,tx,ty,tw)
            ; -1 means absent, -2 is a visible currency with unreadable digits.
            if data.%currency% < 0
                data.%currency% := value > 0 ? value : -2
            continue
        }
        ; Only Infinite and hourly Raid have the rare drops listed here.
        if data.isSpeed || data.mapName != ""
            continue
        kind := IdentifyDrop(frame,cx,cy,raid,width)
        if !kind
            continue
        if kind = 1 {
            traitSlot := slot
            value := StackValue(frame,cx,cy,width)
            if value > 0
                data.trait := value
        }
        ; A ticket/orb without a readable stack still confirms one visible drop.
        ; Cards and accessories are individual tiles, including SOLD.
        qty := (kind = 2 || kind = 3) ? StackValue(frame,cx,cy,width) : 1
        found[kind] += Max(1,qty)
    }
    data.drops := found
    data.traitSlot := traitSlot
    data.scanned := true
}

; Compare the upper icon grids before reading any quantity. The red coin
; and the orange diamond must beat each other by a clear margin.
TileCurrency(frame,cx,cy,width,raid,speed) {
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
    if gem <= 21 && Min(red,blue)-gem > 7
        return "gems"
    if raid && blue <= 29 && red-blue > 12
        return "snow"
    if (raid || speed) && red <= 29 && blue-red > 12 && gem-red > 7
        return "tokens"
    return ""
}

; Copy only the quantity band of an identified tile. Use native pixels and
; require agreement at different white levels. Never substitute a live estimate.
StackValue(frame,cx,cy,width) {
    x := Round((cx-width*0.466)*frame.unit)-frame.ox
    y := Round((cy+width*0.212)*frame.unit)-frame.oy
    w := Round(width*0.84*frame.unit), h := Round(width*0.238*frame.unit)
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
    for level in [200,181,219,232] {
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
    ids := raid ? [4,5,6,7] : [1,2,3]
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
AtGrid(x, y) => PixelGetColor(Round(x * scale * 576 / 2048), Round(y * scale * 576 / 2048))

RaidPanel() {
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
        pixels := CounterPixels(x,y,w,h)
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
        pixels := CounterPixels(x, y, w, h)
        return ParseDigits(pixels, w, h, bb[5] * s, kind)
    } catch {
        return -1
    }
}

CounterPixels(x, y, w, h, useWindow := false) {
    sourceHwnd := useWindow ? gameWindow : 0
    if !sourceHwnd {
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
        if !old || !DllCall("gdi32\BitBlt", "Ptr",mem, "Int",0, "Int",0,
            "Int",w, "Int",h, "Ptr",dc, "Int",x, "Int",y, "UInt",0x00CC0020)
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
            if gap >= expected * 0.34
                break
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
MakeDashboard() {
    global desk, controls, pageItems, selectedPage, historyLines, previewHandle
    global previewSource, detectedWindow, lastDetected, previewSize, counts, uiBusy, uiRatio
    controls := Map(), pageItems := Map(), historyLines := []
    selectedPage := "Modes"
    previewHandle := 0, previewSource := 0, detectedWindow := 0
    lastDetected := "", previewSize := "", uiBusy := false
    counts := {runs:0, raids:0, infinite:0, speed:0, dimensions:0, daily:0}
    MonitorGetWorkArea(MonitorGetPrimary(), &workL, &workT, &workR, &workB)
    uiRatio := Min(1,(workR-workL-40)/1400,(workB-workT-72)/850)
    desk := Gui("-MaximizeBox -DPIScale", "STOPPED  |  Atherls Macro  |  Control panel")
    desk.BackColor := "1A1B1F"
    desk.OnEvent("Close", (*) => ExitApp())
    desk.OnEvent("Escape", (*) => desk.Minimize())
    A_IconTip := "Atherls Macro  |  Control panel"
    darkTitle := Buffer(4,0)
    NumPut("Int",1,darkTitle)
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr",desk.Hwnd, "UInt",20, "Ptr",darkTitle, "UInt",4)
    OnExit(ClosePreview)

    Cell(13,17,4,45,"",10,"FF9DB0","FF9DB0")
    Cell(26,9,157,32,"Atherls Macro",14,"F5F5FA","1A1B1F",false,true)
    Cell(27,39,154,25,"Anime Dimensions",10,"FFADBC","1A1B1F",false,true)
    Cell(187,0,1,850,"",10,"FFFFFF","3B3C44")
    pages := ["Modes","Dimensions","Speed Raid","Loadouts","Tests","Webhooks","Preview","Guide","About"]
    icons := [0xE80F,0xE81D,0xE916,0xE77B,0xE768,0xE8BD,0xE7F4,0xE897,0xE946]
    for i, label in pages {
        pageItems[label] := []
        y := 89 + (i-1)*62
        key := "nav" label
        action := SelectPage.Bind(label)
        controls[key "Glyph"] := Act(12,y,44,52,Chr(icons[i]),action,"222328","B4B6C3",14,"Segoe MDL2 Assets")
        controls[key] := Cell(56,y,117,52,label,11,"B4B6C3","222328",false,true)
        controls[key].OnEvent("Click",action)
    }
    Cell(15,664,158,1,"",10,"FFFFFF","393A42")
    Act(12,719,161,45,"Minimize panel",(*) => desk.Minimize(),"292A30","E6E7ED",11)
    Act(12,783,161,45,"Exit macro",(*) => ExitApp(),"292A30","E6E7ED",11)

    controls["heading"] := Cell(222,8,300,59,"Modes",22,"F4F4F7","1A1B1F",false,true)
    controls["state"] := Cell(526,15,714,43,"Checking Roblox...",11,"BFC1CD","1A1B1F",false,false,"Right")
    controls["runBadge"] := Cell(1260,19,105,35,"STOPPED",10,"FFC0CC","402933",true,true)
    Cell(188,76,1212,1,"",10,"FFFFFF","393A42")
    BuildPages()
    Cell(188,564,1212,1,"",10,"FFFFFF","393A42")
    controls["session"] := Cell(222,574,575,34,"",11,"DADAE2","1A1B1F",false,true)
    controls["clock"] := Cell(805,574,557,34,"",11,"FFADBC","1A1B1F",false,true,"Right")

    Cell(222,619,132,32,"Process log",13,"F4F4F8","1A1B1F",false,true)
    Act(358,621,29,28,"?",ExplainSetting.Bind("Process log"),"402933","FFB0BF",11)
    controls["logSize"] := Cell(402,619,134,32,"",10,"ABACB8")
    Act(643,617,105,35,"Latest",LatestLog,"2B2C32","DADAE2",10)
    Act(757,617,105,35,"Copy log",CopyHistory,"2B2C32","DADAE2",10)
    Act(871,617,105,35,"Clear log",ClearHistory,"2B2C32","DADAE2",10)
    desk.SetFont("s" UiPt(11) " w400","Consolas")
    controls["history"] := desk.AddEdit(UiRect(222,664,754,164) " Multi ReadOnly VScroll +Wrap cD8D9E1 Background121317")
    DllCall("user32\SendMessageW","Ptr",controls["history"].Hwnd,"UInt",0xC5,"Ptr",2000000,"Ptr",0,"Ptr")
    Cell(1014,619,305,32,"Quick actions",13,"F4F4F7","1A1B1F",false,true)
    Act(1333,621,29,28,"?",ExplainSetting.Bind("Quick actions"),"402933","FFB0BF",11)
    controls["primary"] := Act(1014,664,348,56,"",PageAction.Bind(true),"FF9DB0","2B151D",12)
    controls["secondary"] := Act(1014,731,348,48,"",PageAction.Bind(false),"303137","F3F3F6",11)
    controls["hint"] := Cell(1014,790,348,38,"",10,"B9BBC8","1A1B1F",true)

    controls["finishInf"] := Act(1014,789,348,42,"Finish Infinite",FinishFromPanel,"402933","FFB0BF",11)
    controls["finishInf"].Visible := false
    UpdateRouteInfo()
    SelectPage("Modes")
    SyncPanel()
    WriteLog("Panel ready. AutoHotkey " A_AhkVersion " is running.")
    if hookReadFailed
        WriteLog("Open Webhooks and add your URL again to resume Discord reports.")
    else if hookURL != ""
        WriteLog("Saved webhook loaded. Reward reports enabled.")
    desk.Show("w" UiPx(1400) " h" UiPx(850) " Center")
    LatestLog()
    RefreshDesk()
    SetTimer RefreshDesk, 1000
}

UiPx(n) => Round(n*uiRatio)
UiPt(n) => Max(6,Round(n*uiRatio*96/A_ScreenDPI))
UiRect(x,y,w,h) => "x" UiPx(x) " y" UiPx(y) " w" Max(1,UiPx(x+w)-UiPx(x)) " h" Max(1,UiPx(y+h)-UiPx(y))

Cell(x,y,w,h,caption,pt:=10,fg:="DADAE2",bg:="1A1B1F",center:=false,bold:=false,align:="",face:="Segoe UI") {
    opts := UiRect(x,y,w,h) " +0x4280 Background" bg " c" fg
    opts .= center ? " Center" : " " align
    weightOpt := bold ? " w600" : " w400"
    desk.SetFont("s" UiPt(pt) weightOpt,face)
    return desk.AddText(opts,caption)
}

Act(x,y,w,h,caption,action,bg:="303137",fg:="F3F3F6",pt:=10,face:="Segoe UI") {
    item := Cell(x,y,w,h,caption,pt,fg,bg,true,true,"",face)
    item.OnEvent("Click",action)
    return item
}

OnPage(page,item) {
    pageItems[page].Push(item)
    return item
}

PgText(page,x,y,caption,heading:=false,w:=348) {
    return OnPage(page,Cell(x,y,w,31,caption,heading ? 12 : 11,heading ? "F4F4F8" : "BFC1CD","1A1B1F",false,heading))
}

PgButton(page,x,y,w,caption,action,pink:=false) {
    return OnPage(page,Act(x,y,w,46,caption,action,pink ? "FF9DB0" : "303137",pink ? "2B151D" : "F3F3F6",11))
}

; Small help buttons with examples that do not change any settings.
HelpButton(page,x,y,topic) {
    return OnPage(page,Act(x,y,29,28,"?",ExplainSetting.Bind(topic),"402933","FFB0BF",11))
}

ExplainSetting(topic,*) {
    global uiBusy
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
        case "Hourly rotation","Play between raids":
            return "Start in the main lobby. The macro joins an hourly Raid during the first ten minutes of the hour. Between raids, choose Infinite for in-game Auto or Dimensions for a recorded route.`n`nClick Start hourly loop to keep playing. Stop run ends the loop."
        case "Daily Raid Challenge":
            return "Turn this on to check the daily challenge from the lobby. It only starts when the reward looks available. The entry is saved when Start is pressed. The daily check resets at midnight UTC, usually 7 PM EST.`n`nThe challenge uses your Raid loadout unless you choose another one in Loadouts."
        case "Between raids":
            return "The minute buttons tell the macro when to prepare for the next hourly Raid. Infinite uses timed resets. Dimensions finishes the current fight and leaves on the rewards screen.`n`nEach mode remembers its own minute. A Speed Raid already in progress finishes first."
        case "Finish Infinite at":
            return "Choose :57 or :59. At 8:57 or 8:59, for example, the macro starts resetting your character to finish Infinite before the next raid.`n`nChoose :57 for more time to reset and load. Choose :59 to play longer. A slow return may put you into the raid window a little late."
        case "Stop replaying Dimensions at":
            return "Select :55, :57 or :59. After that minute, the macro finishes the current fight and chooses Leave instead of Replay. Your character is never reset here.`n`nPick an earlier minute if your route takes longer."
        case "Reset interval":
            return "Enter the number of seconds between the starts of reset attempts, then click Save. Try 30 first.`n`nThe macro sends Escape, R and Enter up to three times while waiting for results. Finish Infinite starts this early. Continue Infinite attaches to a battle already in progress."
        case "Recovery and activity":
            return "Choose how Roblox should reopen after a stuck hourly raid search. Test the link from the lobby. You can also turn on a brief movement during idle waits.`n`nKeep Roblox in front. If the panel pauses the run, click Resume."
        case "Stalled Group Finder":
            return "If a raid search stalls for 125 seconds, the macro looks for the lobby or Group Finder before trying to rejoin.`n`nClick Raid rejoin to cycle through App, Browser or Off. App opens Roblox directly. Browser uses the website and may ask permission. Test link tries your choice now. There are at most two rejoin requests per raid hour."
        case "Prevent idle disconnects":
            return "When enabled, the macro briefly presses W during eligible waits about every five minutes. This can move your character. Turn it off if that movement affects your route. It does not restore a disconnected game."
        case "Rotation":
            return "Enable Speed Raids to check for an available entry between completed runs. The 30-minute timer starts after the last result. Roblox still has to show that entry is ready.`n`nAn active Speed Raid finishes even when the hour changes."
        case "After Speed Raid":
            return "The next mode equips its own saved row. When the next mode is set to Current, Restore previous loadout tries to bring back the row you used before the Speed Raid. It also applies to single Speed Raid tests."
        case "Single run":
            return "Run one Speed Raid starts a real attempt. It picks an unused character near the bottom of the list. If the game refuses to start, it tries another character.`n`nA successful test uses a Speed Raid entry."
        case "Pick a saved loadout","Rows in Bag":
            return "Save your main and assists in the game's Bag. Loadout 1 is the top row, 2 is the middle and 3 is the bottom, even if you renamed them.`n`nPick a row beside each mode. Current skips switching. Same as Raid follows your Raid choice. Speed Raid still needs an unused character."
        case "Equip now":
            return "In the lobby, turn off Shift Lock and click Equip now. Any Bag tab can be open. The macro opens the loadout list, selects your row and checks for ACTIVE. It leaves that loadout equipped without starting a game.`n`nThe button is unavailable when there is no row to switch to."
        case "Map and party","Difficulty":
            return "Choose the same map and difficulty as your recording. Giant is Titan. Select Nightmare only when Roblox offers it.`n`nHardcore is a separate party option. Friends Only restricts who can join. Choose your Dimensions loadout before recording or playing a route."
        case "Recording slots":
            return "Each map and difficulty has three recording slots. Pick an empty slot for a new route. Turning on right-drag recording saves mouse turns while you hold the right button.`n`nImport loads a shared file. Export saves a copy to share. Open About to find the recordings folder."
        case "Share recordings":
            return "To share, choose a saved slot and click Export. Send the .adr file along with your team, starting view and camera sensitivity.`n`nTo use one, select a slot, click Import and review the map and difficulty. Use Join and replay once from the lobby to test it. Only load files you trust. Never run a script somebody sends as a recording."
        case "Record a run","Record a Dimension":
            return "Choose the map, difficulty and slot first. Turn off Auto Play, Auto Retry and Shift Lock. From the lobby, choose Join and record. If already inside, choose Record here.`n`nWait for REC. Play only the fight. Recording ends at rewards. Match your original camera when replaying."
        case "Automatic reports":
            return "During a run, the macro checks the rewards screen and saves a cropped image when it recognizes the result. If a webhook is saved, the report goes to Discord automatically. The process log shows any capture or delivery errors."
        case "Discord webhook":
            return "Optional. Click Edit webhook and paste the Discord webhook URL for the channel you want to use. A server invite is a different link. Use Send test report to check delivery.`n`nKeep the URL secret. Leave it blank for local captures only. Clearing or changing the URL starts a new report session. Exported recordings leave out your webhook and images."
        case "What gets sent":
            return "Verified runs send a cropped image and a report with session totals and a last-hour graph. The daily challenge adds a run to the next report. The graphs track raid tokens, snowflakes, trait rerolls and gems. Speed Raid tokens join the raid token total.`n`nOnly visible rewards count. Unreadable currencies stay out of totals. Rare drops appear only after a match. A recognized orb or ticket with no readable quantity counts once. Christmas accessories and mythic cards count even if sold. Test reports leave session totals unchanged."
        case "From the lobby":
            return "Pick a single run to test joining, fighting and returning. These buttons start real runs. Make sure the correct loadout and route are selected first."
        case "Already in battle":
            return "In a Raid or Infinite, use the Auto check to turn on Auto if needed. In a Dimension, Replay recording once plays the selected combat route from your current position."
        case "Setup checks":
            return "Test your webhook with a generated image, check that the rejoin link opens Roblox, or try a saved loadout from the lobby. No hourly loop is started."
        case "Start in the lobby":
            return "Use a 1920 x 1080 or 2560 x 1440 Roblox game area. Close chat and menus and turn off Auto Retry. Pick your activity in Modes, then click Start hourly loop."
        case "Manage a run","Quick actions":
            return "Start hourly loop repeats until you stop it. A one-run test ends after one activity. During play, open this panel to pause, then click Resume or Stop run.`n`nFinish Infinite starts the reset sequence early. Continue Infinite in Modes checks for a live fight."
        case "Community":
            return "Join the Discord server for updates and help. To share a route, export it from Dimensions and post just the .adr file. Never post your webhook or settings file."
        case "Creator links":
            return "These buttons open the creator's official pages when links have been added. Coming soon means there is no link yet."
        case "Control panel":
            return "The version number shows which AutoHotkey is running. Open recordings folder shows your local route files. Use Dimensions to import or export a recording."
        case "Live Roblox preview":
            return "The preview is a smaller view of the Roblox window. The macro still uses the full game window. Restore Roblox to see the preview. Preview is paused during a run."
        case "Process log":
            return "Scroll up to see earlier steps. Latest jumps to the newest line. Copy log copies the text so you can share an error. Review it for private information first. Clear log only clears the displayed history."
        default:
            return "Open Guide for setup steps. Select a page to see its actions."
    }
}


Pane(page,x,ordinal,caption) {
    OnPage(page,Cell(x,100,38,34,ordinal,11,"FFADBC","402933",true,true))
    OnPage(page,Cell(x+50,96,261,42,caption,14,"F4F4F8","1A1B1F",false,true))
    HelpButton(page,x+319,103,caption)
    OnPage(page,Cell(x,148,348,1,"",10,"FFFFFF","393A42"))
}

SocialButton(y, site, url) {
    if url = ""
        OnPage("About",Cell(618,y,348,46,site "    /    Coming soon",11,"BFC1CD","26272D",true,true))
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

BuildPages() {
    BuildDungeonPages()
    p := "Modes"
    Pane(p,222,"01","Hourly rotation")
    PgText(p,222,164,"Play between raids",true,309)
    HelpButton(p,541,165,"Play between raids")
    for i, name in ["Infinite","Dimensions"]
        controls["fill" name] := PgButton(p,222+(i-1)*179,207,169,name,ChooseFiller.Bind(name))
    controls["speedMode"] := PgButton(p,222,263,348,"",SelectPage.Bind("Speed Raid"))
    controls["raidMain"] := PgButton(p,222,319,348,"",SelectPage.Bind("Loadouts"))
    PgText(p,222,371,"Raids open at :00 and close at :10.")
    OnPage(p,Cell(222,410,348,1,"",10,"FFFFFF","393A42"))
    PgText(p,222,416,"Daily Raid Challenge",true,309)
    HelpButton(p,541,417,"Daily Raid Challenge")
    controls["dailyToggle"] := PgButton(p,222,453,348,"",ToggleDaily)
    controls["dailyHint"] := PgText(p,222,509,"")
    Pane(p,618,"02","Between raids")
    controls["fillerTitle"] := PgText(p,618,164,"",true,309)
    HelpButton(p,937,165,"Finish time")
    for i, minute in [55,57,59]
        controls["minute" minute] := PgButton(p,618+(i-1)*118,207,112,":" minute,ChooseMinute.Bind(minute))
    controls["fillerDetail"] := PgText(p,618,268,"",true,309)
    HelpButton(p,937,269,"Between raids settings")
    desk.SetFont("s" UiPt(13) " w500","Segoe UI")
    controls["gapEdit"] := OnPage(p,desk.AddEdit(UiRect(618,311,200,46) " Center Number Limit9 cF4F4F8 Background121317",resetGap//1000))
    controls["gapSave"] := PgButton(p,828,311,138,"Save",ApplyInterval.Bind(true),true)
    controls["editRoute"] := PgButton(p,618,311,348,"Map, difficulty and recorder",SelectPage.Bind("Dimensions"),true)
    controls["fillerHelp"] := PgText(p,618,373,"")
    controls["continueInf"] := PgButton(p,618,422,348,"Continue Infinite",ContinueInfinite)
    controls["dimHint"] := PgText(p,618,425,"Finish the last run, then leave.")
    controls["fillerMain"] := PgButton(p,618,482,348,"",SelectPage.Bind("Loadouts"))
    Pane(p,1014,"03","Recovery and activity")
    PgText(p,1014,164,"Stalled Group Finder",true,309)
    HelpButton(p,1333,165,"Stalled Group Finder")
    controls["raidLink"] := PgButton(p,1014,207,228,"",ToggleRaidLink)
    controls["testLink"] := PgButton(p,1252,207,110,"Test link",TestRaidLink)
    controls["raidHint"] := PgText(p,1014,268,"")
    PgText(p,1014,307,"Test link may reopen Roblox.")
    PgText(p,1014,373,"Prevent idle disconnects",true,309)
    HelpButton(p,1333,374,"Prevent idle disconnects")
    controls["afk"] := PgButton(p,1014,422,348,"",ToggleAntiAfk)
    PgText(p,1014,489,"Keep Roblox focused during play.")

    p := "Speed Raid"
    Pane(p,222,"01","Rotation")
    controls["speedToggle"] := PgButton(p,222,175,348,"",SpToggle.Bind("Enabled"))
    PgText(p,222,248,"30 minutes from Speed Raid rewards.")
    PgText(p,222,284,"Works with Infinite and Dimensions.")
    PgText(p,222,320,"An active Speed Raid always finishes.")
    controls["speedTimer"] := PgText(p,222,356,"",true)
    controls["speedCount"] := PgText(p,222,399,"",true)
    PgButton(p,222,461,348,"Back to rotation",SelectPage.Bind("Modes"))
    Pane(p,618,"02","After Speed Raid")
    PgButton(p,618,175,348,"Game loadouts",SelectPage.Bind("Loadouts"),true)
    PgText(p,618,248,"The next mode uses its saved loadout.")
    PgText(p,618,301,"When the next mode uses Current",true)
    controls["restoreToggle"] := PgButton(p,618,347,348,"",SpToggle.Bind("RestoreMain"))
    PgText(p,618,418,"Also applies to single Speed Raid tests.")
    PgText(p,618,462,"OFF leaves the loadout as it is.")
    Pane(p,1014,"03","Single run")
    PgText(p,1014,177,"Character selection",true)
    PgText(p,1014,225,"Starts with the lowest available slot.")
    PgText(p,1014,261,"If Start fails, the macro tries a nearby")
    PgText(p,1014,293,"character that it has not tried yet.")
    PgText(p,1014,399,"A test uses one available entry.",true)
    PgButton(p,1014,461,348,"Run one Speed Raid",SpTest)

    p := "Loadouts"
    Pane(p,222,"01","Pick a saved loadout")
    PgText(p,618,105,"Rows in Bag, from top to bottom",true,309)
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
    PgText(p,222,484,"Save your teams in the game first. Renamed loadouts still use their row number. Current leaves your loadout alone.",false,1140)
    PgText(p,222,518,"Equip now uses the dropdown at the top of any Bag tab and checks ACTIVE without joining a game.",false,1140)


    p := "Webhooks"
    Pane(p,222,"01","Discord webhook")
    controls["hookStatus"] := PgText(p,222,177,"",true)
    PgButton(p,222,240,348,"Edit webhook",EditDiscord,true)
    PgButton(p,222,304,348,"Send test report",TestDiscord)
    PgText(p,222,376,"The test sends your current totals")
    PgText(p,222,408,"without capturing a game screen.")
    PgText(p,222,462,"Saved by Windows on this PC.")
    PgText(p,222,494,"Keep your webhook URL private.")

    Pane(p,618,"02","Automatic reports")
    PgText(p,618,177,"Latest result",true)
    controls["latestMode"] := PgText(p,618,225,"Waiting for a result")
    controls["delivery"] := PgText(p,618,261,"No report yet")
    PgText(p,618,321,"Local backup",true)
    PgText(p,618,365,"The latest reward image for each")
    PgText(p,618,401,"mode is saved automatically.")
    PgText(p,618,473,"Check the process log for errors.")

    Pane(p,1014,"03","What gets sent")
    PgText(p,1014,177,"After each verified result",true)
    PgText(p,1014,225,"Cropped rewards and session totals")
    PgText(p,1014,261,"with a graph of the last hour.")
    PgText(p,1014,321,"How totals work",true)
    PgText(p,1014,365,"Unreadable amounts are left out.")
    PgText(p,1014,401,"Rare drops appear when found.")
    PgText(p,1014,473,"Closing the macro or changing the")
    PgText(p,1014,505,"webhook starts a new session.")


    p := "Preview"
    controls["placeholder"] := OnPage(p,Cell(222,101,784,441,"Open Roblox to see your game here",13,"A7A9B6","111216",true))
    PgText(p,1032,128,"Live Roblox preview",true,291)
    HelpButton(p,1333,129,"Live Roblox preview")
    PgText(p,1032,183,"The preview is scaled to fit this tab.",false,330)
    PgText(p,1032,219,"Clicks use the full Roblox window.",false,330)
    PgText(p,1032,283,"Supported client sizes",true,330)
    PgText(p,1032,327,"1920 x 1080 or 2560 x 1440",false,330)
    PgText(p,1032,391,"Preview stops during a run.",false,330)
    PgButton(p,1032,456,330,"Open Dimensions",SelectPage.Bind("Dimensions"))

    p := "Tests"
    controls["checks"] := []
    Pane(p,222,"01","From the lobby")
    controls["testNote"] := PgText(p,222,166,"Each button starts one real run.")
    controls["checks"].Push(PgButton(p,222,208,348,"Run Infinite once",StartFromPanel.Bind(false),true))
    PgText(p,222,263,"Use Finish Infinite to end it early.")
    controls["checks"].Push(PgButton(p,222,318,348,"Run one Speed Raid",SpTest))
    PgText(p,222,373,"Uses one available Speed Raid entry.")
    controls["checks"].Push(PgButton(p,222,428,348,"Join and replay a Dimension",DungeonTask.Bind("joinPlay",true)))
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
    PgText(p,1014,166,"Discord webhook",true)
    controls["checks"].Push(PgButton(p,1014,208,348,"Send test report",TestDiscord))
    PgText(p,1014,263,"Sends totals without a game capture.")
    controls["checks"].Push(PgButton(p,1014,318,348,"Test raid rejoin",TestRaidLink))
    PgText(p,1014,373,"Use in the lobby. Roblox may reopen.")
    PgButton(p,1014,428,348,"Open Loadouts",SelectPage.Bind("Loadouts"))
    PgText(p,1014,483,"Click Equip now to test a loadout.")

    p := "Guide"
    Pane(p,222,"01","Start in the lobby")
    PgText(p,222,168,"Open Anime Dimensions.",true)
    PgText(p,222,211,"Use 1920 x 1080 or 2560 x 1440.")
    PgText(p,222,246,"Turn off Auto Retry and close chat.")
    PgText(p,222,302,"What should run between raids?",true)
    PgText(p,222,345,"Pick a mode between raids in Modes.")
    PgText(p,222,380,"Pick a saved row in Loadouts.")
    PgText(p,222,415,"Then click Start hourly loop.")
    PgButton(p,222,475,348,"Choose a mode",SelectPage.Bind("Modes"),true)

    Pane(p,618,"02","Manage a run")
    PgText(p,618,168,"The loop repeats until you stop it.",true)
    PgText(p,618,211,"Open this panel to pause the loop.")
    PgText(p,618,246,"Click Resume or Stop run.")
    PgText(p,618,281,"Only change resolution while paused.")
    PgText(p,618,337,"Playing Infinite?",true)
    PgText(p,618,380,"Click Finish Infinite to start resets.")
    PgText(p,618,415,"Use Continue Infinite mid-fight.")
    PgButton(p,618,475,348,"Open tests",SelectPage.Bind("Tests"))

    Pane(p,1014,"03","Record a Dimension")
    PgText(p,1014,168,"Pick a map, difficulty and slot.",true)
    PgText(p,1014,211,"Turn off Auto Play and Shift Lock.")
    PgText(p,1014,246,"In the lobby, click Join and record.")
    PgText(p,1014,281,"Already inside? Click Record here.")
    PgText(p,1014,337,"Start playing when REC appears.",true)
    PgText(p,1014,380,"The recording saves at the end.")
    PgText(p,1014,415,"Use the same camera angle to replay.")
    PgButton(p,1014,475,348,"Open Dimensions",SelectPage.Bind("Dimensions"))


    p := "About"
    Pane(p,222,"01","Community")
    PgText(p,222,177,"Atherls Macro",true)
    PgText(p,222,226,"Join for updates, setup help and")
    PgText(p,222,258,"bug reports.")
    PgButton(p,222,325,348,"Join the Discord server",OpenCommunity.Bind(communityURL),true)
    PgText(p,222,392,communityURL)
    Pane(p,618,"02","Creator links")
    SocialButton(175,"YouTube",youtubeURL)
    SocialButton(239,"TikTok",tiktokURL)
    Pane(p,1014,"03","Control panel")
    PgText(p,1014,177,"AutoHotkey " A_AhkVersion,true)
    PgText(p,1014,226,"Settings and recordings stay on this PC.")
    PgButton(p,1014,325,348,"Open recordings folder",OpenRouteFolder)
    PgButton(p,1014,389,348,"Open setup guide",SelectPage.Bind("Guide"))
}

SelectPage(label, *) {
    global selectedPage
    if label != "Preview"
        ClosePreview()
    selectedPage := label
    for name, items in pageItems {
        active := name = label
        for item in items
            item.Visible := active
        for suffix in ["","Glyph"] {
            nav := controls["nav" name suffix]
            try nav.Opt("Background" (active ? "482F39" : "222328"))
            nav.SetFont("c" (active ? "FFB0BF" : "B4B6C3"))
            nav.Redraw()
        }
    }
    controls["heading"].Text := label
    SetActionArea()
    RefreshSettings()
    if label = "Preview"
        RefreshDesk()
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
    WriteLog(filler = "Dimensions" ? "Stop replaying at :" cutoff ". Finish the current run, then Leave."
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
        SetTimer RunLoop.Bind(false,true,false,true), -1
}

SpToggle(which,*) {
    global speedEnabled, restoreMain
    if running || uiBusy {
        WriteLog("Stop the run before changing Speed Raid settings.")
        return
    }
    if which = "Enabled" {
        speedEnabled := !speedEnabled
        value := speedEnabled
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

RefreshSettings() {
    for minute in [55,57,59] {
        item := controls["minute" minute]
        maps := filler = "Dimensions"
        if !maps && minute = 55 {
            item.Visible := false
            continue
        }
        x := maps ? 618+(A_Index-1)*118 : (minute = 57 ? 618 : 797)
        item.Move(UiPx(x),UiPx(207),UiPx(maps ? 112 : 169),UiPx(46))
        item.Visible := selectedPage = "Modes"
        try item.Opt("Background" (cutoff = minute ? "FF9DB0" : "303137"))
        item.SetFont("c" (cutoff = minute ? "2B151D" : "F2F2F5"))
        item.Redraw()
    }
    controls["raidLink"].Text := "Raid rejoin    /    " raidLink
    controls["raidHint"].Text := raidLink = "Off" ? "Click to select App or Browser." : "125s timeout   /   2 rejoins per hour"
    controls["afk"].Text := "Move every 5 minutes     " (antiAfk ? "ON" : "OFF")
    controls["hookStatus"].Text := hookReadFailed ? "Off  /  Could not read saved URL" : (hookURL = "" ? "Off  /  No URL saved" : "Saved for this Windows account")
    controls["dailyToggle"].Text := "Include daily challenge     " (dailyEnabled ? "ON" : "OFF")
    controls["dailyHint"].Text := DailyHint()
    controls["session"].Text := "Completed runs    " counts.runs "      /      Between raids    " filler
    ShowFiller()
    controls["speedToggle"].Text := "Include Speed Raids     " (speedEnabled ? "ON" : "OFF")
    controls["restoreToggle"].Text := "Restore previous loadout     " (restoreMain ? "ON" : "OFF")
    PaintPresets()
    controls["speedCount"].Text := "Speed Raids this session     " counts.speed
    controls["speedTimer"].Text := SpTimerText()
    controls["clock"].Text := FormatTime(,"HH:mm:ss") "    /    " (inInfinite ? "Infinite" : filler) " cutoff  :" (inInfinite ? infiniteMinute : cutoff)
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

WriteLog(msg) {
    stamp := FormatTime(,"HH:mm:ss") "." A_MSec
    line := stamp "   " StrReplace(StrReplace(msg,"`r"," "),"`n"," ")
    historyLines.Push(line)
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

PaintLog() {
    controls["history"].Value := LogText()
    controls["logSize"].Text := historyLines.Length " / 1500"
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
    if selectedPage != "Preview" || running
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
        areaW := UiPx(784), areaH := UiPx(441)
        ratio := Min(areaW/w,areaH/h)
        pw := Round(ratio*w), ph := Round(ratio*h)
        x := UiPx(222)+Floor((areaW-pw)/2), y := UiPx(101)+Floor((areaH-ph)/2)
        NumPut("UInt",29,"Int",x,"Int",y,"Int",x+pw,"Int",y+ph,prop)
        NumPut("UChar",255,prop,36)
        NumPut("Int",1,"Int",1,prop,40)
        DllCall("dwmapi\DwmUpdateThumbnailProperties","Ptr",thumb,"Ptr",prop,"HRESULT")
        previewSource := hwnd, previewSize := w "x" h
        controls["placeholder"].Visible := false
    } catch {
        ClosePreview()
        controls["placeholder"].Text := "Preview unavailable. You can still start a run."
        controls["placeholder"].Visible := selectedPage = "Preview"
    }
}

MinimizePanel() {
    global lastDetected, runNote
    ClosePreview()
    lastDetected := ""
    runNote := "Starting"
    controls["placeholder"].Text := "Roblox is running in the foreground."
    controls["placeholder"].Visible := selectedPage = "Preview"
    desk.Minimize()
    SyncPanel()
}

SyncPanel() {
    static previous := ""
    state := !running ? "STOPPED" : cancelled ? "STOPPING" : holdRun ? "PAUSED" : "RUNNING"
    if previous != state {
        previous := state
        controls["gapEdit"].Enabled := !running || holdRun
        controls["gapSave"].Enabled := !running || holdRun
        controls["testNote"].Text := running ? "Stop the current run to use Tests." : "Each button starts one real run."
        for item in controls["checks"]
            item.Enabled := !running
        badge := controls["runBadge"]
        fg := state = "RUNNING" ? "91DBB4" : state = "PAUSED" ? "FFD68E" : "FFC0CC"
        bg := state = "RUNNING" ? "22362F" : state = "PAUSED" ? "423422" : "402933"
        badge.Opt("Background" bg)
        badge.SetFont("c" fg)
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
    caption := state "  |  Atherls Macro  |  " detail
    if desk.Title != caption {
        desk.Title := caption
        A_IconTip := SubStr(caption,1,120)
    }
    if running {
        controls["state"].Text := detail
        controls["session"].Text := "Completed runs    " counts.runs "      /      Between raids    " filler
        controls["placeholder"].Text := holdRun ? "Paused. Resume to return to Roblox." : detail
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
        holdRun := true, rescan := true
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
    desk.Minimize()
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
    rescan := true, holdRun := false
    Status("Resuming  |  rechecking time and game")
}


RefreshDesk(*) {
    global detectedWindow, lastDetected
    SyncPanel()
    if selectedPage = "Speed Raid"
        controls["speedTimer"].Text := SpTimerText()
    if selectedPage = "Modes" && controls["dailyHint"].Text != DailyHint()
        controls["dailyHint"].Text := DailyHint()
    if running {
        controls["clock"].Text := FormatTime(,"HH:mm:ss") "    /    " (inInfinite ? "Infinite" : filler) " cutoff  :" (inInfinite ? infiniteMinute : cutoff)
        return
    }
    controls["clock"].Text := FormatTime(,"HH:mm:ss") "    /    " (inInfinite ? "Infinite" : filler) " cutoff  :" (inInfinite ? infiniteMinute : cutoff)
    hwnd := WinExist("ahk_exe RobloxPlayerBeta.exe")
    detectedWindow := hwnd
    note := "Roblox not detected"
    hint := "Open Roblox to see your game here"
    if hwnd {
        try {
            WinGetClientPos(,,&w,&h,"ahk_id " hwnd)
            if WinGetMinMax("ahk_id " hwnd) = -1 || w <= 0 || h <= 0 {
                note := "Roblox minimized"
                hint := "Restore Roblox to see the preview"
            } else {
                note := "Roblox  /  " w " x " h
                note .= SupportedSize(w,h) ? "  /  Ready" : "  /  Check resolution"
                hint := ""
                if selectedPage = "Preview"
                    ShowPreview(hwnd,w,h)
            }
        } catch {
            hint := "Waiting for the Roblox window"
        }
    }
    if hint != "" {
        ClosePreview()
        controls["placeholder"].Visible := selectedPage = "Preview"
        if controls["placeholder"].Text != hint
            controls["placeholder"].Text := hint
    }
    if lastDetected != note {
        lastDetected := note
        controls["state"].Text := note
        WriteLog(note)
    }
}

SupportedSize(w,h) => (w = 1920 && h = 1080) || (w = 2560 && h = 1440)

StartFromPanel(hourly, *) {
    if running || uiBusy
        return
    if !WinExist("ahk_exe RobloxPlayerBeta.exe") {
        WriteLog("Open Roblox and join the main lobby first.")
        return
    }
    RunLoop(hourly, true)
}

RestoreDesk() {
    ToolTip()
    RefreshSettings()
    desk.Restore()
    RefreshDesk()
    PaintLog()
}


LoadFillerSettings() {
    global filler, dungeonName, routeSlot, useHard, friendsOnly, useCamera, cutoff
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
        useCamera := IniRead(settingsFile,"Dimensions","RecordTurns","1") = "1"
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
        IniWrite(useCamera ? 1 : 0,settingsFile,"Dimensions","RecordTurns")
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
        try item.Opt("Background" (active ? "FF9DB0" : "303137"))
        item.SetFont("c" (active ? "2B151D" : "F2F2F5"))
        item.Redraw()
    }
    controls["fillerTitle"].Text := maps ? "Stop replaying Dimensions at" : "Finish Infinite at"
    controls["fillerDetail"].Text := maps ? RouteTitle() : "Reset interval in seconds"
    controls["fillerHelp"].Text := maps ? (FileExist(RouteFile()) ? "Recording saved for this slot." : "Record a run in Dimensions first.") : "Resets run in groups of three."
    controls["raidMain"].Text := "Raid   /   " PresetTitle("Raid")
    controls["fillerMain"].Text := filler "   /   " PresetTitle(filler)
    controls["dimMain"].Text := "Dimensions   /   " PresetTitle("Dimensions")
    DimPaintChoices()
    for key in ["gapEdit","gapSave","continueInf"]
        controls[key].Visible := !maps && selectedPage = "Modes"
    for key in ["editRoute","dimHint"]
        controls[key].Visible := maps && selectedPage = "Modes"
    controls["speedMode"].Text := "Speed Raid settings     /     " (speedEnabled ? "ON" : "OFF")
}


BuildDungeonPages() {
    p := "Dimensions"
    Pane(p,222,"01","Map and party")
    PgText(p,222,162,"Dimension",true)
    desk.SetFont("s" UiPt(12) " w500","Segoe UI")
    pick := desk.AddDropDownList("x" UiPx(222) " y" UiPx(201) " w" UiPx(348) " r13 Choose" DimIndex() " c181920",dungeonList)
    pick.OnEvent("Change",ChooseDungeon)
    controls["DimensionsPick"] := OnPage(p,pick)
    PgText(p,222,249,"Difficulty",true,309)
    HelpButton(p,541,250,"Difficulty")
    for i in [1,2,3] {
        controls["difficulty" i] := PgButton(p,222+(i-1)*118,289,112,"",ChooseDifficulty.Bind(i))
        controls["difficulty" i].Visible := false
    }
    controls["diffNote"] := PgText(p,222,342,"")
    controls["hard"] := PgButton(p,222,385,348,"",ToggleDungeon.Bind("hard"))
    controls["friends"] := PgButton(p,222,443,348,"",ToggleDungeon.Bind("friends"))
    controls["dimMain"] := PgButton(p,222,501,348,"",SelectPage.Bind("Loadouts"))

    Pane(p,618,"02","Recording slots")
    controls["routeName"] := PgText(p,618,162,"",true)
    for i in [1,2,3]
        controls["DimensionsSlot" i] := PgButton(p,618+(i-1)*118,208,112,"Slot " i,ChooseRoute.Bind(i))
    controls["DimensionsInfo"] := PgText(p,618,268,"")
    controls["camera"] := PgButton(p,618,312,348,"",ToggleDungeon.Bind("camera"))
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
    PgText(p,1014,297,"The recording saves at the end.")
    PgText(p,1014,329,"Open this panel to save early.")
    PgText(p,1014,385,"Already inside this Dimension?",true)
    PgButton(p,1014,428,169,"Record here",DungeonTask.Bind("rec",true))
    PgButton(p,1193,428,169,"Replay once",DungeonTask.Bind("play",true))
    PgText(p,1014,495,"Turn off Auto Play and Auto Retry.")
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
        btn.Text := choices[i]
        btn.Opt("Background" (active ? "FF9DB0" : "303137"))
        btn.SetFont("c" (active ? "2B151D" : "F2F2F5"))
        btn.Visible := true
        btn.Redraw()
    }
    controls["diffNote"].Text := choices.Length = 3 ? "Nightmare requires a matching button."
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
    global useHard, friendsOnly, useCamera
    if running || uiBusy
        return
    switch which {
        case "hard": useHard := !useHard
        case "friends": friendsOnly := !friendsOnly
        case "camera": useCamera := !useCamera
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
    controls["routeName"].Text := RouteTitle()
    controls["testRoute"].Text := FileExist(RouteFile()) ? RouteTitle() : "Choose a saved recording first."
    controls["DimensionsInfo"].Text := note
    controls["shareOut"].Enabled := !!FileExist(RouteFile())
    for i in [1,2,3] {
        item := controls["DimensionsSlot" i]
        try item.Opt("Background" (routeSlot = i ? "FF9DB0" : "303137"))
        item.SetFont("c" (routeSlot = i ? "2B151D" : "F2F2F5"))
        item.Redraw()
    }
    DimPaintChoices()

    controls["hard"].Text := "Hardcore    /    " (useHard ? "ON" : "OFF")
    controls["friends"].Text := "Friends Only    /    " (friendsOnly ? "ON" : "OFF")
    controls["camera"].Text := "Record right-drag turns    /    " (useCamera ? "ON" : "OFF")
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
        controls["finishInf"].Text := holdRun ? "Resume and finish Infinite" : "Finish Infinite"
}

FinishFromPanel(*) {
    global holdRun, rescan
    if !CanFinishFromPanel()
        return
    ; The control panel can gain focus just before the normal auto-pause.
    holdRun := true, rescan := true
    PanelRunAction(true)
    if CanFinishFromPanel() && !holdRun && WinActive("ahk_id " gameWindow) {
        FinishEarly()
        Status("Finishing Infinite  |  starting timed resets")
    }
}

SetActionArea() {
    ShowFinishAction()
    if running {
        controls["primary"].Text := !IsObject(rotation) ? (capturing ? "Recording" : "In progress") : (holdRun ? "Resume" : "Pause")
        controls["primary"].Enabled := IsObject(rotation) && !cancelled
        controls["secondary"].Text := capturing ? "Save recording" : (IsObject(rotation) ? "Stop run" : "Stop")
        controls["hint"].Text := holdRun ? "Resume returns you to Roblox." : "Keep Roblox in front while playing."
        return
    }
    controls["primary"].Enabled := true
    switch selectedPage {
        case "Dimensions":
            top := "Join only", bottom := "Join and replay once", hint := "Start in the main lobby."
        case "Tests":
            top := "Open Modes", bottom := "Open guide", hint := "Each test runs once."
        case "Modes":
            top := "Start hourly loop", bottom := filler = "Dimensions" ? "Run a Dimension once" : "Run Infinite once"
            hint := "The loop repeats until you stop it."
        default:
            top := "Start hourly loop", bottom := "Open tests", hint := "Start the loop in the main lobby."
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


; Local routes contain numeric game actions, durations and right-drag deltas.
; Keyboard state is sampled only in an active route, with no keyboard hook.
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
                throw Error("Invalid camera movement.")
        } else {
            if (u != 1 && u != 0) || z || down.Get(id,false) = u
                throw Error("Invalid button transition.")
            down[id] := u
        }
        events.Push([t,id,u,z])
        last := t
    }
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
            MsgBox("Saved " leaf ".`n`nShare this .adr file. Include the team, camera angle and sensitivity you used. The file contains only the map, difficulty, timing and game inputs.","Recording exported")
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




; Subscribe to relative mouse motion only for the duration of a recording.
TrackCamera(enable) {
    global mouseLive, turnX, turnY
    turnX := 0, turnY := 0
    spec := Buffer(8+A_PtrSize,0)
    NumPut("UShort",1,"UShort",2,"UInt",enable ? 0x100 : 1,"Ptr",enable ? A_ScriptHwnd : 0,spec)
    if enable {
        OnMessage(0xFF,CameraMessage)
        if !DllCall("user32\RegisterRawInputDevices","Ptr",spec,"UInt",1,"UInt",spec.Size) {
            OnMessage(0xFF,CameraMessage,0)
            throw Error("Cannot read camera motion. Turn off right-drag recording in Dimensions.")
        }
        mouseLive := true
    } else if mouseLive {
        mouseLive := false
        OnMessage(0xFF,CameraMessage,0)
        DllCall("user32\RegisterRawInputDevices","Ptr",spec,"UInt",1,"UInt",spec.Size)
    }
}

CameraMessage(wParam,lParam,*) {
    global turnX, turnY
    static header := 8+2*A_PtrSize, packet := Buffer(header+24,0)
    if !capturing || !mouseLive || finishRoute || !WinActive("ahk_id " gameWindow) || !GetKeyState("RButton","P")
        return
    size := packet.Size
    got := DllCall("user32\GetRawInputData","Ptr",lParam,"UInt",0x10000003,
        "Ptr",packet,"UInt*",&size,"UInt",header,"UInt")
    if got = packet.Size && NumGet(packet,0,"UInt") = 0 && !(NumGet(packet,header,"UShort") & 1) {
        turnX += NumGet(packet,header+12,"Int")
        turnY += NumGet(packet,header+16,"Int")
    }
}

RouteGuard() {
    Guard()
    for key in ["Escape","Enter","vkBF","LWin","RWin","Alt","Ctrl"] {
        if GetKeyState(key,"P")
            throw Error("Stopped for a menu, chat or shortcut.")
    }
}

CountdownRoute(label) {
    Expect("DungeonHUD",3500)
    loop 3 {
        Status(label " in " (4-A_Index))
        WaitMs(1000)
    }
    RouteGuard()
    if !DimBattle()
        throw Error("Dimension timer not visible.")
    for key in gameKeys
        if GetKeyState(key,"P")
            throw Error("Release game controls before starting.")
}

CaptureRoute() {
    global capturing, finishRoute, turnX, turnY
    CountdownRoute("Record " RouteTitle())
    states := [], events := []
    for key in gameKeys
        states.Push(false)
    finishRoute := false
    if useCamera
        TrackCamera(true)
    started := RouteClock(), nextHint := 0, checkAt := 0, misses := 0
    capturing := true, openedPanel := false
    try {
        SetActionArea()
        Status("REC  |  " RouteTitle())
        loop {
            RouteGuard()
            t := RouteClock()-started
            if finishRoute || t >= 1200000 || events.Length >= 149950
                break
            if t >= checkAt {
                if Seen("Rewards") {
                    WriteLog("Rewards detected. Saving combat inputs.")
                    break
                }
                misses := Seen("DungeonHUD") ? 0 : misses+1
                if misses >= 3 {
                    WriteLog("Dungeon timer hidden. Ending the recording.")
                    break
                }
                checkAt := t + 160
            }
            if t >= nextHint {
                ToolTip "REC   " RouteTitle() "   " RouteTime(t), 12, 55
                nextHint := t + 250
            }
            for id, key in gameKeys {
                pressed := GetKeyState(key,"P") ? 1 : 0
                if states[id] != pressed {
                    if pressed && id <= 2 && Seen("Rewards") {
                        finishRoute := true
                        break
                    }
                    ; Store a client-relative aim point on clicks and skills only.
                    if pressed && !states[1] && (id <= 2 || id >= 9) {
                        MouseGetPos &mx,&my
                        if mx < 0 || my < 0 || mx >= Round(576*scale) || my >= Round(324*scale)
                            throw Error("Pointer moved outside Roblox. Recording cancelled.")
                        events.Push([t,gameKeys.Length+1,Max(1,Round(mx*10/scale)),Max(1,Round(my*10/scale))])
                    }
                    states[id] := pressed
                    events.Push([t,id,pressed,0])
                }
            }
            if useCamera {
                Critical "On"
                dx := turnX, dy := turnY, turnX := 0, turnY := 0
                Critical "Off"
                if states[1] && (dx || dy)
                    events.Push([t,0,dx,dy])
            }
            Sleep 8
        }
    } catch as err {
        if cancelled || !events.Length || !WinWaitActive("ahk_id " desk.Hwnd,,1)
            throw err
        openedPanel := true
    } finally {
        capturing := false
        TrackCamera(false)
        SetActionArea()
        ToolTip()
    }
    if openedPanel {
        if cancelled || MsgBox("Save the fight so far to " RouteTitle() "? Choosing No keeps the previous recording.",
            "Finish recording", "YesNo Default2") != "Yes"
            return false
    }
    SaveRoute(events,Min(t,1200000))
    return true
}

ReleaseGameKeys(*) {
    for id, active in heldGameKeys {
        if active
            try SendEvent "{Blind}{" gameKeys[id] " up}"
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
    if !DimBattle() || Seen("Rewards")
        return
    Status("Replaying " RouteTitle())
    SetKeyDelay -1,-1
    SetMouseDelay -1
    StartActivityClock()
    started := RouteClock()-state.elapsed, checkAt := 0, misses := 0
    try {
        ; Guard throws on pause or focus loss. Only reapply recorded holds
        ; after confirming combat, never during a popup or countdown.
        for id, pressed in state.held {
            if pressed {
                RouteGuard()
                heldGameKeys[id] := true
                SendEvent "{Blind}{" gameKeys[id] " down}"
            }
        }
        loop {
            RouteGuard()
            t := RouteClock()-started
            state.elapsed := Min(t,route.duration)
            if t >= checkAt {
                if Seen("Rewards")
                    return
                misses := Seen("DungeonHUD") ? 0 : misses+1
                if misses >= 2 {
                    if Seen("Rewards") || LobbyVisible()
                        return
                    throw Error("Dimension timer hidden. Waiting for the game.")
                }
                checkAt := t+140
                ReplayActivity(route,state.index,t)
            }
            if state.index <= route.events.Length && route.events[state.index][1] <= t
                StartActivityClock()
            while state.index <= route.events.Length && route.events[state.index][1] <= t {
                e := route.events[state.index], id := e[2]
                Guard()
                if id = gameKeys.Length+1 {
                    MouseMove Min(Round(scale*576)-1,Round(e[3]*scale/10)), Min(Round(scale*324)-1,Round(e[4]*scale/10)), 0
                } else if !id {
                    DllCall("user32\mouse_event","UInt",1,"Int",e[3],"Int",e[4],"UInt",0,"UPtr",0)
                } else {
                    if id <= 2 && e[3] && Seen("Rewards")
                        return
                    if e[3]
                        heldGameKeys[id] := true
                    SendEvent "{Blind}{" gameKeys[id] (e[3] ? " down}" : " up}")
                    state.held[id] := e[3]
                    if !e[3]
                        heldGameKeys[id] := false
                }
                state.index += 1
            }
            if t >= route.duration
                break
            Sleep 5
        }
    } finally {
        ReleaseGameKeys()
        SetKeyDelay 35,45
        SetMouseDelay 25
    }
    WriteLog("Replay finished. " RouteTitle())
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
            throw Error("Use a 1920x1080 or 2560x1440 Roblox client.")
        scale := w/576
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
                if CaptureRoute() && WinActive("ahk_id " gameWindow)
                    DimTestCapture(500)
            case "joinPlay", "play":
                PlayRoute(route)
                DimTestCapture(12000)
        }
    } catch as err {
        WriteLog(err.Message)
    } finally {
        ReleaseGameKeys()
        running := false
        UpdateRouteInfo()
        if stayInGame {
            ToolTip()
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
    return NumGet(frame.buf, ((Px(y)-frame.y)*frame.w + Px(x)-frame.x)*4, "UInt") & 0xFFFFFF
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

FindMap(name) {
    Guard()
    x := Px(203), y := Px(98), w := Px(378)-x
    frame := {x:x, y:y, w:w, buf:CounterPixels(x,y,w,Px(282)-y)}
    start := 0, recognized := 0
    loop 180 {
        line := A_Index+101
        if line <= 280 && OrangeButton(MapPixel(frame,338,line)) && OrangeButton(MapPixel(frame,374,line)) {
            if !start
                start := line
        } else if start {
            center := (start+line-1)//2
            if start >= 124 && line-start >= 13 && line-start <= 18 {
                matched := MapAt(frame,center)
                if matched != "" {
                    ; A single Join listing may also contain a matching thumbnail.
                    recognized += 1
                    if (name = "" && recognized >= 2) || name = matched
                        return center
                }
            }
            start := 0
        }
    }
    return 0
}

FindAndOpen(name) {
    Status("Looking for " name " Dimension")
    MouseMove Px(320), Px(192), 0
    WaitMs(160)
    ; Reset scroll position, then move a single notch between checks.
    loop 3 {
        if !Seen("Tabs")
            throw Error("Dimension menu closed.")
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

; The difficulty buttons are all orange, including the inactive ones. Check
; both ends and the label width. A long word is Nightmare even on row 1.
DimRowKind(f,mid) {
    edges := 0
    for dy in [-5,0,5] {
        if OrangeButton(SpColor(f,470,mid+dy)) && OrangeButton(SpColor(f,587,mid+dy))
            edges += 1
    }
    if edges < 2
        return ""
    white := 0, left := 610, right := 450
    loop 23 {
        y := mid-13+A_Index
        loop 113 {
            x := 473+A_Index
            c := SpColor(f,x,y)
            if (c>>16) >= 203 && ((c>>8)&255) >= 204 && (c&255) >= 185 {
                white += 1
                left := Min(left,x), right := Max(right,x)
            }
        }
    }
    span := right-left+1
    if white < 25 || Abs((left+right)/2-530) > 9
        return ""
    if span >= 57 && span <= 112
        return "long"
    return span >= 21 && span <= 49 ? "short" : ""
}

DimRowTarget() {
    f := SpFrame(458,386,603,491)
    i := DimIndex()
    top := DimRowKind(f,404)
    if i > 8
        return top = "long" && dimDifficulty = "Nightmare" ? 404 : 0
    if top != "short"
        return 0
    second := DimRowKind(f,441)
    if dimDifficulty = "Easy"
        return 404
    if dimDifficulty = "Hard"
        return i <= 4 && second = "short" ? 441 : 0
    if second = "long"
        return 441
    return i <= 4 && second = "short" && DimRowKind(f,478) = "long" ? 478 : 0
}

; The gold selection under the level is right-aligned. Nightmare spans much
; more of the line. For the two short labels, Easy has a descending y and
; Hard has a tall final d. Ignore level text and do not infer from Hardcore.
DimHeader() {
    f := SpFrame(753,265,854,294)
    left := 860, right := 0, count := 0
    firstTop := 300, firstBottom := 0, lastTop := 300, lastBottom := 0
    loop 29 {
        y := 264+A_Index
        loop 101 {
            x := 752+A_Index
            c := SpColor(f,x,y), r := c>>16, g := (c>>8)&255, b := c&255
            if r < 170 || g < 121 || r-b < 40 || r-g < 8 || g-b < 12
                continue
            count += 1
            left := Min(left,x), right := Max(right,x)
        }
    }
    span := right-left+1
    if count < 28 || right < 835 || right > 851
        return ""
    if span >= 54 && span <= 94
        return "Nightmare"
    if span < 21 || span > 45
        return ""
    if DimIndex() > 4
        return "Easy"
    loop 29 {
        y := 264+A_Index
        loop 9 {
            offset := A_Index-1
            for k, x in [left+offset,right-offset] {
                c := SpColor(f,x,y), r := c>>16, g := (c>>8)&255, b := c&255
                if r < 170 || g < 121 || r-b < 40 || r-g < 8 || g-b < 12
                    continue
                if k = 1 {
                    firstTop := Min(firstTop,y), firstBottom := Max(firstBottom,y)
                } else {
                    lastTop := Min(lastTop,y), lastBottom := Max(lastBottom,y)
                }
            }
        }
    }
    if firstBottom-firstTop < 5 || lastBottom-lastTop < 5
        return ""
    if lastBottom >= firstBottom+2 || (lastTop >= firstTop+2 && lastBottom > firstBottom)
        return "Easy"
    if lastTop <= firstTop+1 && lastBottom <= firstBottom+1
        return "Hard"
    return ""
}

DimCheckDifficulty() {
    return Seen("DungeonSetup") && DimHeader() = dimDifficulty
}

DimPickDifficulty() {
    Status(dungeonName "  |  checking " dimDifficulty " difficulty")
    ; Clear item tooltips before reading the rows. All clicks stay inside Roblox.
    Guard()
    MouseMove SpPx(675), SpPx(352), 0
    WaitMs(220)
    found := false
    loop 4 {
        attempt := A_Index
        if !Seen("DungeonSetup")
            throw Error("Dimension settings closed before difficulty was confirmed.")
        y := DimRowTarget()
        if !y {
            WaitMs(300)
            continue
        }
        found := true
        if !DimCheckDifficulty() {
            WriteLog("Selecting " dimDifficulty "  |  row " ((y-404)//37+1))
            if !SpClick("DungeonSetup",480,y,400,attempt)
                continue
            Guard()
            MouseMove SpPx(675), SpPx(352), 0
            WaitMs(160)
        }
        if DimCheckDifficulty() {
            WaitMs(150)
            if DimCheckDifficulty() {
                WriteLog(dungeonName "  |  " dimDifficulty " confirmed")
                return
            }
        }
        WaitMs(300)
    }
    if !found
        throw Error(dungeonName "  |  No matching " dimDifficulty " button. Check the available difficulties.")
    throw Error(dungeonName "  |  Could not confirm " dimDifficulty " under the level. Party not created.")
}

ConfigureDimension() {
    DimPickDifficulty()
    Status("Setting Hardcore and Friends Only")
    hardFrom := useHard ? "HardNo" : "HardYes"
    hardTo := useHard ? "HardYes" : "HardNo"
    accessFrom := friendsOnly ? "Public" : "Private"
    accessTo := friendsOnly ? "Private" : "Public"
    MenuClick("Hardcore",301,239,"DungeonSetup+" hardFrom,"DungeonSetup+" hardTo)
    MenuClick("Friends Only",302,265,"DungeonSetup+" accessFrom,"DungeonSetup+" accessTo)
    Status("Creating party  |  " dungeonName "  /  " dimDifficulty)
    MenuClick("Create Dimension party",354,264,"@Difficulty+" hardTo "+" accessTo,"DungeonParty",2800)
}

JoinDungeon() {
    Status("Starting " dungeonName " Dimension")
    if Seen("DungeonHUD")
        throw Error("Return to the main lobby first.")
    EquipOnce("Dimensions")
    if OpenPlayMenu() = "Tabs"
        throw Error("Return to the main lobby to start a dungeon.")
    MenuClick("Dimension",120,236,"Modes|DimensionMenu","Tabs")
    MenuClick("Create tab",277,72,"Tabs","@List")
    FindAndOpen(dungeonName)
    ConfigureDimension()
    Status("Starting the party  |  " dungeonName "  /  " dimDifficulty)
    MenuClick("Start Dimension",350,223,"DungeonParty","",3500)

    Status("Waiting for the Dimension battle timer")
    deadline := RouteClock()+90000
    while RouteClock() < deadline {
        if DimBattle() {
            WaitMs(350)
            if DimBattle()
                return
        }
        WaitMs(200)
    }
    throw Error("No timer after 90 seconds. Click Record here once the battle starts.")
}


DungeonColors() {
    refs := Map()
    refs["Event"] := [118,94,145,164,103,168,116,82,153,78,81,156,72,71,147,114,105,167,143,86,88,147,93,97,188,116,111,71,67,145,124,114,183,103,102,171,186,176,207,114,83,96,208,167,190,54,56,112,119,98,145,87,111,161]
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
