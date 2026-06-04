-------------------------------------------------------------------------------
-- SCRIPT NAME                        : Prefer.lua
-- CREATOR                            : Yasuyuki Takahashi
-- DATE MODIFIED                      : 2025-11-02
-- DEPENDS ON                         : DaVinci Resolve Studio version
-- SUPPORTED DaVinci Resolve VERSION  : 20.1 or later
-- SCRIPT VERSION                     : 1.0.0
-------------------------------------------------------------------------------

-- 現在のスクリプトのディレクトリを取得
local script_path = debug.getinfo(1, "S").source:sub(2)  -- @マークを削除
local script_dir = script_path:match("(.*[/\\])")

-- Prefer.exeのフルパスを構築
local prefer_exe = script_dir .. "../../../../davinci/Prefersetting/Prefer.exe"

local script = {
	name = "環境設定のリセット",
	version = "1.0.0",
	window_id = "ResetConfirmDialog",
	ui = app.UIManager,
	dispatcher = bmd.UIDispatcher(app.UIManager)
}

local function createWindow()
	-- メインウインドウの準備
	local ui = script.ui
	local dispatcher = script.dispatcher
	local window_flags = {
		Window = true,
		CustomizeWindowHint = true,
		WindowCloseButtonHint = true,
		WindowMaximizeButtonHint = true,
		WindowStaysOnTopHint = true,
	}

	local window = dispatcher:AddDialog({
		ID = script.window_id,
		WindowTitle = script.name,
		WindowFlags = window_flags,
		Events = {
			Close = true,
		},

		ui:VGroup {

			ui:VGap(20),

			FixedSize = { 400, 150 },

			ui:HGroup {
				ui:HGap(10),
				ui:Label {
					ID = "LabelMessage",
					Text = "環境設定（システム/ユーザー）をリセットしますか？",
					Alignment = { AlignLeft = true },
				},
				ui:Label{ Weight = 15, Text = "" }
			},

			ui:VGap(30),

			ui:HGroup {
				ui:HGap(100),
				ui:Button {
					ID = "CancelButton",
					Text = "キャンセル",
					AutoDefault = false,
					Enabled = true,
					MinimumSize = {80, 30},
				},
				ui:HGap(10),
				ui:Button {
					ID = "OKButton",
					Text = "OK",
					AutoDefault = false,
					Default = true,
					Enabled = true,
					MinimumSize = {80, 30},
				}
			},

			ui:VGap(0),
		}
	})

	local window_items = window:GetItems()

	local function executePrefer()
		print("環境設定リセットを開始します...")
		
		-- ウィンドウを先に閉じる
		window:Hide()
		dispatcher:ExitLoop()
		
		-- 少し待機してからコマンド実行
		-- Prefer.exe -w を実行
		local command = '"' .. prefer_exe .. '" -w'
		print("実行コマンド: " .. command)
		
		local success, exit_type, exit_code = os.execute(command)
		
		if success then
			print("環境設定リセットが完了しました")
		else
			print("環境設定リセット中にエラーが発生しました")
			if exit_code then
				print("終了コード: " .. tostring(exit_code))
			end
			print("Prefer.exeプロセスを強制終了します...")
			
			-- Prefer.exeプロセスを強制終了
			local kill_command = 'taskkill /F /IM "Prefer.exe"'
			local kill_success = os.execute(kill_command)
			
			if kill_success then
				print("Prefer.exeプロセスを正常に終了しました")
			else
				print("Prefer.exeプロセスの終了に失敗しました")
			end
		end
	end

	window.On.CancelButton.Clicked = function(ev)
		print("キャンセルされました")
		dispatcher:ExitLoop()
	end

	window.On.OKButton.Clicked = function(ev)
		executePrefer()
	end

	window.On[script.window_id].Close = function(ev)
		print("ウィンドウが閉じられました")
		dispatcher:ExitLoop()
	end

	return window
end

local function main()
	local window = createWindow()
	if window ~= nil then
		window:Show()
		script.dispatcher:RunLoop()
	end
	print("スクリプトを終了します")
end

main()

-------------------------------------------------------------------------------
-- END
-------------------------------------------------------------------------------