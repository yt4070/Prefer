-------------------------------------------------------------------------------
-- SCRIPT NAME                        : Prunus KB.lua
-- CREATOR                            : yamaq
-- DATE MODIFIED                      : 2025-08-10 15:19:53
-- DEPENDS ON                         : DaVinci Resolve Studio version
-- SUPPORTED DaVinci Resolve VERSION  : 20.1 or later
-- SUPPORTED Windows OS VERSION       : 11.x or later
-- SCRIPT VERSION                     : 1.0.2
-------------------------------------------------------------------------------

local script = {
	name = "Prunu KB",
	version = "1.0.2",
	window_id = "Prunus KB",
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

			FixedSize = { 320, 130 },

			ui:HGroup {
				ui:HGap(10),
				ui:Label {
					ID = "LabelMessage",
					Text = "Prunsキーボード設定ファイルを、デスクトップにコピーします。",
					Alignment = { AlignLeft = true },
				},
				ui:Label{ Weight = 15, Text = "" }
			},

			ui:VGap(30),

			ui:HGroup {
				ui:HGap(100),
				ui:Button {
					ID = "CancelButton",
					Text = "Cancel",
					AutoDefault = false,
					Enabled = true,
					MinimumSize = {60, 20},
				},
				ui:HGap(10),
				ui:Button {
					ID = "OKButton",
					Text = "OK",
					AutoDefault = false,
					Default = true,
					Enabled = true,
					MinimumSize = {70, 20},
				}
			},

			ui:VGap(0),
		}
	})

	local window_items = window:GetItems()

	local function copyFile()
		local sourceFile = [[C:\ProgramData\Blackmagic Design\DaVinci Resolve\davinci\Preset\KeyboardSettings\Prunus.txt]]
		local destinationFile = os.getenv("USERPROFILE") .. [[\\Desktop\Prunus.txt]]

		-- Windowsのcopyコマンドを使用してファイルをコピー
		local command = string.format('copy /Y "%s" "%s"', sourceFile, destinationFile)
		local result = os.execute(command)

		-- 実行結果の確認
		if not result then
			print("コピーでエラーが発生しました。")
		end
	end

	window.On.CancelButton.Clicked = function(ev)
		dispatcher:ExitLoop()
	end

	window.On.OKButton.Clicked = function(ev)
		copyFile()
		dispatcher:ExitLoop()
	end

	window.On[script.window_id].Close = function(ev)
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
end


main()


-------------------------------------------------------------------------------
-- END
-------------------------------------------------------------------------------
