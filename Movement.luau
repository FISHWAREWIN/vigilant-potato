-- Tabs\Misc\Movement.luau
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
local FreecamCat, MoveCat, FlyCat = Pages.FreecamCat, Pages.MoveCat, Pages.FlyCat

do
    local FCL  = FreecamCat:Section({ Name = "Freecam", Side = 1 })
    cheat.freecam_enabled = false
    local freecam_speed = 50
    local fc_pos, fc_pitch, fc_yaw = nil, 0, 0
    local fc_root, fc_camera = nil, nil
    local function releaseFreecamState()
        for _,owner in ipairs({"freecam_camera","freecam_mouse","freecam_anchor","freecam_focus"}) do
            cheat.utility.restore_owned(owner)
        end
        fc_pos, fc_root, fc_camera = nil, nil, nil
    end
    FCL:Toggle({ Name="Freecam", Flag="fc_on", Callback=function(v)
        cheat.freecam_enabled = v
        if not v then releaseFreecamState(); return end
        local cam = workspace.CurrentCamera or Camera
        if cam then
            fc_camera = cam
            fc_pos = cam.CFrame.Position
            fc_pitch, fc_yaw = cam.CFrame:ToOrientation()
            cheat.utility.set_owned("freecam_camera",cam,"CameraType",Enum.CameraType.Scriptable)
        end
    end }):Keybind({ Flag="fc_key", Mode="Toggle", Callback=function(v) if Library.SetFlags["fc_on"] then Library.SetFlags["fc_on"](v) end end })
    FCL:Slider({ Name="Speed", Flag="fc_speed", Min=10, Max=575, Increment=1, Default=50, Callback=function(v) freecam_speed=v end })
    task.spawn(function()
        while not Window.Unloaded and task.wait(1/5) do
            if Window.Unloaded then break end
            if cheat.freecam_enabled and fc_pos and cheat._input_focused ~= false then
                local closest, distance = nil, math.huge
                for _,plr in ipairs(Players:GetPlayers()) do
                    local char = plr.Character
                    local root = char and char:FindFirstChild("HumanoidRootPart")
                    if root then
                        local d = (fc_pos-root.Position).Magnitude
                        if d < distance then closest,distance=root,d end
                    end
                end
                cheat.utility.set_owned("freecam_focus",LocalPlayer,"ReplicationFocus",closest)
            else
                cheat.utility.restore_owned("freecam_focus")
            end
        end
    end)
    Library:Connect(RunService.RenderStepped, LPH_NO_VIRTUALIZE(function(delta)
        if not cheat.freecam_enabled or cheat._input_focused == false then
            releaseFreecamState()
            return
        end
        local cam = workspace.CurrentCamera or Camera
        if not cam then releaseFreecamState(); return end
        if cam ~= fc_camera then
            cheat.utility.restore_owned("freecam_camera")
            fc_camera,fc_pos=cam,nil
        end
        if not fc_pos then
            fc_pos=cam.CFrame.Position
            fc_pitch,fc_yaw=cam.CFrame:ToOrientation()
        end
        cheat.utility.set_owned("freecam_camera",cam,"CameraType",Enum.CameraType.Scriptable)
        local character=LocalPlayer.Character
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if root ~= fc_root then
            cheat.utility.restore_owned("freecam_anchor")
            fc_root=root
        end
        if root then cheat.utility.set_owned("freecam_anchor",root,"Anchored",true) end
        if Window.IsOpen then
            cheat.utility.restore_owned("freecam_mouse")
            return
        end
        cheat.utility.set_owned("freecam_mouse",UserInputService,"MouseBehavior",Enum.MouseBehavior.LockCenter)
        local md=UserInputService:GetMouseDelta()
        fc_pitch=math.clamp(fc_pitch-md.Y*0.005,-math.pi/2+0.01,math.pi/2-0.01)
        fc_yaw=fc_yaw-md.X*0.005
        local rot=CFrame.Angles(0,fc_yaw,0)*CFrame.Angles(fc_pitch,0,0)
        local forward,right=rot.LookVector,rot.RightVector
        local direction=Vector3.zero
        if _IsKeyDown(UserInputService,Enum.KeyCode.W) then direction=direction+forward end
        if _IsKeyDown(UserInputService,Enum.KeyCode.S) then direction=direction-forward end
        if _IsKeyDown(UserInputService,Enum.KeyCode.D) then direction=direction+right end
        if _IsKeyDown(UserInputService,Enum.KeyCode.A) then direction=direction-right end
        if _IsKeyDown(UserInputService,Enum.KeyCode.Space) then direction=direction+Vector3.yAxis end
        if _IsKeyDown(UserInputService,Enum.KeyCode.LeftControl) then direction=direction-Vector3.yAxis end
        if direction.Magnitude>0 then direction=direction.Unit end
        local speed=_IsKeyDown(UserInputService,Enum.KeyCode.LeftShift) and freecam_speed/10 or freecam_speed
        fc_pos=fc_pos+direction*delta*speed
        cheat.utility.set_owned("freecam_camera",cam,"CFrame",CFrame.new(fc_pos)*rot)
    end))
    Library:Connect(UserInputService.WindowFocusReleased,releaseFreecamState)
    Library:Connect(LocalPlayer.CharacterRemoving,releaseFreecamState)
    Window:OnUnload(function() cheat.freecam_enabled=false; releaseFreecamState() end)
end

do
    local MovL  = MoveCat:Section({ Name = "Character", Side = 1 })
    local speed_enabled=false; local speed_mv=18.2
    local tp_enabled=false; local tp_dist_mv=10
    local no_fall=false

    MovL:Toggle({ Name="Speedhack",           Flag="mv_speed",      LabelColor=Color3.fromRGB(255, 70, 70), Callback=function(v) speed_enabled=v; if not v then cheat.utility.restore_owned("move_speed") end end })
    MovL:Slider({ Name="Speed",               Flag="mv_speedval",   Min=100,Max=220,Increment=1,Default=182, Callback=function(v) speed_mv=v/10 end })
    MovL:Toggle({ Name="Third Person",        Flag="mv_thirdperson",Callback=function(v) tp_enabled=v; if not v then for _,owner in ipairs({"move_third_person_camera","move_third_person_mouse","move_third_person_viewmodel"}) do cheat.utility.restore_owned(owner) end end end }):Keybind({ Flag="mv_tp_key", Mode="Toggle", Callback=function(v) if Library.SetFlags["mv_thirdperson"] then Library.SetFlags["mv_thirdperson"](v) end end })
    MovL:Slider({ Name="3P Distance",         Flag="mv_tpdist",     Min=0,Max=50,Increment=1,Default=10, Callback=function(v) tp_dist_mv=v end })
    MovL:Toggle({ Name="No Fall Damage",      Flag="mv_nofall",     Callback=function(v) no_fall=v end })
    MovL:Toggle({ Name="Spider-Man",          Flag="mv_spiderman",  Callback=function(v) coincide.spiderman=v end }):Keybind({ Flag="mv_spiderman_key", Mode="Toggle", Callback=function(v) if Library.SetFlags["mv_spiderman"] then Library.SetFlags["mv_spiderman"](v) end end })
    MovL:Slider({ Name="Climb Speed",         Flag="mv_spiderspd",  Min=1,Max=25,Increment=0.5,Decimals=1,Default=15, Callback=function(v) coincide.spiderman_speed=v end })
    MovL:Toggle({ Name="Anti Drown",          Flag="mv_antidrown",  Callback=function(v) coincide.anti_drown=v end })
    local run_on_water = false
    local water_platform = nil
    local function clearWaterPlatform()
        if water_platform then pcall(function() water_platform:Destroy() end) end
        water_platform=nil
    end
    local water_ray_params = RaycastParams.new()
    water_ray_params.FilterType = Enum.RaycastFilterType.Exclude
    MovL:Toggle({ Name="Run On Water",        Flag="mv_water",      Callback=function(v)
        run_on_water = v
        if not v then clearWaterPlatform() end
    end })
    local mine_remover_conn = nil
    local function get_mine_folder()
        local az = workspace:FindFirstChild("AiZones")
        return az and az:FindFirstChild("OutpostLandmines")
    end
    local function remove_mines_in_workspace()
        local folder = get_mine_folder()
        if folder then
            for _, obj in ipairs(folder:GetChildren()) do pcall(function() obj:Destroy() end) end
        end
    end
    MovL:Toggle({ Name="Remove Mines",        Flag="mv_removemines", Callback=function(v)
        if v then
            remove_mines_in_workspace()
            local folder = get_mine_folder()
            if folder then
                if mine_remover_conn then mine_remover_conn:Disconnect() end
                mine_remover_conn = Library:Connect(folder.ChildAdded, function(obj)
                    pcall(function() obj:Destroy() end)
                end)
            end
        else
            if mine_remover_conn then mine_remover_conn:Disconnect(); mine_remover_conn=nil end
        end
    end })


    local _tp_vm_hidden = nil  -- tracks last vm we hid so we can unhide on toggle-off
    local _tp_vm_scan_at = 0
    cheat.utility.new_renderstepped(LPH_NO_VIRTUALIZE(function()
        local c   = Players.LocalPlayer.Character
        local hum = c and c:FindFirstChildOfClass("Humanoid")
        local hrp = c and c:FindFirstChild("HumanoidRootPart")
        if hum and hum.Health>0 then
            if speed_enabled then cheat.utility.set_owned("move_speed",hum,"WalkSpeed",speed_mv)
            else cheat.utility.restore_owned("move_speed") end
            if coincide.spiderman and hrp then
                hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, coincide.spiderman_speed or 15, hrp.AssemblyLinearVelocity.Z)
                hum:ChangeState(Enum.HumanoidStateType.Climbing)
            end
        end
        if not hum or hum.Health<=0 then cheat.utility.restore_owned("move_speed") end
        if coincide.killaura and hrp then
            local rems = ReplicatedStorage:FindFirstChild("Remotes")
            local melee = rems and rems:FindFirstChild("MeleeInflict")
            if melee then
                local now = tick()
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= LocalPlayer and plr.Character then
                        local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")
                        local tHead = plr.Character:FindFirstChild("Head")
                        local lastHit = coincide.aura_times[plr] or 0
                        if tRoot and tHead and (now - lastHit > 0.7) and (tRoot.Position - hrp.Position).Magnitude <= (coincide.killaura_dist or 8) then
                            coincide.aura_times[plr] = now
                            melee:FireServer(plr.Character, tHead, "NormalAttack")
                        end
                    end
                end
            end
        end
        if tp_enabled and c and hrp and not cheat.freecam_enabled then
            cheat.utility.set_owned("move_third_person_camera",LocalPlayer,"CameraMode",Enum.CameraMode.Classic)
            cheat.utility.set_owned("move_third_person_camera",LocalPlayer,"CameraMaxZoomDistance",tp_dist_mv)
            cheat.utility.set_owned("move_third_person_camera",LocalPlayer,"CameraMinZoomDistance",tp_dist_mv)
            if not Window.IsOpen and cheat._input_focused ~= false then
                cheat.utility.set_owned("move_third_person_mouse",UserInputService,"MouseBehavior",Enum.MouseBehavior.LockCenter)
                local look=Camera.CFrame.LookVector
                local flat=Vector3.new(look.X,0,look.Z)
                if flat.Magnitude>0.0001 then hrp.CFrame=CFrame.new(hrp.Position,hrp.Position+flat) end
            else
                cheat.utility.restore_owned("move_third_person_mouse")
            end
            local vm=cheat.utility.get_viewmodel()
            if vm ~= _tp_vm_hidden then
                cheat.utility.restore_owned("move_third_person_viewmodel")
                _tp_vm_hidden=vm
                _tp_vm_scan_at=0
            end
            if vm and vm.Parent and tick()>=_tp_vm_scan_at then
                _tp_vm_scan_at=tick()+0.5
                for _,part in ipairs(vm:GetDescendants()) do
                    if part:IsA("BasePart") then cheat.utility.set_owned("move_third_person_viewmodel",part,"LocalTransparencyModifier",1) end
                end
            end
        else
            for _,owner in ipairs({"move_third_person_camera","move_third_person_mouse","move_third_person_viewmodel"}) do cheat.utility.restore_owned(owner) end
            _tp_vm_hidden=nil
            _tp_vm_scan_at=0
        end
    end))
    cheat.utility.new_heartbeat(function(delta)
        if not no_fall then return end
        local char = LocalPlayer.Character
        if not char then return end
        local hum = char:FindFirstChild("Humanoid")
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hum and hrp then
            if hum:GetState() == Enum.HumanoidStateType.Freefall then
                if hrp.AssemblyLinearVelocity.Y < -12.5 then
                    hum:ChangeState(Enum.HumanoidStateType.Landed)
                end
            end
        end
    end)
    cheat.utility.new_heartbeat(function(delta)
        if not run_on_water then return end
        local char = LocalPlayer.Character
        local hrp  = char and char:FindFirstChild("HumanoidRootPart")
        if not hrp then clearWaterPlatform(); return end
        local filter = {char}
        if water_platform and water_platform.Parent then filter[2] = water_platform end
        water_ray_params.FilterDescendantsInstances = filter
        local result = workspace:Raycast(hrp.Position + Vector3.new(0, 2, 0), Vector3.new(0, -10, 0), water_ray_params)
        local over_water = result and result.Instance == workspace.Terrain and result.Material == Enum.Material.Water
        if over_water then
            if not water_platform or not water_platform.Parent then
                water_platform = Instance.new("Part")
                water_platform.Size = Vector3.new(14, 0.2, 14)
                water_platform.Anchored = true
                water_platform.CanCollide = true
                water_platform.Transparency = 1
                water_platform.CanTouch = false
                water_platform.Name = "_tbwaterplat"
                water_platform.Parent = workspace
            end
            water_platform.CFrame = CFrame.new(hrp.Position.X, result.Position.Y, hrp.Position.Z)
        else
            if water_platform and water_platform.Parent then
                water_platform:Destroy(); water_platform = nil
            end
        end
    end)
    -- UG Resolver RenderStep: runs last every frame, pins HRP underground while X held
    pcall(RunService.UnbindFromRenderStep, RunService, "UGResolverRS"); RunService:BindToRenderStep("UGResolverRS", Enum.RenderPriority.Last.Value + 1, function()
        if not S.ug_resolver_holding then return end
        local char = LocalPlayer.Character
        local hrp  = char and char:FindFirstChild("HumanoidRootPart")
        if not S.ug_resolver_enabled or cheat._input_focused==false or not hrp
            or hrp~=coincide.ug_resolver_entry_root or not S.ug_resolver_entry_cf then
            cheat.release_ug_resolver()
            return
        end
        if cheat._ug_vis_active then return end
        local baseY = S.ug_resolver_entry_cf.Position.Y
        -- allow XZ movement but lock Y underground
        local targetPos = Vector3.new(hrp.Position.X, baseY - S.ug_resolver_depth, hrp.Position.Z)
        pcall(function() hrp.CFrame = CFrame.new(targetPos) * CFrame.Angles(0, select(2, hrp.CFrame:ToOrientation()), 0) end)
    end)

    Library:Connect(UserInputService.InputBegan, function(input,gp)
        if gp then return end
        if input.KeyCode==Enum.KeyCode.X and S.ug_resolver_enabled and not Window.IsOpen and cheat._input_focused~=false then
            local char=LocalPlayer.Character
            local root=char and char:FindFirstChild("HumanoidRootPart")
            local hum=char and char:FindFirstChildOfClass("Humanoid")
            if not(root and hum and hum.Health>0) or cheat._ug_vis_active then return end
            S.ug_resolver_entry_cf=root.CFrame
            coincide.ug_resolver_entry_root=root
            S.ug_resolver_holding=true
        end
    end)
    Library:Connect(UserInputService.InputEnded, function(input)
        if input.KeyCode==Enum.KeyCode.X then cheat.release_ug_resolver() end
    end)
    local function cleanupMovement()
        clearWaterPlatform()
        cheat.release_ug_resolver()
        for _,owner in ipairs({"move_speed","move_third_person_camera","move_third_person_mouse","move_third_person_viewmodel"}) do
            cheat.utility.restore_owned(owner)
        end
        _tp_vm_hidden=nil
        _tp_vm_scan_at=0
    end
    Library:Connect(LocalPlayer.CharacterRemoving,cleanupMovement)
    Library:Connect(UserInputService.WindowFocusReleased,function()
        cheat.release_ug_resolver()
        cheat.utility.restore_owned("move_third_person_mouse")
    end)
    Window:OnUnload(function()
        speed_enabled,tp_enabled,no_fall,run_on_water=false,false,false,false
        if mine_remover_conn then mine_remover_conn:Disconnect(); mine_remover_conn=nil end
        cleanupMovement()
    end)
end

do
    local FlyL = FlyCat:Section({ Name = "Fly Hack", Side = 1 })
    local fly_enabled=false; local fly_speed_f=10; local fly_yspeed_f=10

    FlyL:Toggle({ Name="Fly Hack",  Flag="fly_on",     Callback=function(v) fly_enabled=v end }):Keybind({ Flag="fly_key", Mode="Toggle", Callback=function(v) if Library.SetFlags["fly_on"] then Library.SetFlags["fly_on"](v) end end })
    FlyL:Slider({ Name="Speed",     Flag="fly_speed",  Min=1,Max=50,Increment=1, Default=10, Callback=function(v) fly_speed_f=v end })
    FlyL:Slider({ Name="Y Speed",   Flag="fly_yspeed", Min=1,Max=50,Increment=1, Default=10, Callback=function(v) fly_yspeed_f=v end })

    local _fly_parts = {}
    local _fly_parts_char = nil
    local function _rebuild_fly_parts(char)
        _fly_parts = {}
        for _, p in char:GetDescendants() do
            if p:IsA("BasePart") then _fly_parts[#_fly_parts+1] = p end
        end
        _fly_parts_char = char
    end
    Library:Connect(Players.LocalPlayer.CharacterAdded, function(char)
        _fly_parts = {}; _fly_parts_char = nil
        char.DescendantAdded:Connect(function(d) if d:IsA("BasePart") then _fly_parts[#_fly_parts+1]=d end end)
        char.DescendantRemoving:Connect(function(d)
            if d:IsA("BasePart") then
                for i=#_fly_parts,1,-1 do if _fly_parts[i]==d then table.remove(_fly_parts,i); break end end
            end
        end)
        _rebuild_fly_parts(char)
    end)
    local _init_char = Players.LocalPlayer.Character
    if _init_char then
        _init_char.DescendantAdded:Connect(function(d) if d:IsA("BasePart") then _fly_parts[#_fly_parts+1]=d end end)
        _init_char.DescendantRemoving:Connect(function(d)
            if d:IsA("BasePart") then
                for i=#_fly_parts,1,-1 do if _fly_parts[i]==d then table.remove(_fly_parts,i); break end end
            end
        end)
        _rebuild_fly_parts(_init_char)
    end

    cheat.utility.new_heartbeat(LPH_JIT_MAX(function(delta)
        local c   = Players.LocalPlayer.Character
        local hrp = c and c:FindFirstChild("HumanoidRootPart")
        if fly_enabled and hrp then
            local cl  = Camera.CFrame.LookVector
            cl = Vector3.new(cl.X,0,cl.Z)
            local dir = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir=dir+cl end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir=dir-cl end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir=dir+Vector3.new(-cl.Z,0,cl.X) end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir=dir+Vector3.new(cl.Z,0,-cl.X) end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space)       then dir=dir+Vector3.yAxis end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir=dir-Vector3.yAxis end
            if dir~=Vector3.zero then dir=dir.Unit end
            local ccf = cheat.real_CFrame or hrp.CFrame
            local ncf = ccf
                + Vector3.new(dir.X,0,dir.Z)*(fly_speed_f*delta)
                + Vector3.yAxis*(dir.Y*fly_yspeed_f*delta)
            hrp.CFrame = ncf
            if cheat.real_CFrame then cheat.real_CFrame=ncf end
            if c ~= _fly_parts_char then _rebuild_fly_parts(c) end
            for _i=1,#_fly_parts do _fly_parts[_i].AssemblyLinearVelocity=Vector3.zero end
        end
    end))
end

end
