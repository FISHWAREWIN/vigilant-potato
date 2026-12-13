-- Tabs\Misc\Utility.luau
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
local InvCat, SoundCat, DetectCat = Pages.InvCat, Pages.SoundCat, Pages.DetectCat

do
    local InvL = InvCat:Section({ Name = "Inventory",   Side = 1 })
    local InvR = InvCat:Section({ Name = "Item Finder", Side = 2 })

    InvL:Toggle({ Name="Inventory Checker",    Flag="inv_on",       Callback=function() end })
    InvL:Toggle({ Name="Show Full Inventory",  Flag="inv_full",     Callback=function() end })
    InvL:Toggle({ Name="Show Value",           Flag="inv_value",    Callback=function() end })
    InvL:Toggle({ Name="Check Corpse",         Flag="inv_corpse",   Callback=function() end })
    InvL:Toggle({ Name="Enable Dragging",      Flag="inv_drag",     Default=true, Callback=function() end })
    InvL:Slider({ Name="Size",                 Flag="inv_scale",    Min=25,Max=150,Increment=1,Default=100, Callback=function() end })

    local item_list = {}
    pcall(function()
        local il = ReplicatedStorage:FindFirstChild("ItemsList")
        if il then
            for _,it in pairs(il:GetChildren()) do
                local p = it:FindFirstChild("ItemProperties")
                if it.Name ~= "Lighter" and not (p and p:GetAttribute("ItemType")=="Melee") then
                    table.insert(item_list, it.Name)
                end
            end
        end
    end)
    table.sort(item_list, function(a,b) return string.lower(a)<string.lower(b) end)
    local inv_finder_glow_size = 5
    local inv_finder_glow_color = Color3.fromRGB(120,110,180)
    InvR:Dropdown({ Name="Items To Find",      Flag="inv_finder_item", Options=item_list, Multi=true, Callback=function() end })
    InvR:Toggle({ Name="Enable Item Finder",   Flag="inv_finder_on",   Callback=function() end }):Colorpicker({ Flag="inv_finder_col",  Default=Color3.fromRGB(120,110,180), Alpha=0, Callback=function(v) inv_finder_glow_color=v end })
    InvR:Slider({ Name="Glow Size",            Flag="inv_finder_glow", Min=1,Max=15,Increment=1,Default=5, Callback=function(v) inv_finder_glow_size=v end })
    InvR:Slider({ Name="Finder X Position",    Flag="inv_finder_x",    Min=0,Max=3000,Increment=1, Default=math.floor(workspace.CurrentCamera.ViewportSize.X-250), Callback=function() end })
    InvR:Slider({ Name="Finder Y Position",    Flag="inv_finder_y",    Min=0,Max=3000,Increment=1, Default=50, Callback=function() end })

    -- Item finder panel drawings
    local inv_finder_panel = {}
    inv_finder_panel.pos = Vector2.new(Library.Flags.inv_finder_x or workspace.CurrentCamera.ViewportSize.X-250, Library.Flags.inv_finder_y or 50)
    inv_finder_panel.width = 200
    inv_finder_panel.dragging = false
    inv_finder_panel.dragoffset = Vector2.new(0,0)
    inv_finder_panel.bg     = cheat.utility.new_drawing("Square",{Visible=false,Filled=true,Color=Color3.fromRGB(20,20,20),ZIndex=100})
    inv_finder_panel.border = cheat.utility.new_drawing("Square",{Visible=false,Filled=false,Color=Color3.fromRGB(45,45,45),Thickness=1,ZIndex=101})
    inv_finder_panel.title  = cheat.utility.new_drawing("Text",  {Visible=false,Text="Item Finder",Size=16,Center=true,Color=Color3.new(1,1,1),Outline=true,ZIndex=102})
    inv_finder_panel.glow = {}
    for i=1,6 do inv_finder_panel.glow[i]=cheat.utility.new_drawing("Square",{Visible=false,Filled=false,Thickness=1,ZIndex=99}) end
    inv_finder_panel.labels = {}
    for i=1,30 do inv_finder_panel.labels[i]=cheat.utility.new_drawing("Text",{Visible=false,Text="",Size=14,Center=true,Color=Color3.fromRGB(200,200,200),Outline=true,ZIndex=102}) end

    local last_inv_finder_scan = 0
    local inv_finder_cache = {}
    local _inv_finder_shown = false
    cheat.utility.new_heartbeat(LPH_NO_VIRTUALIZE(function()
        local enabled = Library.Flags.inv_finder_on
        if not enabled then
            -- only pay the ~37 Drawing writes on the frame it turns off, not every idle frame
            if _inv_finder_shown then
                inv_finder_panel.bg.Visible=false; inv_finder_panel.border.Visible=false; inv_finder_panel.title.Visible=false
                for i=1,6 do inv_finder_panel.glow[i].Visible=false end
                for i=1,30 do inv_finder_panel.labels[i].Visible=false end
                _inv_finder_shown = false
            end
            return
        end
        _inv_finder_shown = true
        local found_players
        local now3 = tick()
        if now3 - last_inv_finder_scan < 1 then
            found_players = inv_finder_cache
        else
            last_inv_finder_scan = now3
            local selected_items = Library.Flags.inv_finder_item or {}
            found_players = {}
            for _,player in ipairs(Players:GetPlayers()) do
                if player~=LocalPlayer then
                    local p_inv = ReplicatedStorage:FindFirstChild("Players") and ReplicatedStorage.Players:FindFirstChild(player.Name) and ReplicatedStorage.Players[player.Name]:FindFirstChild("Inventory")
                    if p_inv then
                        local found_for_player = {}
                        local function check_item(item)
                            if type(selected_items) == "table" and (selected_items[item.Name] or table.find(selected_items, item.Name) ~= nil) and not found_for_player[item.Name] then
                                found_for_player[item.Name]=true
                                table.insert(found_players, player.Name.." ("..item.Name..")")
                            end
                            local sub_inv=item:FindFirstChild("Inventory")
                            if sub_inv then for _,si in ipairs(sub_inv:GetChildren()) do check_item(si) end end
                            local atts=item:FindFirstChild("Attachments")
                            if atts then for _,at in ipairs(atts:GetChildren()) do check_item(at) end end
                        end
                        for _,item in ipairs(p_inv:GetChildren()) do check_item(item) end
                    end
                end
            end
            inv_finder_cache = found_players
        end
        if #found_players>0 then
            inv_finder_panel.bg.Visible=true; inv_finder_panel.border.Visible=true; inv_finder_panel.title.Visible=true
            local max_display=math.min(#found_players,30)
            local h=45+(max_display*16)
            local p=inv_finder_panel.pos
            local size=Vector2.new(inv_finder_panel.width,h)
            local mousepos=Vector2.new(Mouse.X,Mouse.Y+GuiInset.Y)
            if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
                local in_bounds=mousepos.X>=p.X and mousepos.X<=p.X+size.X and mousepos.Y>=p.Y and mousepos.Y<=p.Y+size.Y
                if in_bounds or inv_finder_panel.dragging then
                    if not inv_finder_panel.dragging then inv_finder_panel.dragging=true; inv_finder_panel.dragoffset=p-mousepos end
                    inv_finder_panel.pos=mousepos+inv_finder_panel.dragoffset; p=inv_finder_panel.pos
                end
            else inv_finder_panel.dragging=false end
            inv_finder_panel.bg.Position=p; inv_finder_panel.bg.Size=size
            inv_finder_panel.border.Position=p; inv_finder_panel.border.Size=size
            inv_finder_panel.title.Position=p+Vector2.new(inv_finder_panel.width/2,5)
            local g_color=inv_finder_glow_color; local g_size=inv_finder_glow_size
            for i=1,6 do
                local th=(i/6)*g_size
                inv_finder_panel.glow[i].Visible=true; inv_finder_panel.glow[i].Color=g_color
                inv_finder_panel.glow[i].Thickness=math.max(1,th); inv_finder_panel.glow[i].Transparency=0.3-(i*0.04)
                inv_finder_panel.glow[i].Size=size+Vector2.new(th*2,th*2); inv_finder_panel.glow[i].Position=p-Vector2.new(th,th)
            end
            for i=1,30 do
                if i<=max_display then inv_finder_panel.labels[i].Visible=true; inv_finder_panel.labels[i].Text=found_players[i]; inv_finder_panel.labels[i].Position=p+Vector2.new(inv_finder_panel.width/2,25+(i*15))
                else inv_finder_panel.labels[i].Visible=false end
            end
        else
            inv_finder_panel.bg.Visible=false; inv_finder_panel.border.Visible=false; inv_finder_panel.title.Visible=false
            for i=1,6 do inv_finder_panel.glow[i].Visible=false end
            for i=1,30 do inv_finder_panel.labels[i].Visible=false end
        end
    end))

    -- Inventory ScreenGui
    local r52_0 = Instance.new("ScreenGui", Window.ScreenGui.Parent)
    r52_0.Name = "EliteInventory"; r52_0.Enabled = false; r52_0.DisplayOrder = 999
    cheat.inv_gui = r52_0

    local MainFrame = Instance.new("Frame", r52_0)
    MainFrame.BackgroundColor3 = Color3.fromRGB(20,20,20); MainFrame.BorderSizePixel=0
    MainFrame.Size=UDim2.new(0,410,0,800); MainFrame.Position=UDim2.new(0,200,0,200)
    local _mfstroke = Instance.new("UIStroke", MainFrame)
    _mfstroke.Color=Color3.fromRGB(50,50,50); _mfstroke.Thickness=1; _mfstroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    local MainScale = Instance.new("UIScale", MainFrame); MainScale.Name="MainScale"
    local AccentBar = Instance.new("Frame", MainFrame)
    AccentBar.BackgroundColor3=Library.Theme.Accent; AccentBar.BorderSizePixel=0
    AccentBar.Size=UDim2.new(1,0,0,2); AccentBar.Position=UDim2.new(0,0,0,0); AccentBar.ZIndex=3
    local InvGlow = Instance.new("ImageLabel", AccentBar)
    InvGlow.ImageColor3=Library.Theme.Accent; InvGlow.ScaleType=Enum.ScaleType.Slice
    InvGlow.ImageTransparency=0.5; InvGlow.BackgroundTransparency=1
    InvGlow.Size=UDim2.new(1,0,1,8); InvGlow.AnchorPoint=Vector2.new(0.5,0.5)
    InvGlow.Position=UDim2.new(0.5,0,0.5,0); InvGlow.Image="rbxassetid://18245826428"
    InvGlow.ZIndex=4; InvGlow.SliceCenter=Rect.new(Vector2.new(21,21),Vector2.new(79,79))
    local _invg = Instance.new("UIGradient", InvGlow)
    _invg.Rotation=90; _invg.Transparency=NumberSequence.new{NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)}
    -- header area
    local HeaderBg = Instance.new("Frame", MainFrame)
    HeaderBg.BackgroundColor3=Color3.fromRGB(22,22,22); HeaderBg.BorderSizePixel=0
    HeaderBg.Size=UDim2.new(1,0,0,68); HeaderBg.Position=UDim2.new(0,0,0,2)
    local TopHeader=Instance.new("TextLabel", HeaderBg); TopHeader.BackgroundTransparency=1
    TopHeader.Position=UDim2.new(0,12,0,10); TopHeader.Size=UDim2.new(1,-24,0,18)
    TopHeader.Font=Enum.Font.GothamMedium; TopHeader.TextSize=14; TopHeader.TextColor3=Color3.fromRGB(255,255,255)
    TopHeader.TextXAlignment=Enum.TextXAlignment.Left; TopHeader.Text="Inventory Viewer"
    local TargetNameHeader=Instance.new("TextLabel", HeaderBg); TargetNameHeader.BackgroundTransparency=1
    TargetNameHeader.Position=UDim2.new(0,12,0,32); TargetNameHeader.Size=UDim2.new(1,-24,0,16)
    TargetNameHeader.Font=Enum.Font.Gotham; TargetNameHeader.TextSize=13; TargetNameHeader.TextColor3=Color3.fromRGB(185,185,185)
    TargetNameHeader.TextXAlignment=Enum.TextXAlignment.Left; TargetNameHeader.Text=""
    local Divider=Instance.new("Frame", MainFrame); Divider.BackgroundColor3=Color3.fromRGB(50,50,50)
    Divider.BorderSizePixel=0; Divider.Position=UDim2.new(0,0,0,70); Divider.Size=UDim2.new(1,0,0,1)
    local SubHeader=Instance.new("TextLabel", MainFrame); SubHeader.BackgroundTransparency=1
    SubHeader.Position=UDim2.new(0,12,0,78); SubHeader.Size=UDim2.new(1,-24,0,16)
    SubHeader.Font=Enum.Font.GothamMedium; SubHeader.TextSize=13; SubHeader.TextColor3=Color3.fromRGB(185,185,185)
    SubHeader.TextXAlignment=Enum.TextXAlignment.Left; SubHeader.Text="Items"
    local GridContainer=Instance.new("ScrollingFrame", MainFrame); GridContainer.BackgroundTransparency=1
    GridContainer.Position=UDim2.new(0,12,0,100); GridContainer.Size=UDim2.new(1,-24,1,-108)
    GridContainer.CanvasSize=UDim2.new(0,0,0,0); GridContainer.ScrollBarThickness=3
    GridContainer.ScrollBarImageColor3=Color3.fromRGB(50,50,50); GridContainer.BorderSizePixel=0
    local GridLayout=Instance.new("UIGridLayout", GridContainer)
    GridLayout.CellSize=UDim2.new(0,88,0,88); GridLayout.CellPadding=UDim2.new(0,8,0,8); GridLayout.SortOrder=Enum.SortOrder.LayoutOrder
    local inv_Dragging = false; local inv_StartPos, inv_StartMouse
    HeaderBg.InputBegan:Connect(function(input)
        if not Library.Flags.inv_drag then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            inv_Dragging = true
            inv_StartPos = MainFrame.Position
            inv_StartMouse = UserInputService:GetMouseLocation()
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then inv_Dragging = false end
            end)
        end
    end)
    Library:Connect(UserInputService.InputChanged, function(input)
        if not inv_Dragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local delta = UserInputService:GetMouseLocation() - inv_StartMouse
        local parentS = r52_0.AbsoluteSize
        local guiS = MainFrame.AbsoluteSize
        local newOffX = math.clamp(inv_StartPos.X.Offset + delta.X, -inv_StartPos.X.Scale * parentS.X, parentS.X - guiS.X - inv_StartPos.X.Scale * parentS.X)
        local newOffY = math.clamp(inv_StartPos.Y.Offset + delta.Y, -inv_StartPos.Y.Scale * parentS.Y, parentS.Y - guiS.Y - inv_StartPos.Y.Scale * parentS.Y)
        MainFrame.Position = UDim2.new(inv_StartPos.X.Scale, newOffX, inv_StartPos.Y.Scale, newOffY)
        Library.Flags.inv_x = newOffX; Library.Flags.inv_y = newOffY
    end)

    local inventory = {}
    function inventory:refresh() end
    local LastTargetInventory = nil
    local function formatMoney(amount)
        local formatted=tostring(amount)
        while true do formatted,k=string.gsub(formatted,"^(-?%d+)(%d%d%d)",'%1,%2'); if k==0 then break end end
        return formatted
    end
    local _inv_last_accent = nil
    function inventory:update(__obj)
        if not __obj then r52_0.Enabled=false; return end
        r52_0.Enabled=Library.Flags.inv_on
        local _cur_accent = Library.Theme.Accent
        if _cur_accent ~= _inv_last_accent then
            _inv_last_accent = _cur_accent
            AccentBar.BackgroundColor3=_cur_accent; InvGlow.ImageColor3=_cur_accent
        end
        local ix=Library.Flags.inv_x or 200; local iy=Library.Flags.inv_y or 200
        if not inv_Dragging then MainFrame.Position=UDim2.new(0,ix,0,iy) end
        local inv=__obj:FindFirstChild("Inventory")
        if not inv then
            local rp=ReplicatedStorage:FindFirstChild("Players"); local rpp=rp and rp:FindFirstChild(__obj.Name)
            inv=rpp and rpp:FindFirstChild("Inventory")
        end
        if inv or not (LastTargetInventory==__obj) then
            local existing_cards={}
            for _,child in pairs(GridContainer:GetChildren()) do if child:IsA("Frame") then child.Visible=false; table.insert(existing_cards,child) end end
            local ItemsList=ReplicatedStorage:FindFirstChild("ItemsList")
            local itemCount=0; local val=0
            if inv and ItemsList then
                local function process_item(item_folder,hidden)
                    local n=string.lower(item_folder.Name)
                    if n:find("dagr") or n:find("keychain") or n:find("map") or n:find("lighter") or n:find("radio") or n:find("compass") or n:find("pathfinder") or n:find("dv%-2") or n:find("dv2") then return end
                    local item_ref=ItemsList:FindFirstChild(item_folder.Name)
                    if item_ref and item_ref:FindFirstChild("ItemProperties") and item_ref.ItemProperties:FindFirstChild("ItemIcon") then
                        local itype=item_ref.ItemProperties:GetAttribute("ItemType")
                        if itype=="Melee" or itype=="MeleeWeapon" then return end
                        if item_folder.Name~="Rubles" then
                            local price=item_ref.ItemProperties:GetAttribute("Price") or 1
                            if price>=10 then
                                if itype=="Extra" then price=price*0.4
                                elseif itype=="Ammo" then price=price*(item_folder:GetAttribute("Amount") or 1)*0.7
                                elseif itype=="Clothing" then price=price*0.35
                                elseif itype=="Medical" then price=price*0.75
                                elseif itype=="Barter" then price=price*0.4 end
                            end
                            val=val+price
                        else val=val+(item_folder:GetAttribute("Amount") or 1) end
                        if hidden then return end
                        itemCount=itemCount+1
                        local card=existing_cards[itemCount]
                        if not card then
                            card=Instance.new("Frame",GridContainer); card.BackgroundColor3=Color3.fromRGB(28,28,28)
                            card.BorderSizePixel=0
                            local _cs=Instance.new("UIStroke",card); _cs.Color=Color3.fromRGB(50,50,50); _cs.Thickness=1; _cs.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
                            local icon=Instance.new("ImageLabel",card); icon.BackgroundTransparency=1
                            icon.Size=UDim2.new(0.8,0,0.8,0); icon.Position=UDim2.new(0.1,0,0.05,0); icon.ScaleType=Enum.ScaleType.Fit
                            local label=Instance.new("TextLabel",card); label.BackgroundTransparency=1
                            label.Position=UDim2.new(0,4,1,-15); label.Size=UDim2.new(1,-8,0,15)
                            label.Font=Enum.Font.Gotham; label.TextSize=11; label.TextColor3=Color3.fromRGB(185,185,185)
                            label.TextXAlignment=Enum.TextXAlignment.Center
                        end
                        card.LayoutOrder=itemCount; card.Visible=true
                        card:FindFirstChildOfClass("ImageLabel").Image=item_ref.ItemProperties.ItemIcon.Image
                        local itemName=item_folder.Name:upper(); if #itemName>12 then itemName=itemName:sub(1,10).."..." end
                        card:FindFirstChildOfClass("TextLabel").Text=itemName
                    end
                end
                for _,slot in pairs(inv:GetChildren()) do
                    process_item(slot,false)
                    local slot_attr=slot:GetAttribute("Slot")
                    if slot_attr and slot_attr:find("Clothing") and slot:FindFirstChild("Inventory") then
                        if Library.Flags.inv_full then for _,si in pairs(slot.Inventory:GetChildren()) do process_item(si,false) end end
                    elseif slot:FindFirstChild("Attachments") then
                        for _,att in pairs(slot.Attachments:GetChildren()) do process_item(att,true) end
                    end
                end
            end
            val=math.floor(val)
            TopHeader.Text="INVENTORY VIEWER - "..itemCount.." ITEMS"..(Library.Flags.inv_value and (", $"..formatMoney(val)) or "")
            TargetNameHeader.Text=__obj.Name:upper(); SubHeader.Text="ITEMS ("..itemCount..")"
            local rows=math.ceil(itemCount/4)
            GridContainer.CanvasSize=UDim2.new(0,0,0,rows*96)
            MainFrame.Size=UDim2.new(0,410,0,math.clamp(130+rows*96,300,900))
        end
        LastTargetInventory=__obj
    end

    local inv_FrameTimer = tick()
    cheat.utility.new_renderstepped(LPH_NO_VIRTUALIZE(function()
        local _inv_sc = MainScale
        if _inv_sc then
            local _inv_target = (Library.Flags.inv_scale or 100) / 100
            _inv_sc.Scale = _inv_sc.Scale + (_inv_target - _inv_sc.Scale) * 0.15
        end
        if (tick()-inv_FrameTimer) >= math.max(0.05,(Library.Flags.inv_delay or 10)/100) then
            inv_FrameTimer=tick()
            if Library.Flags.inv_on then
                local target=nil; local dist=math.huge
                if silent_aim and silent_aim.target_part and silent_aim.target_part.Parent then
                    target=silent_aim.target_part.Parent
                end
                if not target then
                    local vp = Camera.ViewportSize
                    local vp_cx, vp_cy = vp.X/2, vp.Y/2
                    for _,p in ipairs(Players:GetPlayers()) do
                        if p~=LocalPlayer and p.Character and p.Character:FindFirstChild("Head") then
                            local sp,ov=Camera:WorldToViewportPoint(p.Character.Head.Position)
                            if ov then
                                local dx,dy=sp.X-vp_cx,sp.Y-vp_cy
                                local mag=math.sqrt(dx*dx+dy*dy)
                                if mag<dist then dist=mag; target=p.Character end
                            end
                        end
                    end
                    if Library.Flags.inv_corpse then
                        local dropped=workspace:FindFirstChild("DroppedItems")
                        if dropped then for _,item in ipairs(dropped:GetChildren()) do
                            if item:FindFirstChild("Humanoid") and item:FindFirstChild("Head") then
                                local sp,ov=Camera:WorldToViewportPoint(item.Head.Position)
                                if ov then
                                    local dx,dy=sp.X-vp_cx,sp.Y-vp_cy
                                    local mag=math.sqrt(dx*dx+dy*dy)
                                    if mag<dist then dist=mag; target=item end
                                end
                            end
                        end end
                    end
                end
                if target then inventory:update(target) else inventory:refresh(); inventory:update(nil) end
            else
                if r52_0.Enabled then r52_0.Enabled = false end
            end
        end
    end))
end

do
    local SndL = SoundCat:Section({ Name = "Custom Sounds", Side = 1 })
    local hitsound_options = {"never lose","rust","gamesense","fatalety","fahhhh","csgo kill","csgo headshot","minecraft bow","fortnite headshot","arsenal headshot","fallen headshot","mogged","moan","mommy asmr"}
    local hitsound_ids = {
        ["never lose"]        ="rbxassetid://6607204501",
        ["rust"]              ="rbxassetid://4764109000",
        ["gamesense"]         ="rbxassetid://4817809188",
        ["fatalety"]          ="rbxassetid://94204395881101",
        ["fahhhh"]            ="rbxassetid://134512042804789",
        ["csgo kill"]         ="rbxassetid://7269900245",
        ["csgo headshot"]     ="rbxassetid://6937353691",
        ["minecraft bow"]     ="rbxassetid://1053296915",
        ["fortnite headshot"] ="rbxassetid://2513174484",
        ["arsenal headshot"]  ="rbxassetid://8522515167",
        ["fallen headshot"]   ="rbxassetid://988593556",
        ["mogged"]            ="rbxassetid://130607335183129",
        ["moan"]              ="rbxassetid://7606020137",
        ["mommy asmr"]        ="rbxassetid://111500468013640",
    }
    local gunsound_options = {"minecraft bow","oof","fart","hee hee","this is sparta","godzilla","roger that"}
    local gunsound_ids = {
        ["minecraft bow"]  ="rbxassetid://3442683707",
        ["oof"]            ="rbxassetid://3060494212",
        ["fart"]           ="rbxassetid://3068648094",
        ["hee hee"]        ="rbxassetid://3048623108",
        ["this is sparta"] ="rbxassetid://130781067",
        ["godzilla"]       ="rbxassetid://130783046",
        ["roger that"]     ="rbxassetid://135308704",
    }
    local MOAN_ID = "rbxassetid://7606020137"
    local custom_hs_enabled=false; local custom_hs_id=hitsound_ids["never lose"]; local custom_hs_vol=1
    local custom_gs_enabled=false; local custom_gs_id=gunsound_ids["oof"];        local custom_gs_vol=1
    cheat._custom_gs_enabled=false; cheat._custom_gs_id=gunsound_ids["oof"]; cheat._custom_gs_vol=1
    cheat._custom_hs_enabled=false; cheat._custom_hs_id=custom_hs_id; cheat._custom_hs_vol=1
    local refresh_sounds

    SndL:Toggle({ Name="Custom Hit Sound",  Flag="snd_hs_on",   Callback=function(v) custom_hs_enabled=v; cheat._custom_hs_enabled=v; if refresh_sounds then refresh_sounds() end end })
    SndL:Dropdown({ Name="Hit Sound",       Flag="snd_hs_pick", Options=hitsound_options, Callback=function(v) custom_hs_id=hitsound_ids[v] or custom_hs_id; cheat._custom_hs_id=custom_hs_id; if refresh_sounds then refresh_sounds() end end })
    SndL:Slider({ Name="Hit Volume",        Flag="snd_hs_vol",  Min=1,Max=500,Increment=1, Default=100, Callback=function(v) custom_hs_vol=v/100; cheat._custom_hs_vol=custom_hs_vol; if refresh_sounds then refresh_sounds() end end })
    SndL:Button({ Name="Test Hit Sound",    Flag="snd_hs_test", Callback=function() local s=Instance.new("Sound");s.SoundId=custom_hs_id;s.Volume=custom_hs_vol;if custom_hs_id==MOAN_ID then s.TimePosition=2 end;s.Parent=game:GetService("SoundService");s:Play();if custom_hs_id==MOAN_ID then task.delay(0.9,function() if s and s.Parent then s:Stop() end end) end;game:GetService("Debris"):AddItem(s,5) end })
    SndL:Toggle({ Name="Custom Gun Sound",  Flag="snd_gs_on",   Callback=function(v) custom_gs_enabled=v; cheat._custom_gs_enabled=v; if refresh_sounds then refresh_sounds() end end })
    SndL:Dropdown({ Name="Gun Sound",       Flag="snd_gs_pick", Options=gunsound_options, Callback=function(v) custom_gs_id=gunsound_ids[v] or custom_gs_id; cheat._custom_gs_id=custom_gs_id; if refresh_sounds then refresh_sounds() end end })
    SndL:Slider({ Name="Gun Volume",        Flag="snd_gs_vol",  Min=1,Max=500,Increment=1, Default=100, Callback=function(v) custom_gs_vol=v/100; cheat._custom_gs_vol=custom_gs_vol; if refresh_sounds then refresh_sounds() end end })
    SndL:Button({ Name="Test Gun Sound",    Flag="snd_gs_test", Callback=function() local s=Instance.new("Sound");s.SoundId=custom_gs_id;s.Volume=custom_gs_vol;s.Parent=game:GetService("SoundService");s:Play();game:GetService("Debris"):AddItem(s,5) end })

    local hitsound_detect = {["rbxassetid://4585382589"]=true,["rbxassetid://4585351098"]=true,["rbxassetid://4585382046"]=true,["rbxassetid://4585364605"]=true}
    local function apply_custom_hitsound(sound)
        cheat.utility.apply_sound(sound)
    end
    local pg = Players.LocalPlayer:WaitForChild("PlayerGui", 10)
    Library:Connect(pg.DescendantAdded,apply_custom_hitsound)
    for _,sound in ipairs(pg:GetDescendants()) do apply_custom_hitsound(sound) end

    local gun_sound_names_set = {FireSound=true, FireFarSound=true, FireSoundSupressed=true}
    local function apply_custom_gunsound(inst)
        cheat.utility.apply_sound(inst)
    end
    local camera_sound_conn
    local function bindCameraSounds()
        if camera_sound_conn then camera_sound_conn:Disconnect(); camera_sound_conn=nil end
        local cam=workspace.CurrentCamera or Camera
        if cam then
            camera_sound_conn=Library:Connect(cam.DescendantAdded,apply_custom_gunsound)
            for _,sound in ipairs(cam:GetDescendants()) do apply_custom_gunsound(sound) end
        end
    end
    local function bindCharacterSounds(char)
        Library:Connect(char.DescendantAdded,apply_custom_gunsound)
        for _,sound in ipairs(char:GetDescendants()) do apply_custom_gunsound(sound) end
    end
    bindCameraSounds()
    Library:Connect(workspace:GetPropertyChangedSignal("CurrentCamera"),bindCameraSounds)
    Library:Connect(LocalPlayer.CharacterAdded,bindCharacterSounds)
    if LocalPlayer.Character then bindCharacterSounds(LocalPlayer.Character) end
    refresh_sounds=function()
        if not custom_gs_enabled then cheat.utility.restore_owned("sound_gun_id") end
        if not custom_hs_enabled then
            cheat.utility.restore_owned("sound_hit_id")
            cheat.utility.restore_owned("sound_hit_position")
        end
        if not custom_gs_enabled and (Library.Flags.snd_gs_vol or 100)==100 then
            cheat.utility.restore_owned("sound_gun_volume")
            cheat.utility.forget_sound_channel("gun")
        end
        if not custom_hs_enabled and (Library.Flags.snd_hs_vol or 100)==100 then
            cheat.utility.restore_owned("sound_hit_volume")
            cheat.utility.forget_sound_channel("hit")
        end
        for _,sound in ipairs(pg:GetDescendants()) do cheat.utility.apply_sound(sound) end
        local cam=workspace.CurrentCamera or Camera
        if cam then for _,sound in ipairs(cam:GetDescendants()) do cheat.utility.apply_sound(sound) end end
        local char=LocalPlayer.Character
        if char then for _,sound in ipairs(char:GetDescendants()) do cheat.utility.apply_sound(sound) end end
    end
    refresh_sounds()
    Window:OnUnload(function()
        custom_gs_enabled,custom_hs_enabled=false,false
        cheat._custom_gs_enabled,cheat._custom_hs_enabled=false,false
        for _,owner in ipairs({"sound_gun_id","sound_gun_volume","sound_hit_id","sound_hit_volume","sound_hit_position"}) do cheat.utility.restore_owned(owner) end
        cheat.utility.forget_sound_channel("gun")
        cheat.utility.forget_sound_channel("hit")
    end)
end

do
    local DetL = DetectCat:Section({ Name = "Detection", Side = 1 })
    local mod_detector=false; local cheat_detector=false; local mod_alerted={}; local cheater_alerted={}

    DetL:Toggle({ Name="Mod Detector",    Flag="det_mod",   Callback=function(v) mod_detector=v; if v then Notify("Mod Detector enabled",3) end end })
    DetL:Toggle({ Name="Cheater Detector",Flag="det_cheat", Callback=function(v) cheat_detector=v; if v then Notify("Cheater Detector enabled",3) end end })

    task.spawn(function()
        while not Window.Unloaded do
            task.wait(3)
            if Window.Unloaded then break end
            pcall(function()
                for _,plr in ipairs(Players:GetPlayers()) do
                    if plr~=Players.LocalPlayer then
                        if cheat_detector and not cheater_alerted[plr.Name] then
                            local rsp = ReplicatedStorage:FindFirstChild("Players") and ReplicatedStorage.Players:FindFirstChild(plr.Name)
                            if rsp then
                                local st=rsp:FindFirstChild("Status"); local j=st and st:FindFirstChild("Journey"); local w=j and j:FindFirstChild("WipeStatistics")
                                if w then
                                    local d=w:GetAttribute("Deaths") or 1; if d==0 then d=1 end
                                    local k=w:GetAttribute("Kills") or 0; local kdr=math.floor(k/d*10)/10
                                    if k>=15 and kdr>=5 then cheater_alerted[plr.Name]=true; Notify("Suspected cheater: "..plr.Name.." KDR:"..kdr,10,Color3.fromRGB(255,100,0)) end
                                end
                            end
                        end
                        if mod_detector and plr.Character and not mod_alerted[plr.Name] then
                            local rsp = ReplicatedStorage:FindFirstChild("Players") and ReplicatedStorage.Players:FindFirstChild(plr.Name)
                            if rsp then
                                local st=rsp:FindFirstChild("Status")
                                if st and st:FindFirstChild("GameplayVariables") then
                                    local pl=st.GameplayVariables:GetAttribute("PremiumLevel")
                                    if pl and pl>=4 then mod_alerted[plr.Name]=true; Notify("Mod detected: "..plr.Name,10,Color3.fromRGB(255,50,50)) end
                                end
                            end
                        end
                    end
                end
            end)
        end
    end)
end

end
