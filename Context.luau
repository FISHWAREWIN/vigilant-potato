-- Core/Context.luau
-- Shared menu window, services, cheat.utility, Tabs, SubTabs, and page adapters.
return function(VantaUI, existingCtx)
if not game:IsLoaded() then game.Loaded:Wait() end

local Ctx = existingCtx or {}
shared.__AstraCtx = Ctx
Ctx.VantaUI = VantaUI

local LPH_JIT_MAX       = function(f) return f end
local LPH_NO_VIRTUALIZE = function(f) return f end
local cloneref    = cloneref or function(inst) return inst end
local newcclosure = newcclosure or function(f) return f end
local checkcaller = checkcaller or function() return false end

Ctx.LPH_JIT_MAX = LPH_JIT_MAX
Ctx.LPH_NO_VIRTUALIZE = LPH_NO_VIRTUALIZE
Ctx.cloneref = cloneref
Ctx.newcclosure = newcclosure
Ctx.checkcaller = checkcaller

local Window = VantaUI.new({
	Title = "Astra.WTF",
	Size = UDim2.fromOffset(860, 820),
	ToggleKey = Enum.KeyCode.RightShift,
})

local Library = {}
Library.Flags = Window.Flags
Library.SetFlags = Window.SetFlags
Library.Theme = setmetatable({
	["Background 1"] = Window.Theme.Background,
}, {
	__index = Window.Theme,
})
function Library:Notification(txt, duration, color)
	Window:Notify(txt, duration, color)
end
function Library:Connect(signal, fn)
	return Window:_trackConnection(signal:Connect(fn))
end
local Players           = cloneref(game:GetService("Players"))
local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))
local RunService        = cloneref(game:GetService("RunService"))
local Lighting          = cloneref(game:GetService("Lighting"))
local TweenService      = cloneref(game:GetService("TweenService"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local HttpService = cloneref(game:GetService("HttpService"))
local GuiService = cloneref(game:GetService("GuiService"))
local GuiInset = GuiService:GetGuiInset()
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local Workspace = workspace
local Camera = workspace.CurrentCamera

local _CFramenew = CFrame.new
local _Vector2new = Vector2.new
local _Vector3new = Vector3.new
local _IsDescendantOf = game.IsDescendantOf
local _FindFirstChild = game.FindFirstChild
local _FindFirstChildOfClass = game.FindFirstChildOfClass
local _Raycast = workspace.Raycast
local _IsKeyDown = UserInputService.IsKeyDown
local _WorldToViewportPoint = Camera.WorldToViewportPoint
local _Vector3zeromin = Vector3.zero.Min
local _Vector2zeromin = Vector2.zero.Min
local _Vector3zeromax = Vector3.zero.Max
local _Vector2zeromax = Vector2.zero.Max
local _IsA = game.IsA
local tablecreate = table.create
local mathfloor = math.floor
local mathround = math.round
local tostring = tostring
local unpack = unpack
local getupvalues = debug.getupvalues
local getupvalue = debug.getupvalue
local setupvalue = debug.setupvalue
local getconstants = debug.getconstants
local getconstant = debug.getconstant
local setconstant = debug.setconstant
local getstack = debug.getstack
local setstack = debug.setstack
local getinfo = debug.getinfo
local rawget = rawget
local cheat = {
    native_drawing = Drawing,
    connections = {
        heartbeats = {},
        renderstepped = {}
    },
    drawings = {},
    hooks = {},
}
local Drawing = { Fonts = { UI = 0, System = 1, Plex = 2, Monospace = 3 } }
if type(cheat.native_drawing) == "table" and type(cheat.native_drawing.Fonts) == "table" then
    for key, value in pairs(cheat.native_drawing.Fonts) do Drawing.Fonts[key] = value end
end
cheat.utility = {} do
    local sound_records=setmetatable({}, {__mode="k"})
    local gun_sound_names={FireSound=true,FireFarSound=true,FireSoundSupressed=true}
    local hit_sound_names={Helmet=true,BodyArmor=true,Bodyshot=true,Headshot=true,Kill=true,BarbedWire=true,Vehicle=true,Burn=true}
    local hit_sound_ids={["rbxassetid://4585382589"]=true,["rbxassetid://4585351098"]=true,["rbxassetid://4585382046"]=true,["rbxassetid://4585364605"]=true}
    local function soundPercent(value)
        local number=tonumber(value)
        if not number or number~=number or math.abs(number)==math.huge then return 100 end
        return math.clamp(number,0,500)
    end
    cheat.utility.forget_sound_channel=function(channel)
        for sound,record in pairs(sound_records) do if record.channel==channel then record.serial=record.serial+1; sound_records[sound]=nil end end
    end
    cheat.utility.apply_sound=function(sound)
        if not cheat._custom_gs_enabled and not cheat._custom_hs_enabled
            and (Library.Flags.snd_gs_vol or 100) == 100 and (Library.Flags.snd_hs_vol or 100) == 100 then return end
        if not sound or not sound:IsA("Sound") then return end
        local record=sound_records[sound]
        local original_id=record and record.id or sound.SoundId
        local is_gun=gun_sound_names[sound.Name] == true
        local is_custom_hit=hit_sound_ids[original_id] == true
        local is_hit=is_custom_hit or hit_sound_names[sound.Name] == true or original_id=="rbxassetid://4581728529"
        if not is_gun and not is_hit then return end
        local channel=is_gun and "gun" or "hit"
        local percent=soundPercent(Library.Flags[is_gun and "snd_gs_vol" or "snd_hs_vol"])
        local cam=workspace.CurrentCamera or Camera
        local char=LocalPlayer.Character
        local local_gun=is_gun and ((cam and sound:IsDescendantOf(cam)) or (char and sound:IsDescendantOf(char)))
        local custom
        if is_gun then custom=cheat._custom_gs_enabled and local_gun
        else custom=cheat._custom_hs_enabled and is_custom_hit end
        if not custom and percent==100 then return end
        if not record then
            record={id=sound.SoundId,volume=sound.Volume,channel=channel,serial=0}
            sound_records[sound]=record
        end
        if custom then
            local id,custom_volume
            if is_gun then id,custom_volume=cheat._custom_gs_id,cheat._custom_gs_vol
            else id,custom_volume=cheat._custom_hs_id,cheat._custom_hs_vol end
            if type(id)=="string" and id~="" then cheat.utility.set_owned("sound_"..channel.."_id",sound,"SoundId",id) end
            local volume=soundPercent((tonumber(custom_volume) or percent/100)*100)/100
            cheat.utility.set_owned("sound_"..channel.."_volume",sound,"Volume",volume)
            if not is_gun and id=="rbxassetid://7606020137" then
                cheat.utility.set_owned("sound_hit_position",sound,"TimePosition",2)
                record.serial=record.serial+1
                local serial=record.serial
                task.delay(0.9,function()
                    if not Window.Unloaded and record.serial==serial and cheat._custom_hs_enabled
                        and sound.Parent and sound.SoundId==id then sound:Stop() end
                end)
            end
        else
            cheat.utility.set_owned("sound_"..channel.."_volume",sound,"Volume",record.volume*percent/100)
        end
    end
    local callback_errors = setmetatable({}, { __mode = "k" })
    local heartbeat_running = setmetatable({}, { __mode = "k" })
    cheat.utility.report_error = function(context, err, key)
        key = key or context
        local message = tostring(err)
        local now = os.clock()
        local prior = callback_errors[key]
        if not prior or prior.message ~= message or now - prior.time >= 5 then
            callback_errors[key] = { message = message, time = now }
            warn("[Astra.WTF] " .. context .. ": " .. message)
        end
    end
    cheat.utility.remove_drawing = function(obj)
        if not obj then return end
        cheat.drawings[obj] = nil
        local ok, err = pcall(function() obj:Remove() end)
        if not ok then cheat.utility.report_error("Drawing cleanup", err, obj) end
    end
    -- Shared baselines and owner stacks preserve overlapping feature changes.
    local property_states = setmetatable({}, { __mode = "k" })
    local owned, owned_detached = {}, {}
    cheat.utility.set_owned = function(owner, object, key, value)
        if not object then return false end
        local ok, current = pcall(function() return object[key] end)
        if not ok then cheat.utility.report_error(owner .. "." .. key, current); return false end
        local properties = property_states[object]
        if not properties then properties = {}; property_states[object] = properties end
        local record = properties[key]
        if not record then record = { original = current, layers = {}, owners = {} }; properties[key] = record end
        if record.applied and current ~= record.last then record.original = current end
        if current ~= value then
            local written, err = pcall(function() object[key] = value end)
            if not written then
                if #record.layers == 0 then properties[key] = nil end
                cheat.utility.report_error(owner .. "." .. key, err)
                return false
            end
        end
        local layer = record.owners[owner]
        if layer then
            for i, entry in ipairs(record.layers) do if entry == layer then table.remove(record.layers, i); break end end
            layer.value = value
        else layer = { owner = owner, value = value }; record.owners[owner] = layer end
        record.layers[#record.layers + 1] = layer
        record.last, record.applied = value, true
        local objects = owned[owner]
        if not objects then objects = setmetatable({}, { __mode = "k" }); owned[owner] = objects end
        objects[object] = objects[object] or {}
        objects[object][key] = record
        if key == "Parent" then
            if value == nil then
                owned_detached[owner] = owned_detached[owner] or {}
                owned_detached[owner][object] = true
            elseif owned_detached[owner] then owned_detached[owner][object] = nil end
        end
        return true
    end
    cheat.utility.restore_owned = function(owner)
        local function restore(name)
            local objects = owned[name]
            if not objects then return end
            owned[name] = nil
            local retained = owned_detached[name]
            owned_detached[name] = nil
            for object, properties in pairs(objects) do
                for key, record in pairs(properties) do
                    local layer = record.owners[name]
                    record.owners[name] = nil
                    if layer then
                        for i, entry in ipairs(record.layers) do if entry == layer then table.remove(record.layers, i); break end end
                    end
                    local ok, current = pcall(function() return object[key] end)
                    if ok and record.applied and current == record.last then
                        local top = record.layers[#record.layers]
                        local desired
                        if top then desired = top.value else desired = record.original end
                        local restored, err = true, nil
                        if current ~= desired then restored, err = pcall(function() object[key] = desired end) end
                        if restored then record.last = desired
                        else cheat.utility.report_error(name .. " restoration", err) end
                    end
                    if #record.layers == 0 and property_states[object] then property_states[object][key] = nil end
                end
            end
            if retained then table.clear(retained) end
        end
        if owner then restore(owner) else
            local names = {}
            for name in pairs(owned) do names[#names + 1] = name end
            for _, name in ipairs(names) do restore(name) end
        end
    end
    cheat.utility.get_viewmodel = function()
        local camera = workspace.CurrentCamera
        if not camera then return nil end
        local named = camera:FindFirstChild("ViewModel")
        if named and named:IsA("Model") then return named end
        for _, model in ipairs(camera:GetChildren()) do
            if model:IsA("Model") and model:FindFirstChild("HumanoidRootPart")
                and (model:FindFirstChild("Item") or model:FindFirstChild("AimPart")) then return model end
        end
        return nil
    end
    cheat.utility.mouse_viewport = function()
        -- Raw screen coordinates match WorldToViewportPoint and IgnoreGuiInset=true.
        return UserInputService:GetMouseLocation()
    end
    cheat.utility.finite_number = function(value, fallback, minimum, maximum)
        local number = tonumber(value)
        if not number or number ~= number or math.abs(number) == math.huge then number = fallback end
        return math.clamp(number, minimum, maximum)
    end
    cheat.utility.new_heartbeat = function(func)
        local obj = {}
        cheat.connections.heartbeats[func] = func
        function obj:Disconnect()
            if func then
                cheat.connections.heartbeats[func] = nil
                func = nil
            end
        end
        return obj
    end
    cheat.utility.new_renderstepped = function(func)
        local obj = {}
        cheat.connections.renderstepped[func] = func
        function obj:Disconnect()
            if func then
                cheat.connections.renderstepped[func] = nil
                func = nil
            end
        end
        return obj
    end
    
    local vischeck_params = RaycastParams.new()
    vischeck_params.FilterType = Enum.RaycastFilterType.Exclude
    vischeck_params.CollisionGroup = "WeaponRay"
    vischeck_params.IgnoreWater = true

    cheat.utility.is_visible = function(cframe, target, target_part)
        if not (target and target_part and cframe) then return false end
        local char = LocalPlayer.Character
        if char ~= cheat.utility._last_vis_char then
            cheat.utility._last_vis_char = char
            vischeck_params.FilterDescendantsInstances = { Workspace.NoCollision, Camera, char }
        end
        local castresults = Workspace:Raycast(cframe.p, target_part.Position - cframe.p, vischeck_params)
        if not castresults then return true end
        if castresults and castresults.Instance then
            if target_part and castresults.Instance == target_part then return true end
            return castresults.Instance:IsDescendantOf(target)
        end
        return false
    end
    
    cheat.utility.spawn_kill_effect = function(pos)
        local part = Instance.new("Part")
        part.Anchored = true
        part.CanCollide = false
        part.Transparency = 1
        part.Position = pos
        part.Parent = workspace.Terrain
        
        local emit = Instance.new("ParticleEmitter")
        emit.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        emit.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 0)})
        emit.Color = ColorSequence.new(Color3.new(1, 1, 1))
        emit.LightEmission = 1
        emit.LightInfluence = 0
        emit.ZOffset = 1
        emit.Lifetime = NumberRange.new(1, 2)
        emit.Rate = 0
        emit.Speed = NumberRange.new(15, 40)
        emit.SpreadAngle = Vector2.new(360, 360)
        emit.Drag = 2
        emit.Parent = part
        
        local amount = Library.Flags.killeffect_amount or 100
        emit:Emit(amount)
        
        game:GetService("Debris"):AddItem(part, 3)
    end

    cheat.utility.spawn_hit_effect = function(pos, style, color, lifetime)
        if typeof(pos) ~= "Vector3" then return end
        local parent = workspace:FindFirstChild("NoCollision") or workspace.Terrain
        local part = Instance.new("Part")
        part.Anchored = true; part.CanCollide = false; part.CanQuery = false
        part.Transparency = 1; part.Size = Vector3.new(0.1, 0.1, 0.1)
        part.CFrame = CFrame.new(pos)
        part.Parent = parent
        local col = color or Color3.fromRGB(139, 77, 255)
        local dur = tonumber(lifetime) or 1.5

        if style == "Sparks" then
            local att = Instance.new("Attachment", part)
            local shards = Instance.new("ParticleEmitter", att)
            shards.Brightness = 4; shards.Color = ColorSequence.new(col); shards.Drag = 7.5
            shards.Lifetime = NumberRange.new(0.5, 1); shards.Orientation = Enum.ParticleOrientation.VelocityParallel
            shards.Rate = 0; shards.Rotation = NumberRange.new(90, 90)
            shards.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 0.65), NumberSequenceKeypoint.new(1, 0) })
            shards.Speed = NumberRange.new(10, 15); shards.SpreadAngle = Vector2.new(-360, 360)
            shards.Texture = "rbxassetid://8030734851"
            local sparkles = Instance.new("ParticleEmitter", att)
            sparkles.Acceleration = Vector3.new(0, 18, 0); sparkles.Brightness = 5
            sparkles.Color = ColorSequence.new(col); sparkles.Drag = 6
            sparkles.Lifetime = NumberRange.new(0.2, 0.5); sparkles.LightEmission = 1; sparkles.Rate = 0
            sparkles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 0) })
            sparkles.Speed = NumberRange.new(10, 18); sparkles.SpreadAngle = Vector2.new(360, 360)
            sparkles.Texture = "rbxassetid://10598374841"
            shards:Emit(12); sparkles:Emit(20)
        else
            local texMap = {
                Dots = "rbxassetid://124005197513236",
                Catalyst = "rbxassetid://12602224662",
                Mist = "rbxassetid://12830011666",
                Chiral = "rbxassetid://15011464541",
            }
            local em = Instance.new("ParticleEmitter", part)
            em.Texture = texMap[style] or texMap.Dots
            em.Brightness = 15; em.LightEmission = 1; em.Rate = 0
            em.Lifetime = NumberRange.new(0.6, 1.4); em.Drag = 3
            em.SpreadAngle = Vector2.new(-180, 180); em.Speed = NumberRange.new(2, 10)
            em.Color = ColorSequence.new(col)
            em.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
            if style == "Catalyst" or style == "Chiral" then
                em.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
                em.FlipbookBlendFrames = true
                em.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
            end
            em:Emit(style == "Dots" and 12 or 2)
        end
        game:GetService("Debris"):AddItem(part, math.max(dur, 1.5))
    end

    cheat.utility.spawn_impact_point = function(pos, color, size, lifetime)
        if typeof(pos) ~= "Vector3" then return end
        local parent = workspace:FindFirstChild("NoCollision") or workspace.Terrain
        local sz = tonumber(size) or 0.4
        local dur = tonumber(lifetime) or 1.5
        local p = Instance.new("Part")
        p.Anchored = true; p.CanCollide = false; p.CanQuery = false
        p.Material = Enum.Material.Neon
        p.Color = color or Color3.fromRGB(139, 77, 255)
        p.Size = Vector3.new(sz, sz, sz)
        p.Transparency = 0.15
        p.CFrame = CFrame.new(pos)
        p.Parent = parent
        local tw = TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = Vector3.zero })
        tw:Play()
        game:GetService("Debris"):AddItem(p, dur + 0.1)
    end

    cheat.utility.spawn_hit_chams = function(char, color, lifetime)
        if not char or not char.Parent then return end
        local dur = tonumber(lifetime) or 1.2
        local col = color or Color3.fromRGB(139, 77, 255)
        local hl = Instance.new("Highlight")
        hl.Adornee = char
        hl.FillColor = col
        hl.OutlineColor = col
        hl.FillTransparency = 0.25
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Parent = Window.ScreenGui.Parent
        local tw = TweenService:Create(hl, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { FillTransparency = 1, OutlineTransparency = 1 })
        tw:Play()
        game:GetService("Debris"):AddItem(hl, dur + 0.1)
    end

    cheat.utility._hitmarker_events = {}
    cheat.utility.trigger_hitmarker = function(worldPos)
        table.insert(cheat.utility._hitmarker_events, {
            pos = worldPos,
            created = tick(),
        })
    end
    
    cheat.utility.world_to_screen = function(world)
        local screen, inBounds = Camera:WorldToViewportPoint(world)
        return Vector2.new(screen.X, screen.Y), inBounds, screen.Z
    end
    -- Drawing backend: prefer the executor API, fall back to native GUI primitives.
    local drawing_dirty = {}
    local drawing_gui = nil
    local function drawing_parent()
        if not drawing_gui then
            drawing_gui = Instance.new("ScreenGui")
            drawing_gui.Name = "AstraDrawingFallback"
            drawing_gui.IgnoreGuiInset = true
            drawing_gui.ResetOnSpawn = false
            drawing_gui.DisplayOrder = math.max(0, Window.ScreenGui.DisplayOrder - 1)
            drawing_gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            drawing_gui.Parent = Window.ScreenGui.Parent
        end
        return drawing_gui
    end
    local function drawing_font(font)
        if font == Drawing.Fonts.Monospace then return Enum.Font.Code end
        if font == Drawing.Fonts.System then return Enum.Font.Arial end
        return Enum.Font.Gotham
    end
    local function drawing_bounds(state)
        if state._bounds and state._bounds_text == state.Text and state._bounds_size == state.Size and state._bounds_font == state.Font then
            return state._bounds
        end
        state._bounds = game:GetService("TextService"):GetTextSize(state.Text, state.Size,
            drawing_font(state.Font), Vector2.new(100000, 100000))
        state._bounds_text, state._bounds_size, state._bounds_font = state.Text, state.Size, state.Font
        return state._bounds
    end
    local function drawing_flush(item)
        local state = item.state
        local frame = item.frame
        if item.removed or not frame then return end
        local alpha = math.clamp(state.Transparency, 0, 1)
        frame.Visible = state.Visible and alpha > 0
        frame.ZIndex = math.clamp(math.floor(state.ZIndex), 1, 10000)
        if item.kind == "Text" then
            local bounds = drawing_bounds(state)
            frame.Size = UDim2.fromOffset(bounds.X + 2, bounds.Y + 2)
            frame.Position = UDim2.fromOffset(state.Position.X - (state.Center and bounds.X / 2 or 0), state.Position.Y)
            frame.Text, frame.TextSize, frame.Font = state.Text, state.Size, drawing_font(state.Font)
            frame.TextColor3 = state.Color
            frame.TextTransparency = 1 - alpha
            frame.TextStrokeColor3 = state.OutlineColor
            frame.TextStrokeTransparency = state.Outline and 1 - alpha or 1
        elseif item.kind == "Line" then
            local delta = state.To - state.From
            local midpoint = (state.To + state.From) * 0.5
            frame.AnchorPoint = Vector2.new(0.5, 0.5)
            frame.Position = UDim2.fromOffset(midpoint.X, midpoint.Y)
            frame.Size = UDim2.fromOffset(delta.Magnitude, math.max(0.1, state.Thickness))
            frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
            frame.BackgroundColor3, frame.BackgroundTransparency = state.Color, 1 - alpha
            if delta.Magnitude <= 0 then frame.Visible = false end
        else
            local radius = item.kind == "Circle" and math.max(0, state.Radius) or 0
            local size = item.kind == "Circle" and Vector2.new(radius * 2, radius * 2) or state.Size
            local position = item.kind == "Circle" and state.Position - Vector2.new(radius, radius) or state.Position
            frame.Position = UDim2.fromOffset(position.X, position.Y)
            frame.Size = UDim2.fromOffset(math.max(0, size.X), math.max(0, size.Y))
            frame.BackgroundColor3 = state.Color
            frame.BackgroundTransparency = state.Filled and 1 - alpha or 1
            item.stroke.Enabled = not state.Filled
            item.stroke.Color, item.stroke.Transparency = state.Color, 1 - alpha
            item.stroke.Thickness = math.max(0.1, state.Thickness)
            if size.X <= 0 or size.Y <= 0 then frame.Visible = false end
        end
    end
    local function drawing_fallback(item, reason)
        if item.frame or item.removed then return end
        if item.native then
            pcall(function() item.native:Remove() end)
            item.native = nil
        end
        local frame = Instance.new(item.kind == "Text" and "TextLabel" or "Frame")
        frame.BackgroundTransparency, frame.BorderSizePixel, frame.Visible = 1, 0, false
        if item.kind == "Text" then
            frame.TextXAlignment, frame.TextYAlignment = Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
        elseif item.kind == "Circle" or item.kind == "Square" then
            local stroke = Instance.new("UIStroke")
            stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            stroke.Parent = frame
            item.stroke = stroke
            if item.kind == "Circle" then
                local corner = Instance.new("UICorner")
                corner.CornerRadius = UDim.new(1, 0)
                corner.Parent = frame
            end
        end
        frame.Parent = drawing_parent()
        item.frame = frame
        drawing_dirty[item] = true
        cheat.utility.report_error("Drawing fallback " .. item.kind, reason)
    end
    cheat.utility.flush_drawings = function()
        for item in pairs(drawing_dirty) do
            drawing_dirty[item] = nil
            local ok, err = pcall(drawing_flush, item)
            if not ok then
                if item.frame then item.frame.Visible = false end
                cheat.utility.report_error("Native GUI drawing", err, item)
            end
        end
    end
    cheat.utility.destroy_drawing_gui = function()
        table.clear(drawing_dirty)
        if drawing_gui then drawing_gui:Destroy(); drawing_gui = nil end
    end
    cheat.utility.new_drawing = function(kind, args)
        assert(kind == "Circle" or kind == "Square" or kind == "Line" or kind == "Text", "unsupported drawing primitive: " .. tostring(kind))
        local state = { Visible = false, Transparency = 1, Color = Color3.new(1, 1, 1), ZIndex = 1 }
        if kind == "Circle" or kind == "Square" then
            state.Position, state.Thickness, state.Filled = Vector2.zero, 1, false
            if kind == "Circle" then state.Radius = 10 else state.Size = Vector2.zero end
        elseif kind == "Line" then state.From, state.To, state.Thickness = Vector2.zero, Vector2.zero, 1
        else
            state.Position, state.Text, state.Size, state.Font = Vector2.zero, "", 13, Drawing.Fonts.Monospace
            state.Center, state.Outline, state.OutlineColor = false, false, Color3.new(0, 0, 0)
        end
        local item = { kind = kind, state = state }
        local provider = cheat.native_drawing
        if type(provider) == "table" and type(provider.new) == "function" then
            local ok, native = pcall(provider.new, kind)
            if ok and native then item.native = native else drawing_fallback(item, native or "creation failed") end
        else drawing_fallback(item, "executor Drawing API unavailable") end
        if item.native then
            for key, value in pairs(state) do
                local ok, err = pcall(function() item.native[key] = value end)
                if not ok then drawing_fallback(item, key .. ": " .. tostring(err)); break end
            end
        end
        local proxy
        local function remove()
            if item.removed then return end
            item.removed = true
            drawing_dirty[item], cheat.drawings[proxy] = nil, nil
            if item.native then pcall(function() item.native:Remove() end) end
            if item.frame then item.frame:Destroy() end
        end
        proxy = setmetatable({}, {
            __index = function(_, key)
                if key == "Remove" or key == "Destroy" then return remove end
                if key == "TextBounds" and kind == "Text" then
                    if item.native then
                        local ok, result = pcall(function() return item.native.TextBounds end)
                        if ok and typeof(result) == "Vector2" then return result end
                    end
                    return drawing_bounds(state)
                end
                return state[key]
            end,
            __newindex = function(_, key, value)
                if item.removed or state[key] == value then return end
                state[key] = value
                if item.native then
                    local ok, err = pcall(function() item.native[key] = value end)
                    if not ok then drawing_fallback(item, key .. ": " .. tostring(err)) end
                else drawing_dirty[item] = true end
            end,
        })
        cheat.drawings[proxy] = proxy
        for key, value in pairs(args or {}) do proxy[key] = value end
        return proxy
    end
    -- End drawing backend.
    cheat.utility.new_hook = function(f, newf, usecclosure)
        local function unavailable(reason)
            cheat.utility.report_error("Hook installation", reason, type(f) == "function" and f or "Hook installation")
            return nil, reason
        end
        if type(f) ~= "function" or type(newf) ~= "function" then
            return unavailable("hook target and replacement must be functions")
        end
        if type(isexecutorclosure) == "function" and isexecutorclosure(f) then
            return f
        end
        if type(hookfunction) ~= "function" then return unavailable("hookfunction capability unavailable") end
        local existing = cheat.hooks[f]
        if existing ~= nil then
            if type(existing) == "function" then return existing end
            return unavailable("hook target already has an incompatible ownership record")
        end
        local saved
        if type(clonefunction) == "function" then
            local ok, clone = pcall(clonefunction, f)
            if ok and type(clone) == "function" and clone ~= f then saved = clone end
        end
        local old = saved
        local replacement = function(...)
            if type(old) ~= "function" then error("Original hook callable unavailable", 0) end
            if Window.Unloaded then return old(...) end
            return newf(old, ...)
        end
        -- Never wrap a Luau closure target with newcclosure: C-trampoline conversion on
        -- Luau functions breaks yielding / varargs or causes recursive original dispatch on equip.
        local target_is_c = type(iscclosure) == "function" and iscclosure(f)
        if usecclosure and target_is_c then
            if type(newcclosure) ~= "function" then return unavailable("newcclosure capability unavailable") end
            local ok, closure = pcall(newcclosure, replacement)
            if not ok or type(closure) ~= "function" then return unavailable("newcclosure rejected replacement: " .. tostring(closure)) end
            replacement = closure
        end
        local ok, original = pcall(hookfunction, f, replacement)
        if not ok then return unavailable(original) end
        local resolved_old = (type(original) == "function" and original ~= f and original ~= replacement) and original or saved
        if type(resolved_old) ~= "function" then
            if saved then
                local restored, restore_error = pcall(hookfunction, f, saved)
                if not restored then cheat.utility.report_error("Hook rollback", restore_error, f) end
            end
            return unavailable("hookfunction did not return a safe original function")
        end
        old = resolved_old
        cheat.hooks[f] = resolved_old
        return resolved_old
    end
    local connection; connection = RunService.Heartbeat:Connect(LPH_NO_VIRTUALIZE(function(delta)
        if Window.Unloaded then return end
        Camera = workspace.CurrentCamera or Camera
        local character = LocalPlayer.Character
        cheat._local_root = character and character:FindFirstChild("HumanoidRootPart")
        for _, func in pairs(cheat.connections.heartbeats) do
            -- A yielding shot callback must not start again on the next heartbeat.
            if not heartbeat_running[func] then
                heartbeat_running[func] = true
                local ok, err = pcall(func, delta)
                heartbeat_running[func] = nil
                if not ok then
                    if func == cheat._target_update and cheat.reset_target then cheat.reset_target() end
                    cheat.utility.report_error("Heartbeat callback", err, func)
                end
            end
        end
    end))
    local connection1; connection1 = Library:Connect(RunService.RenderStepped, LPH_NO_VIRTUALIZE(function(delta)
        if Window.Unloaded then return end
        Camera = workspace.CurrentCamera or Camera
        for _, func in pairs(cheat.connections.renderstepped) do
            local ok, err = pcall(func, delta)
            if not ok then cheat.utility.report_error("Render callback", err, func) end
        end
        if cheat.utility.flush_drawings then cheat.utility.flush_drawings() end
    end))
    cheat.utility.unload = function()
        connection:Disconnect()
        connection1:Disconnect()
        for key, _ in pairs(cheat.connections.heartbeats) do
            cheat.connections.heartbeats[key] = nil
        end
        for key, _ in pairs(cheat.connections.renderstepped) do
            cheat.connections.renderstepped[key] = nil
        end
        local to_remove = {}
        for k in pairs(cheat.drawings) do to_remove[#to_remove+1] = k end
        for _, k in ipairs(to_remove) do cheat.utility.remove_drawing(k) end
        cheat.utility.restore_owned()
        if cheat.utility.destroy_drawing_gui then cheat.utility.destroy_drawing_gui() end
        for hooked, original in pairs(cheat.hooks) do
            if type(original) == "function" then
                local rest = original
                if type(clonefunction) == "function" then
                    local ok_c, cl = pcall(clonefunction, original)
                    if ok_c and type(cl) == "function" then rest = cl end
                end
                pcall(hookfunction, hooked, rest)
            else
                pcall(hookmetamethod, original["instance"], original["metamethod"], original["func"])
            end
        end
    end
end
local function Notify(txt, duration, color)
    Library:Notification(txt, duration or 3, color or Color3.fromRGB(63, 201, 176))
end



local AimbotTab   = Window:AddTab("Aimbot")
local VisualsTab  = Window:AddTab("Visuals")
local MiscTab     = Window:AddTab("Misc")
local SettingsTab = Window:AddTab("Settings")

local AimbotMainSub     = AimbotTab:AddSubTab("Main")
local AimbotExploitsSub = AimbotTab:AddSubTab("Exploits")
local AimbotAntiAimSub  = AimbotTab:AddSubTab("Antiaim")

local VisualsPlayersSub   = VisualsTab:AddSubTab("Players")
local VisualsWorldSub     = VisualsTab:AddSubTab("World")
local VisualsViewmodelSub = VisualsTab:AddSubTab("Viewmodel")
local VisualsScreenSub    = VisualsTab:AddSubTab("Screen")

local MiscMoveSub = MiscTab:AddSubTab("Movement")
local MiscUtilSub = MiscTab:AddSubTab("Utility")

local SettingsMenuSub    = SettingsTab:AddSubTab("Menu")
local SettingsConfigsSub = SettingsTab:AddSubTab("Configs")

local function wrapSection(sec)
	local api = {}
	function api:Toggle(opts)
		local t = sec:AddToggle({
			Flag = opts.Flag,
			Title = opts.Name or opts.Title or "Toggle",
			Default = opts.Default,
			LabelColor = opts.LabelColor,
			Callback = opts.Callback,
		})
		local wrap = {}
		function wrap:Colorpicker(cpOpts)
			return t:AddColorPicker(cpOpts)
		end
		function wrap:Keybind(kbOpts)
			return t:AddKeybind(kbOpts)
		end
		return wrap
	end
	function api:Slider(opts)
		return sec:AddSlider({
			Flag = opts.Flag,
			Title = opts.Name or opts.Title or "Slider",
			Min = opts.Min,
			Max = opts.Max,
			Default = opts.Default,
			Step = opts.Increment or opts.Step or 1,
			Decimals = opts.Decimals,
			Suffix = opts.Suffix,
			Callback = opts.Callback,
		})
	end
	function api:Dropdown(opts)
		return sec:AddDropdown({
			Flag = opts.Flag,
			Title = opts.Name or opts.Title,
			Values = opts.Options or opts.Values or {},
			Default = opts.Default,
			Multi = opts.Multi,
			Callback = opts.Callback,
		})
	end
	function api:Button(opts)
		return sec:AddButton(opts.Name or opts.Title or "Button", opts.Callback)
	end
	function api:Label(text, color)
		local l = sec:AddLabel(text, color)
		local wrap = {}
		function wrap:Colorpicker(cpOpts)
			return l:AddColorPicker(cpOpts)
		end
		return wrap
	end
	function api:Divider()
		return sec:AddDivider()
	end
	return api
end

local function wrapPage(tab, forceSide)
	local page = {}
	function page:Section(opts)
		local sideNum = forceSide or opts.Side or 1
		local side = (sideNum == 2) and "Right" or "Left"
		return wrapSection(tab:AddSection(side, opts.Name or "Section"))
	end
	return page
end

local AimbotCat     = wrapPage(AimbotMainSub)
local TrigBotCat    = wrapPage(AimbotMainSub)
local RageBotCat    = wrapPage(AimbotMainSub, 2)
local GunModCat     = wrapPage(AimbotExploitsSub, 1)
local TPKillCat     = wrapPage(AimbotExploitsSub)
local AntiAimCat    = wrapPage(AimbotAntiAimSub)

local PlrESPCat     = wrapPage(VisualsPlayersSub)
local CrpESPCat     = wrapPage(VisualsWorldSub, 1)
local WorldObjCat   = wrapPage(VisualsWorldSub, 2)
local WorldCat      = wrapPage(VisualsWorldSub, 1)
local ViewMdCat     = wrapPage(VisualsViewmodelSub, 1)
local OtherCat      = wrapPage(VisualsViewmodelSub, 2)
local ScreenRemCat  = wrapPage(VisualsScreenSub, 1)
local CamEffectCat  = wrapPage(VisualsScreenSub, 2)
local CrossCat      = wrapPage(VisualsScreenSub, 1)
local HitLogCat     = wrapPage(VisualsScreenSub, 2)

local MoveCat       = wrapPage(MiscMoveSub, 1)
local FlyCat        = wrapPage(MiscMoveSub, 2)
local FreecamCat    = wrapPage(MiscMoveSub, 2)
local InvCat        = wrapPage(MiscUtilSub)
local SoundCat      = wrapPage(MiscUtilSub, 1)
local DetectCat     = wrapPage(MiscUtilSub, 2)

Ctx.Window = Window
Ctx.Library = Library
Ctx.cheat = cheat
Ctx.Drawing = Drawing
Ctx.Notify = Notify
Ctx.Services = {
    Players = Players, ReplicatedStorage = ReplicatedStorage, RunService = RunService,
    Lighting = Lighting, TweenService = TweenService, UserInputService = UserInputService,
    HttpService = HttpService, GuiService = GuiService, GuiInset = GuiInset,
    LocalPlayer = LocalPlayer, Mouse = Mouse, Workspace = Workspace, Camera = Camera,
}
Ctx.Helpers = {
    _CFramenew = _CFramenew, _Vector2new = _Vector2new, _Vector3new = _Vector3new,
    _IsDescendantOf = _IsDescendantOf, _FindFirstChild = _FindFirstChild,
    _FindFirstChildOfClass = _FindFirstChildOfClass, _Raycast = _Raycast,
    _IsKeyDown = _IsKeyDown, _WorldToViewportPoint = _WorldToViewportPoint,
    _Vector3zeromin = _Vector3zeromin, _Vector2zeromin = _Vector2zeromin,
    _Vector3zeromax = _Vector3zeromax, _Vector2zeromax = _Vector2zeromax,
    _IsA = _IsA, tablecreate = tablecreate, mathfloor = mathfloor, mathround = mathround,
    tostring = tostring, unpack = unpack, rawget = rawget,
    getupvalues = getupvalues, getupvalue = getupvalue, setupvalue = setupvalue,
    getconstants = getconstants, getconstant = getconstant, setconstant = setconstant,
    getstack = getstack, setstack = setstack, getinfo = getinfo,
}
Ctx.Tabs = {
    Aimbot = AimbotTab, Visuals = VisualsTab, Misc = MiscTab, Settings = SettingsTab,
}
Ctx.SubTabs = {
    Aimbot = { Main = AimbotMainSub, Exploits = AimbotExploitsSub, Antiaim = AimbotAntiAimSub },
    Visuals = { Players = VisualsPlayersSub, World = VisualsWorldSub, Viewmodel = VisualsViewmodelSub, Screen = VisualsScreenSub },
    Misc = { Movement = MiscMoveSub, Utility = MiscUtilSub },
    Settings = { Menu = SettingsMenuSub, Configs = SettingsConfigsSub },
}
Ctx.wrapSection = wrapSection
Ctx.wrapPage = wrapPage
Ctx.Pages = {
    AimbotCat = AimbotCat, TrigBotCat = TrigBotCat, RageBotCat = RageBotCat,
    GunModCat = GunModCat, TPKillCat = TPKillCat, AntiAimCat = AntiAimCat,
    PlrESPCat = PlrESPCat, CrpESPCat = CrpESPCat, WorldObjCat = WorldObjCat,
    WorldCat = WorldCat, ViewMdCat = ViewMdCat, OtherCat = OtherCat,
    ScreenRemCat = ScreenRemCat, CamEffectCat = CamEffectCat, CrossCat = CrossCat,
    HitLogCat = HitLogCat, MoveCat = MoveCat, FlyCat = FlyCat, FreecamCat = FreecamCat,
    InvCat = InvCat, SoundCat = SoundCat, DetectCat = DetectCat,
}
Ctx.State = Ctx.State or {}
Ctx.coincide = Ctx.coincide or {}
Ctx.silent_aim = Ctx.silent_aim or {}
Ctx.globals = Ctx.globals or {}
Ctx.Manip = Ctx.Manip or {}
Ctx.Fn = Ctx.Fn or {}
return Ctx
end
