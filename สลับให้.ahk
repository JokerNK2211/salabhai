; =====================================================================
;  สลับให้ — ตรวจจับการลืมเปลี่ยนภาษา (ไทย ↔ อังกฤษ, แป้นเกษมณี)
;  ต้องใช้ AutoHotkey v2  (https://www.autohotkey.com)
;
;  Ctrl + Space         เปลี่ยนข้อความตามที่เสนอ (กดอีกครั้งภายใน 10 วิ = เลิกทำ)
;  Ctrl + Shift + Space บังคับแปลงคำล่าสุด แม้ไม่มีข้อเสนอเด้งขึ้น
;  Esc                  ไม่ต้องเปลี่ยน (จะไม่เสนอคำนี้อีก)
; =====================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
Persistent
SetWorkingDir A_ScriptDir
CoordMode "Caret", "Screen"
SendMode "Input"
FileEncoding "UTF-8"

; ---------- ตั้งค่า (เก็บใน salabhai.ini ข้างไฟล์นี้) ----------
; ไฟล์ข้อมูลเก็บที่ %LOCALAPPDATA%\Salabhai (จำเป็นสำหรับเวอร์ชัน Microsoft Store ซึ่งเขียนลงโฟลเดอร์แอปไม่ได้)
global DATA := EnvGet("LOCALAPPDATA") "\Salabhai"
try DirCreate DATA
global PACKAGED := InStr(A_ScriptDir, "\WindowsApps\") > 0
global CFG := DATA "\salabhai.ini"
if (!FileExist(CFG) && FileExist(A_ScriptDir "\salabhai.ini") && A_ScriptDir != DATA)
    try FileCopy A_ScriptDir "\salabhai.ini", CFG
global Enabled := IniRead(CFG, "settings", "enabled", 1) + 0
global Mode := IniRead(CFG, "settings", "mode", "suggest")          ; suggest | auto
global SwitchLay := IniRead(CFG, "settings", "switch_layout", 1) + 0
global Excluded := IniRead(CFG, "settings", "exclude", "KeePass.exe,KeePassXC.exe,1Password.exe,Bitwarden.exe,mstsc.exe,vmconnect.exe")
global LNK := A_Startup "\สลับให้.lnk"

; ---------- สถานะ ----------
global Buf := ""          ; ตัวอักษรที่พิมพ์ล่าสุดในบรรทัดนี้
global Sug := 0           ; ข้อเสนอปัจจุบัน
global LastFix := 0       ; การแก้ครั้งล่าสุด (สำหรับเลิกทำ)
global LastHwnd := 0
global Sending := false
global Ignored := Map()
global Bub := 0, BubFg := 0
global FONT_FILE := FileExist(A_ScriptDir "\NotoSansThai.ttf") ? A_ScriptDir "\NotoSansThai.ttf" : DATA "\NotoSansThai.ttf"
global FONT_URL := "https://raw.githubusercontent.com/google/fonts/main/ofl/notosansthai/NotoSansThai%5Bwdth,wght%5D.ttf"
global LICENSE_URL := "https://raw.githubusercontent.com/google/fonts/main/ofl/notosansthai/OFL.txt"
global PillRect := 0
global GravePending := 0
global CHECK_DELAY := 300      ; รอให้หยุดพิมพ์กี่มิลลิวินาทีก่อนแสดงกล่อง
global MIN_SHOW := 3          ; ไม่แสดงกล่องถ้าคำผิดสั้นกว่านี้ (Ctrl+Space ยังใช้ได้)
global C_TEXT := 0xFF1A1A1A, C_WRONG := 0xFFD93025, C_RIGHT := 0xFF137333, C_PILL := 0xFFE3F4E8, C_MUTED := 0xFF5F6368
global IH := 0
global THW := Map(), SPELL := 0
global HKL_TH := 0, HKL_EN := 0

; ---------- แผนที่แป้นเกษมณี ----------
global EN := "``1234567890-=qwertyuiop[]\asdfghjkl;'zxcvbnm,./~!@#$%^&*()_+QWERTYUIOP{}|ASDFGHJKL:`"ZXCVBNM<>?"
global TH := "_ๅ/-ภถุึคตจขชๆไำพะัีรนยบลฃฟหกดเ้่าสวงผปแอิืทมใฝ%+๑๒๓๔ู฿๕๖๗๘๙๐`"ฎฑธํ๊ณฯญฐ,ฅฤฆฏโฌ็๋ษศซ.()ฉฮฺ์?ฒฬฦ"
global E2T := Map(), T2E := Map()
global UNSH_TH := Map(), UNSH_EN := Map()   ; ปุ่มเดียวกัน: ตัวที่กด Shift -> ตัวไม่กด Shift
global THSORT := []                         ; คลังคำไทยเรียงลำดับ ไว้เช็กว่ากำลังพิมพ์คำจริงอยู่
BuildMaps()

global COMMON := Map()
for w in StrSplit("a i an and are as at be but by can cafe call check coffee come do done email file for from get go good got hello hey hi how i'm is it its just know let like line link love meet meeting menu me morning my need new night no not now of ok okay on one or order please price project report see send so sorry team test thank thanks that the then there they this time to today tomorrow up update us we well what when where who why will with work world yes you your zoom iphone google facebook youtube", " ")
    COMMON[w] := true

global DICT := ["สวัสดี", "ครับ", "ค่ะ", "ขอบคุณ", "ไป", "กิน", "ข้าว", "ไหม", "อะไร", "ที่ไหน", "วันนี้", "พรุ่งนี้", "ประชุม", "ทำงาน", "กาแฟ", "ได้", "ไม่", "เป็น", "แล้ว", "ด้วย", "หน่อย", "โอเค", "เมนู", "ราคา", "ลูกค้า", "โมง", "ตอน", "เรา", "ผม", "ฉัน", "นะ", "จ้า"]

; ---------- เริ่มทำงาน ----------
if FileExist(A_ScriptDir "\salabhai.ico")
    TraySetIcon(A_ScriptDir "\salabhai.ico")
InitLayouts()
InitSpell()
LoadIgnored()
EnsureFont()
InitBubble()
BuildMenu()
StartHook()
SetTimer(LoadThaiDict, -200)
if !IniRead(CFG, "settings", "welcomed", 0) {
    IniWrite 1, CFG, "settings", "welcomed"
    SetTimer(ShowWelcome, -600)
}
SetTimer(WatchElevated, 1000)

; ---------- ปุ่มลัด ----------
~LButton:: {
    MouseGetPos(, , &win)
    if (BubFg && win = BubFg.Hwnd)
        return
    ResetBuf()
}
~RButton::ResetBuf()
~MButton::ResetBuf()

#HotIf Enabled && (IsObject(Sug) || CanRevert())
^Space::DoHotkey()
#HotIf Enabled && Trim(Buf) != ""
^+Space::ForceConvert()
#HotIf

; =====================================================================
;  การตรวจจับ
; =====================================================================
BuildMaps() {
    enA := StrSplit(EN), thA := StrSplit(TH)
    if (enA.Length != thA.Length) {
        MsgBox "แผนที่แป้นพิมพ์ไม่ครบ (" enA.Length " / " thA.Length ")", "สลับให้", "Icon!"
        ExitApp
    }
    for i, c in enA {
        E2T[c] := thA[i]
        if !T2E.Has(thA[i])
            T2E[thA[i]] := c
    }
    half := enA.Length // 2
    Loop half {
        UNSH_TH[thA[A_Index + half]] := thA[A_Index]
        UNSH_EN[enA[A_Index + half]] := enA[A_Index]
    }
}

Conv(s, m) {
    out := ""
    Loop Parse s
        out .= m.Has(A_LoopField) ? m[A_LoopField] : A_LoopField
    return out
}

IsC(c) {
    o := Ord(c)
    return o >= 0x0E01 && o <= 0x0E2E
}
IsM(c) {
    o := Ord(c)
    return o = 0x0E31 || (o >= 0x0E34 && o <= 0x0E3A) || (o >= 0x0E47 && o <= 0x0E4E)
}
IsL(c) {
    o := Ord(c)
    return o >= 0x0E40 && o <= 0x0E44
}

; ข้อความไทยนี้เรียงตัวอักษรได้ถูกหลักหรือไม่
ThaiValid(s) {
    a := StrSplit(s), run := 0
    for i, c in a {
        p := i > 1 ? a[i - 1] : ""
        if IsM(c) {
            if (i = 1)
                return false
            if IsM(p) {
                run += 1
                if (run > 2 || p == c)
                    return false
            } else {
                if !IsC(p)
                    return false
                run := 1
            }
            continue
        }
        run := 0
        if (c == "ะ" || c == "า" || c == "ำ" || c == "ๆ") {
            if (i = 1)
                return false
            if ((c == "ำ" || c == "ะ") && (p == "ะ" || p == "า" || p == "ำ"))
                return false
        }
        if (IsL(c) && i < a.Length && !IsC(a[i + 1]))
            return false
    }
    return true
}

; ---------- พจนานุกรม ----------
; อังกฤษ: ตัวตรวจคำสะกดของ Windows (มีในเครื่องอยู่แล้ว รวมคำที่คุณเคยกด "Add to dictionary")
; ไทย:    คลังคำจากโครงการ PyThaiNLP ดาวน์โหลดครั้งแรกแล้วเก็บไว้ในโฟลเดอร์แอป
InitSpell() {
    global SPELL
    try {
        f := ComObject("{7AB36653-1796-484B-BDFA-E74F1DB7C1DC}", "{8E018A9D-2415-4677-BF08-794EA61F94BB}")
        for lang in ["en-US", "en-GB", "en-AU"] {
            sup := 0
            ComCall(4, f, "WStr", lang, "Int*", &sup)
            if sup {
                p := 0
                ComCall(5, f, "WStr", lang, "Ptr*", &p)
                if p {
                    SPELL := ComValue(13, p)
                    return
                }
            }
        }
    }
}

; เป็นคำอังกฤษที่สะกดถูกหรือไม่
EnWord(w) {
    static cache := Map()
    w := StrLower(w)
    if COMMON.Has(w)
        return true
    if (StrLen(w) < 2 || !RegExMatch(w, "^[a-z]+('[a-z]+)?$"))
        return false
    if cache.Has(w)
        return cache[w]
    ok := false
    if SPELL {
        try {
            e := 0
            ComCall(4, SPELL, "WStr", w, "Ptr*", &e)
            if e {
                errs := ComValue(13, e)
                one := 0
                hr := ComCall(3, errs, "Ptr*", &one)
                if one
                    ObjRelease(one)
                ok := (hr = 1)          ; S_FALSE = ไม่มีคำผิด
            }
        }
    }
    if (cache.Count > 5000)
        cache.Clear()
    return cache[w] := ok
}

LoadThaiDict() {
    path := FileExist(A_ScriptDir "\words_th.txt") ? A_ScriptDir "\words_th.txt" : DATA "\words_th.txt"
    if !FileExist(path) {
        for url in ["https://raw.githubusercontent.com/PyThaiNLP/pythainlp/dev/pythainlp/corpus/words_th.txt"
                  , "https://raw.githubusercontent.com/PyThaiNLP/pythainlp/main/pythainlp/corpus/words_th.txt"] {
            try {
                Download url, path ".tmp"
                if (FileGetSize(path ".tmp") > 100000) {
                    FileMove path ".tmp", path, 1
                    break
                }
                FileDelete path ".tmp"
            }
        }
    }
    words := Map()
    if FileExist(path) {
        Loop Read path, "UTF-8" {
            w := Trim(A_LoopReadLine, " `t`r")
            if (StrLen(w) >= 2 && StrLen(w) <= 20 && RegExMatch(w, "^[\x{0E01}-\x{0E4E}]+$"))
                words[w] := 1
        }
    }
    for d in DICT
        words[d] := 1
    list := ""
    for w in words
        list .= w "`n"
    global THSORT := StrSplit(Sort(RTrim(list, "`n"), "C U"), "`n")
    global THW := words
}

; สัดส่วนตัวอักษรที่ตัดเป็นคำไทยในพจนานุกรมได้ (0 – 1)
ThaiCover(s) {
    n := StrLen(s)
    if (n = 0 || THW.Count < 100)
        return 0
    dp := []
    dp.Length := n + 1
    dp[1] := 0
    Loop n {
        i := A_Index
        best := dp[i]
        Loop Min(i, 20) {
            L := A_Index
            if (L < 2)
                continue
            if (THW.Has(SubStr(s, i - L + 1, L)) && dp[i - L + 1] + L > best)
                best := dp[i - L + 1] + L
        }
        dp[i + 1] := best
    }
    return dp[n + 1] / n
}

HasDictThai() => THW.Count >= 100

; คำนี้เป็นส่วนต้นของคำในคลัง (เช่น โฆษ ของ โฆษณา) = ยังพิมพ์ไม่จบ อย่าเพิ่งเตือน
ThaiPrefix(w) {
    n := THSORT.Length
    if (n < 100)
        return false
    lo := 1, hi := n + 1
    while (lo < hi) {
        mid := (lo + hi) // 2
        if (StrCompare(THSORT[mid], w, true) < 0)
            lo := mid + 1
        else
            hi := mid
    }
    L := StrLen(w)
    Loop 2 {
        i := lo + A_Index - 1
        if (i <= n && THSORT[i] != w && SubStr(THSORT[i], 1, L) == w)
            return true
    }
    return false
}

SwapCase(s) {
    out := ""
    Loop Parse s {
        c := A_LoopField
        out .= (c ~= "^[a-z]$") ? StrUpper(c) : (c ~= "^[A-Z]$") ? StrLower(c) : c
    }
    return out
}

; พิมพ์ไทยตอนกด Shift ค้าง / Caps Lock ติด: ลองปลด Shift ทีละตัว เก็บแบบที่อ่านเป็นคำไทยได้มากที่สุด
BestUnshift(w) {
    orig := StrSplit(w), cur := StrSplit(Conv(w, UNSH_TH))
    pos := []
    for i, c in orig
        if UNSH_TH.Has(c)
            pos.Push(i)
    t := Join(cur)
    best := ThaiValid(t) ? ThaiCover(t) : -1
    Loop 2 {
        for i in pos {
            trial := cur.Clone()
            trial[i] := (cur[i] == orig[i]) ? UNSH_TH[orig[i]] : orig[i]
            t := Join(trial)
            c := ThaiValid(t) ? ThaiCover(t) : -1
            if (c > best)
                cur := trial, best := c
        }
    }
    return {to: Join(cur), cov: best}
}
Join(a) {
    out := ""
    for c in a
        out .= c
    return out
}

; ลักษณะที่คำอังกฤษจริงแทบไม่มี แต่เกิดบ่อยเวลาพิมพ์ไทยบนแป้นอังกฤษ
StrongOdd(w) {
    base := RegExReplace(w, "i)'(s|t|re|ll|ve|d|m)$")
    if RegExMatch(base, "[;'\[\]\\``=]")
        return true
    if RegExMatch(w, "i)[a-z][,./-][a-z0-9]")
        return true
    if (RegExMatch(w, "[a-z][A-Z]") && !RegExMatch(w, "^[A-Za-z]+$"))   ; ไม่นับชื่ออย่าง iPhone, ThaiPBS
        return true
    if (RegExMatch(w, "i)\d[a-z]") && !RegExMatch(w, "i)^\d+(st|nd|rd|th|am|pm|k|m|x|px|gb|mb|kg|km)$"))
        return true
    return false
}

; กฎเดาแบบเดิม ใช้เมื่อยังไม่มีคลังคำไทย
Odd(w) {
    if StrongOdd(w)
        return true
    letters := RegExReplace(StrLower(w), "[^a-z]")
    n := StrLen(letters)
    vowels := StrLen(RegExReplace(letters, "[^aeiouy]"))
    if (n >= 3 && vowels / n < 0.2)
        return true
    if RegExMatch(letters, "[bcdfghjklmnpqrstvwxz]{5,}")
        return true
    return false
}

HasDict(th) {
    for d in DICT
        if InStr(th, d, true)
            return true
    return false
}

; คืน "th" = ควรเป็นไทย, "en" = ควรเป็นอังกฤษ, "" = ปกติ
; คืนค่า 0 = ไม่ต้องแก้ หรือ {d, to}
;   d = "th"    พิมพ์ไทยบนแป้นอังกฤษ        d = "en"   พิมพ์อังกฤษบนแป้นไทย
;   d = "shift" พิมพ์ไทยตอน Shift ค้าง/Caps Lock   d = "case" พิมพ์อังกฤษตอน Caps Lock ติด
Flag(w) {
    if RegExMatch(w, "[\x{0E00}-\x{0E7F}]") {
        ; พิมพ์ด้วยแป้นไทย — ถ้าเป็นคำไทยจริง หรือกำลังพิมพ์คำจริงอยู่ ไม่ต้องยุ่ง
        if HasDictThai() && (ThaiCover(w) >= 0.8 || ThaiPrefix(w))
            return 0
        ; 1) Shift ค้าง / Caps Lock ติด บนแป้นไทย
        un := {to: w, cov: 0}
        if HasDictThai() {
            ns := 0
            Loop Parse w
                ns += UNSH_TH.Has(A_LoopField)
            L := StrLen(w)
            if (ns >= 2 && L >= 3 && ns * 2 >= L)
                un := BestUnshift(w)
            if (un.to != w && un.cov >= 0.6)
                return {d: "shift", to: un.to}
        }
        ; 2) พิมพ์อังกฤษบนแป้นไทย
        en := Conv(w, T2E)
        core := RegExReplace(StrLower(en), "^[(`"']+|[.,!?)`"':]+$")
        if (StrLen(RegExReplace(core, "[^a-z]")) < 2)
            return 0
        if EnWord(core)
            return {d: "en", to: (en == StrUpper(en) && StrLen(en) > 1) ? StrLower(en) : en}
        if !ThaiValid(w) {
            if (un.to != w && un.cov >= 0.4)
                return {d: "shift", to: un.to}
            return {d: "en", to: en}
        }
        return 0
    }
    ; พิมพ์ด้วยแป้นอังกฤษ
    if RegExMatch(w, "i)@|://|www\.|\.(com|net|org|co|th)\b")
        return 0
    if RegExMatch(w, "^[\d.,:%+-]+$")
        return 0
    lw := RegExReplace(StrLower(w), "^[(`"']+|[.,!?)`"':]+$")
    letters := RegExReplace(w, "[^A-Za-z]")
    if EnWord(lw) {
        ; 3) คำอังกฤษที่พิมพ์ตอน Caps Lock ติด เช่น hELLO
        if (StrLen(letters) >= 3 && RegExMatch(letters, "^[a-z][A-Z]+$"))
            return {d: "case", to: SwapCase(w)}
        return 0                        ; เป็นคำอังกฤษจริง เช่น scroll
    }
    ; 4) พิมพ์ไทยบนแป้นอังกฤษ — ลองแบบ Caps Lock ติด และ Shift ค้างด้วย
    th := Conv(w, E2T)
    if HasDictThai() {
        best := "", bcov := -1
        for cand in [th, Conv(SwapCase(w), E2T), Conv(StrLower(Conv(w, UNSH_EN)), E2T)] {
            if ThaiValid(cand) {
                c := ThaiCover(cand)
                if (c > bcov + 0.000001)
                    best := cand, bcov := c
            }
        }
        if (best != "" && bcov >= 0.6)
            return {d: "th", to: best}
        if (ThaiValid(th) && StrongOdd(w))
            return {d: "th", to: th}
        return 0
    }
    if !ThaiValid(th)
        return 0
    if (Odd(w) || HasDict(th))
        return {d: "th", to: th}
    return 0
}

; คำที่กด Esc หรือเลิกทำ จะจำไว้ถาวรใน ignore.txt
LoadIgnored() {
    path := DATA "\ignore.txt"
    if FileExist(path)
        Loop Read path, "UTF-8"
            if (A_LoopReadLine != "")
                Ignored[A_LoopReadLine] := true
}

AddIgnored(w) {
    if (w = "" || Ignored.Has(w))
        return
    Ignored[w] := true
    try FileAppend w "`n", DATA "\ignore.txt", "UTF-8"
}


Detect(text) {
    toks := [], pos := 1
    while (p := RegExMatch(text, "\S+", &m, pos)) {
        toks.Push({w: m[0], i: m.Pos})
        pos := m.Pos + m.Len
    }
    if !toks.Length
        return 0
    dir := "", k0 := 0, k := toks.Length, res := Map()
    while (k >= 1) {
        f := Flag(toks[k].w)
        if !IsObject(f)
            break
        lang := (f.d = "th" || f.d = "shift") ? "th" : "en"
        if (dir != "" && lang != dir)
            break
        dir := lang, res[k] := f, k0 := k, k -= 1
    }
    if (dir = "")
        return 0
    last := toks[toks.Length]
    start := toks[k0].i, endp := last.i + StrLen(last.w)
    from := SubStr(text, start, endp - start)
    if Ignored.Has(from)
        return 0
    to := "", kind := dir
    Loop toks.Length - k0 + 1 {
        j := k0 + A_Index - 1
        if (j > k0) {
            pe := toks[j - 1].i + StrLen(toks[j - 1].w)
            to .= SubStr(text, pe, toks[j].i - pe)
        }
        to .= res[j].to
        if (res[j].d = "shift" || res[j].d = "case")
            kind := res[j].d
    }
    return {from: from, to: to, dir: dir, kind: kind, start: start, endp: endp}
}

; =====================================================================
;  ดักการพิมพ์
; =====================================================================
StartHook() {
    global IH
    IH := InputHook("V I1")
    IH.KeyOpt("{All}", "N")
    IH.OnChar := OnChar
    IH.OnKeyDown := OnKeyDown
    IH.OnEnd := (*) => SetTimer(StartHook, -50)
    IH.Start()
}

OnChar(ih, ch) {
    global Buf, LastHwnd, LastFix, GravePending
    if (Sending || !Enabled)
        return
    if (Ord(ch) < 32)
        return
    if (GetKeyState("Ctrl") || GetKeyState("Alt") || GetKeyState("LWin") || GetKeyState("RWin"))
        return
    hwnd := WinExist("A")
    if (hwnd != LastHwnd) {
        LastHwnd := hwnd, Buf := "", LastFix := 0
    }
    if IsExcluded() {
        Buf := ""
        return
    }
    if IsObject(GravePending) {
        g := GravePending
        if (g.ch = "") {
            ; ตัวอักษรแรกหลังกดปุ่ม ~ — ถ้าเป็นตัวที่ปุ่มนี้พิมพ์ออกมา จดไว้ก่อน ยังไม่ตรวจ
            if (StrLen(Buf) = g.len && InStr("_%``~", ch, true)) {
                Buf .= ch
                g.ch := ch, g.at := StrLen(Buf)
                g.lay := InStr("_%", ch, true) ? "th" : "en"
                return
            }
            GravePending := 0
        } else {
            lay := CharLayout(ch)
            if (lay != "") {
                if (lay != g.lay)
                    DropGraveChar()             ; ภาษาเปลี่ยนหลังกด ~ = ปุ่มนั้นใช้สลับภาษา ไม่ได้พิมพ์จริง
                GravePending := 0
            }
        }
    }
    Buf .= ch
    if (StrLen(Buf) > 300)
        Buf := SubStr(Buf, -200), GravePending := 0
    if (ch = " " && Mode = "auto") {
        SetTimer(AutoFix, -30)
        return
    }
    SetTimer(Check, -CHECK_DELAY)
}

OnKeyDown(ih, vk, sc) {
    global Buf, GravePending
    static mods := Map(0x10, 1, 0x11, 1, 0x12, 1, 0x14, 1, 0xA0, 1, 0xA1, 1, 0xA2, 1, 0xA3, 1, 0xA4, 1, 0xA5, 1, 0x5B, 1, 0x5C, 1)
    if (Sending || mods.Has(vk))
        return
    ctrl := GetKeyState("Ctrl")
    if (vk = 0x20 && ctrl)
        return
    if (ctrl || GetKeyState("Alt") || GetKeyState("LWin") || GetKeyState("RWin")) {
        ResetBuf()
        return
    }
    if (vk = 0xC0) {                                   ; ปุ่ม ~ (ตัวหนอน) มักใช้สลับภาษา
        GravePending := {hkl: CurrentHKL(), len: StrLen(Buf), ch: "", at: 0, lay: ""}
        SetTimer(CheckGrave, -400)
        return
    }
    if (vk = 0x08) {                                   ; Backspace
        GravePending := 0
        if StrLen(Buf)
            Buf := SubStr(Buf, 1, StrLen(Buf) - 1)
        SetTimer(Check, -CHECK_DELAY)
        return
    }
    if (vk = 0x1B) {                                   ; Esc = ไม่ต้อง
        if IsObject(Sug)
            AddIgnored(Sug.from)
        ResetBuf()
        return
    }
    if (vk = 0x0D || vk = 0x09 || (vk >= 0x21 && vk <= 0x28) || vk = 0x2E)
        ResetBuf()
}

ResetBuf(*) {
    global Buf := "", Sug := 0, LastFix := 0
    HideBubble()
}

IsExcluded() {
    try {
        pn := WinGetProcessName("A")
    } catch {
        return true
    }
    if InStr("," Excluded ",", "," pn ",")
        return true
    try {
        c := ControlGetFocus("A")
        if (c && RegExMatch(WinGetClass("ahk_id " c), "i)^(Edit|RichEdit)") && (ControlGetStyle(c) & 0x20))
            return true                                ; ช่องรหัสผ่านแบบ Windows
    }
    if UIAIsPassword()
        return true                                    ; ช่องรหัสผ่านในเว็บ / แอปสมัยใหม่
    return false
}

Check() {
    global Sug
    if (!Enabled || IsExcluded()) {
        Sug := 0
        HideBubble()
        return
    }
    s := Detect(Buf)
    if !IsObject(s) {
        if IsObject(Sug)
            HideBubble()
        Sug := 0
        return
    }
    Sug := s
    if (Mode = "auto")
        return
    if (StrLen(s.from) < MIN_SHOW) {                ; คำยังสั้น: ไม่เด้งกล่อง แต่กด Ctrl+Space ได้
        HideBubble()
        return
    }
    caps := GetKeyState("CapsLock", "T")
    title := (s.kind = "case" || (s.kind = "shift" && caps)) ? "ลืมปิด Caps Lock หรือเปล่า?"
        : (s.kind = "shift") ? "กด Shift ค้างหรือเปล่า?"
        : (s.dir = "th" ? "ลืมเปลี่ยนเป็นภาษาไทยหรือเปล่า?" : "ลืมเปลี่ยนเป็นภาษาอังกฤษหรือเปล่า?")
    if (caps && s.kind = s.dir)
        title := StrReplace(title, "หรือเปล่า?", " (Caps Lock ติดอยู่)")
    ShowPanel({title: title
        , wrong: Short(s.from, 24), right: Short(s.to, 40), pill: true
        , hint: "คลิกคำสีเขียว หรือกด Ctrl+Space เพื่อเปลี่ยน   ·   Esc ไม่ต้อง"})
}

AutoFix() {
    s := Detect(Buf)
    if IsObject(s)
        ApplySug(s)
}

; =====================================================================
;  แก้ข้อความ
; =====================================================================
DoHotkey() {
    if IsObject(Sug)
        ApplySug(Sug)
    else if CanRevert()
        Revert()
}

ApplySug(s) {
    global Buf, Sug, LastFix, Sending
    n := StrLen(Buf) - s.start + 1
    trail := SubStr(Buf, s.endp)
    Sending := true
    ClearAutoSelection()
    Send "{BS " n "}"
    SendText s.to trail
    Sleep 30
    Sending := false
    Buf := SubStr(Buf, 1, s.start - 1) s.to trail
    kind := s.HasOwnProp("kind") ? s.kind : s.dir
    LastFix := {from: s.from, to: s.to, trail: trail, dir: s.dir, kind: kind, at: A_TickCount}
    Sug := 0
    if GetKeyState("CapsLock", "T")
        SetCapsLockState "Off"
    if (SwitchLay && kind = s.dir)
        SwitchLayout(s.dir)
    ShowPanel({title: "เปลี่ยนแล้ว", right: Short(s.to, 40), hint: "กด Ctrl+Space อีกครั้งเพื่อเลิกทำ"})
    SetTimer(HideBubble, -2500)
}

CanRevert() {
    if !IsObject(LastFix)
        return false
    if (A_TickCount - LastFix.at > 10000)
        return false
    tail := LastFix.to LastFix.trail
    return SubStr(Buf, -StrLen(tail)) == tail
}

Revert() {
    global Buf, LastFix, Sending
    f := LastFix
    n := StrLen(f.to f.trail)
    Sending := true
    ClearAutoSelection()
    Send "{BS " n "}"
    SendText f.from f.trail
    Sleep 30
    Sending := false
    Buf := SubStr(Buf, 1, StrLen(Buf) - n) f.from f.trail
    AddIgnored(f.from)
    LastFix := 0
    if (SwitchLay && f.kind = f.dir)
        SwitchLayout(f.dir = "th" ? "en" : "th")
    ShowPanel({title: "เลิกทำแล้ว", right: Short(f.from, 40), rightColor: C_TEXT})
    SetTimer(HideBubble, -1500)
}

ForceConvert() {
    if !RegExMatch(Buf, "(\S+)\s*$", &m)
        return
    w := m[1]
    f := Flag(w)
    if IsObject(f) {
        d := (f.d = "th" || f.d = "shift") ? "th" : "en"
        to := f.to, kind := (f.d = "shift" || f.d = "case") ? f.d : d
    } else {
        d := RegExMatch(w, "[\x{0E00}-\x{0E7F}]") ? "en" : "th"
        to := Conv(w, d = "th" ? E2T : T2E), kind := d
    }
    ApplySug({from: w, to: to, dir: d, kind: kind, start: m.Pos[1], endp: m.Pos[1] + m.Len[1]})
}

; =====================================================================
;  สลับแป้นพิมพ์
; =====================================================================
InitLayouts() {
    global HKL_TH, HKL_EN
    n := DllCall("GetKeyboardLayoutList", "Int", 0, "Ptr", 0)
    if n {
        list := Buffer(n * A_PtrSize, 0)
        DllCall("GetKeyboardLayoutList", "Int", n, "Ptr", list)
        Loop n {
            h := NumGet(list, (A_Index - 1) * A_PtrSize, "Ptr")
            lang := h & 0xFFFF
            if (lang = 0x041E && !HKL_TH)
                HKL_TH := h
            else if ((lang & 0x3FF) = 0x09 && !HKL_EN)
                HKL_EN := h
        }
    }
    if (HKL_TH && ((HKL_TH >> 16) & 0xFFFF) != 0x041E)
        TrayTip("แป้นภาษาไทยในเครื่องอาจไม่ใช่เกษมณี การแปลงอาจไม่ถูกต้อง", "สลับให้", "Iconi")
}

SwitchLayout(dir) {
    hkl := dir = "th" ? HKL_TH : HKL_EN
    if !hkl
        return
    try PostMessage(0x50, 0, hkl, , "A")               ; WM_INPUTLANGCHANGEREQUEST
}

; =====================================================================
;  หน้าต่างข้อเสนอเล็กๆ ใกล้เคอร์เซอร์
; =====================================================================
Short(s, n := 36) => StrLen(s) > n ? "…" SubStr(s, -n) : s

; ---------- ฟอนต์ Noto Sans Thai (โหลดครั้งแรกแล้วเก็บไว้ในโฟลเดอร์แอป ใช้เฉพาะในแอปนี้) ----------

EnsureFont() {
    if FileExist(FONT_FILE)
        return
    try {
        Download FONT_URL, FONT_FILE ".tmp"
        if (FileGetSize(FONT_FILE ".tmp") > 20000)
            FileMove FONT_FILE ".tmp", FONT_FILE, 1
        else
            FileDelete FONT_FILE ".tmp"
        Download LICENSE_URL, DATA "\NotoSansThai-OFL.txt"
    }
}

; ---------- GDI+ ----------
GdipStart() {
    static tok := 0
    if tok
        return
    DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
    si := Buffer(A_PtrSize = 8 ? 24 : 16, 0)
    NumPut("UInt", 1, si)
    DllCall("gdiplus\GdiplusStartup", "Ptr*", &tok, "Ptr", si, "Ptr", 0)
}

FontFamily() {
    static fam := 0, coll := 0
    if fam
        return fam
    GdipStart()
    if FileExist(FONT_FILE) {
        DllCall("gdiplus\GdipNewPrivateFontCollection", "Ptr*", &coll)
        DllCall("gdiplus\GdipPrivateAddFontFile", "Ptr", coll, "WStr", FONT_FILE)
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Noto Sans Thai", "Ptr", coll, "Ptr*", &fam)
    }
    if !fam
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Leelawadee UI", "Ptr", 0, "Ptr*", &fam)
    return fam
}

GFont(px, bold := false) {
    static cache := Map()
    key := px "|" bold
    if cache.Has(key)
        return cache[key]
    f := 0
    DllCall("gdiplus\GdipCreateFont", "Ptr", FontFamily(), "Float", px, "Int", bold ? 1 : 0, "Int", 2, "Ptr*", &f)
    return cache[key] := f
}

GFormat() {
    static fmt := 0
    if fmt
        return fmt
    f0 := 0
    DllCall("gdiplus\GdipStringFormatGetGenericTypographic", "Ptr*", &f0)
    DllCall("gdiplus\GdipCloneStringFormat", "Ptr", f0, "Ptr*", &fmt)
    DllCall("gdiplus\GdipSetStringFormatFlags", "Ptr", fmt, "Int", 0x1800)   ; ไม่ตัดบรรทัด + นับช่องว่างท้าย
    return fmt
}

GMeasure(text, font, &w, &h) {
    static g := 0
    if !g {
        GdipStart()
        bmp := 0
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", 1, "Int", 1, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &bmp)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", bmp, "Ptr*", &g)
        DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", g, "Int", 4)
    }
    rc := Buffer(16, 0), out := Buffer(16, 0)
    NumPut("Float", 4000, rc, 8), NumPut("Float", 1000, rc, 12)
    DllCall("gdiplus\GdipMeasureString", "Ptr", g, "WStr", text, "Int", -1, "Ptr", font, "Ptr", rc, "Ptr", GFormat(), "Ptr", out, "Ptr", 0, "Ptr", 0)
    w := Ceil(NumGet(out, 8, "Float")), h := Ceil(NumGet(out, 12, "Float"))
}

GText(g, text, font, argb, x, y) {
    rc := Buffer(16, 0), b := 0
    NumPut("Float", x, rc, 0), NumPut("Float", y, rc, 4), NumPut("Float", 4000, rc, 8), NumPut("Float", 1000, rc, 12)
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", &b)
    DllCall("gdiplus\GdipDrawString", "Ptr", g, "WStr", text, "Int", -1, "Ptr", font, "Ptr", rc, "Ptr", GFormat(), "Ptr", b)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", b)
}

GRound(g, x, y, w, h, r, fill, line := 0) {
    p := 0, d := r * 2
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &p)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", p, "Float", x, "Float", y, "Float", d, "Float", d, "Float", 180, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", p, "Float", x + w - d, "Float", y, "Float", d, "Float", d, "Float", 270, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", p, "Float", x + w - d, "Float", y + h - d, "Float", d, "Float", d, "Float", 0, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", p, "Float", x, "Float", y + h - d, "Float", d, "Float", d, "Float", 90, "Float", 90)
    DllCall("gdiplus\GdipClosePathFigure", "Ptr", p)
    if fill {
        b := 0
        DllCall("gdiplus\GdipCreateSolidFill", "UInt", fill, "Ptr*", &b)
        DllCall("gdiplus\GdipFillPath", "Ptr", g, "Ptr", b, "Ptr", p)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", b)
    }
    if line {
        pen := 0
        DllCall("gdiplus\GdipCreatePen1", "UInt", line, "Float", 1, "Int", 2, "Ptr*", &pen)
        DllCall("gdiplus\GdipDrawPath", "Ptr", g, "Ptr", pen, "Ptr", p)
        DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
    }
    DllCall("gdiplus\GdipDeletePath", "Ptr", p)
}

; ---------- กล่องข้อเสนอ ----------
; ชั้นหลัง (Bub)   = กระจก Acrylic เบลอฉากหลัง
; ชั้นหน้า (BubFg) = ภาพที่วาดด้วย GDI+ มีพื้นขาวโปร่ง + ตัวหนังสือ และรับการคลิก

InitBubble() {
    global Bub, BubFg
    Bub := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020")
    Bub.BackColor := "000000"
    MakeAcrylic(Bub.Hwnd)
    BubFg := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08080000 +Owner" Bub.Hwnd)
    OnMessage(0x201, OnBubClick)        ; WM_LBUTTONDOWN
    OnMessage(0x21, OnBubActivate)      ; WM_MOUSEACTIVATE
    OnMessage(0x20, OnBubCursor)        ; WM_SETCURSOR
}

Prop(o, k, d := "") => o.HasOwnProp(k) ? o.%k% : d

; o: {title, wrong, right, rightColor, pill (คลิกได้), hint}
ShowPanel(o) {
    global PillRect
    SetTimer(HideBubble, 0)
    s := A_ScreenDPI / 96
    pad := Round(16 * s), gap := Round(8 * s), ppx := Round(10 * s), ppy := Round(3 * s), rad := Round(8 * s)
    fT := GFont(Round(13 * s)), fW := GFont(Round(15 * s)), fR := GFont(Round(20 * s), true), fH := GFont(Round(12 * s))
    title := Prop(o, "title"), wrong := Prop(o, "wrong"), right := Prop(o, "right"), hint := Prop(o, "hint")
    pill := Prop(o, "pill", false), rc := Prop(o, "rightColor", C_RIGHT)

    tw := th := ww := wh := aw := ah := rw := rh := hw := hh := 0
    GMeasure(title, fT, &tw, &th)
    if (wrong != "") {
        GMeasure(wrong, fW, &ww, &wh)
        GMeasure("→", fW, &aw, &ah)
    }
    GMeasure(right, fR, &rw, &rh)
    if (hint != "")
        GMeasure(hint, fH, &hw, &hh)

    pillW := rw + (pill ? ppx * 2 : 0), pillH := rh + (pill ? ppy * 2 : 0)
    lead := wrong != "" ? ww + gap + aw + gap : 0
    line2H := Max(wh, pillH)
    W := pad * 2 + Max(tw, lead + pillW, hw)
    H := pad + th + Round(6 * s) + line2H + (hint != "" ? Round(8 * s) + hh : 0) + pad

    ; วาดลงบิตแมป 32 บิต
    bi := Buffer(40, 0)
    NumPut("UInt", 40, bi, 0), NumPut("Int", W, bi, 4), NumPut("Int", -H, bi, 8), NumPut("UShort", 1, bi, 12), NumPut("UShort", 32, bi, 14)
    bits := 0
    hbm := DllCall("CreateDIBSection", "Ptr", 0, "Ptr", bi, "UInt", 0, "Ptr*", &bits, "Ptr", 0, "UInt", 0, "Ptr")
    hdc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
    obm := DllCall("SelectObject", "Ptr", hdc, "Ptr", hbm, "Ptr")
    g := 0
    DllCall("gdiplus\GdipCreateFromHDC", "Ptr", hdc, "Ptr*", &g)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", g, "Int", 4)
    DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", g, "Int", 4)

    GRound(g, 0, 0, W - 1, H - 1, rad, 0xA6FFFFFF, 0x30000000)        ; พื้นขาวโปร่ง + เส้นขอบ

    y := pad
    GText(g, title, fT, C_TEXT, pad, y)
    y += th + Round(6 * s)
    x := pad
    if (wrong != "") {
        GText(g, wrong, fW, C_WRONG, x, y + (line2H - wh) / 2)
        x += ww + gap
        GText(g, "→", fW, C_MUTED, x, y + (line2H - ah) / 2)
        x += aw + gap
    }
    py := y + (line2H - pillH) / 2
    if pill {
        GRound(g, x, py, pillW, pillH, Round(6 * s), C_PILL)
        PillRect := {x: x, y: py, w: pillW, h: pillH}
    } else {
        PillRect := 0
    }
    GText(g, right, fR, rc, x + (pill ? ppx : 0), py + (pill ? ppy : 0))
    y += line2H
    if (hint != "")
        GText(g, hint, fH, C_MUTED, pad, y + Round(8 * s))
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", g)

    bx := 0, by := 0
    PlaceNearCaret(W, H, &bx, &by)
    Bub.Show("NA x" bx " y" by " w" W " h" H)
    BubFg.Show("NA")
    pt := Buffer(8), sz := Buffer(8), src := Buffer(8, 0), blend := Buffer(4)
    NumPut("Int", bx, pt, 0), NumPut("Int", by, pt, 4), NumPut("Int", W, sz, 0), NumPut("Int", H, sz, 4)
    NumPut("UChar", 0, blend, 0), NumPut("UChar", 0, blend, 1), NumPut("UChar", 255, blend, 2), NumPut("UChar", 1, blend, 3)
    DllCall("UpdateLayeredWindow", "Ptr", BubFg.Hwnd, "Ptr", 0, "Ptr", pt, "Ptr", sz, "Ptr", hdc, "Ptr", src, "UInt", 0, "Ptr", blend, "UInt", 2)

    DllCall("SelectObject", "Ptr", hdc, "Ptr", obm)
    DllCall("DeleteObject", "Ptr", hbm)
    DllCall("DeleteDC", "Ptr", hdc)
}

InPill(x, y) => IsObject(PillRect) && x >= PillRect.x && x < PillRect.x + PillRect.w && y >= PillRect.y && y < PillRect.y + PillRect.h

OnBubClick(wParam, lParam, msg, hwnd) {
    if !(BubFg && hwnd = BubFg.Hwnd)
        return
    x := lParam & 0xFFFF, y := (lParam >> 16) & 0xFFFF
    if InPill(x, y)
        SetTimer(ClickApply, -10)
    return 0
}

ClickApply() {
    if IsObject(Sug)
        ApplySug(Sug)
}

OnBubActivate(wParam, lParam, msg, hwnd) {
    if (BubFg && hwnd = BubFg.Hwnd)
        return 3                        ; MA_NOACTIVATE: ไม่แย่งโฟกัสจากช่องที่พิมพ์
}

OnBubCursor(wParam, lParam, msg, hwnd) {
    if !(BubFg && wParam = BubFg.Hwnd)
        return
    pt := Buffer(8)
    DllCall("GetCursorPos", "Ptr", pt)
    DllCall("ScreenToClient", "Ptr", BubFg.Hwnd, "Ptr", pt)
    if InPill(NumGet(pt, 0, "Int"), NumGet(pt, 4, "Int")) {
        DllCall("SetCursor", "Ptr", DllCall("LoadCursor", "Ptr", 0, "Ptr", 32649, "Ptr"))   ; รูปมือ
        return true
    }
}

MakeAcrylic(hwnd) {
    ; Acrylic สีขาวโปร่งแสง (ใช้ได้ทั้ง Windows 10 และ 11)
    accent := Buffer(16, 0)
    NumPut("Int", 4, accent, 0)                  ; ACCENT_ENABLE_ACRYLICBLURBEHIND
    NumPut("Int", 2, accent, 4)
    NumPut("UInt", 0x99F5F5F5, accent, 8)        ; สีพื้น ABGR
    data := Buffer(A_PtrSize * 3, 0)
    NumPut("Int", 19, data, 0)                   ; WCA_ACCENT_POLICY
    NumPut("Ptr", accent.Ptr, data, A_PtrSize)
    NumPut("UPtr", 16, data, A_PtrSize * 2)
    try DllCall("user32\SetWindowCompositionAttribute", "Ptr", hwnd, "Ptr", data)
    try DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", hwnd, "Int", 33, "Int*", 2, "Int", 4)   ; Windows 11: มุมโค้ง
}

HideBubble(*) {
    global PillRect := 0
    try BubFg.Hide()
    try Bub.Hide()
}

PlaceNearCaret(w, h, &x, &y) {
    cx := 0, cy := 0, ch := 22
    if GetCaret(&cx, &cy, &ch) {
        x := cx - 8, y := cy + ch + 8
    } else {
        try {
            WinGetPos(&wx, &wy, &ww, &wh, "A")
            x := wx + (ww - w) // 2, y := wy + wh - h - 60
        } catch {
            x := A_ScreenWidth // 2 - w // 2, y := A_ScreenHeight - h - 120
        }
        cy := y, ch := 0
    }
    mon := MonitorGetPrimary()
    Loop MonitorGetCount() {
        MonitorGet(A_Index, &l, &t, &r, &b)
        if (x >= l && x < r && y >= t && y < b) {
            mon := A_Index
            break
        }
    }
    MonitorGetWorkArea(mon, &l, &t, &r, &b)
    if (x + w > r)
        x := r - w - 8
    if (x < l)
        x := l + 8
    if (y + h > b)
        y := cy - h - 8
    if (y < t)
        y := t + 8
}

GetCaret(&x, &y, &h) {
    h := 22
    if UIACaret(&x, &y, &h)
        return true
    try {
        if (CaretGetPos(&cx, &cy) && (cx || cy)) {
            x := cx, y := cy
            return true
        }
    }
    ; หาไม่เจอจริงๆ: กล่องจะไปขึ้นท้ายหน้าต่างแทน
    return false
}

; ---------- ตำแหน่งเคอร์เซอร์ผ่าน UI Automation (Chrome, Edge, LINE, Word ฯลฯ) ----------
GUIDBuf(s) {
    b := Buffer(16)
    DllCall("ole32\CLSIDFromString", "Str", s, "Ptr", b, "HRESULT")
    return b
}

UIA() {
    static u := 0
    if !u
        u := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
    return u
}

UIAFocused() {
    p := 0
    ComCall(8, UIA(), "Ptr*", &p)                            ; GetFocusedElement
    return p ? ComValue(13, p) : 0
}

; ข้อ 2: ช่องที่โฟกัสอยู่เป็นช่องรหัสผ่านหรือไม่ (ใช้ได้กับเว็บใน Chrome/Edge/Firefox ด้วย)
UIAIsPassword() {
    static last := 0, val := false
    if (A_TickCount - last < 400)
        return val
    last := A_TickCount, val := false
    try {
        el := UIAFocused()
        if el {
            v := Buffer(24, 0)
            ComCall(10, el, "Int", 30019, "Ptr", v)          ; GetCurrentPropertyValue(UIA_IsPasswordPropertyId)
            if (NumGet(v, 0, "UShort") = 11 && NumGet(v, 8, "Short") != 0)
                val := true
            DllCall("oleaut32\VariantClear", "Ptr", v)
        }
    }
    return val
}

; ข้อ 4: มีข้อความถูกเลือกอยู่หรือไม่ (เช่น คำที่ช่องค้นหาเติมให้อัตโนมัติ)
HasSelection() {
    try {
        c := ControlGetFocus("A")
        if (c && RegExMatch(WinGetClass("ahk_id " c), "i)^(Edit|RichEdit)")) {
            r := SendMessage(0xB0, 0, 0, , "ahk_id " c)      ; EM_GETSEL
            return (r & 0xFFFF) != ((r >> 16) & 0xFFFF)
        }
    }
    try {
        el := UIAFocused()
        if !el
            return false
        p := 0
        ComCall(14, el, "Int", 10014, "Ptr", GUIDBuf("{32EBA289-3583-42C9-9C59-3B6D9A1E9B6A}"), "Ptr*", &p)
        if !p
            return false
        tp := ComValue(13, p), p := 0
        ComCall(5, tp, "Ptr*", &p)                           ; GetSelection
        if !p
            return false
        arr := ComValue(13, p), n := 0
        ComCall(3, arr, "Int*", &n)
        if (n < 1)
            return false
        r := 0
        ComCall(4, arr, "Int", 0, "Ptr*", &r)
        if !r
            return false
        range := ComValue(13, r), cmp := 0
        ComCall(5, range, "Int", 0, "Ptr", range.Ptr, "Int", 1, "Int*", &cmp)   ; CompareEndpoints(Start, End)
        return cmp != 0
    }
    return false
}

ClearAutoSelection() {
    if HasSelection()
        Send "{Delete}"
}

UIACaret(&x, &y, &h) {
    try {
        el := UIAFocused()
        if !el
            return false
        range := 0
        try {                                                ; TextPattern2.GetCaretRange
            p := 0
            ComCall(14, el, "Int", 10024, "Ptr", GUIDBuf("{506A921A-FCC9-409F-B23B-37EB74106872}"), "Ptr*", &p)
            if p {
                tp2 := ComValue(13, p)
                active := 0, r := 0
                ComCall(10, tp2, "Int*", &active, "Ptr*", &r)
                if r
                    range := ComValue(13, r)
            }
        }
        if !range {                                          ; TextPattern.GetSelection
            p := 0
            ComCall(14, el, "Int", 10014, "Ptr", GUIDBuf("{32EBA289-3583-42C9-9C59-3B6D9A1E9B6A}"), "Ptr*", &p)
            if !p
                return false
            tp := ComValue(13, p)
            p := 0
            ComCall(5, tp, "Ptr*", &p)
            if !p
                return false
            arr := ComValue(13, p)
            n := 0
            ComCall(3, arr, "Int*", &n)
            if (n < 1)
                return false
            r := 0
            ComCall(4, arr, "Int", 0, "Ptr*", &r)
            if !r
                return false
            range := ComValue(13, r)
        }
        if RangeRect(range, false, &x, &y, &h)
            return true
        c := 0                                               ; ช่วงว่าง: ถอยไปหนึ่งตัวอักษรแล้ววัดขอบขวา
        ComCall(3, range, "Ptr*", &c)
        clone := ComValue(13, c)
        moved := 0
        ComCall(14, clone, "Int", 0, "Int", 0, "Int", -1, "Int*", &moved)
        if (moved && RangeRect(clone, true, &x, &y, &h))
            return true
        ComCall(6, range, "Int", 0)                          ; ExpandToEnclosingUnit(ตัวอักษร)
        return RangeRect(range, false, &x, &y, &h)
    }
    return false
}

RangeRect(range, rightEdge, &x, &y, &h) {
    psa := 0
    ComCall(10, range, "Ptr*", &psa)                         ; GetBoundingRectangles
    if !psa
        return false
    sa := ComValue(0x2005, psa, 1)
    cnt := sa.MaxIndex() + 1
    if (cnt < 4)
        return false
    i := cnt - 4
    l := sa[i], t := sa[i + 1], w := sa[i + 2], hh := sa[i + 3]
    if (l = 0 && t = 0)
        return false
    x := Round(rightEdge ? l + w : l)
    y := Round(t)
    h := hh > 0 ? Round(hh) : 22
    return true
}

; =====================================================================
;  เมนูที่ไอคอนมุมขวาล่าง
; =====================================================================
BuildMenu() {
    m := A_TrayMenu
    m.Delete()
    m.Add("เปิดตรวจจับ", ToggleEnabled)
    m.Add()
    m.Add("ถามก่อนเปลี่ยน", (*) => SetMode("suggest"))
    m.Add("เปลี่ยนให้ทันทีเมื่อเว้นวรรค", (*) => SetMode("auto"))
    m.Add()
    m.Add("สลับแป้นพิมพ์ให้ด้วย", ToggleSwitch)
    m.Add("เปิดพร้อม Windows", ToggleStartup)
    m.Add()
    m.Add("วิธีใช้", ShowWelcome)
    if FileExist(A_ScriptDir "\donate-qr.png")
        m.Add("สนับสนุนผู้พัฒนา", ShowDonate)
    m.Add("ออก", (*) => ExitApp())
    m.Default := "เปิดตรวจจับ"
    UpdateMenu()
}

SetCheck(name, on) {
    if on
        A_TrayMenu.Check(name)
    else
        A_TrayMenu.Uncheck(name)
}

UpdateMenu() {
    SetCheck("เปิดตรวจจับ", Enabled)
    SetCheck("ถามก่อนเปลี่ยน", Mode != "auto")
    SetCheck("เปลี่ยนให้ทันทีเมื่อเว้นวรรค", Mode = "auto")
    SetCheck("สลับแป้นพิมพ์ให้ด้วย", SwitchLay)
    SetCheck("เปิดพร้อม Windows", !PACKAGED && FileExist(LNK))
    A_IconTip := "สลับให้ — " (Enabled ? "ทำงานอยู่" : "หยุดอยู่")
}

SaveCfg() {
    IniWrite Enabled, CFG, "settings", "enabled"
    IniWrite Mode, CFG, "settings", "mode"
    IniWrite SwitchLay, CFG, "settings", "switch_layout"
    IniWrite Excluded, CFG, "settings", "exclude"
}

ToggleEnabled(*) {
    global Enabled := !Enabled
    ResetBuf()
    SaveCfg()
    UpdateMenu()
}

SetMode(m) {
    global Mode := m
    ResetBuf()
    SaveCfg()
    UpdateMenu()
}

ToggleSwitch(*) {
    global SwitchLay := !SwitchLay
    SaveCfg()
    UpdateMenu()
}

ToggleStartup(*) {
    if PACKAGED {                       ; เวอร์ชัน Store: เปิด/ปิดได้ที่ Settings > Apps > Startup
        Run "ms-settings:startupapps"
        return
    }
    if FileExist(LNK)
        FileDelete LNK
    else if A_IsCompiled
        FileCreateShortcut A_ScriptFullPath, LNK, A_ScriptDir
    else
        FileCreateShortcut A_AhkPath, LNK, A_ScriptDir, '"' A_ScriptFullPath '"'
    UpdateMenu()
}

; ---------- หน้าต้อนรับ / วิธีใช้ (ขึ้นเองครั้งแรกที่เปิดแอป) ----------
ShowWelcome(*) {
    static g := 0
    try g.Destroy()
    g := Gui("+AlwaysOnTop", "ยินดีต้อนรับสู่ สลับให้")
    g.BackColor := "FFFFFF"
    g.MarginX := 28, g.MarginY := 22
    g.SetFont("s16 bold c1A1A1A", "Leelawadee UI")
    g.Add("Text", "w440", "สลับให้ ทำงานแล้ว")
    g.SetFont("s10 norm c3C4043", "Leelawadee UI")
    g.Add("Text", "w440 y+6", "แอปทำงานเงียบๆ อยู่เบื้องหลัง ไม่มีหน้าต่างหลัก พิมพ์งานในโปรแกรมไหนก็ได้ตามปกติ")
    g.SetFont("s11 bold c1A1A1A")
    g.Add("Text", "w440 y+16", "1. ลองดูเลย")
    g.SetFont("s10 norm c3C4043")
    g.Add("Text", "w440 y+4", "เปลี่ยนแป้นเป็นภาษาอังกฤษ แล้วพิมพ์  l;ylfu  ในช่องข้างล่าง จะมีกล่องเด้งขึ้นใต้ข้อความ ให้คลิกคำสีเขียว หรือกด Ctrl + Space")
    g.SetFont("s14 norm c1A1A1A")
    g.Add("Edit", "w440 y+8 r1")
    g.SetFont("s11 bold c1A1A1A")
    g.Add("Text", "w440 y+16", "2. ปุ่มที่ควรรู้")
    g.SetFont("s10 norm c3C4043")
    g.Add("Text", "w440 y+4", "Ctrl + Space   เปลี่ยนตามข้อเสนอ (กดซ้ำเพื่อเลิกทำ)`nEsc   ไม่ต้องเปลี่ยน คำนั้นจะไม่ถูกเสนออีก`nCtrl + Shift + Space   บังคับแปลงคำล่าสุด")
    g.SetFont("s11 bold c1A1A1A")
    g.Add("Text", "w440 y+16", "3. ตั้งค่าที่ไอคอนมุมขวาล่าง")
    g.SetFont("s10 norm c3C4043")
    g.Add("Text", "w440 y+4", "คลิกขวาที่ไอคอน ก/A บน taskbar ถ้ามองไม่เห็น ให้กดลูกศร ^ ข้างนาฬิกา แล้วลากไอคอนลงมาวางบน taskbar จะได้เห็นตลอด")
    g.SetFont("s9 c5F646B")
    g.Add("Text", "w440 y+14", "ทำงานในเครื่องทั้งหมด ไม่ส่งสิ่งที่พิมพ์ออกไปไหน · ไม่ตรวจในช่องรหัสผ่าน · ใช้กับโปรแกรมที่เปิดแบบผู้ดูแลระบบ (Run as administrator) ไม่ได้")
    g.SetFont("s10 norm")
    g.Add("Button", "w140 x328 y+16 Default", "เริ่มใช้งาน").OnEvent("Click", (*) => g.Destroy())
    g.Show()
}

; ---------- สนับสนุนผู้พัฒนา (แสดง QR พร้อมเพย์ จากไฟล์ donate-qr.png) ----------
ShowDonate(*) {
    static g := 0
    try g.Destroy()
    g := Gui("+AlwaysOnTop -MinimizeBox", "สนับสนุน สลับให้")
    g.BackColor := "FFFFFF"
    g.MarginX := 24, g.MarginY := 20
    g.SetFont("s12 bold c1A1A1A", "Leelawadee UI")
    g.Add("Text", "w300 Center", "ขอบคุณที่ใช้ สลับให้")
    g.SetFont("s10 norm c3C4043", "Leelawadee UI")
    g.Add("Text", "w300 Center y+6", "ถ้าแอปนี้ช่วยประหยัดเวลาได้ สนับสนุนผู้พัฒนาได้ตามใจ`nสแกนด้วยแอปธนาคารใดก็ได้ (พร้อมเพย์)")
    g.Add("Picture", "w300 h-1 y+12", A_ScriptDir "\donate-qr.png")
    g.SetFont("s9 c5F646B", "Leelawadee UI")
    g.Add("Text", "w300 Center y+10", "แอปใช้ได้ฟรีทุกฟีเจอร์ ไม่สนับสนุนก็ใช้ได้เหมือนเดิม")
    g.Add("Button", "w120 x114 y+12 Default", "ปิด").OnEvent("Click", (*) => g.Destroy())
    g.Show()
}

; ---------- โปรแกรมที่เปิดแบบผู้ดูแลระบบ: Windows ไม่ให้แอปทั่วไปดักหรือส่งปุ่มเข้าไป จึงแจ้งผู้ใช้ครั้งเดียวต่อโปรแกรม ----------
WatchElevated() {
    static lastHwnd := 0, warned := Map()
    if (A_IsAdmin || !Enabled)
        return
    try {
        hwnd := WinExist("A")
        if (!hwnd || hwnd = lastHwnd)
            return
        lastHwnd := hwnd
        if !IsElevated(hwnd)
            return
        pn := WinGetProcessName("ahk_id " hwnd)
        if warned.Has(pn)
            return
        warned[pn] := true
        TrayTip("Windows ไม่อนุญาตให้แอปทั่วไปช่วยแก้ข้อความในโปรแกรมที่เปิดแบบผู้ดูแลระบบ (" pn ")", "สลับให้ ใช้กับหน้าต่างนี้ไม่ได้", "Iconi")
    }
}

IsElevated(hwnd) {
    pid := WinGetPID("ahk_id " hwnd)
    if (pid = DllCall("GetCurrentProcessId"))
        return false
    h := DllCall("OpenProcess", "UInt", 0x1000, "Int", 0, "UInt", pid, "Ptr")   ; PROCESS_QUERY_LIMITED_INFORMATION
    if !h
        return false
    tok := 0, elev := 0, ret := 0
    if DllCall("advapi32\OpenProcessToken", "Ptr", h, "UInt", 8, "Ptr*", &tok) {
        DllCall("advapi32\GetTokenInformation", "Ptr", tok, "Int", 20, "UInt*", &elev, "UInt", 4, "UInt*", &ret)   ; TokenElevation
        DllCall("CloseHandle", "Ptr", tok)
    } else {
        elev := 1                                      ; เปิด token ไม่ได้ = โปรแกรมสิทธิ์สูงกว่า
    }
    DllCall("CloseHandle", "Ptr", h)
    return elev != 0
}

; ---------- ปุ่ม ~ ที่ใช้สลับภาษา: Windows ไม่ได้พิมพ์ตัวอักษรลงจอ แต่ตัวดักปุ่มอาจได้ "_" หรือ "`" มา ----------
; ถ้าภาษาแป้นเปลี่ยนจริง ให้ตัดตัวอักษรที่ไม่ได้ขึ้นจอทิ้ง (เคยทำให้เกิด "๘" นำหน้าคำ)
CurrentHKL() {
    try {
        tid := DllCall("GetWindowThreadProcessId", "Ptr", WinExist("A"), "Ptr", 0, "UInt")
        return DllCall("GetKeyboardLayout", "UInt", tid, "Ptr")
    }
    return 0
}

CheckGrave() {
    global GravePending
    g := GravePending
    if (!IsObject(g) || g.ch = "")
        return
    h := CurrentHKL()
    if (h && h != g.hkl) {
        DropGraveChar()
        GravePending := 0
    }                                    ; ยังไม่แน่ใจ: รอดูตัวอักษรถัดไปใน OnChar
}
; ลบตัว _ % ` ~ ที่ปุ่มสลับภาษาแอบใส่ไว้ในบัฟเฟอร์ (บนจอไม่มีตัวนี้)
DropGraveChar() {
    global Buf, GravePending
    g := GravePending
    if (!IsObject(g) || !g.at || SubStr(Buf, g.at, 1) !== g.ch)
        return
    Buf := SubStr(Buf, 1, g.at - 1) SubStr(Buf, g.at + 1)
    SetTimer(Check, -CHECK_DELAY)
}
; ตัวอักษรนี้มาจากแป้นภาษาไหน ("" = บอกไม่ได้ เช่น เว้นวรรค จุด จุลภาค)
CharLayout(ch) {
    if RegExMatch(ch, "[\x{0E00}-\x{0E7F}]")
        return "th"
    if RegExMatch(ch, "[A-Za-z0-9;'\[\]\\=``~!@#$^&*{}|:<>]")
        return "en"
    return ""
}
