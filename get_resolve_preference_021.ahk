;------------------------------------------------------------------------------
;-- NAME                            : Get_Resolve_Preference.ahk
;-- CREATOR                         : Yasuyuki Takahashi
;-- DATE MODIFIED                   : 2026-06-03 22:56
;-- DEPENDS ON                      : none
;-- SUPPORTED AUTOHOTKEY VERSION    : Version 2.0x 
;------------------------------------------------------------------------------
;DaVinci Resolve21.0に対応  環境設定のタブのUIAパス、設定項目のrootパスが変更された為修正

#include UIA.ahk

;XY座標でソート
SortByYThenX(arr) {
    ; バブルソート：Y昇順 → Yが同じならX昇順
    for i, _ in arr {
        for j, _ in arr {
            yi := arr[i]["Y"], yj := arr[j]["Y"]
            xi := arr[i]["X"], xj := arr[j]["X"]

            if (yi < yj || (yi = yj && xi < xj)) {
                temp := arr[i]
                arr[i] := arr[j]
                arr[j] := temp
            }
        }
    }
    return arr
}

;再帰的に設定項目を取得
GetAllNamesAndValues(resolve_el, sortedChildren, depth := 0) {

    for child in resolve_el.Children {
        typ1 := child.Type
        name := child.Name
        value := child.Value
        rect := child.GetCurrentPropertyValue(30001)
        x := rect[1]
        y := rect[2]
        state := ""
        try state :=  child.ToggleToggleState
        
        ; ラジオボタンの場合はIsSelectedプロパティを取得
        if (typ1 = "50013") {
            try {
                state := child.IsSelected ? "1" : "0"
            } catch {
                ; IsSelectedが取得できない場合のフォールバック
                try state := child.SelectionItemPattern.IsSelected ? "1" : "0"
            }
        }

        uiapath := ""
        try {
            ; 環境設定ウィンドウをルートとしてパス取得（QQ/QqQQRRQR/Q/QQK/ 形式を期待）
            global SettingsRoot
            if (SettingsRoot) {
                uiapath := SettingsRoot.GetUIAPath(child)
            } else {
                settingsWindow := UIA.ElementFromHandle("環境設定 ahk_exe Resolve.exe")
                uiapath := settingsWindow.GetUIAPath(child)
            }
        } catch {
            try {
                ; フォールバック: resolve_elからの相対パス
                uiapath := resolve_el.GetUIAPath(child)
                uiapath := "REL:" . uiapath
            } catch Error as e {
                uiapath := "取得失敗: " . e.Message
            }
        }

        if (typ1 = "50020" || typ1 = "50003" || typ1 = "50002" || typ1 = "50004" || typ1 = "50013"|| typ1 = "50016" || typ1 = "50024" || typ1 = "50034")  {
            sortedChildren.Push(Map("Type", typ1,"Name", name,"Value", value,"X", x,"Y", y,"State", state,"Depth", depth,"UIAPath", uiapath))
        }

        ;子要素があったら再帰呼び出し
        if child.Children.Length > 0 {
            GetAllNamesAndValues(child, sortedChildren, depth + 1)
        }
    }
}

;テキストファイルへ出力
OutputChildren(sortedChildren,logfile){

    ; XY座標で昇順ソート
    sortedChildren := SortByYThenX(sortedChildren)

    ; ソートされた順に出力
    for item in sortedChildren {
        typ1 := item["Type"]
        name := item["Name"]
        value := item["Value"]
        state := item["State"]
        uiaPath := item["UIAPath"]

        ;項目名のテキスト（深さ5）の場合は項目名のみ書込み
        if (typ1 = "50020" && item["Depth"] = 5) {
            FileAppend("    {" name "}`n", logfile)
            continue ;次のitemへ
        }

        ;設定値とUIAパスの書込み（QQ/QqQQRRQR/Q/QQK/ 形式を期待）
        if typ1 = "50020" {
            FileAppend("`tText  : " name "`tPath: " uiaPath "`n", logfile)
        }
        if typ1 = "50003" {
            FileAppend("`tCombo : " value "`tPath: " uiaPath "`n", logfile)
        }
        if typ1 = "50002" {
            FileAppend("`tCheck : " state "," name "`tPath: " uiaPath "`n", logfile)
        }
        if typ1 = "50004" {
            FileAppend("`tEdit  : " value "`tPath: " uiaPath "`n", logfile)
        }
        if typ1 = "50013" {
            FileAppend("`tRadio : " state "`tPath: " uiaPath "`n", logfile)
        }
        if typ1 = "50016" {
            FileAppend("`tSpin  : " value "`tPath: " uiaPath "`n", logfile)
        }
        if typ1 = "50034" {
            FileAppend("`tHead  : " name "`tPath: " uiaPath "`n", logfile)
        }
        if typ1 = "50024" {
            FileAppend("`titem  : " name "`tPath: " uiaPath "`n", logfile)
        }
    }
}


; 環境設定ウィンドウを開く関数
EnsureSettingsWindowOpen() {
    ; 環境設定画面が開かれているかチェック
    try {
        ResolveEl := UIA.ElementFromHandle("環境設定 ahk_exe Resolve.exe") 
        ; パス形式統一のため、環境設定ウィンドウをグローバル変数として保存
        global SettingsRoot := ResolveEl
        return ResolveEl
    } catch {
        ; 環境設定が開かれていない場合、DaVinci ResolveをアクティブにしてからCtrl+,で開く
        OutputDebug("環境設定が開かれていません。DaVinci Resolveをアクティブにしてから開きます...")
        
        ; DaVinci Resolveのメインウィンドウをアクティブにする
        try {
            WinActivate("ahk_exe Resolve.exe")
            Sleep(200)  ; アクティブ化を待機
            OutputDebug("DaVinci Resolveをアクティブにしました")
        } catch {
            OutputDebug("DaVinci Resolveのアクティブ化に失敗しました")
        }
        
        ; Ctrl+,を送信して環境設定を開く
        Send("^,")
        
        ; 環境設定ウィンドウが開くまで待機（最大5秒）
        Loop 50 {
            Sleep(100)
            try {
                ResolveEl := UIA.ElementFromHandle("環境設定 ahk_exe Resolve.exe")
                global SettingsRoot := ResolveEl
                OutputDebug("環境設定ウィンドウを確認しました")
                return ResolveEl
            } catch {
                ; まだ開いていない場合は継続
            }
            
            if (A_Index = 50) {
                MsgBox("環境設定ウィンドウが開きませんでした。`nDaVinci Resolveが起動しているか確認してください。")
                return false
            }
        }
    }
}

GetSettings() {
    now := FormatTime("yyyy-MM-dd HH:mm:ss")
    logfile := A_ScriptDir "\" A_ComputerName "_Resolve_環境設定.txt"
    endFlagFile := A_ScriptDir "\read_end.txt"

    ; 実行開始時に終了フラグファイルを削除
    if FileExist(endFlagFile) {
        FileDelete(endFlagFile)
    }

    ; 既存ファイルがある場合は削除
    if FileExist(logfile) {
        FileDelete(logfile)
    }

    FileAppend("<DavinciResolve環境設定 取得結果>`n",logfile)
    FileAppend("`tPC名: " A_ComputerName "`n`t実行時刻: " now "`n", logfile)

    ; 環境設定ウィンドウを開く
    ResolveEl := EnsureSettingsWindowOpen()
    if (!ResolveEl) {
        ; エラー終了時も終了フラグを生成
        FileAppend("GetSettings completed with error: Settings window could not be opened`n", endFlagFile)
        return  ; ウィンドウが開けなかった場合は終了
    }

    ;環境設定－システムのPath
    SysArray := [
        "QQ/QqQQ87" ,  ;システム-メモリー＆GPU
        "QQ/QqQQ87q" , ;メディアストレージ
        "QQ/QqQQ87r" , ;デコードオプション
        "QQ/QqQQ87s" , ;ビデオ＆オーディオ入出力
        "QQ/QqQQ87t" , ;ビデオプラグイン
        "QQ/QqQQ87u" , ;オーディオプラグイン
        "QQ/QqQQ87v" , ;コントロールパネル
        "QQ/QqQQ87w"   ;一般
        ;"QQ/QqQ87x" , ;インターネットアカウント
        ;"QQ/QqQ87/" ;アドバンス
    ]

    ;環境設定ーユーザーのPath
    UsrArray := [
        "QQ/QqQQ87" ,  ;ユーザーインターフェース設定
        "QQ/QqQQ87q" , ;言語＆スペル
        "QQ/QqQQ87r" , ;プロジェクトの保存＆ロード
        "QQ/QqQQ87s" , ;キャッシュの管理
        "QQ/QqQQ87t" , ;編集
        "QQ/QqQQ87u" , ;カラー
        "QQ/QqQQ87v" , ;Fairlight
        "QQ/QqQQ87w" , ;再生設定
        "QQ/QqQQ87x"   ;コントロールパネル
        ;"QQ/QqQ87/" , ;メタデータ
    ]

    ;システムの設定取得・出力開始
    FileAppend("[システム]`tQQ/Q2`n", logfile)

    ;上部の「システム」を選択
    ResolveEl.ElementFromPath("QQ/Q2").ControlClick()
    root_el := ResolveEl.ElementFromPath("QQ/QqQQ/") ; 各設定値領域のroot
    sortedChildren := []

    ;システム設定の読み出し、出力
    loop SysArray.Length {
        ResolveEl.ElementFromPath(SysArray[A_Index]).ControlClick() ;左の大項目タブをクリック
        FileAppend("[" ResolveEl.ElementFromPath(SysArray[A_Index]).Name "]`t" SysArray[A_Index] "`n",logfile)
        GetAllNamesAndValues(root_el,sortedChildren) ;大項目内の設定を取得
        OutputChildren(sortedChildren, logfile) ;設定値の出力
        sortedChildren := [] ; 次の設定値のためにリセット
    }

    ;ユーザーの設定取得・出力開始
    FileAppend("[ユーザー]`tQQ/Q2/`n", logfile)

    ;上部の「ユーザー」を選択
    ResolveEl.ElementFromPath("QQ/Q2/").ControlClick()
    root_el := ResolveEl.ElementFromPath("QQ/QqQQ/") ; 再度パスを取得(無いと子要素が取得できない)
    sortedChildren := []

    ;ユーザー設定の読み出し、出力
    loop UsrArray.Length {
        ResolveEl.ElementFromPath(UsrArray[A_Index]).ControlClick()
        FileAppend("[" ResolveEl.ElementFromPath(UsrArray[A_Index]).Name "]`t" UsrArray[A_Index] "`n",logfile)
        GetAllNamesAndValues(root_el,sortedChildren)
        OutputChildren(sortedChildren, logfile)
        sortedChildren := [] ; 次の設定値のためにリセット
    }

    ;キャンセルボタンをクリック
    ResolveEl.ElementFromPath("QQ/Q/0").ControlClick()
    Sleep(100)

    ; 実行終了時に終了フラグファイルを生成
    endTime := FormatTime("yyyy-MM-dd HH:mm:ss")
    flagContent := "GetSettings completed successfully`n"
    flagContent .= "Start time: " . now . "`n"
    flagContent .= "End time: " . endTime . "`n"
    flagContent .= "Output file: " . logfile . "`n"
    flagContent .= "PC name: " . A_ComputerName . "`n"
    FileAppend(flagContent, endFlagFile)

    ; 処理完了メッセージ
    MsgBox("環境設定の取得が完了しました。`n`n出力ファイル: " . logfile . "`n実行時刻: " . now, "設定取得完了", "0x40")

}

; デバッグログ出力関数
LogDebug(message, debugFile) {
    now := FormatTime("HH:mm:ss.fff")
    FileAppend("[" . now . "] " . message . "`n", debugFile)
}

; リファレンスファイルから設定を適用する関数
ApplySettings() {
    refFile := A_ScriptDir "\Resolve_環境設定_Ref.txt"
    debugFile := A_ScriptDir "\outputdebug.txt"
    endFlagFile := A_ScriptDir "\write_end.txt"
    
    ; 実行開始時に終了フラグファイルを削除
    if FileExist(endFlagFile) {
        FileDelete(endFlagFile)
    }
    
    ; デバッグファイルを初期化
    if FileExist(debugFile) {
        FileDelete(debugFile)
    }
    
    ; ファイルが存在するかチェック
    if !FileExist(refFile) {
        MsgBox("リファレンスファイルが見つかりません: " . refFile)
        ; エラー終了時も終了フラグを生成
        FileAppend("ApplySettings completed with error: Reference file not found`n", endFlagFile)
        return
    }
    
    ; 環境設定ウィンドウを開く
    ResolveEl := EnsureSettingsWindowOpen()
    if (!ResolveEl) {
        ; エラー終了時も終了フラグを生成
        FileAppend("ApplySettings completed with error: Settings window could not be opened`n", endFlagFile)
        return  ; ウィンドウが開けなかった場合は終了
    }
    
    LogDebug("設定適用を開始します。リファレンスファイル: " . refFile, debugFile)
    
    ; ファイルを読み込み、行を処理
    fileContent := FileRead(refFile)
    lines := StrSplit(fileContent, "`n")
    
    changeCount := 0
    comboCount := 0
    editCount := 0
    spinCount := 0
    textCount := 0
    radioCount := 0
    errorCount := 0
    clickCount := 0
    
    for lineNum, line in lines {
        line := Trim(line)
        
        ; "["から始まりパスを含む行の処理（セクション移動）
        if (SubStr(line, 1, 1) = "[" && InStr(line, "QQ/")) {
            ; パターンマッチング: [セクション名] パス
            if RegExMatch(line, "\[(.*?)\]\s*(.+)", &match) {
                sectionName := Trim(match[1])
                sectionPath := Trim(match[2])
                
                try {
                    ; セクションのパスをクリック（画面切り替え）
                    ResolveEl.ElementFromPath(sectionPath).ControlClick()
                    clickCount++
                    LogDebug("セクション切り替え: " . sectionName . " -> " . sectionPath, debugFile)
                    
                    ; UI更新待機
                    Sleep(50)
                    
                } catch Error as e {
                    errorCount++
                    LogDebug("セクションクリックエラー (行" . lineNum . "): " . e.Message . " パス: " . sectionPath, debugFile)
                }
            }
        }
        ; "Combo :" を含む行の処理（コンボボックス操作）
        else if InStr(line, "Combo :") {
            ; パターンマッチング: Combo : 値	Path: パス
            if RegExMatch(line, "Combo\s*:\s*(.+?)\s*Path:\s*(.+)$", &match) {
                targetValue := Trim(match[1])  ; 設定したい値
                comboPath := Trim(match[2])   ; コンボボックスのパス
                
                try {
                    ; コンボボックス要素を取得
                    comboElement := ResolveEl.ElementFromPath(comboPath)
                    
                    ; 現在の値を取得
                    currentValue := ""
                    try {
                        if (comboElement.ValuePattern) {
                            currentValue := comboElement.Value
                        } else if (comboElement.Name) {
                            currentValue := comboElement.Name
                        }
                        currentValue := Trim(currentValue)
                    } catch {
                        ; 現在の値が取得できない場合は処理を続行
                        currentValue := ""
                    }
                    
                    ; 現在の値と目標値が同じ場合はスキップ
                    if (currentValue == targetValue) {
                        LogDebug("Combo 変更不要　: " . comboPath . " -> " . targetValue, debugFile)
                        continue
                    }
                    
                    ; リストのパスを生成（コンボボックスパスの末尾に8を追加）
                    listPath := comboPath . "8"
                    
                    ; コンボボックスをクリックして展開
                    comboElement.Click()
                    Sleep(50)  ; 展開待機
                    
                    ; リスト要素を取得
                    listElement := ResolveEl.ElementFromPath(listPath)
                    
                    ; 目標値と一致する項目を検索
                    targetItem := listElement.FindElement({Name: targetValue}, "Children")
                    
                    if (targetItem) {
                        ; 項目をクリックして選択
                        targetItem.ControlClick()
                        comboCount++
                        LogDebug("Combo 変更適用　: " . comboPath . " (" . currentValue . " -> " . targetValue . ")", debugFile)
                        Sleep(100)
                    } else {
                        errorCount++
                        LogDebug("Combo 項目未発見: " . targetValue . " (パス: " . comboPath . ")", debugFile)
                    }
                    
                } catch Error as e {
                    errorCount++
                    LogDebug("Combo エラー　　: (行" . lineNum . "): " . e.Message . " パス: " . comboPath, debugFile)
                }
            }
        }
        ; "Edit :" を含む行の処理（エディットボックス操作）
        else if InStr(line, "Edit  :") {
            ; パターンマッチング: Edit : 値	Path: パス
            if RegExMatch(line, "Edit\s*:\s*(.+?)\s*Path:\s*(.+)$", &match) {
                targetValue := Trim(match[1])  ; 設定したい値
                editPath := Trim(match[2])     ; エディットボックスのパス
                LogDebug("Edit  目標値　　: " targetValue "`tPath: " editPath, debugFile)
                try {
                    ; エディットボックス要素を取得
                    editElement := ResolveEl.ElementFromPath(editPath)
                    
                    ; 現在の値を取得
                    currentValue := ""
                    try {
                        currentValue := editElement.Value
                    } catch {
                        ; Valueが取得できない場合はNameを試行
                        try currentValue := editElement.Name
                    }
                    
                    LogDebug("Edit  現在値　　: '" . currentValue . "' 目標値: '" . targetValue . "'", debugFile)
                    
                    ; 現在の値と目標値を比較
                    if (currentValue != targetValue) {
                        ; 値を変更
                        editElement.Value := targetValue
                        editCount++
                        LogDebug("Edit  変更適用　: " . editPath . " '" . currentValue . "' -> '" . targetValue . "'", debugFile)
                        Sleep(50)
                    } else {
                        LogDebug("Edit  変更不要　: " . editPath . " (既に目標値)", debugFile)
                    }
                    
                } catch Error as e {
                    errorCount++
                    LogDebug("Edit  エラー　　: (行" . lineNum . "): " . e.Message . " パス: " . editPath, debugFile)
                }
            }
        }
        ; "Spin :" を含む行の処理（スピンボックス操作）
        else if InStr(line, "Spin  :") {
            ; パターンマッチング: Spin : 値	Path: パス
            if RegExMatch(line, "Spin\s*:\s*(.+?)\s*Path:\s*(.+)$", &match) {
                targetValue := Trim(match[1])  ; 設定したい値
                spinPath := Trim(match[2])     ; スピンボックスのパス
                
                try {
                    ; スピンボックス要素を取得
                    spinElement := ResolveEl.ElementFromPath(spinPath)
                    
                    ; 現在の値を取得
                    currentValue := ""
                    try {
                        currentValue := spinElement.Value
                    } catch {
                        ; Valueが取得できない場合はNameを試行
                        try currentValue := spinElement.Name
                    }
                    
                    LogDebug("Spin  現在値　　: '" . currentValue . "' 目標値: '" . targetValue . "'", debugFile)
                    
                    ; 現在の値と目標値を比較
                    if (currentValue != targetValue) {
                        ; 値を変更
                        spinElement.Value := targetValue
                        spinCount++
                        LogDebug("Spin  変更適用　: " . spinPath . " '" . currentValue . "' -> '" . targetValue . "'", debugFile)
                        Sleep(50)
                    } else {
                        LogDebug("Spin  変更不要　: " . spinPath . " (既に目標値)", debugFile)
                    }
                    
                } catch Error as e {
                    errorCount++
                    LogDebug("Spin  エラー　: (行" . lineNum . "): " . e.Message . " パス: " . spinPath, debugFile)
                }
            }
        }
        ; "Text :" を含む行の処理（テキスト要素操作）
        else if InStr(line, "Text  :") {
            ; パターンマッチング: Text : 値	Path: パス
            if RegExMatch(line, "Text\s*:\s*(.+?)\s*Path:\s*(.+)$", &match) {
                targetValue := Trim(match[1])  ; 設定したい値
                textPath := Trim(match[2])     ; テキスト要素のパス
                
                ; targetValueが空白の場合はスキップ
                if (targetValue == "") {
                    continue
                }

                LogDebug("Text  対象　　　: " . targetValue . "	Path: " . textPath, debugFile)

                try {
                    ; テキスト要素を取得
                    textElement := ResolveEl.ElementFromPath(textPath)
                    
                    ; 現在の値を取得（複数の方法を試行）
                    currentValue := ""
                    getMethod := ""
                    
                    ; 方法1: Valueプロパティを試行
                    try {
                        currentValue := textElement.Value
                        if (currentValue != "") {
                            getMethod := "方法1(Value)"
                        }
                    }
                    
                    ; 方法2: Valueが空またはエラーの場合、Nameを試行
                    if (currentValue == "" || !IsSet(currentValue)) {
                        try {
                            currentValue := textElement.Name
                            if (currentValue != "") {
                                getMethod := "方法2(Name)"
                            }
                        }
                    }
                    
                    ; 方法3: ValuePatternを試行
                    if (currentValue == "" || !IsSet(currentValue)) {
                        try {
                            if (textElement.ValuePattern) {
                                currentValue := textElement.ValuePattern.Value
                                if (currentValue != "") {
                                    getMethod := "方法3(ValuePattern)"
                                }
                            }
                        }
                    }
                    
                    ; 方法4: LegacyIAccessiblePatternを試行
                    if (currentValue == "" || !IsSet(currentValue)) {
                        try {
                            if (textElement.LegacyIAccessiblePattern) {
                                currentValue := textElement.LegacyIAccessiblePattern.Value
                                if (currentValue != "") {
                                    getMethod := "方法4(LegacyIAccessible)"
                                }
                            }
                        }
                    }
                    
                    ; 取得結果をログ出力
                    if (getMethod != "") {
                        LogDebug("Text  現在値　　: '" . currentValue . "' 目標値: '" . targetValue . "' " . getMethod, debugFile)
                    } else {
                        LogDebug("Text  現在値　　: 取得失敗 目標値: '" . targetValue . "'", debugFile)
                    }
                    
                    ; 現在の値と目標値を比較（現在値が取得できた場合のみ）
                    if (currentValue != "" && currentValue != targetValue) {
                        ; テキスト要素をクリックして編集モードに
                        textElement.ControlClick()
                        Sleep(50)
                        
                        ; 既存の値をクリア（Ctrl+A → Delete）
                        Send("^a")
                        Sleep(50)
                        Send("{Delete}")
                        Sleep(50)

                        ; 新しい値を入力
                        Send(targetValue)
                        Sleep(50)

                        ; Enterキーで確定
                        Send("{Enter}")
                        Sleep(50)

                        textCount++
                        LogDebug("Text  変更適用　: " . textPath . " '" . currentValue . "' -> '" . targetValue . "'", debugFile)
                        
                    } else {
                        LogDebug("Text  変更不要　: " . textPath . " (既に目標値)", debugFile)
                    }
                    
                } catch Error as e {
                    errorCount++
                    LogDebug("Text  エラー　　: (行" . lineNum . "): " . e.Message . " パス: " . textPath, debugFile)
                }
            }
        }
        ; "Check :" を含む行の処理（チェックボックス操作）
        else if InStr(line, "Check :") {
            ; パターンマッチング: Check : 値,名前	Path: パス
            if RegExMatch(line, "Check\s*:\s*([01]),.*?Path:\s*(.+)$", &match) {
                targetState := match[1]  ; "1" または "0"
                controlPath := Trim(match[2])  ; UIAパス
                
                try {
                    ; 指定されたパスの要素を取得
                    element := ResolveEl.ElementFromPath(controlPath)
                    
                    ; TogglePatternが利用可能か確認
                    if element.GetPropertyValue(UIA.Property.IsTogglePatternAvailable) {
                        currentState := element.ToggleToggleState
                        
                        ; 目標状態を設定
                        if (targetState = "1") {
                            ; ON (1) にしたい場合
                            targetToggleState := UIA.ToggleState.On
                        } else {
                            ; OFF (0) にしたい場合
                            targetToggleState := UIA.ToggleState.Off
                        }
                        
                        ; 現在の状態と目標状態を比較
                        if (currentState != targetToggleState) {
                            element.TogglePattern.Toggle()
                            changeCount++
                            LogDebug("Check 変更適用　: " . controlPath . " " . currentState . " -> " . targetToggleState, debugFile)
                            
                            ; 少し待機（UI更新のため）
                            Sleep(100)
                            
                            ; 変更後の状態を確認（デバッグ用）
                            try {
                                newState := element.ToggleToggleState
                                LogDebug("Check 変更結果　: " . newState . " (目標: " . targetToggleState . ")", debugFile)
                                
                                ; まだ目標状態でない場合、もう一度Toggle
                                if (newState != targetToggleState && newState != UIA.ToggleState.Indeterminate) {
                                    element.TogglePattern.Toggle()
                                    Sleep(100)
                                    finalState := element.ToggleToggleState
                                    LogDebug("Check 再変更結果: " . finalState, debugFile)
                                }
                            } catch {
                                ; 状態確認でエラーが出ても処理続行
                            }
                        } else {
                            LogDebug("Check 変更不要　: " . controlPath . " (既に目標状態: " . currentState . ")", debugFile)
                        }
                        
                    } else {
                        ; TogglePatternがない場合は通常クリック
                        element.Click()
                        changeCount++
                        Sleep(50)
                    }
                    
                } catch Error as e {
                    errorCount++
                    LogDebug("Check エラー　　　: (行" . lineNum . "): " . e.Message . " パス: " . controlPath, debugFile)
                }
            }
        }
        ; "Radio :" を含む行の処理（ラジオボタン操作）
        else if InStr(line, "Radio :") {
            if RegExMatch(line, "Radio\s*:\s*([01])\s*Path:\s*(.+)$", &match) {
                targetState := match[1]  ; "1" (選択) または "0" (非選択)
                radioPath := Trim(match[2])
                
                try {
                    radioElement := ResolveEl.ElementFromPath(radioPath)
                    
                    ; 現在の選択状態を取得
                    currentSelected := false
                    try {
                        currentSelected := radioElement.IsSelected
                    } catch {
                        ; IsSelectedが取得できない場合のフォールバック
                        try currentSelected := radioElement.SelectionItemPattern.IsSelected
                    }
                    
                    LogDebug("Radio 現在値　　: " . (currentSelected ? "1" : "0") . " 目標: " . targetState . " パス: " . radioPath, debugFile)
                    
                    ; 目標状態と比較
                    if (targetState = "1" && !currentSelected) {
                        ; 選択する
                        try {
                            radioElement.SelectionItemPattern.Select()
                            radioCount++
                            LogDebug("Radio 変更適用　: " . radioPath, debugFile)
                            Sleep(100)
                        } catch Error as e2 {
                            ; SelectionItemPatternが使えない場合はクリック
                            radioElement.ControlClick()
                            radioCount++
                            LogDebug("Radio 変更適用（クリック）: " . radioPath, debugFile)
                            Sleep(100)
                        }
                    } else if (targetState = "0" && currentSelected) {
                        ; ラジオボタンは通常、他のボタンを選択することで非選択にする
                        LogDebug("Radio 非選択要求（他ボタン選択が必要）: " . radioPath, debugFile)
                    } else {
                        LogDebug("Radio 変更不要　: " . radioPath . " (既に目標状態)", debugFile)
                    }
                    
                } catch Error as e {
                    errorCount++
                    LogDebug("Radio エラー　　: (行" . lineNum . "): " . e.Message . " パス: " . radioPath, debugFile)
                }
            }
        }
    }
    
    ; 処理完了ログ
    LogDebug("設定適用処理が完了しました", debugFile)
    LogDebug("セクション切り替え: " . clickCount . " 件", debugFile)
    LogDebug("Check 変更: " . changeCount . " 件", debugFile)
    LogDebug("Combo 変更: " . comboCount . " 件", debugFile)
    LogDebug("Edit  変更: " . editCount . " 件", debugFile)
    LogDebug("Spin  変更: " . spinCount . " 件", debugFile)
    LogDebug("Text  変更: " . textCount . " 件", debugFile)
    LogDebug("Radio 変更: " . radioCount . " 件", debugFile)
    LogDebug("エラー件数: " . errorCount . " 件", debugFile)
    
    ; 結果表示
    result := "設定適用完了`n"
    result .= "セクション切り替え: " . clickCount . "`n"
    result .= "チェックボックス変更: " . changeCount . "`n"
    result .= "コンボボックス変更: " . comboCount . "`n"
    result .= "エディットボックス変更: " . editCount . "`n"
    result .= "スピンボックス変更: " . spinCount . "`n"
    result .= "テキスト要素変更: " . textCount . "`n"
    result .= "ラジオボタン変更: " . radioCount . "`n"
    if errorCount > 0 {
        result .= "エラー件数: " . errorCount . "`n"
    }
    result .= "`n詳細ログ: " . debugFile

    ;保存ボタンをクリック
    ResolveEl.ElementFromPath("QQ/Q/0/").ControlClick()
    Sleep(100)
    
    ; QQ要素が存在する場合のみSetFocusを実行
    try {
        qqElement := ResolveEl.ElementFromPath("QQ")
        qqElement.SetFocus()
        Sleep(100)
        Send(" ")
    } 

    ; 実行終了時に終了フラグファイルを生成
    now := FormatTime("yyyy-MM-dd HH:mm:ss")
    flagContent := "ApplySettings completed successfully`n"
    flagContent .= "Execution time: " . now . "`n"
    flagContent .= "Changes applied: " . (changeCount + comboCount + editCount + spinCount + textCount + radioCount) . "`n"
    flagContent .= "Error count: " . errorCount . "`n"
    FileAppend(flagContent, endFlagFile)
    
    LogDebug("終了フラグファイルを生成しました: " . endFlagFile, debugFile)

    MsgBox(result)
}


; GUIを作成して表示する関数
CreateGUI() {
    ; GUIウィンドウを作成
    myGui := Gui("+Resize", "Prefer v1.0.2")
    myGui.MarginX := 15
    myGui.MarginY := 15
    
    ; GUI全体のデフォルトフォントをMeiryoに設定
    myGui.SetFont("s9", "Meiryo")
    
    ; タイトルテキスト
    myGui.Add("Text", "w400 Center", "DaVinci Resolve 環境設定管理ツール").SetFont("s10 Bold", "Meiryo")
    
    ; 説明テキスト
    myGui.Add("Text", "xm w400 +Wrap", 
        "このツールはDaVinci Resolveの環境設定を取得・適用します。`n" .
        "環境設定ウィンドウが開いていない場合は自動で開きます。")
    
    ; セパレータ
    myGui.Add("Text", "xm w400 0x10")  ; 水平線
    
    ; 設定取得ボタン
    btnGetSettings := myGui.Add("Button", "xm w400 h40", "📄 設定取得")
    btnGetSettings.SetFont("s9", "Meiryo")
    btnGetSettings.OnEvent("Click", (*) => GetSettings())
    
    ; 説明テキスト1
    myGui.Add("Text", "xm w400 +Wrap", 
        "現在のDaVinci Resolveの環境設定をすべて取得し、" .
        "「{コンピューター名}_Resolve_環境設定.txt」ファイルに出力します。")
    
    ; 空白
    myGui.Add("Text", "xm w400 h10", "")
    
    ; 設定適用ボタン
    btnApplySettings := myGui.Add("Button", "xm w400 h40", "⚙️ 設定適用")
    btnApplySettings.SetFont("s9", "Meiryo")
    btnApplySettings.OnEvent("Click", (*) => ApplySettings())
    
    ; 説明テキスト2
    myGui.Add("Text", "xm w400 +Wrap", 
        "「Resolve_環境設定_Ref.txt」ファイルから設定を読み込み、" .
        "DaVinci Resolveの環境設定に適用します。")
    
    ; セパレータ
    myGui.Add("Text", "xm w400 0x10")  ; 水平線
    
    ; 情報表示エリア
    myGui.Add("Text", "xm w400 Center", "対応コントロール").SetFont("s9 Bold", "Meiryo")
    myGui.Add("Text", "xm w400 +Wrap", 
        "✅ チェックボックス  📋 コンボボックス  ✏️ エディットボックス`n" .
        "🔢 スピンボックス  📝 テキスト要素  🔘 ラジオボタン")
    
    ; 空白
    myGui.Add("Text", "xm w400 h10", "")
    
    ; ファイル情報
    myGui.Add("Text", "xm w400 Center", "ファイル情報").SetFont("s9 Bold", "Meiryo")
    myGui.Add("Text", "xm w400 +Wrap", 
        "設定ファイル場所: " . A_ScriptDir . "`n" .
        "出力ファイル: {コンピューター名}_Resolve_環境設定.txt`n" .
        "参照ファイル: Resolve_環境設定_Ref.txt" )
    
    ; 閉じるボタン
    btnClose := myGui.Add("Button", "xm w400 h30", "閉じる")
    btnClose.OnEvent("Click", (*) => ExitApp())
    
    ; ウィンドウの×ボタンでも終了するように設定
    myGui.OnEvent("Close", (*) => ExitApp())
    
    ; ウィンドウサイズを調整
    myGui.Show("w430 h670")
    
    return myGui
}



; GUI表示用ホットキー（Ctrl+G）
^g::CreateGUI()

;ALT　+ f　で環境設定の情報取得
!f::
{
    GetSettings()
}


;ALT + p でリファレンスファイルから設定変更
!p::
{
    ApplySettings()
}

;テスト用
!m::
{
    ResolveEl := EnsureSettingsWindowOpen()
    if (!ResolveEl) {
        return  ; ウィンドウが開けなかった場合は終了
    }
    ;キャンセルボタンをクリック
    ;ResolveEl.ElementFromPath("QQ/Q/0").ControlClick()
    ;保存ボタンをクリック
    ResolveEl.ElementFromPath("QQ/Q/0/").ControlClick()
    Sleep(100)
    ResolveEl.ElementFromPath("QQ").SetFocus()
    Sleep(100)
    Send(" ")
}
;リロード用
!r::
{
    OutputDebug "-Reload-"
    reload
}

; コマンドライン引数処理
ProcessCommandLineArgs() {
    ; 引数の個数を確認
    if (A_Args.Length = 0) {
        ; 引数なしの場合はGUIを表示
        CreateGUI()
        return
    }
    
    ; 最初の引数を取得
    arg := A_Args[1]
    
    ; 引数に応じて処理を実行
    switch arg {
        case "-r":
            ; 環境設定取得
            OutputDebug("コマンドライン実行: 環境設定取得開始")
            GetSettings()
            OutputDebug("コマンドライン実行: 環境設定取得完了")
            ; 処理完了後にプログラム終了
            ExitApp(0)
            
        case "-w":
            ; 環境設定適用
            OutputDebug("コマンドライン実行: 環境設定適用開始")
            ApplySettings()
            OutputDebug("コマンドライン実行: 環境設定適用完了")
            ; 処理完了後にプログラム終了
            ExitApp(0)
            
        case "-g":
            ; GUI表示
            OutputDebug("コマンドライン実行: GUI表示")
            CreateGUI()
            
        default:
            ; 不正な引数の場合は何も表示せずに終了
            ; コンソールアプリケーションとして動作しているため、
            ; 標準エラー出力に簡潔なメッセージを出力して終了
            DllCall("AllocConsole") ; コンソールを割り当てる
            FileAppend("Hello from AutoHotkey`n", "*") ; 標準出力に書き込む
            ExitApp(1)
    }
}

; スクリプト起動時の初期化
if (A_IsCompiled) {
    ; .exeファイル実行時はコマンドライン引数処理
    ProcessCommandLineArgs()
} else {
    ; .ahkファイル実行時はGUIを表示（デバッグ用）
    CreateGUI()
}

; スクリプト(.ahk)実行時にコマンドライン引数をテストしたい場合は下記のコメントアウトを外す
; ProcessCommandLineArgs()
