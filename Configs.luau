-- Tabs\Settings\Configs.luau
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
local SettingsConfigsSub = SubTabs.Settings.Configs

do
	local ConfigSection = SettingsConfigsSub:AddSection("Left", "Configs")
	local savedConfigs = {}
	local hasFS = (type(isfolder) == "function" and type(makefolder) == "function" and type(writefile) == "function" and type(readfile) == "function" and type(listfiles) == "function" and type(isfile) == "function")
	local cfgFolder = "Astra.WTF/Configs"
	local function validConfigName(value)
		if type(value) ~= "string" then return nil, "Config name must be text" end
		if value == "" then value = "default" end
		if value == "." or value == ".." or value:find("[<>:\"/\\|?*%c]") or value:find("[%. ]$") then
			return nil, "Config name must be a valid basename"
		end
		return value
	end
	if hasFS then
		pcall(function()
			if not isfolder("Astra.WTF") then makefolder("Astra.WTF") end
			if not isfolder(cfgFolder) then makefolder(cfgFolder) end
		end)
	end
	local ConfigNameBox = ConfigSection:AddTextbox({ Flag = "Config_Name", Title = "Config Name", Default = "default", Placeholder = "Enter name..." })
	local ConfigSelect = ConfigSection:AddDropdown({ Flag = "Config_Selected", Title = "Saved Configs", Values = { "default" }, Default = "default" })
	local function refreshConfigs()
		local names = {}
		if hasFS then
			pcall(function()
				for _, path in ipairs(listfiles(cfgFolder)) do
					local base = path:match("([^/\\]+)%.json$")
					if base then table.insert(names, base) end
				end
			end)
		else
			for k in pairs(savedConfigs) do table.insert(names, k) end
		end
		table.sort(names)
		if #names == 0 then names = { "default" } end
		ConfigSelect:SetValues(names)
	end
	refreshConfigs()
	ConfigSection:AddButton("Save Config", function()
		local name,err = validConfigName(ConfigNameBox:Get())
		if not name then Notify(err,3); return end
		local data = Window:ExportConfig()
		if hasFS then
			local ok,writeError = pcall(function()
				local destination = cfgFolder .. "/" .. name .. ".json"
				writefile(destination,data)
				if readfile(destination) ~= data then error("Config readback mismatch") end
			end)
			if not ok then Notify("Config save failed: " .. tostring(writeError),4); return end
		else
			savedConfigs[name] = data
		end
		refreshConfigs()
		ConfigSelect:Set(name)
		Notify("Saved config: " .. name,2.5)
	end)
	ConfigSection:AddButton("Load Config", function()
		local name,err = validConfigName(ConfigSelect:Get())
		if not name then Notify(err,3); return end
		local raw = savedConfigs[name]
		if hasFS then
			local ok,readError = pcall(function()
				local source = cfgFolder .. "/" .. name .. ".json"
				if not isfile(source) then error("Config file does not exist") end
				raw = readfile(source)
			end)
			if not ok then Notify("Config load failed: " .. tostring(readError),4); return end
		end
		if not raw then Notify("Config not found: " .. name,3); return end
		local ok,importError = Window:ImportConfig(raw)
		if not ok then Notify("Config import failed: " .. tostring(importError),4); return end
		Notify("Loaded config: " .. name,2.5)
	end)
	ConfigSection:AddButton("Print JSON Config", function()
		print("[Astra.WTF Config]", Window:ExportConfig())
	end)
end

end
