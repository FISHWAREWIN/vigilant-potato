-- Tabs\Settings\Menu.luau
return function(Ctx)
Ctx = Ctx or shared.__AstraCtx
local Svc, H = Ctx.Services, Ctx.Helpers
local Players, ReplicatedStorage, RunService = Svc.Players, Svc.ReplicatedStorage, Svc.RunService
local Lighting, TweenService, UserInputService = Svc.Lighting, Svc.TweenService, Svc.UserInputService
local HttpService, GuiService, GuiInset = Svc.HttpService, Svc.GuiService, Svc.GuiInset
local LocalPlayer, Mouse, Workspace, Camera = Svc.LocalPlayer, Svc.Mouse, Svc.Workspace, Svc.Camera
local Window, Library, cheat, Drawing, Notify = Ctx.Window, Ctx.Library, Ctx.cheat, Ctx.Drawing, Ctx.Notify
local LPH_JIT_MAX, LPH_NO_VIRTUALIZE = Ctx.LPH_JIT_MAX, Ctx.LPH_NO_VIRTUALIZE
local S, coincide, silent_aim, globals = Ctx.State, Ctx.coincide, Ctx.silent_aim, Ctx.globals
local Pages, SubTabs, Fn = Ctx.Pages, Ctx.SubTabs, Ctx.Fn
local _Vector2new, _IsKeyDown, _WorldToViewportPoint = H._Vector2new, H._IsKeyDown, H._WorldToViewportPoint
local SettingsMenuSub = SubTabs.Settings.Menu

do
	local MenuSettings = SettingsMenuSub:AddSection("Left", "Menu")
	local MenuBind = MenuSettings:AddToggle({ Flag = "Settings_MenuKeyToggle", Title = "Menu Keybind", Default = true })
	MenuBind:AddKeybind({
		Flag = "MenuKeybind",
		Default = Window.ToggleKey,
		SyncToggle = false,
		ChangedCallback = function(newKey)
			if typeof(newKey) == "EnumItem" and (newKey :: EnumItem).EnumType == Enum.KeyCode then
				Window.ToggleKey = newKey :: Enum.KeyCode
			end
		end,
	})
	local AccentToggle = MenuSettings:AddToggle({ Flag = "Settings_AccentToggle", Title = "Accent Color", Default = true })
	AccentToggle:AddColorPicker({
		Flag = "Settings_AccentColor",
		Default = Window.Theme.Accent,
		Callback = function(c)
			Window:SetThemeColor("Accent", c)
			Library.Theme.Accent = c
		end,
	})
	MenuSettings:AddButton("Unload Menu", function()
		Window:Unload()
	end)
end

end
