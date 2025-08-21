task.wait(5)
repeat task.wait() until game:IsLoaded()

--// References
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local VirtualInputManager = game:GetService("VirtualInputManager")
local TeleportService = game:GetService('TeleportService')

--// Variables
local Player = Players.LocalPlayer
local PlayerGui = Player.PlayerGui

local GetLuffo, GetMaxUnits, GetUnitUpgrade, GetEndScreen, GetYen, ActiveUnits do
    local UpgradePrice = {250, 400, 650, 900}

    GetLuffo = function()
        local Windows = PlayerGui:FindFirstChild("Windows")
        if not Windows then return end

        for _, Unit in pairs(Windows.Units.Holder.Main.Units:GetChildren()) do
            if Unit.Name and #Unit.Name ~= 36 then continue end

            return Unit.Name
        end

        return nil
    end

    GetMaxUnits = function()
        local Count = 1
        for _, Unit in pairs(workspace.Units:GetChildren()) do
            if not Unit:FindFirstChild("HumanoidRootPart") then continue end
            if #Unit.Name ~= 36 then continue end

            Count = Count + 1
        end

        return Count
    end

    GetUnitUpgrade = function()
        for _, v in pairs(ActiveUnits()) do
            if #v.Data.Upgrades == v.Data.CurrentUpgrade then continue end
        
            return { UUID = v.UniqueIdentifier, Price = UpgradePrice[v.Data.CurrentUpgrade] }
        end

        return { UUID = nil, Price = 0 }
    end

    GetEndScreen = function()
        for _, v in pairs(PlayerGui:GetChildren()) do
            if v.Name ~= "EndScreen" then continue end
            if not v:FindFirstChild("Holder") then continue end
        
            return v
        end

        return nil
    end

    GetYen = function()
        local Hotbar = PlayerGui:FindFirstChild("Hotbar")
        if Hotbar and Hotbar:FindFirstChild("Main") and Hotbar.Main:FindFirstChild("Yen") then
            local Yen = Hotbar.Main.Yen.Text
            Yen = Yen:match("[%d,]+")
            if Yen then
                Yen = Yen:gsub(",", "")
                return tonumber(Yen)
            end
        end

        return 0
    end
end


--// Start Logic
do
    local islobby = game.PlaceId == 16146832113

    local Position = {
        vector.create(428.24322509765625, 3.5504953861236572, -345.4283447265625),
        vector.create(430.56524658203125, 3.5504953861236572, -345.2703857421875),
        vector.create(426.5247497558594, 3.5504953861236572, -347.4035949707031),
        vector.create(430.7416076660156, 3.5504953861236572, -351.0656433105469),
        vector.create(425.4416198730469, 3.5504953861236572, -351.3089599609375),
        vector.create(425.72564697265625, 3.5504953861236572, -349.1819152832031)
    }
    local Interaction = {{ Index = 1, Text = "Okay!" }, { Index = 2, Text = "Yeah!" }, { Index = 2, Text = "Okay!" }}

    if not islobby then
        task.spawn(function()
            while task.wait(0.1) do
                local ViewFrames = PlayerGui:FindFirstChild("ViewFrames")
                if not ViewFrames then continue end
                
                local ItemFrame = ViewFrames:FindFirstChild("ViewFrame")
                if ItemFrame and ItemFrame.Visible then
                    VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
                    VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
                end

                local SkipWave = PlayerGui:FindFirstChild("SkipWave")
                if SkipWave then
                    ReplicatedStorage.Networking.SkipWaveEvent:FireServer("Skip")
                end

                local EndScreen = GetEndScreen()
                if EndScreen then
                    ReplicatedStorage.Networking.EndScreen.VoteEvent:FireServer("Retry")
                end
            end
        end)

        repeat task.wait(0.1)
            for _, v in next, getgc(true) do
                if typeof(v) == "table" and rawget(v, "_ActiveUnits") then
                    ActiveUnits = v.GetAllPlacedUnits
                end
            end
        until ActiveUnits
    end

    while task.wait() do
        local Level = Player:GetAttribute("Level")
        if not Level then continue end
    
        if Level < 10 then
            if islobby then
                if PlayerGui:FindFirstChild("Dialogue") then
                    for _, Interact in pairs(Interaction) do
                        ReplicatedStorage.Networking.State.DialogueEvent:FireServer("Interact", {"StarterUnitDialogue", Interact.Index, Interact.Text})
                        task.wait(0.25)
                    end
                end
        
                if not PlayerGui.HUD.Main.Units["1"]:FindFirstChild("UnitTemplate") then
                    local Luffo = GetLuffo()
                    if not Luffo then
                        ReplicatedStorage.Networking.Units.UnitSelectionEvent:FireServer("Select", "Luffo")
                        task.wait(0.25)
                    end
        
                    ReplicatedStorage.Networking.Units.EquipEvent:FireServer("Equip", Luffo)
                    task.wait(0.25)
                else
                    task.wait(1)
                    ReplicatedStorage.Networking.LobbyEvent:FireServer("AddMatch", {
                        Difficulty = "Normal",
                        Act = "Act1",
                        StageType = "Story",
                        Stage = "Stage1",
                        FriendsOnly = true
                    })
                    task.wait(1)
                    ReplicatedStorage.Networking.LobbyEvent:FireServer("StartMatch")
                end
            else
                local Placement = GetMaxUnits()
                if Position[Placement] and GetYen() >= 300 then
                    ReplicatedStorage.Networking.UnitEvent:FireServer("Render", {
                        "Luffo", 39,
                        Position[Placement],
                        0
                    })
                    task.wait(0.5)
                elseif not Position[Placement] then
                    local UnitUpgrade = GetUnitUpgrade()

                    if UnitUpgrade.UUID and GetYen() >= UnitUpgrade.Price then
                        ReplicatedStorage.Networking.UnitEvent:FireServer("Upgrade", UnitUpgrade.UUID)
                        task.wait(0.5)
                    end
                end
            end
        else
            if not islobby then
                task.wait(1)
                TeleportService:Teleport(16146832113)
            end

            task.wait(1)
            TeleportService:Teleport(18219125606)
        end
    end

    for _, v in next, getconnections(Player.Idled) do
        v:Disable()
    end
end
