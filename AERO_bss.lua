-- AERO.bss Unified Auto-Loader (Auto-selects Main BSS / Hive Hub / Retro Swarm)
local SCRIPT_RUN_ID = string.format("%.6f_%d", os.clock(), math.random(100000, 999999))

local function SetActiveRunId(id)
    if getgenv then getgenv().AERO_ACTIVE_RUN_ID = id end
    _G.AERO_ACTIVE_RUN_ID = id
    if type(shared) == "table" then shared.AERO_ACTIVE_RUN_ID = id end
    pcall(function()
        local lp = game:GetService("Players").LocalPlayer
        if lp then lp:SetAttribute("AERO_ACTIVE_RUN_ID", id) end
    end)
end

local function GetActiveRunId()
    local g = getgenv and getgenv() or nil
    if g and g.AERO_ACTIVE_RUN_ID ~= nil then return g.AERO_ACTIVE_RUN_ID end
    if _G.AERO_ACTIVE_RUN_ID ~= nil then return _G.AERO_ACTIVE_RUN_ID end
    if type(shared) == "table" and shared.AERO_ACTIVE_RUN_ID ~= nil then return shared.AERO_ACTIVE_RUN_ID end
    local ok, attr = pcall(function()
        local lp = game:GetService("Players").LocalPlayer
        return lp and lp:GetAttribute("AERO_ACTIVE_RUN_ID") or nil
    end)
    return ok and attr or nil
end

local function DestroyStaleAEROUI()
    local containers = {}
    if gethui then
        local ok, hui = pcall(gethui)
        if ok and hui then table.insert(containers, hui) end
    end
    pcall(function() table.insert(containers, game:GetService("CoreGui")) end)
    pcall(function()
        local lp = game:GetService("Players").LocalPlayer
        local pg = lp and lp:FindFirstChild("PlayerGui")
        if pg then table.insert(containers, pg) end
    end)
    for _, root in ipairs(containers) do
        pcall(function()
            for _, ch in ipairs(root:GetChildren()) do
                if ch:IsA("ScreenGui") and (ch.Name == "AERO_UI" or ch.Name == "AERO_RETRO_UI") then
                    ch:Destroy()
                end
            end
        end)
    end
    pcall(function()
        local lp = game:GetService("Players").LocalPlayer
        local char = lp and lp.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hrp then
            local ao = hrp:FindFirstChild("AERO_FaceAlign"); if ao then ao:Destroy() end
            local att = hrp:FindFirstChild("AERO_FaceAtt"); if att then att:Destroy() end
            local bv = hrp:FindFirstChild("AERO_FlyBV"); if bv then bv:Destroy() end
            local ap = hrp:FindFirstChild("AERO_FlyAP"); if ap then ap:Destroy() end
            local fao = hrp:FindFirstChild("AERO_FlyAO"); if fao then fao:Destroy() end
        end
        if hum then hum.PlatformStand = false end
    end)
end

local function CleanupAllVersions()
    SetActiveRunId(SCRIPT_RUN_ID)
    local envs = {}
    if getgenv then table.insert(envs, getgenv()) end
    table.insert(envs, _G)
    if type(shared) == "table" then table.insert(envs, shared) end
    local called = {}
    for _, env in ipairs(envs) do
        for _, key in ipairs({ "AERO_BSS_Cleanup", "AERO_RETRO_Cleanup", "AERO_ActiveCleanup" }) do
            local fn = env[key]
            if type(fn) == "function" and not called[fn] then
                called[fn] = true
                pcall(fn)
            end
            env[key] = nil
        end
    end
    DestroyStaleAEROUI()
end
CleanupAllVersions()

local SwitchMode, RunMain, RunRetro
local IsSwitchingMode = false

local PlaceModes = {
    [17579225831] = "Retro", -- Retro Swarm Challenge (Arena)
    [17579226768] = "Retro", -- Retro Swarm Challenge Lobby
    [1537690962]  = "Main",  -- Bee Swarm Simulator (Main)
    [15579077077] = "Main",  -- Bee Swarm Simulator (Hive Hub)
}

local function DetectVersion()
    local forced = (getgenv and getgenv().AERO_FORCE_MODE) or _G.AERO_FORCE_MODE
    if forced == "Main" or forced == "Retro" then
        return forced, "Manual override"
    end

    local pid = game.PlaceId
    if PlaceModes[pid] then
        local tag = (pid == 15579077077) and "Hive Hub" or ((PlaceModes[pid] == "Retro") and "Retro PlaceId" or "Main PlaceId")
        return PlaceModes[pid], tag
    end

    -- Fallback 1: check place title via MarketplaceService
    local okInfo, info = pcall(function()
        return game:GetService("MarketplaceService"):GetProductInfo(pid)
    end)
    if okInfo and type(info) == "table" and type(info.Name) == "string" then
        if string.find(string.lower(info.Name), "retro", 1, true) then
            return "Retro", "PlaceName (" .. info.Name .. ")"
        end
    end

    -- Fallback 2: inspect workspace.FlowerZones (handles Test Realm / new sub-places)
    local fz = workspace:FindFirstChild("FlowerZones")
    if not fz then
        local t0 = os.clock()
        while not fz and (os.clock() - t0) < 3.0 do
            task.wait(0.1)
            fz = workspace:FindFirstChild("FlowerZones")
        end
    end
    if fz then
        local hasMainField, hasNonMainField = false, false
        local mainMarkers = {
            ["Pine Tree Forest"] = true, ["Sunflower Field"] = true,
            ["Dandelion Field"] = true, ["Blue Flower Field"] = true,
            ["Mountain Top Field"] = true, ["Pepper Patch"] = true,
        }
        for _, ch in ipairs(fz:GetChildren()) do
            if ch:IsA("BasePart") then
                if mainMarkers[ch.Name] then
                    hasMainField = true
                elseif ch.Name ~= "Hub Field" and ch.Name ~= "Ant Field" then
                    hasNonMainField = true
                end
            end
        end
        if hasNonMainField and not hasMainField then
            return "Retro", "FlowerZones (Retro fields)"
        end
    end

    return "Main", "Default"
end

RunMain = function()
    local S = {
        Players = game:GetService("Players"),
        Run = game:GetService("RunService"),
        UIS = game:GetService("UserInputService"),
        RS = game:GetService("ReplicatedStorage"),
        Http = game:GetService("HttpService"),
        Lighting = game:GetService("Lighting"),
        CoreGui = game:GetService("CoreGui"),
        VUser = game:GetService("VirtualUser"),
        Teleport = game:GetService("TeleportService"),
        Gui = game:GetService("GuiService"),
        Stats = game:GetService("Stats"),
        Tween = game:GetService("TweenService"),
        VIM = (function() local ok, s = pcall(function() return game:GetService("VirtualInputManager") end); return ok and s or nil end)(),
    }

    local LP = S.Players.LocalPlayer
    while not LP do task.wait(0.1); LP = S.Players.LocalPlayer end
    local CFG_FILE = "AERO_Config.json"
    local State, FlyBtns, Webhook, Nav, UI, Quests, Prog, Boost, ResFarm, RBC, Ant, MemMatch, Shrine, HoneyStorm, BuffKeep, StickBug, HiveTools, Extras, ScreenGui, Watermark, StopAll, Cleanup
    local function isRunAlive()
        if State and State.Unloaded then return false end
        if GetActiveRunId() ~= SCRIPT_RUN_ID then
            if Cleanup then pcall(Cleanup) elseif State then State.Unloaded = true end
            return false
        end
        return true
    end

    local Remotes = {
        EventsFolder      = "Events",
        ToolCollect       = "ToolCollect",
        PlayerHiveCommand = "PlayerHiveCommand",
        ClaimHive         = "ClaimHive",
        PlayerActives     = "PlayerActivesCommand",
        PlayerSprinkler   = "PlayerSprinklerCommand",
        ItemPackageEvent  = "ItemPackageEvent",
        ToyEvent          = "ToyEvent",
        BlenderCommand    = "BlenderCommand",
        QuestAccept       = "GiveQuestFromPool",
        QuestComplete     = "CompleteQuestFromPool",
        QuestAcceptAlt    = "GiveQuest",
        QuestCompleteAlt  = "CompleteQuest",
        ConstructCell     = "ConstructHiveCellFromEgg",
        HiddenSticker     = "HiddenStickerEvent",
        StickerStack      = "StickerStackActivate",
        RetrieveStats     = "RetrievePlayerStats",
        PlanterHarvest    = "PlanterModelCollect",
        AcceptAmulet      = "ClientAcceptAmulet",
        RejectAmulet      = "ClientRejectAmulet",
        RoboBearChallenge      = "RoboBearChallenge",
        RoboBearQuestSelect    = "RoboBearQuestSelect",
        RoboBearBeeSelect      = "RoboBearBeeSelect",
        RoboBearUpgradeSelect  = "RoboBearUpgradeSelect",
        RoboBearReroll         = "RoboBearReroll",
        RoboBearRoundStart     = "RoboBearRoundStart",
        RoboBearClaimRewards   = "RoboBearClaimRewards",
        RoboBearRoundEnd       = "RoboBearRoundEnd",
        WindShrine             = "WindShrineDonation",
        WindShrineTrigger      = "WindShrineTrigger",
        MemoryMatch            = "MemoryMatch",
        BadgeEvent             = "BadgeEvent",
        PlayerSettingsEvent    = "PlayerSettingsEvent",
        PromoCodeEvent         = "PromoCodeEvent",
        StickerPrinterActivate = "StickerPrinterActivate",
        NectarCondenser        = "NectarCondenser",
        BeequipEvent           = "BeequipEvent",
    }

    local Data = {
        MainFieldOrder = {
            "Sunflower Field", "Dandelion Field", "Mushroom Field",
            "Blue Flower Field", "Clover Field", "Strawberry Field",
            "Spider Field", "Bamboo Field", "Pineapple Patch",
            "Stump Field", "Cactus Field", "Pumpkin Patch",
            "Pine Tree Forest", "Rose Field", "Mountain Top Field",
            "Pepper Patch", "Coconut Field",
        },
        MainFieldSet = {},
        FieldColors = {
            ["Blue Flower Field"] = "Blue", ["Bamboo Field"] = "Blue", ["Pine Tree Forest"] = "Blue", ["Stump Field"] = "Blue",
            ["Mushroom Field"] = "Red", ["Strawberry Field"] = "Red", ["Rose Field"] = "Red", ["Pepper Patch"] = "Red",
            ["Sunflower Field"] = "White", ["Dandelion Field"] = "White", ["Spider Field"] = "White", ["Pineapple Patch"] = "White",
            ["Pumpkin Patch"] = "White", ["Coconut Field"] = "White",
        },
        BloomColors = {
            "All", "Blue", "White", "Red", "Yellow", "Pink", "Green",
            "Cyan", "Grey", "Black", "Marigold", "Scarlet", "Violet", "Periwinkle",
        },
        BlueCoreBees = { "Buoyant", "Tadpole", "Frosty", "Bubble", "Music", "Baby", "Diamond", "Ninja", "Bumble", "Cool" },
        PlanterTypes = {
            "Plastic Planter", "Candy Planter", "Red Clay Planter", "Blue Clay Planter",
            "Tacky Planter", "Pesticide Planter", "Heat-Treated Planter", "Hydroponic Planter",
            "Petal Planter", "Planter of Plenty", "Paper Planter", "Ticket Planter", "Festive Planter",
        },
        NectarPresets = {
            ["Blue (4 Nectars)"] = {
                { Planter = "Hydroponic Planter", Fallback = "Blue Clay Planter", Fields = { "Pine Tree Forest", "Blue Flower Field", "Bamboo Field", "Pumpkin Patch" } },
                { Planter = "Pesticide Planter",  Fallback = "Tacky Planter",     Fields = { "Blue Flower Field", "Bamboo Field", "Strawberry Field", "Pine Tree Forest" } },
                { Planter = "Petal Planter",      Fallback = "Candy Planter",     Fields = { "Pumpkin Patch", "Pineapple Patch", "Sunflower Field", "Dandelion Field" } },
            },
            ["Red"] = {
                { Planter = "Heat-Treated Planter", Fallback = "Red Clay Planter", Fields = { "Pepper Patch", "Rose Field", "Strawberry Field", "Mushroom Field" } },
                { Planter = "Red Clay Planter",     Fallback = "Tacky Planter",    Fields = { "Strawberry Field", "Rose Field", "Pepper Patch", "Mushroom Field" } },
                { Planter = "Pesticide Planter",    Fallback = "Plastic Planter",  Fields = { "Rose Field", "Cactus Field", "Clover Field", "Strawberry Field" } },
            },
            ["White"] = {
                { Planter = "Petal Planter",      Fallback = "Tacky Planter",     Fields = { "Pineapple Patch", "Pumpkin Patch", "Sunflower Field", "Dandelion Field" } },
                { Planter = "Candy Planter",      Fallback = "Plastic Planter",   Fields = { "Pumpkin Patch", "Coconut Field", "Sunflower Field", "Dandelion Field" } },
                { Planter = "Hydroponic Planter", Fallback = "Blue Clay Planter", Fields = { "Pine Tree Forest", "Blue Flower Field", "Dandelion Field", "Sunflower Field" } },
            },
        },
        StarTiers = {
            { Name = "Bronze",  Gifted = 5,  Cost = 1000000,     Toy = "Bronze Star Amulet Generator",  Pos = Vector3.new(173.8, 64.9, 309.2), Rank = 1 },
            { Name = "Silver",  Gifted = 10, Cost = 10000000,    Toy = "Silver Star Amulet Generator",  Pos = Vector3.new(163.4, 71.1, 363.3), Rank = 2 },
            { Name = "Gold",    Gifted = 20, Cost = 100000000,   Toy = "Gold Star Amulet Generator",    Pos = Vector3.new(214.1, 76.4, 363.6), Rank = 3 },
            { Name = "Diamond", Gifted = 30, Cost = 1000000000,  Toy = "Diamond Star Amulet Generator", Pos = Vector3.new(211.9, 83.0, 409.5), Rank = 4 },
            { Name = "Supreme", Gifted = 40, Cost = 10000000000, Toy = "Supreme Star Amulet Generator", Pos = Vector3.new(256.1, 88.9, 440.0), Rank = 5 },
        },
        ToyCoords = {
            ["Wealth Clock"]               = Vector3.new(330.5, 48.0, 191.8),
            ["Honey Dispenser"]            = Vector3.new(46.6, 4.6, 322.6),
            ["Blueberry Dispenser"]        = Vector3.new(308.6, 4.0, 136.5),
            ["Strawberry Dispenser"]       = Vector3.new(-320.6, 46.0, 270.0),
            ["Coconut Dispenser"]          = Vector3.new(-177.4, 72.3, 533.7),
            ["Treat Dispenser"]            = Vector3.new(193.4, 67.5, -124.1),
            ["Free Royal Jelly Dispenser"] = Vector3.new(129.1, 64.4, 335.0),
            ["Blue Field Booster"]         = Vector3.new(271.5, 58.0, 83.2),
            ["Red Field Booster"]          = Vector3.new(-315.1, 20.5, 243.5),
            ["Field Booster"]              = Vector3.new(-38.7, 176.2, -189.3),
            ["Sticker Stack"]              = Vector3.new(-417.8, 110.2, -151.2),
            ["Ant Pass Dispenser"]         = Vector3.new(125.0, 32.5, 495.0),
            ["Ant Challenge"]              = Vector3.new(95.0, 32.5, 502.0),
            ["Free Robo Pass Dispenser"]   = Vector3.new(-92.0, 183.5, -296.0),
            ["Robo Bear"]                  = Vector3.new(-92.0, 183.5, -296.0),
            ["Wind Shrine"]                = Vector3.new(-484.0, 142.0, 412.0),
            ["Honey Storm"]                = Vector3.new(238.0, 33.5, 165.0),
            ["Memory Match"]               = Vector3.new(135.0, 69.0, -96.0),
            ["Mega Memory Match"]          = Vector3.new(-460.0, 69.5, -88.0),
            ["Night Memory Match"]         = Vector3.new(-17.0, 312.5, -270.0),
            ["Extreme Memory Match"]       = Vector3.new(-405.0, 112.0, 545.0),
            ["Winter Memory Match"]        = Vector3.new(-52.0, 178.0, -210.0),
            ["Sticker Printer"]            = Vector3.new(205.0, 162.0, -195.0),
            ["Nectar Condenser"]           = Vector3.new(556.0, 143.0, -345.0),
            ["Sprout Summoner"]            = Vector3.new(-268.0, 27.0, 267.0),
            ["Mythic Meteor Shower"]       = Vector3.new(161.0, 128.0, -142.0),
            ["Snow Machine"]               = Vector3.new(260.0, 102.0, -45.0),
        },
        ToyCooldowns = {
            ["Wealth Clock"]               = 3600,
            ["Honey Dispenser"]            = 3600,
            ["Blueberry Dispenser"]        = 14400,
            ["Strawberry Dispenser"]       = 14400,
            ["Coconut Dispenser"]          = 14400,
            ["Glue Dispenser"]             = 79200,
            ["Treat Dispenser"]            = 3600,
            ["Free Royal Jelly Dispenser"] = 79200,
            ["Blue Field Booster"]         = 3600,
            ["Red Field Booster"]          = 3600,
            ["Field Booster"]              = 3600,
            ["Ant Pass Dispenser"]         = 7200,
            ["Free Robo Pass Dispenser"]   = 79200,
            ["Wind Shrine"]                = 3600,
            ["Honey Storm"]                = 14400,
            ["Memory Match"]               = 7200,
            ["Mega Memory Match"]          = 14400,
            ["Night Memory Match"]         = 28800,
            ["Extreme Memory Match"]       = 28800,
            ["Samovar"]                    = 21600,
            ["Stockings"]                  = 3600,
            ["Gingerbread House"]          = 7200,
            ["Honeyday Candles"]           = 14400,
            ["Beesmas Feast"]              = 5400,
            ["Onett's Lid Art"]            = 28800,
            ["Sprout Summoner"]            = 57600,
            ["Mythic Meteor Shower"]       = 79200,
            ["Winter Memory Match"]        = 14400,
            ["Snow Machine"]               = 7200,
        },
        Patterns = {
            "e_lol", "CornersXSnake", "Fork", "Kettle", "SuperCat",
            "Squares", "Lines", "Bowtie", "Auryn", "Stationary",
            "Circle", "Snake", "Sprinkler", "Cross", "Random", "Custom",
        },
        PatternWaypoints = {
            e_lol = { {0,0}, {0,-7}, {7,-7}, {7,0}, {0,0}, {-7,0}, {-7,7}, {0,7}, {7,7}, {7,-7}, {-7,-7}, {-7,0} },
            CornersXSnake = { {-9,-9}, {9,-9}, {9,-4}, {-9,-4}, {-9,0}, {9,0}, {9,4}, {-9,4}, {-9,9}, {9,9}, {0,0} },
            Fork = { {0,-8}, {0,8}, {-7,8}, {-7,-8}, {0,-8}, {7,-8}, {7,8}, {0,0} },
            Kettle = { {0,0}, {-6,-6}, {0,-9}, {6,-6}, {9,0}, {6,6}, {0,9}, {-6,6}, {-9,0}, {-4,0}, {4,0} },
            SuperCat = { {0,0}, {-8,-6}, {0,-9}, {8,-6}, {8,6}, {0,9}, {-8,6}, {-4,-4}, {4,-4}, {4,4}, {-4,4} },
            Squares = { {-4,-4}, {4,-4}, {4,4}, {-4,4}, {-8,-8}, {8,-8}, {8,8}, {-8,8} },
            Lines = { {-9,-6}, {9,-6}, {9,0}, {-9,0}, {-9,6}, {9,6} },
            Bowtie = { {-8,-7}, {8,7}, {8,-7}, {-8,7} },
            Auryn = { {0,-9}, {7,-5}, {9,2}, {4,8}, {-4,8}, {-9,2}, {-7,-5}, {0,-4}, {4,0}, {0,4}, {-4,0} },
            Stationary = { {0,0}, {2,0}, {0,2}, {-2,0}, {0,-2} },
            Snake = { {-8,-8}, {8,-8}, {8,0}, {-8,0}, {-8,8}, {8,8} },
            Cross = { {0,-8}, {0,8}, {-8,0}, {8,0} },
        },
        MapCoords = {
            ["Hive"]               = Vector3.new(-95.0, 6.5, 331.1),
            ["Sunflower Field"]    = Vector3.new(-209.0, 4.3, 176.6),
            ["Dandelion Field"]    = Vector3.new(-30.7, 4.3, 220.6),
            ["Mushroom Field"]     = Vector3.new(-89.7, 4.8, 111.7),
            ["Blue Flower Field"]  = Vector3.new(146.9, 4.9, 99.3),
            ["Clover Field"]       = Vector3.new(157.5, 34.4, 196.4),
            ["Spider Field"]       = Vector3.new(-43.5, 20.9, -13.6),
            ["Strawberry Field"]   = Vector3.new(-178.2, 20.9, -9.9),
            ["Bamboo Field"]       = Vector3.new(133.0, 21.0, -25.6),
            ["Rose Field"]         = Vector3.new(-327.5, 20.4, 129.5),
            ["Cactus Field"]       = Vector3.new(-188.5, 68.3, -101.6),
            ["Pumpkin Patch"]      = Vector3.new(-188.5, 68.3, -183.8),
            ["Pine Tree Forest"]   = Vector3.new(-328.7, 68.3, -187.3),
            ["Pineapple Patch"]    = Vector3.new(256.5, 68.9, -207.5),
            ["Stump Field"]        = Vector3.new(424.5, 97.2, -174.8),
            ["Mountain Top Field"] = Vector3.new(77.7, 176.3, -165.4),
            ["Coconut Field"]      = Vector3.new(-254.5, 71.8, 469.5),
            ["Pepper Patch"]       = Vector3.new(-488.8, 123.5, 535.7),
            ["Gate5"]              = Vector3.new(-3.3, 20.3, 77.2),
            ["Gate10"]             = Vector3.new(230.2, 67.9, -50.9),
            ["Gate15"]             = Vector3.new(-240.1, 68.0, -51.7),
            ["Gate25"]             = Vector3.new(98.8, 176.0, -79.8),
            ["Gate35"]             = Vector3.new(-360.2, 49.7, 378.2),
            ["RedHQ_Bypass"]       = Vector3.new(-252.0, 20.5, 165.0),
            ["RedHQ_South"]        = Vector3.new(-310.0, 20.5, 275.0),
            ["BlueHQ"]             = Vector3.new(243.7, 4.1, 97.1),
            ["BlackBear"]          = Vector3.new(-256.1, 4.6, 296.9),
            ["PandaBear"]          = Vector3.new(104.1, 35.0, 48.2),
            ["ScienceBear"]        = Vector3.new(268.9, 102.3, 19.5),
            ["PolarBear"]          = Vector3.new(-106.8, 118.7, -77.4),
            ["SpiritBear"]         = Vector3.new(-365.5, 97.5, 479.4),
            ["Slingshot"]          = Vector3.new(78.8, 22.8, 148.2),
            ["MoonGen"]            = Vector3.new(21.3, 86.2, -56.4),
            ["StarHall"]           = Vector3.new(173.8, 64.9, 309.2),
        },
        NpcCoords = {
            ["Black Bear"]   = Vector3.new(-256.1, 4.6, 296.9),
            ["Brown Bear"]   = Vector3.new(281.0, 46.0, 236.0),
            ["Mother Bear"]  = Vector3.new(-183.0, 5.5, 88.0),
            ["Panda Bear"]   = Vector3.new(104.1, 35.0, 48.2),
            ["Science Bear"] = Vector3.new(268.9, 102.3, 19.5),
            ["Polar Bear"]   = Vector3.new(-106.8, 118.7, -77.4),
            ["Spirit Bear"]  = Vector3.new(-365.5, 97.5, 479.4),
            ["Bucko Bee"]    = Vector3.new(301.5, 61.5, 105.0),
            ["Riley Bee"]    = Vector3.new(-361.0, 73.5, 212.5),
            ["Bee Bear"]     = Vector3.new(-38.0, 6.0, 285.0),
            ["Onett"]        = Vector3.new(-9.0, 232.0, -518.0),
            ["Dapper Bear"]  = Vector3.new(556.0, 143.0, -361.0),
            ["Honey Bee"]    = Vector3.new(-382.0, 90.0, -219.0),
        },
        QuestPoolNpcs = {
            ["Bucko Bee"]  = "Bucko Bee",
            ["Riley Bee"]  = "Riley Bee",
            ["Polar Bear"] = "Polar Bear",
            ["Brown Bear"] = "Brown Bear",
            ["Bee Bear"]   = "Bee Bear",
        },
        MobSpawnFields = {
            ["Ladybug"]      = { "Strawberry Field", "Mushroom Field", "Clover Field" },
            ["Rhino Beetle"] = { "Blue Flower Field", "Bamboo Field", "Clover Field", "Pineapple Patch" },
            ["Mantis"]       = { "Pine Tree Forest", "Pineapple Patch" },
            ["Scorpion"]     = { "Rose Field" },
            ["Spider"]       = { "Spider Field" },
            ["Werewolf"]     = { "Cactus Field", "Pumpkin Patch", "Pine Tree Forest" },
        },
    }
    for _, n in ipairs(Data.MainFieldOrder) do Data.MainFieldSet[n] = true end

    local DefaultConfig = {
        ShowStatusOverlay = true, UIScale = 100,
        HiveFarmStyle = "Blue", BlueSelectedField = "Pine Tree Forest", RedSelectedField = "Pepper Patch",
        AutoFarm = false, SelectedField = "Pine Tree Forest", FieldFarmMode = "Tokens",
        TokenPriority = "Blue Hive", FarmPattern = "e_lol", PatternRadius = 20,
        CustomPattern = "-6,-6; 6,-6; 6,0; -6,0; -6,6; 6,6", CustomAddX = 0, CustomAddZ = 0,
        AutoDig = true, AutoSprinkler = false, SprinklerPosition = "Center", AvoidMobs = true,
        IgnoreHoneyTokens = false, PrioritizeAbilityTokens = true, FarmBubbles = true, BubbleMode = "Always", FarmFuzzyBombs = false, FarmFlames = false,
        FarmPuppyBall = false, FarmUnderClouds = false, FarmUnderBalloons = true, BalloonFarmRadius = 18,
        FarmShowers = false, FarmCoconuts = false,
        FarmMythicMeteors = false, FarmDupedTokens = false,
        FarmSprouts = false, FarmLeaves = false, FarmBoostedFields = false, BoostedFieldColor = "Blue",
        SmartCrosshair = false, AutoTriangulate = false, FarmFireflies = false,
        FarmBlooms = false, BloomTargetColor = "All",
        AutoFaceMode = "Off",
        FarmPuffshrooms = false, PuffMaintain100x = false, PuffMinLevel = 1, PuffMaxLevel = 15,
        PuffLevelPriority = "High to Low", PuffRarityPriority = "High to Low",
        PuffPriorityFields = "",
        AutoConvert = true, ConvertPercent = 95, ConvertHiveBalloon = true, ConvertBalloonAtMin = 9,
        AutoHoneyMask = false, MainMask = "Diamond Mask",
        AutoDemonMask = false, AutoMondo = false, MondoMode = "Kill + Loot", MondoWaitSec = 0, MondoMaxHpPct = 100,
        AutoTunnelBear = false, AutoCocoCrab = false, AutoKingBeetle = false, AutoStumpSnail = false,
        AutoCommando = false, AutoVicious = false, AutoWindy = false, AutoFieldMobs = false,
        MobLadybug = true, MobRhino = true, MobMantis = true, MobScorpion = true, MobSpider = false, MobWerewolf = true, LootBossTokens = true,
        AutoQuests = false, QuestTurnInAll = true, IgnoreBeesmasQuests = false, QuestPriorityNpc = "Bucko Bee",
        QuestCollectPollen = true, QuestDefeatMobs = false, QuestFeedBees = false, QuestUseToys = false,
        QuestUseItems = false, QuestCollectGoo = false, QuestGooMethod = "Passive",
        BestBlueField = "Pine Tree Forest", BestRedField = "Pepper Patch", BestWhiteField = "Coconut Field",
        QuestBucko = true, QuestRiley = false, QuestPolar = true, QuestBlack = false, QuestBrown = false,
        QuestScience = false, QuestPanda = false, QuestSpirit = false, QuestMother = false, QuestOnett = false, QuestDapper = false, QuestBeeBear = false,
        AutoProgress = false, ProgAutoEquipBest = true, ProgBuyGearSlots = true, ProgCollectAvailable = true,
        ProgCraftMaterials = true, ProgRollBlueHive = true, ProgAutoAmulets = true, ProgAutoQuests = true,
        ProgAutoPlanters = true, ProgProtectDiamondEggs = true,
        ProgReserveHoneyMask = true, ProgAutoSprinkler = true, ProgAutoBuyPlanters = true,
        AutoPlanters = false, PlanterNectarPreset = "Custom", MaxActivePlanters = 3, PlanterHarvestPct = 90, PlanterLootTokens = true,
        Planter1Enabled = true, PlanterSlot1 = "Hydroponic Planter", Planter1Field1 = "Pine Tree Forest", Planter1Field2 = "Blue Flower Field", Planter1Field3 = "Bamboo Field", Planter1Field4 = "Pumpkin Patch",
        Planter2Enabled = true, PlanterSlot2 = "Blue Clay Planter",  Planter2Field1 = "Blue Flower Field", Planter2Field2 = "Bamboo Field", Planter2Field3 = "Strawberry Field", Planter2Field4 = "None",
        Planter3Enabled = true, PlanterSlot3 = "Candy Planter",      Planter3Field1 = "Pumpkin Patch", Planter3Field2 = "Sunflower Field", Planter3Field3 = "Pineapple Patch", Planter3Field4 = "None",
        AutoAmulets = false, AutoStarAmulet = false, StarAmuletTier = "Auto (Best)", TargetStarPassive = "Pop Star",
        StarMinScore = 3, AutoMoonAmulet = false, MoonMinScore = 3, AmuletKeepPolicy = "Keep & Lock",
        StarAmuletLocked = false, StarLockedTierRank = 0, MoonAmuletLocked = false,
        ItemsOnlyFarming = true, ItemBlueExtract = false, ItemRedExtract = false, ItemEnzymes = false, ItemOil = false,
        ItemGlue = false, ItemTropicalDrink = false, ItemGlitter = false, ItemGumdrops = false, ItemFieldDice = false,
        ItemJellyBeans = false, ItemStingerCombat = false, ItemMicroConverter = false, MicroConvertAt = 90,
        AutoWealthClock = false, AutoHoneyDisp = false, AutoBlueberryDisp = false, AutoStrawberryDisp = false,
        AutoCocoDisp = false, AutoGlueDisp = false, AutoTreatDisp = false, AutoRJDisp = false,
        AutoBlueBooster = false, AutoRedBooster = false, AutoWhiteBooster = false,
        AutoHiddenStickers = false, AutoStickerTokens = true, AutoStickerStack = false,
        FlySpeed = 75, WalkSpeedEnabled = false, WalkSpeed = 36, AntiGlide = true,
        JumpPowerEnabled = false, JumpPower = 70, AutoJump = true, TokenRadius = 65,
        MenuKey = "RightShift", FreeFlyKey = "N", AutoClaimHive = true,
        AutoReconnect = false, ReconnectMode = "VIP Link", ReconnectVipLink = "", ReconnectDelay = 5,
        HideBees = false, HideBalloons = false, HideTokens = false, HidePlayers = false,
        HideDecorations = false, HideParticles = false, Disable3DRender = false, FPSCapEnabled = false, FPSCap = 30, AntiAFK = true,
        QuestTravelToNpc = true,
        WebhookEnabled = false, WebhookUrl = "", WebhookIntervalMin = 15,
        WebhookHourlyReport = true, WebhookHourlyBuffGraph = true,
        WebhookReconnectNotify = true, WebhookReconnectStyle = "Detailed Alert",
        WebhookReconnectCustom = "Kicked ({reason})! Reconnecting via {mode}...",
        AutoBoost = false, BoostDurationMin = 15, BoostAutoRepeat = false,
        BoostUseFieldBooster = true, BoostUseDice = true, BoostMaxDice = 5, BoostUseGlitter = true,
        BoostUseExtract = true, BoostUseEnzymes = true, BoostUseOil = true, BoostUseGlue = true, BoostUseTropical = true,
        BoostUseJellyBeans = false, BoostUseCloudVial = false, BoostUseStinger = false, BoostUseSuperSmoothie = false,
        BoostUseMicro = true, BoostMicroAt = 95,
        AutoResFarm = false, ResFarmTarget = "Strawberries", ResFarmQueue = "", ResFarmGoal = "0",
        ResFarmRotateMin = 15, ResFarmField = "Auto (Best)",
        ResFarmLeaves = true, ResFarmSprouts = true, ResPlantBean = false, ResBeanReserve = 5,
        ResAutoDispenser = true, ResAutoMobs = true, ResAutoCraft = false, ResStopOnGoal = true,
        UITheme = "Aero Blue",
        AutoRbc = false, RbcTargetRound = 10, RbcUseFreePass = true, RbcAutoPick = true, RbcPreferColor = "Auto", RbcUseCombatBuffs = true,
        AutoAnt = false, AntUseFreePass = true, AntMinBees = 20,
        AutoMemMatch = false, MemMatchNormal = true, MemMatchMega = true, MemMatchNight = true, MemMatchExtreme = true,
        AutoShrine = false, ShrineItem = "Cloud Vial", ShrineAmount = 1, ShrineMinReserve = 2,
        AutoHoneyStorm = false, AutoSummonHoneyStorm = false,
        AutoAntPassDisp = false, AutoRoboPassDisp = false, AutoBeesmasToys = false,
        ProgAutoLevelBees = false, ProgTreatReserve = 1000,
        BuffMaintainer = false, BuffSaveStacks = true,
        BuffExtendGlitter = false, BuffGlitterMinStack = 2, BuffGlitterAtSec = 25, BuffGlitterReserve = 5,
        BuffKeepWealthClock = true, BuffKeepStickerStack = false,
        BuffAutoPollenItems = false, BuffItemMinReserve = 10,
        SafeAntiReset = true,
        FlyPhysicsMode = "Smooth (Align)", CaveBypass = true,
        AutoClaimBadges = true, AutoPromoCodes = false,
        StickerStackUseTickets = false,
        AutoStickerPrinter = false, StickerPrinterEgg = "Basic Egg",
        AutoNectarCondenser = false, CondenserNectar = "Comforting",
        AutoStickBug = false, StickBugSpawn = false, StickBugTickets = false, StickBugTotems = true, StickBugLoot = true,
        HiveToolCol = 1, HiveToolRow = 1,
        AutoGiftedBasic = false, GiftedBasicBuyEggs = true,
        AutoRjRoller = false, RjTargetBee = "Buoyant", RjTargetRarity = "Mythic", RjStopGifted = true,
        AutoMutations = false, MutaTarget = "Any", MutaMinPct = 1, MutaAutoNeon = true, MutaBatchAmt = 50,
        WebhookCustomEmojis = true, WebhookIncludeBalloon = true, WebhookIncludeDrives = false,
        WebhookIncludeDapper = false, WebhookIncludeItems = true,
        WebhookStickerAlerts = true, WebhookQuestDone = false,
        StandInPrecise = true, StandInPreciseAt = 75,
        AutoGuidingStar = false, AutoScorchingStar = false, AutoGummyStar = false,
        ConvertWaitSec = 0, ResetWhenConverting = false, Convert6xBubbleBloat = false,
        AutoAphid = true, AutoBadgeFarm = false,
        AutoFollowPlayer = false, FollowPlayerName = "",
        PlanterAutoWax = false,
        AutoBuyBeequips = false, BeequipMinPot = 4, AutoDelBeequips = false, BeequipDelBelow = 2,
        RbcSwitchGear = false, RbcGearRound = 5, RbcUseDrives = false, RbcDriveRound = 10,
        MemMatchSkipJunk = true,
        AutoSproutSummoner = false, AutoMeteorSummoner = false,
        AutoSnowbear = false, AutoRoboParty = false, AutoGummyBeacon = false, AutoSnowflakes = false, AutoWinterMM = false,
    }

    local function mergeConfig(base, override)
        local out = {}
        for k, v in pairs(base) do out[k] = v end
        if type(override) ~= "table" then return out end
        for k, v in pairs(override) do
            if base[k] ~= nil and type(base[k]) == type(v) then out[k] = v end
        end
        return out
    end

    local function loadConfigRaw()
        local rf, isf = (getgenv and getgenv().readfile) or readfile, (getgenv and getgenv().isfile) or isfile
        if type(rf) ~= "function" then return {} end
        if type(isf) == "function" and not isf(CFG_FILE) then return {} end
        local ok, raw = pcall(rf, CFG_FILE)
        if not ok or type(raw) ~= "string" then return {} end
        local dok, dec = pcall(function() return S.Http:JSONDecode(raw) end)
        return (dok and type(dec) == "table") and dec or {}
    end

    local Config = mergeConfig(DefaultConfig, loadConfigRaw())
    if Config.ReconnectMode == "Personal VIP (Rejoin)" then Config.ReconnectMode = "Personal VIP" end

    local savePending = false
    local function saveConfigRaw()
        local wf = (getgenv and getgenv().writefile) or writefile
        if type(wf) ~= "function" then return false, "No writefile" end
        local ok, enc = pcall(function() return S.Http:JSONEncode(Config) end)
        if not ok then return false, "Encode error" end
        local wok, err = pcall(wf, CFG_FILE, enc)
        return wok, wok and "Saved" or tostring(err)
    end
    local function scheduleSave()
        if savePending or (State and State.Unloaded) then return end
        savePending = true
        task.delay(2, function() savePending = false; if not (State and State.Unloaded) then saveConfigRaw() end end)
    end

    State = {
        Unloaded = false, MenuOpen = true, Minimized = false, ActiveTab = "Home", IsConverting = false, DispatchLock = false,
        Reconnecting = false, ReconnectCount = 0, LastKickReason = "", FreeFlying = false, ListeningKey = nil, LastStatus = "Idle", LastTarget = "None",
        SessionStart = os.clock(), StartHoney = 0, FPS = 60,
        CurrentMaskOverride = nil, SprinklerField = nil, SprinklerPlaced = false, SprinklerTryStart = 0, SprinklerTryField = nil, SprinklerFailCount = 0, SprinklerNextTry = 0, DetectedSprinkler = "Auto (1)",
        LastToyCheck = 0, LastQuestCheck = 0, LastQuestFeed = 0, LastStatsFetch = 0, LastHiveScan = 0, LastProgStep = 0,
        FlyVert = 0,
        LastStickerScan = 0, LastPlanterCheck = 0, LastAmuletCheck = 0, LastAmuletPrompt = 0, LastItemUse = {},
        PlanterSlotCursor = { 0, 0, 0 }, PlantedTracker = {}, PlanterStatusText = "Idle (0/3)", PlanterListText = "No active planters", PlanterActiveCount = 0,
        AmuletStatusText = "Idle", LastAmuletKind = "Star", LastAmuletTier = "Supreme", LastAmuletScoreText = "No roll yet",
        MoonCharms = 0, MoonAmuletCap = 0, DetectedStarRank = 0, HasSSA = false, BadgeCounts = nil, ProgSprinklerTarget = "Scanning...",
        CachedStats = nil, MatCounts = {}, HasMatData = false, _lastInvGuiScan = 0, DiamondEggs = 0, GiftedTypes = 0, OwnedGear = {}, SlotMaxOwned = {}, EquippedGear = {}, BestGearSummary = "Scanning...",
        BalloonFirstSeen = nil, BalloonRemMin = nil, _lastBlessingScan = 0, _blessingRemMin = nil, _hasBlessingTile = false,
        _lastPuffBlessScan = 0, _needsPuffBlessCache = true, PuffBlessActive = false, PuffBlessStacks = 0, _curPuffObj = nil,
        MondoFirstSeen = nil, BossLootActive = false, BossLootCenter = nil, BossLootStart = 0, BossLootEmptySince = nil, LastBossName = nil, LastBossActive = false,
        LastPuffActive = false, LastPuffPos = nil, PuffLootActive = false, PuffLootStart = 0, PuffLootEmptySince = nil,
        ProgStage = "Standby", ProgMilestone = "Enable Auto Progression", ProgAction = "Idle", ProgRatio = 0, ProgLog = {},
        HoneySamples = {}, HoneyRate = 0, HoneyRateShort = 0, LastHoneyPoll = 0,
        HiveSlotCount = 25, HiveBeeCount = 0, HiveBlueCount = 0, HiveRedCount = 0, HiveWhiteCount = 0, HiveGiftedCount = 0, HiveBuoyant = 0, HiveTadpole = 0, HiveBeeCounts = {}, HiveSampleCell = nil, HiveEmptyCell = nil, HiveRollAdvice = "Scanning...", HiveRollScore = 0, ProgPlanterTarget = "None", ProgShopStatus = "Checking...", StarAmuletPassive = "", HiveStatsText = "Scanning hive...",
        NavTarget = nil, NavMode = "Walk", NavFastTween = false, NavIsTravel = false, NavArrivalTol = 1.5,
        NavActive = false, NoclipApplied = false, FlyPhysicsApplied = false, FaceTarget = nil, AutoRotateOff = false,
        PatternStepIdx = 0, FieldWaypoint = nil, FieldWaypointTime = 0,
        _lastBoostedScan = 0, _boostedCache = nil, _lastPatternSeen = Config.FarmPattern, _lastFieldSeen = Config.SelectedField,
        LastPosCheck = nil, LastPosCheckTime = 0, StuckCount = 0, LastJumpTime = 0, LastMoveToPos = nil, LastMoveToTime = 0,
        LastHiveClaimTry = 0, LastWebhookTime = 0, LastWebhookSend = 0,
        QuestStatusText = "Idle", QuestActiveSummary = "No active quests parsed",
        QuestTargetField = nil, QuestTargetMob = nil, QuestTargetGoo = false, QuestTargetFeedItem = nil,
        QuestTargetUseItem = nil,
        QuestNeedsToys = {}, QuestCompletedCount = 0, QuestNpcNextTry = {}, QuestNpcRemoteNextTry = {}, LastQuestLogScan = 0,
        CombatKillCount = 0, CombatStatusText = "Idle",
        LastStickerStackTry = 0, LastAmuletFailTime = 0, SavedLighting = nil,
        HiveRollCell = nil, _progBuyFailUntil = {}, _progEquipCooldown = {}, _lastBlenderTry = 0, _lastSlotBuyFail = 0, _lastEggBuyFail = 0, _progAmuletCooldown = 0, _progLastStageField = nil, _lastProgStickerScan = 0,
        _digChar = nil, _digTool = nil, _digClickEv = nil, _lastDigEquip = 0,
        _questModsTried = false, _qCacheMod = nil, _qDataMod = nil, _qNpcMod = nil,
        _questActiveByNpc = {}, _questReadyList = {},
        _questTotalActive = 0, _questUnmappedActive = 0, _lastQuestGuiPeek = 0, _mobFieldCooldown = {},
        _fireflyTouched = setmetatable({}, { __mode = "k" }), _fireflyTouchTarget = nil, _fireflyTouchStart = 0,
        LastFireflyActive = false, LastFireflyPos = nil, FireflyLootActive = false, FireflyLootStart = 0, FireflyLootEmptySince = nil,
        LastUnderBalloonTime = 0, _lastBalloonAnchor = nil,
        _lastBuffGridScan = 0, _activeBuffCache = {}, _hiddenStickerBusy = false, _planterFailUntil = {},
        SessionHoneyEarned = 0, LastHoneyValue = nil,
        PlanterHarvestCount = 0, ToyReadyAt = {}, ToyLastFileSave = 0,
        _charParts = {}, _charCached = nil,
        _blessingStack = nil, _blessingLowSince = nil, LastBalloonConvertAt = 0, _calibrateBarAfterConvert = nil, _tileBarMode = nil, _barTrackStartFrac = nil, _barTrackLastFrac = nil,
        WhHoneyLog = {}, WhDailyLog = {}, WhLastSample = 0, WhLastDailySave = 0,
        WhLastActivityTick = os.clock(), WhTimeGather = 0, WhTimeConvert = 0, WhTimeOther = 0,
        WhHourStart = os.clock(), WhHourStartEarned = 0, WhLastHourEarned = 0, WhLastHourlyAvg = 0,
        WhHourGather = 0, WhHourConvert = 0, WhHourOther = 0,
        WhLastHourlySent = os.clock(), WhLastBuffSample = 0, WhBuffSamples = 0,
        WhBuffActive = {}, WhStaticBuffs = { clock = 0, blessing = 0, bloat = 0, tide = 0, mondo = 0 },
        WhLastNectars = {}, BuffIconMap = {}, _buffIconScanned = false, _lastRemoteStatsWh = 0,
        TokensCollectedSession = 0, TokensCollectedHour = 0,
        _lastDoDig = 0, _digStatus = "Waiting for collector",
        _tokenSkip = setmetatable({}, { __mode = "k" }), _curTokenObj = nil, _curTokenSince = 0, _curTokenNearSince = nil,
        _combatMobModel = nil, _combatMissSince = nil,
        _lastSSACheck = 0, _ssaActiveCache = false, BagFullSince = nil, BalloonClusterCount = 0, _lastCaveMobScan = 0, _caveMobCache = {},
        BoostActive = false, BoostPhase = "Idle", BoostStartTime = 0, BoostEndTime = 0, BoostField = nil,
        BoostDiceUsed = 0, BoostGlitterDone = false, BoostNextAutoAt = 0, BoostStatusText = "[TEST] Idle",
        ResFarmActiveKey = nil, ResFarmStartTime = 0, ResFarmStartCount = nil, ResFarmQueueIdx = 1,
        ResFarmRotateAt = 0, ResFarmLastBeanAt = 0, ResFarmLastCraftAt = 0, ResFarmViciousIdx = 1, ResFarmViciousNextAt = 0,
        ResFarmStatusText = "Idle", ResFarmRatio = 0,
        RbcActive = false, RbcRound = 0, RbcTargetField = nil, RbcTargetMob = nil, RbcStatusText = "Idle", RbcNextStartTry = 0, RbcLastMenuAct = 0, RbcBrokenUntil = 0,
        AntActive = false, AntStatusText = "Idle", AntNextTry = 0, AntStartTime = 0,
        MemMatchActive = false, MemMatchStatusText = "Idle", MemMatchNextTry = 0,
        ShrineStatusText = "Idle", ShrineNextTry = 0,
        HoneyStormActive = false, HoneyStormStatusText = "Idle", LastHoneyStormCheck = 0,
        LastTreatFeed = 0,
        BuffUrgentMap = {}, BuffUrgentText = "None", BuffFieldRemSec = nil, BuffFieldStack = 0,
        BuffKeepStatusText = "Standby", LastBuffKeepScan = 0, LastGlitterExtendAt = 0,
        LastBuffItemStagger = 0, NextDigDelay = 0.24,
        BssMods = {}, LastBadgeClaim = 0, LastPromoCheck = 0,
        LastStickerPrinter = 0, LastCondenser = 0,
        StickBugActive = false, StickBugStatusText = "Idle", StickBugNextSpawn = 0, StickBugLootUntil = 0, StickBugLootPos = nil,
        HiveToolStatusText = "Idle", HiveToolRunning = false,
        WhStartInventory = nil, WhLastStickerAlert = 0,
        WaxTimers = { swirled = {}, caustic = {} }, LastBadgeFarmScan = 0, BadgeFarmField = nil, BadgeFarmLabel = "None",
        GummyBeaconField = nil, GummyBeaconUntil = 0, LastBeequipCheck = 0, BeequipStatusText = "Idle",
        LastSnowflakeUse = 0, LastGummyGumdrop = 0, RbcGearApplied = false, RbcDriveRoundUsed = 0,
        LastAphidCheck = 0, PreciseBurnActive = false,
    }

    local Conns, UISync, Labels, OpenDropdowns = {}, {}, {}, {}
    local SavedVis = setmetatable({}, { __mode = "k" })

    local Util = {}
    function Util.Track(c) if c then table.insert(Conns, c) end; return c end
    function Util.SyncUI() for _, f in ipairs(UISync) do pcall(f) end; if UI and UI.RefreshVisibility then pcall(UI.RefreshVisibility) end; scheduleSave() end
    function Util.FlatDist(a, b) local dx, dz = a.X - b.X, a.Z - b.Z; return math.sqrt(dx * dx + dz * dz) end
    function Util.SafeFlatUnit(v)
        local f = Vector3.new(v.X, 0, v.Z)
        local m = f.Magnitude
        return (m > 1e-4) and (f / m) or Vector3.zero
    end
    function Util.IsFiniteVec(v)
        return v ~= nil and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
    end
    function Util.SafeDate(fmt)
        local ok, res = pcall(os.date, fmt or "%H:%M:%S")
        return ok and tostring(res) or "00:00:00"
    end
    function Util.WithDispatchLock(fn)
        if State.DispatchLock then return false end
        State.DispatchLock = true
        local ok, err = pcall(fn)
        State.DispatchLock = false
        if not ok and not State.Unloaded then warn("[AERO/Dispatch] " .. tostring(err)) end
        return ok
    end
    function Util.SafeSpawn(fn, tag)
        return task.spawn(function()
            local ok, err = pcall(fn)
            if not ok and not State.Unloaded then warn("[AERO/" .. (tag or "thread") .. "] " .. tostring(err)) end
        end)
    end
    function Util.TickPatternReset()
        if State._lastPatternSeen ~= Config.FarmPattern or State._lastFieldSeen ~= Config.SelectedField then
            State._lastPatternSeen = Config.FarmPattern; State._lastFieldSeen = Config.SelectedField; State.PatternStepIdx = 0
        end
    end

    function Util.GetRemote(name)
        local folder = S.RS:FindFirstChild(Remotes.EventsFolder)
        if not folder then return nil end
        local r = folder:FindFirstChild(name)
        return (r and (r:IsA("RemoteEvent") or r:IsA("RemoteFunction"))) and r or nil
    end

    function Util.SecureCall(fn, ...)
        if type(fn) ~= "function" then return false, nil end
        local setId = (getgenv and getgenv().setthreadidentity) or setthreadidentity
        local getId = (getgenv and getgenv().getthreadidentity) or getthreadidentity
        if type(setId) == "function" and type(getId) == "function" then
            local okG, prevId = pcall(getId)
            if okG and type(prevId) == "number" and prevId >= 8 then
                pcall(setId, 5)
                local res = table.pack(pcall(fn, ...))
                pcall(setId, prevId)
                return table.unpack(res, 1, res.n)
            end
        end
        return pcall(fn, ...)
    end

    function Util.GetBssMod(pathStr)
        if State.BssMods[pathStr] ~= nil then
            return State.BssMods[pathStr] ~= false and State.BssMods[pathStr] or nil
        end
        local cur = S.RS
        for seg in string.gmatch(pathStr, "[^%.]+") do
            cur = cur and cur:FindFirstChild(seg)
        end
        if cur and cur:IsA("ModuleScript") then
            local ok, res = pcall(require, cur)
            if ok and res ~= nil then
                State.BssMods[pathStr] = res
                return res
            end
        end
        State.BssMods[pathStr] = false
        return nil
    end

    function Util.Call(remote, ...)
        if not remote then return false, nil end
        local args = { ... }
        if remote:IsA("RemoteEvent") then return pcall(function() remote:FireServer(table.unpack(args)) end), nil
        elseif remote:IsA("RemoteFunction") then return pcall(function() return remote:InvokeServer(table.unpack(args)) end) end
        return false, nil
    end

    function Util.FmtNum(n)
        n = tonumber(n) or 0
        if n ~= n then return "0" end
        local sign = n < 0 and "-" or ""
        local a = math.abs(n)
        if a >= 1e12 then return sign .. string.format("%.2fT", a / 1e12) end
        if a >= 1e9 then return sign .. string.format("%.2fB", a / 1e9) end
        if a >= 1e6 then return sign .. string.format("%.2fM", a / 1e6) end
        if a >= 1e3 then return sign .. string.format("%.1fK", a / 1e3) end
        return sign .. tostring(math.floor(a))
    end

    function Util.FmtTime(sec)
        sec = math.max(tonumber(sec) or 0, 0)
        if sec ~= sec then sec = 0 end
        return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor((sec % 3600) / 60), math.floor(sec % 60))
    end

    function Util.PushProgLog(msg)
        table.insert(State.ProgLog, 1, "[" .. Util.SafeDate("%H:%M:%S") .. "] " .. msg)
        if #State.ProgLog > 7 then table.remove(State.ProgLog) end
    end

    local Refs = {
        FlowerZones       = workspace:FindFirstChild("FlowerZones"),
        Collectibles      = workspace:FindFirstChild("Collectibles"),
        Honeycombs        = workspace:FindFirstChild("Honeycombs"),
        Monsters          = workspace:FindFirstChild("Monsters"),
        Particles         = workspace:FindFirstChild("Particles"),
        Bees              = workspace:FindFirstChild("Bees"),
        NPCBees           = workspace:FindFirstChild("NPCBees"),
        Balloons          = workspace:FindFirstChild("Balloons"),
        Clouds            = workspace:FindFirstChild("Clouds"),
        Happenings        = workspace:FindFirstChild("Happenings"),
        Blooms            = workspace:FindFirstChild("Blooms"),
        Sprouts           = workspace:FindFirstChild("Sprouts"),
        HiddenStickers    = workspace:FindFirstChild("HiddenStickers"),
        Toys              = workspace:FindFirstChild("Toys"),
        Planters          = workspace:FindFirstChild("Planters"),
        Gates             = workspace:FindFirstChild("Gates"),
        ToolCollect       = Util.GetRemote(Remotes.ToolCollect),
        PlayerHiveCommand = Util.GetRemote(Remotes.PlayerHiveCommand),
        ClaimHive         = Util.GetRemote(Remotes.ClaimHive),
        PlayerActives     = Util.GetRemote(Remotes.PlayerActives),
        PlayerSprinkler   = Util.GetRemote(Remotes.PlayerSprinkler),
        ItemPackageEvent  = Util.GetRemote(Remotes.ItemPackageEvent),
        ToyEvent          = Util.GetRemote(Remotes.ToyEvent),
        BlenderCommand    = Util.GetRemote(Remotes.BlenderCommand),
        QuestAccept       = Util.GetRemote(Remotes.QuestAccept),
        QuestComplete     = Util.GetRemote(Remotes.QuestComplete),
        QuestAcceptAlt    = Util.GetRemote(Remotes.QuestAcceptAlt),
        QuestCompleteAlt  = Util.GetRemote(Remotes.QuestCompleteAlt),
        ConstructCell     = Util.GetRemote(Remotes.ConstructCell),
        HiddenSticker     = Util.GetRemote(Remotes.HiddenSticker),
        StickerStack      = Util.GetRemote(Remotes.StickerStack),
        RetrieveStats     = Util.GetRemote(Remotes.RetrieveStats),
        PlanterHarvest    = Util.GetRemote(Remotes.PlanterHarvest),
        AcceptAmulet      = Util.GetRemote(Remotes.AcceptAmulet),
        RejectAmulet      = Util.GetRemote(Remotes.RejectAmulet),
        RoboBearChallenge      = Util.GetRemote(Remotes.RoboBearChallenge),
        RoboBearQuestSelect    = Util.GetRemote(Remotes.RoboBearQuestSelect),
        RoboBearBeeSelect      = Util.GetRemote(Remotes.RoboBearBeeSelect),
        RoboBearUpgradeSelect  = Util.GetRemote(Remotes.RoboBearUpgradeSelect),
        RoboBearReroll         = Util.GetRemote(Remotes.RoboBearReroll),
        RoboBearRoundStart     = Util.GetRemote(Remotes.RoboBearRoundStart),
        RoboBearClaimRewards   = Util.GetRemote(Remotes.RoboBearClaimRewards),
        RoboBearRoundEnd       = Util.GetRemote(Remotes.RoboBearRoundEnd),
        WindShrine             = Util.GetRemote(Remotes.WindShrine),
        WindShrineTrigger      = Util.GetRemote(Remotes.WindShrineTrigger),
        MemoryMatch            = Util.GetRemote(Remotes.MemoryMatch),
        BadgeEvent             = Util.GetRemote(Remotes.BadgeEvent),
        PlayerSettingsEvent    = Util.GetRemote(Remotes.PlayerSettingsEvent),
        PromoCodeEvent         = Util.GetRemote(Remotes.PromoCodeEvent),
        StickerPrinterActivate = Util.GetRemote(Remotes.StickerPrinterActivate),
        NectarCondenser        = Util.GetRemote(Remotes.NectarCondenser),
        BeequipEvent           = Util.GetRemote(Remotes.BeequipEvent),
        Pollen = nil, Capacity = nil, Honey = nil,
    }

    function Util.Folder(key, name)
        local cur = Refs[key]
        if cur and cur.Parent then return cur end
        cur = workspace:FindFirstChild(name or key)
        Refs[key] = cur
        return cur
    end

    function Util.Remote(key)
        local cur = Refs[key]
        if cur and cur.Parent then return cur end
        local rName = Remotes[key]
        if not rName then return nil end
        cur = Util.GetRemote(rName)
        Refs[key] = cur
        return cur
    end

    local function ensureCoreStats()
        if Refs.Pollen and Refs.Pollen.Parent and Refs.Capacity and Refs.Capacity.Parent and Refs.Honey and Refs.Honey.Parent then return true end
        local st = LP:FindFirstChild("CoreStats")
        if not st then return false end
        if not (Refs.Pollen and Refs.Pollen.Parent) then local p = st:FindFirstChild("Pollen"); if p and (p:IsA("NumberValue") or p:IsA("IntValue")) then Refs.Pollen = p end end
        if not (Refs.Capacity and Refs.Capacity.Parent) then local c = st:FindFirstChild("Capacity"); if c and (c:IsA("NumberValue") or c:IsA("IntValue")) then Refs.Capacity = c end end
        if not (Refs.Honey and Refs.Honey.Parent) then local h = st:FindFirstChild("Honey"); if h and (h:IsA("NumberValue") or h:IsA("IntValue")) then Refs.Honey = h; if State.StartHoney == 0 then State.StartHoney = h.Value end end end
        return Refs.Pollen ~= nil and Refs.Capacity ~= nil and Refs.Honey ~= nil
    end
    ensureCoreStats()

    local MainFields = {}
    if Refs.FlowerZones then
        for _, ch in ipairs(Refs.FlowerZones:GetChildren()) do
            if ch:IsA("BasePart") and Data.MainFieldSet[ch.Name] then
                table.insert(MainFields, ch.Name)
            end
        end
        table.sort(MainFields)
        local hubPart = Refs.FlowerZones:FindFirstChild("Hub Field")
        if hubPart and hubPart:IsA("BasePart") and (#MainFields == 0 or game.PlaceId == 15579077077) then
            Data.MainFieldSet["Hub Field"] = true
            table.insert(MainFields, 1, "Hub Field")
            Config.SelectedField = "Hub Field"
        end
    end
    if #MainFields == 0 then MainFields = table.clone(Data.MainFieldOrder) end
    if not table.find(MainFields, Config.SelectedField) then Config.SelectedField = MainFields[1] end

    local PlanterFieldOpts = { "None" }
    for _, f in ipairs(MainFields) do table.insert(PlanterFieldOpts, f) end

    local Opt = { _gen = {} }

    function Opt.SetHidden(obj, hidden)
        if not obj or not obj.Parent then return end
        if obj:IsA("BasePart") then
            if obj:IsA("Terrain") then return end
            obj.LocalTransparencyModifier = hidden and 1 or 0
        elseif obj:IsA("Decal") or obj:IsA("Texture") then
            if hidden then
                if SavedVis[obj] == nil then SavedVis[obj] = obj.Transparency end
                obj.Transparency = 1
            elseif SavedVis[obj] ~= nil then obj.Transparency = SavedVis[obj]; SavedVis[obj] = nil end
        elseif obj:IsA("BillboardGui") or obj:IsA("SurfaceGui") or obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
            if hidden then
                if SavedVis[obj] == nil then SavedVis[obj] = obj.Enabled end
                obj.Enabled = false
            elseif SavedVis[obj] ~= nil then obj.Enabled = SavedVis[obj]; SavedVis[obj] = nil end
        end
    end

    function Opt.HideTree(root, hidden, tag, gen, sync)
        if not root or not root.Parent then return end
        Opt.SetHidden(root, hidden)
        local d = root:GetDescendants()
        for i = 1, #d do
            if tag and gen and Opt._gen[tag] ~= gen then return end
            local item = d[i]
            if item and item.Parent then Opt.SetHidden(item, hidden) end
            if not sync and i % 300 == 0 then task.wait() end
        end
    end

    local function runOptTask(tag, fn, sync)
        local g = (Opt._gen[tag] or 0) + 1
        Opt._gen[tag] = g
        if sync then pcall(fn, g, true) else Util.SafeSpawn(function() fn(g, false) end, tag) end
    end

    function Opt.HideBees(h, sync)
        runOptTask("hideBees", function(g, s)
            local b = Util.Folder("Bees"); if b then Opt.HideTree(b, h, "hideBees", g, s) end
            local nb = Util.Folder("NPCBees"); if nb then Opt.HideTree(nb, h, "hideBees", g, s) end
        end, sync)
    end
    function Opt.HideBalloons(h, sync)
        runOptTask("hideBalloons", function(g, s)
            local f = Util.Folder("Balloons"); if f then Opt.HideTree(f, h, "hideBalloons", g, s) end
        end, sync)
    end
    function Opt.HideTokens(h, sync)
        runOptTask("hideTokens", function(g, s)
            local f = Util.Folder("Collectibles"); if f then Opt.HideTree(f, h, "hideTokens", g, s) end
        end, sync)
    end
    function Opt.HidePlayers(h, sync)
        runOptTask("hidePlayers", function(g, s)
            for _, plr in ipairs(S.Players:GetPlayers()) do
                if Opt._gen.hidePlayers ~= g then return end
                if plr ~= LP and plr.Character then Opt.HideTree(plr.Character, h, "hidePlayers", g, s) end
            end
        end, sync)
    end

    function Opt.HideParticles(h, sync)
        runOptTask("hideParticles", function(g, s)
            for _, fn in ipairs({ "GlitchParticlesFolder", "PlayerFlames", "Cubs", "Indicators", "Particles", "Clouds", "Happenings" }) do
                local f = workspace:FindFirstChild(fn)
                if f then Opt.HideTree(f, h, "hideParticles", g, s) end
            end
            if s then return end
            local d = workspace:GetDescendants()
            for i = 1, #d do
                if Opt._gen.hideParticles ~= g then return end
                local o = d[i]
                if o and o.Parent and (o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Fire") or o:IsA("Smoke") or o:IsA("Sparkles")) then
                    Opt.SetHidden(o, h)
                end
                if i % 140 == 0 then task.wait() end
            end
        end, sync)
    end

    function Opt.HideDecorations(h, sync)
        runOptTask("hideDecorations", function(g, s)
            for _, name in ipairs({ "FieldDecos", "Decorations", "HiveDeco", "Leaderboards" }) do
                local f = workspace:FindFirstChild(name)
                if f then Opt.HideTree(f, h, "hideDecorations", g, s) end
            end
            local map = workspace:FindFirstChild("Map")
            if map then local fences = map:FindFirstChild("Fences"); if fences then Opt.HideTree(fences, h, "hideDecorations", g, s) end end
        end, sync)
    end

    function Opt.Set3D(on) pcall(function() S.Run:Set3dRenderingEnabled(on) end) end
    function Opt.ApplyFPS()
        local fn = (getgenv and getgenv().setfpscap) or setfpscap
        if type(fn) == "function" then
            pcall(fn, Config.FPSCapEnabled and math.clamp(tonumber(Config.FPSCap) or 30, 10, 240) or 0)
        end
    end

    function Opt.PotatoMode()
        runOptTask("potato", function(g)
            pcall(function()
                if not State.SavedLighting then
                    local fx = {}
                    for _, v in ipairs(S.Lighting:GetChildren()) do
                        if v:IsA("PostEffect") or v:IsA("Atmosphere") or v:IsA("Sky") then fx[v] = v.Enabled end
                    end
                    State.SavedLighting = {
                        GlobalShadows = S.Lighting.GlobalShadows,
                        FogEnd = S.Lighting.FogEnd,
                        Brightness = S.Lighting.Brightness,
                        Effects = fx,
                    }
                end
                S.Lighting.GlobalShadows = false; S.Lighting.FogEnd = 9e9; S.Lighting.Brightness = 1
                for _, v in ipairs(S.Lighting:GetChildren()) do
                    if v:IsA("PostEffect") or v:IsA("Atmosphere") or v:IsA("Sky") then v.Enabled = false end
                end
            end)
            local d = workspace:GetDescendants()
            for i = 1, #d do
                if State.Unloaded or Opt._gen.potato ~= g then return end
                local o = d[i]
                if o and o.Parent then
                    if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Fire") or o:IsA("Smoke") or o:IsA("Sparkles") then
                        o.Enabled = false
                    elseif o:IsA("BasePart") and not o:IsA("Terrain") then
                        pcall(function() o.CastShadow = false; o.Material = Enum.Material.SmoothPlastic end)
                    end
                end
                if i % 120 == 0 then task.wait() end
            end
        end, false)
    end

    local HideFolderCfg = { Bees = "HideBees", NPCBees = "HideBees", Balloons = "HideBalloons", Collectibles = "HideTokens" }
    local BoundHideFolders = setmetatable({}, { __mode = "k" })
    local function bindHideFolder(folder, cfgKey)
        if not folder or BoundHideFolders[folder] then return end
        BoundHideFolders[folder] = true
        Util.Track(folder.DescendantAdded:Connect(function(d)
            if Config[cfgKey] and not State.Unloaded then Opt.SetHidden(d, true) end
        end))
    end
    for fName, cfgKey in pairs(HideFolderCfg) do
        local f = workspace:FindFirstChild(fName)
        if f then bindHideFolder(f, cfgKey) end
    end
    local BoundTokenFolders = setmetatable({}, { __mode = "k" })
    local function bindTokenCounter(colFolder)
        if not colFolder or BoundTokenFolders[colFolder] then return end
        BoundTokenFolders[colFolder] = true
        Util.Track(colFolder.ChildRemoved:Connect(function(ch)
            if State.Unloaded or not ch or not ch:IsA("BasePart") then return end
            local _, _, hrp = Nav and Nav.Char()
            if hrp and Util.FlatDist(hrp.Position, ch.Position) <= 18 then
                State.TokensCollectedSession += 1
                State.TokensCollectedHour += 1
            end
        end))
    end
    bindTokenCounter(Util.Folder("Collectibles"))

    Util.Track(workspace.ChildAdded:Connect(function(ch)
        if ch.Name == "Collectibles" and not State.Unloaded then bindTokenCounter(ch) end
        local cfgKey = HideFolderCfg[ch.Name]
        if cfgKey and not State.Unloaded then
            bindHideFolder(ch, cfgKey)
            if Config[cfgKey] then Opt.HideTree(ch, true) end
        end
    end))

    local function bindHidePlr(plr)
        if plr == LP then return end
        Util.Track(plr.CharacterAdded:Connect(function(ch)
            if Config.HidePlayers and not State.Unloaded then
                task.wait(0.2)
                if Config.HidePlayers and not State.Unloaded and ch and ch.Parent then Opt.HideTree(ch, true) end
            end
        end))
    end
    Util.Track(S.Players.PlayerAdded:Connect(bindHidePlr))
    for _, plr in ipairs(S.Players:GetPlayers()) do bindHidePlr(plr) end

    Util.Track(LP.CharacterAdded:Connect(function()
        State.NoclipApplied = false
        State.FlyPhysicsApplied = false
        State.AutoRotateOff = false
        State.CurrentMaskOverride = nil
        State._charCached = nil
        State._charParts = {}
        State.SprinklerField = nil
        State.SprinklerPlaced = false
        State.SprinklerTryStart = 0
        State.SprinklerTryField = nil
        State.SprinklerFailCount = 0
        State.SprinklerNextTry = 0
    end))

    local RayH = { Params = RaycastParams.new(), LastChar = nil }
    RayH.Params.FilterType = Enum.RaycastFilterType.Exclude
    function RayH.GetParams(char)
        if RayH.LastChar ~= char then
            RayH.LastChar = char
            local ign = {}
            if char then table.insert(ign, char) end
            for _, fn in ipairs({ "FlowerZones", "Collectibles", "Particles", "Bees", "NPCBees", "Balloons", "Monsters", "FEMonsters", "Gates", "FieldDecos", "Decorations", "Gadgets", "Planters", "PlanterModels", "Sprouts", "Puffshrooms" }) do
                local f = workspace:FindFirstChild(fn)
                if f then table.insert(ign, f) end
            end
            RayH.Params.FilterDescendantsInstances = ign
        end
        return RayH.Params
    end

    local Hive = {}
    function Hive.PollenRatio()
        ensureCoreStats()
        if not Refs.Pollen or not Refs.Capacity then return 0, 0, 0 end
        local p, c = Refs.Pollen.Value, Refs.Capacity.Value
        return p, c, (c > 0 and (p / c) * 100 or 0)
    end
    function Hive.HasEquipped(name)
        local c = LP.Character
        return c ~= nil and c:FindFirstChild(name) ~= nil
    end
    function Hive.EquipItem(name, cat)
        local r = Util.Remote("ItemPackageEvent")
        if not r or not name or name == "" then return false end
        local ok, res = Util.Call(r, "Equip", { Mute = true, Type = name, Category = cat or "Accessory" })
        if not ok or res == false then
            ok = Util.Call(r, "Equip", { Type = name, Category = cat or "Accessory" })
        end
        return ok
    end
    function Hive.BuyItem(name, cat)
        local r = Util.Remote("ItemPackageEvent")
        if not r or not name or name == "" then return false end
        local ok, res = Util.Call(r, "Purchase", { Mute = true, Type = name, Category = cat or "Accessory" })
        if not ok or res == false then
            ok = Util.Call(r, "Purchase", { Type = name, Category = cat or "Accessory" })
        end
        return ok
    end
    function Hive.EquipMask(name)
        if not name or name == "" then return false end
        if Hive.HasEquipped(name) then State.CurrentMaskOverride = name; return true end
        State.CurrentMaskOverride = name
        return Hive.EquipItem(name, "Accessory")
    end
    function Hive.EnsureMask(name)
        if name and name ~= "" and (State.CurrentMaskOverride ~= name or not Hive.HasEquipped(name)) then
            Hive.EquipMask(name)
        end
    end

    function Hive.MyModel()
        local hc = LP:FindFirstChild("Honeycomb")
        if hc and hc:IsA("ObjectValue") and hc.Value and hc.Value.Parent then return hc.Value end
        local folder = Util.Folder("Honeycombs")
        if not folder then return nil end
        for _, h in ipairs(folder:GetChildren()) do
            local o = h:FindFirstChild("Owner")
            if o then
                if o:IsA("ObjectValue") and o.Value == LP then return h end
                if o:IsA("StringValue") and (o.Value == LP.Name or o.Value == LP.DisplayName) then return h end
            end
            local attrOwner = h:GetAttribute("Owner")
            if type(attrOwner) == "string" and (attrOwner == LP.Name or attrOwner == LP.DisplayName) then return h end
        end
        return nil
    end

    function Hive.MySpawn()
        local h = Hive.MyModel()
        if not h then return nil end
        local sp = h:FindFirstChild("SpawnPos")
        if sp and sp:IsA("CFrameValue") then return sp.Value.Position + Vector3.new(0, 3, 0)
        elseif sp and sp:IsA("BasePart") then return sp.Position + Vector3.new(0, 3, 0) end
        local b = h:FindFirstChild("Base") or h:FindFirstChildWhichIsA("BasePart")
        return (b and b:IsA("BasePart")) and (b.Position + Vector3.new(0, 4, 0)) or nil
    end

    function Hive.GetHiveId(hModel)
        if not hModel then return nil end
        local idObj = hModel:FindFirstChild("HiveID")
        if idObj and (idObj:IsA("IntValue") or idObj:IsA("NumberValue")) then return idObj.Value end
        return tonumber(string.match(hModel.Name, "(%d+)"))
    end

    function Hive.FindUnclaimedSpot()
        local folder = Util.Folder("Honeycombs")
        if not folder then return nil, nil, nil end
        local _, _, hrp = Nav and Nav.Char()
        local refPos = (hrp and hrp.Position) or Data.MapCoords.Hive
        local bestH, bestPos, bestId, bestDist = nil, nil, nil, math.huge
        for _, h in ipairs(folder:GetChildren()) do
            local o = h:FindFirstChild("Owner")
            if not o then continue end
            local isFree = (o:IsA("ObjectValue") and o.Value == nil) or (o:IsA("StringValue") and o.Value == "")
            if isFree then
                local sp = h:FindFirstChild("SpawnPos") or h:FindFirstChild("Platform")
                local pos = nil
                if sp and sp:IsA("CFrameValue") then pos = sp.Value.Position + Vector3.new(0, 3, 0)
                elseif sp and sp:IsA("BasePart") then pos = sp.Position + Vector3.new(0, 3, 0)
                else
                    local b = h:FindFirstChild("Base") or h:FindFirstChildWhichIsA("BasePart")
                    if b and b:IsA("BasePart") then pos = b.Position + Vector3.new(0, 4, 0) end
                end
                if pos and Util.IsFiniteVec(pos) then
                    local d = Util.FlatDist(refPos, pos)
                    if d < bestDist then bestDist = d; bestH = h; bestPos = pos; bestId = Hive.GetHiveId(h) end
                end
            end
        end
        return bestH, bestPos, bestId
    end

    function Hive.TryClaimHive(force)
        if Hive.MyModel() then return true end
        local now = os.clock()
        if not force and (now - State.LastHiveClaimTry) < 8 then return false end
        State.LastHiveClaimTry = now
        local hModel, spot, hiveId = Hive.FindUnclaimedSpot()
        if not spot or not Nav then return false end
        if UI and UI.SetStatus then UI.SetStatus("Claim Hive", hModel and hModel.Name or "Hive") end
        local arrived = Nav.MoveWait(spot, 25, 3.0)
        Nav.Stop()
        if not arrived then return false end
        local _, _, hrp = Nav.Char()
        if hrp and Util.FlatDist(hrp.Position, spot) > 8 then return false end
        task.wait(0.55)

        local claimR = Util.Remote("ClaimHive")
        if claimR and hiveId then
            Util.Call(claimR, hiveId)
            task.wait(0.50)
            if Hive.MyModel() then return true end
        end
        if hModel then
            local pr = hModel:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pr and fireproximityprompt then pcall(fireproximityprompt, pr); task.wait(0.45) end
            if Hive.MyModel() then return true end
            local cd = hModel:FindFirstChildWhichIsA("ClickDetector", true)
            if cd and fireclickdetector then pcall(fireclickdetector, cd, 0); task.wait(0.45) end
            if Hive.MyModel() then return true end
        end
        local cmdR = Util.Remote("PlayerHiveCommand")
        if cmdR then
            if hiveId then Util.Call(cmdR, "ClaimHive", hiveId); task.wait(0.35) end
            Util.Call(cmdR, "ClaimHive")
        end
        task.wait(0.60)
        return Hive.MyModel() ~= nil
    end

    function Hive.ParseMinutes(txt)
        if type(txt) ~= "string" then return nil end
        local m, s = string.match(txt, "(%d+)m%s*(%d+)s")
        if m and s then return tonumber(m) + (tonumber(s) / 60) end
        local mm, ss = string.match(txt, "(%d+):(%d+)")
        if mm and ss then return tonumber(mm) + (tonumber(ss) / 60) end
        local mOnly = string.match(txt, "(%d+)m")
        if mOnly then return tonumber(mOnly) end
        local sOnly = string.match(txt, "(%d+)s")
        if sOnly then return tonumber(sOnly) / 60 end
        return nil
    end

    function Hive.GetBalloonText(b)
        if not b or not b.Parent then return nil end
        for _, d in ipairs(b:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text ~= "" and string.find(d.Text, "%d") then
                return d.Text
            end
        end
        return nil
    end

    function Hive.MyBalloonInfo(hivePos)
        local bFolder = Util.Folder("Balloons")
        if not bFolder or not hivePos then State.BalloonFirstSeen = nil; return false, nil end
        local hb = bFolder:FindFirstChild("HiveBalloons")
        local scanList = hb and hb:GetChildren() or bFolder:GetChildren()
        local myLow = string.lower(LP.Name)
        local myDisp = string.lower(LP.DisplayName or LP.Name)
        local myHive = Hive.MyModel()
        local myHiveId = Hive.GetHiveId(myHive)

        -- Collect other hives' spawn positions so we never accidentally claim a neighbor's balloon
        local otherSpawns = {}
        local hcFolder = Util.Folder("Honeycombs")
        if hcFolder then
            for _, h in ipairs(hcFolder:GetChildren()) do
                if h ~= myHive then
                    local sp = h:FindFirstChild("SpawnPos")
                    local pos = nil
                    if sp and sp:IsA("CFrameValue") then pos = sp.Value.Position
                    elseif sp and sp:IsA("BasePart") then pos = sp.Position
                    else
                        local base = h:FindFirstChild("Base") or h:FindFirstChildWhichIsA("BasePart")
                        if base and base:IsA("BasePart") then pos = base.Position end
                    end
                    if pos and Util.IsFiniteVec(pos) then table.insert(otherSpawns, pos) end
                end
            end
        end

        local ownedB, bestB, bestDx = nil, nil, math.huge
        for _, b in ipairs(scanList) do
            if b and b.Parent and (hb ~= nil or (not b:IsA("Folder") and b.Name ~= "FieldBalloons")) then
                local p = b:FindFirstChild("BalloonRoot") or b:FindFirstChild("BalloonBody")
                    or b:FindFirstChild("BalloonRoot", true) or b:FindFirstChild("BalloonBody", true)
                    or (b:IsA("BasePart") and b or b:FindFirstChildWhichIsA("BasePart", true))
                if p and p:IsA("BasePart") and Util.IsFiniteVec(p.Position) then
                    local isExplicitMine, isExplicitOther = false, false
                    local bLow = string.lower(b.Name)
                    if string.find(bLow, myLow, 1, true) then isExplicitMine = true end
                    local own = b:FindFirstChild("Owner") or b:FindFirstChild("Player")
                    if own then
                        if own:IsA("ObjectValue") and own.Value then
                            if own.Value == LP then isExplicitMine = true else isExplicitOther = true end
                        elseif own:IsA("StringValue") and own.Value ~= "" then
                            local ov = string.lower(own.Value)
                            if ov == myLow or ov == myDisp then isExplicitMine = true else isExplicitOther = true end
                        elseif (own:IsA("IntValue") or own:IsA("NumberValue")) and own.Value > 0 then
                            if own.Value == LP.UserId or (myHiveId and own.Value == myHiveId) then isExplicitMine = true else isExplicitOther = true end
                        end
                    end
                    if isExplicitMine then ownedB = b; break end
                    if not isExplicitOther then
                        local dx = math.abs(p.Position.X - hivePos.X)
                        local flatD = Util.FlatDist(p.Position, hivePos)
                        if dx <= 9.5 and flatD <= 28 then
                            local closerToOther = false
                            for _, op in ipairs(otherSpawns) do
                                if Util.FlatDist(p.Position, op) + 0.5 < flatD or math.abs(p.Position.X - op.X) + 0.5 < dx then
                                    closerToOther = true; break
                                end
                            end
                            if (not closerToOther) and dx < bestDx then
                                bestDx = dx; bestB = b
                            end
                        end
                    end
                end
            end
        end

        local res = ownedB or bestB
        if not res then State.BalloonFirstSeen = nil; return false, nil end
        if not State.BalloonFirstSeen then State.BalloonFirstSeen = os.clock() end
        return true, res
    end

    function Hive.ReadTileBarRatio(bar, trackBlessing)
        if not bar or not bar:IsA("GuiObject") then return nil end
        local sy = bar.Size.Y.Scale
        local py = bar.Position.Y.Scale
        local ay = bar.AnchorPoint.Y
        local c = bar.BackgroundColor3
        local isDarkCurtain = (c.R < 0.25 and c.G < 0.25 and c.B < 0.25)

        local par = bar.Parent
        local rawFrac = nil
        local topGap, botGap = 99, 99
        if par and par:IsA("GuiObject") and par.AbsoluteSize.Y > 4 then
            local pTop = par.AbsolutePosition.Y
            local pH = par.AbsoluteSize.Y
            local pBot = pTop + pH
            local bY = bar.AbsolutePosition.Y
            local bH = bar.AbsoluteSize.Y
            local top = math.min(bY, bY + bH)
            local bot = math.max(bY, bY + bH)
            rawFrac = math.clamp(math.abs(bH) / pH, 0, 1)
            topGap = math.abs(top - pTop)
            botGap = math.abs(pBot - bot)
        elseif math.abs(sy) > 0.0001 and math.abs(sy) <= 1.005 then
            rawFrac = math.clamp(math.abs(sy), 0, 1)
        end

        -- Self-calibrating direction for BSS BuffTile Bar so a full 60m bar can NEVER be read as 0.6m
        if trackBlessing and rawFrac ~= nil then
            local now = os.clock()
            if State._calibrateBarAfterConvert and (now - State._calibrateBarAfterConvert) <= 25 then
                if rawFrac >= 0.65 then
                    State._tileBarMode = "remaining"
                    State._calibrateBarAfterConvert = nil
                elseif rawFrac <= 0.35 then
                    State._tileBarMode = "elapsed"
                    State._calibrateBarAfterConvert = nil
                end
            end
            if State._barTrackLastFrac == nil or math.abs(rawFrac - State._barTrackLastFrac) > 0.08 then
                State._barTrackStartFrac = rawFrac
            elseif State._barTrackStartFrac ~= nil then
                local diff = rawFrac - State._barTrackStartFrac
                if diff <= -0.008 then
                    State._tileBarMode = "remaining"
                elseif diff >= 0.008 then
                    State._tileBarMode = "elapsed"
                end
            end
            State._barTrackLastFrac = rawFrac

            if State._tileBarMode == "remaining" then
                return math.clamp(rawFrac, 0, 1)
            elseif State._tileBarMode == "elapsed" then
                return math.clamp(1 - rawFrac, 0, 1)
            end
        end

        -- Negative Y scale (classic BSS bottom-up fill bar: Position Y=1, Size Y=-remaining)
        if sy < -0.0001 and sy >= -1.005 then
            return math.clamp(math.abs(sy), 0, 1)
        end

        if rawFrac ~= nil then
            if rawFrac <= 0.001 then
                return isDarkCurtain and 1 or 0
            elseif rawFrac >= 0.992 then
                -- Full-height bar on an active tile defaults to FULL (1.0), never 0.01!
                return 1
            elseif botGap <= 2.5 and topGap > 2.5 then
                return rawFrac
            elseif topGap <= 2.5 and botGap > 2.5 then
                return isDarkCurtain and math.clamp(1 - rawFrac, 0, 1) or rawFrac
            end
        end

        if sy > 0.0001 and sy <= 1.005 then
            if ay >= 0.5 then
                return math.clamp(sy, 0, 1)
            elseif py > 0.005 and py <= 1.005 then
                return math.clamp(1 - py, 0, 1)
            elseif isDarkCurtain then
                return math.clamp(1 - sy, 0, 1)
            else
                return math.clamp(sy, 0, 1)
            end
        elseif py > 0.005 and py <= 1.005 then
            return math.clamp(1 - py, 0, 1)
        end
        return nil
    end

    function Hive.ExtractStrictRemSec(v, nowTs, depth)
        depth = depth or 0
        if type(v) ~= "table" or depth > 3 then return nil, nil end
        local stk = tonumber(v.Stacks or v.Stack or v.Count or v.Level or v.N or v.S)
        if type(v.Mods) == "table" then
            local r, s = Hive.ExtractStrictRemSec(v.Mods, nowTs, depth + 1)
            return r, stk or s
        end
        if #v > 0 then
            local bestRem, bestStk = nil, stk
            for i = 1, #v do
                local r, s = Hive.ExtractStrictRemSec(v[i], nowTs, depth + 1)
                if r and (not bestRem or r > bestRem) then bestRem = r end
                if s and (not bestStk or s > bestStk) then bestStk = s end
            end
            return bestRem, bestStk
        end
        local exp = tonumber(v.Expires or v.EndTime or v.E)
        local sT = tonumber(v.StartTime or v.Start or v.T)
        local dur = tonumber(v.Duration or v.Dur or v.D)
        local tl = tonumber(v.TimeLeft or v.Remaining)
        local remSec = nil
        if exp and exp > 1e8 then
            remSec = exp - nowTs
        elseif sT and sT > 1e8 and dur and dur > 0 then
            remSec = (sT + dur) - nowTs
        elseif tl ~= nil and tl >= 0 and tl <= 3700 then
            remSec = tl
        end
        if remSec and remSec >= 0 and remSec <= 3700 then
            return remSec, stk
        end
        return nil, stk
    end

    -- NOTE: 8277780065 is Balloon Aura (30s buff) — explicitly EXCLUDED here so it never masks Balloon Blessing!
    local BalloonBlessingAssetIds = {
        ["8083443467"] = true, ["8277901755"] = true, ["8277778300"] = true,
        ["13183294435"] = true, ["8277901756"] = true,
    }

    function Hive.GetBalloonBlessingMin()
        local now = os.clock()
        if (now - State._lastBlessingScan) < 1.0 then
            return State._blessingRemMin, State._hasBlessingTile
        end
        State._lastBlessingScan = now

        local blessMin, hasBless = nil, false

        -- 1. Live ClientStatCache / Modifiers (STRICT timestamps only — never misreads x45 stack as 45s!)
        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(false)) or State.CachedStats
        if type(st) == "table" then
            local nowTs = os.time()
            for _, container in ipairs({ st.Modifiers, st.Buffs, st.ActiveBuffs, st.BuffTimers }) do
                if type(container) == "table" then
                    for k, v in pairs(container) do
                        local lk = string.gsub(string.lower(tostring(k)), "[%s_%-]", "")
                        if string.find(lk, "balloonbless", 1, true) then
                            local remSec, stk = Hive.ExtractStrictRemSec(v, nowTs, 0)
                            if stk and stk > 0 then State._blessingStack = math.floor(stk) end
                            if remSec and remSec >= 0 and remSec <= 3700 then
                                blessMin = math.clamp(remSec / 60, 0, 60)
                                hasBless = true
                                break
                            end
                        end
                    end
                end
                if hasBless then break end
            end
        end

        -- 2. PlayerGui TileGrid (reads Bar progress & x~~ stack; explicitly ignores Balloon Aura)
        if not hasBless then
            local pg = LP:FindFirstChild("PlayerGui")
            local sg = pg and pg:FindFirstChild("ScreenGui")
            local root = sg and (sg:FindFirstChild("TileGrid") or sg:FindFirstChild("TileGrid", true)) or nil
            if root then
                for _, tile in ipairs(root:GetChildren()) do
                    if tile:IsA("GuiObject") and tile.Visible then
                        local isBlessing, isAura = false, false
                        local tLow = string.lower(tile.Name)
                        if string.find(tLow, "aura", 1, true) then isAura = true end
                        if (not isAura) and string.find(tLow, "balloon", 1, true) and string.find(tLow, "bless", 1, true) then
                            isBlessing = true
                        end

                        for _, av in pairs(tile:GetAttributes()) do
                            if type(av) == "string" then
                                local la = string.lower(av)
                                if string.find(la, "aura", 1, true) then isAura = true end
                                if string.find(la, "balloon", 1, true) and string.find(la, "bless", 1, true) then isBlessing = true end
                            end
                        end

                        for _, ch in ipairs(tile:GetDescendants()) do
                            if ch:IsA("ImageLabel") or ch:IsA("ImageButton") then
                                local id = string.match(ch.Image or "", "(%d%d%d%d%d+)")
                                if id then
                                    if id == "8277780065" or id == "8083447646" then
                                        isAura = true
                                    elseif BalloonBlessingAssetIds[id] then
                                        isBlessing = true
                                    elseif Webhook and Webhook.GetIconBuffName then
                                        local nm = Webhook.GetIconBuffName(id)
                                        if type(nm) == "string" then
                                            local lnm = string.lower(nm)
                                            if string.find(lnm, "aura", 1, true) then isAura = true
                                            elseif string.find(lnm, "balloon", 1, true) and string.find(lnm, "bless", 1, true) then isBlessing = true end
                                        end
                                    end
                                end
                            elseif ch:IsA("TextLabel") and ch.Text ~= "" then
                                local lt = string.lower(ch.Text)
                                if string.find(lt, "balloon aura", 1, true) then isAura = true
                                elseif string.find(lt, "balloon blessing", 1, true) then isBlessing = true end
                            elseif ch:IsA("StringValue") and ch.Value ~= "" then
                                local lv = string.lower(ch.Value)
                                if string.find(lv, "balloon aura", 1, true) then isAura = true
                                elseif string.find(lv, "balloon blessing", 1, true) then isBlessing = true end
                            end
                        end

                        if isBlessing and not isAura then
                            local mins, stack = nil, nil
                            for _, ch in ipairs(tile:GetDescendants()) do
                                if ch:IsA("TextLabel") and ch.Text ~= "" then
                                    local txt = ch.Text
                                    if not stack then
                                        local s = tonumber(string.match(txt, "[xX]%s*(%d+)"))
                                        if s then stack = s end
                                    end
                                    local cleanTxt = string.gsub(txt, "%(?[xX]%s*%d+%)?", "")
                                    if not mins and (string.find(cleanTxt, ":", 1, true) or string.find(cleanTxt, "%d+m") or string.find(cleanTxt, "%d+s")) then
                                        local p = Hive.ParseMinutes(cleanTxt)
                                        if p and p >= 0 and p <= 60 then mins = p end
                                    end
                                end
                            end
                            if mins == nil then
                                local bar = tile:FindFirstChild("Bar") or tile:FindFirstChild("Bar", true) or tile:FindFirstChild("Fill", true)
                                local ratio = Hive.ReadTileBarRatio(bar, true)
                                if ratio ~= nil then mins = math.clamp(ratio * 60, 0, 60) end
                            end
                            if stack then State._blessingStack = stack end
                            if mins ~= nil then
                                blessMin = mins
                                hasBless = true
                                break
                            end
                        end
                    end
                end
            end
        end

        if hasBless and blessMin ~= nil then
            State._hasBlessingTile = true
            State._blessingRemMin = blessMin
            State.BalloonRemMin = blessMin
            return blessMin, true
        end

        State._hasBlessingTile = false
        State._blessingRemMin = nil
        State.BalloonRemMin = nil
        return nil, false
    end

    function Hive.ShouldConvertBalloon()
        if Config.HiveFarmStyle == "Red" or not Config.ConvertHiveBalloon then return false end
        local sp = Hive.MySpawn()
        if not sp then return false end
        local hasBal = select(1, Hive.MyBalloonInfo(sp))
        if not hasBal then
            State._blessingLowSince = nil
            return false
        end

        if Config.Convert6xBubbleBloat and State.WhStaticBuffs and (tonumber(State.WhStaticBuffs.bloat) or 0) >= 6 then
            local now6 = os.clock()
            if not State.LastBalloonConvertAt or (now6 - State.LastBalloonConvertAt) >= 180 then
                return true
            end
        end
        local limitMin = math.clamp(tonumber(Config.ConvertBalloonAtMin) or 9, 1, 60)
        local now = os.clock()

        -- Hard post-conversion cooldown so it NEVER loops back to convert again right after converting!
        if limitMin < 60 and State.LastBalloonConvertAt and State.LastBalloonConvertAt > 0 then
            if (now - State.LastBalloonConvertAt) < 120 then
                State._blessingLowSince = nil
                return false
            end
        end
        if limitMin >= 60 then return true end

        local blessMin, hasTile = Hive.GetBalloonBlessingMin()
        if hasTile and blessMin ~= nil then
            if blessMin <= limitMin then
                if not State._blessingLowSince then State._blessingLowSince = now; return false end
                return (now - State._blessingLowSince) >= 2.5
            else
                State._blessingLowSince = nil
                return false
            end
        end

        State._blessingLowSince = nil
        if State.BalloonFirstSeen then
            local elapsedMin = (now - State.BalloonFirstSeen) / 60
            local estRem = math.max(60 - elapsedMin, 0)
            return estRem <= limitMin
        end
        return false
    end

    local ProtectedBees = {
        Tabby = true, Gummy = true, Vicious = true, Bear = true, Photon = true,
        Festive = true, Windy = true, Digital = true, Puppy = true, Cobalt = true, Crimson = true,
        Fuzzy = true, Vector = true, Spicy = true, Precise = true, Buoyant = true, Tadpole = true,
    }
    local RedHiveBees = {
        Rad = true, Rascal = true, Riley = true, Fire = true, Rage = true,
        Shy = true, Demon = true, Crimson = true, Spicy = true, Precise = true,
    }
    local BlueHiveBees = {
        Cool = true, Bumble = true, Bucko = true, Bubble = true, Diamond = true,
        Frosty = true, Ninja = true, Cobalt = true, Tadpole = true, Buoyant = true,
    }
    -- Desired max copies per bee type in a Blue-leaning hive (excess ungifted copies become top replace candidates)
    local BlueSupportCaps = {
        Music = 4, Baby = 3, Commander = 1, Looker = 1, Shocked = 1, Stubborn = 1,
        Ninja = 2, Diamond = 2, Cool = 1, Bumble = 1, Bucko = 1, Carpenter = 2,
        Bubble = 5, Frosty = 5,
    }

    local function cleanBeeType(raw)
        if type(raw) ~= "string" then return "" end
        local s = string.gsub(raw, "^%s*(.-)%s*$", "%1")
        s = string.gsub(s, "^Gifted%s+", "")
        s = string.gsub(s, "%s+Bee$", "")
        return s
    end

    function Hive.ScanBees(force)
        local now = os.clock()
        if not force and (now - State.LastHiveScan) < 20 then return State.HiveBeeCount, State.HiveBlueCount, State.HiveSampleCell end
        State.LastHiveScan = now
        local h = Hive.MyModel()
        if not h then
            State.HiveSlotCount, State.HiveBeeCount, State.HiveBlueCount, State.HiveRedCount, State.HiveWhiteCount, State.HiveGiftedCount = 0, 0, 0, 0, 0, 0
            State.HiveBeeCounts = {}
            State.HiveSampleCell, State.HiveEmptyCell, State.HiveRollCell = nil, nil, nil
            State.HiveRollAdvice, State.HiveRollScore = "Hive not claimed", 0
            State.HiveStatsText = "Hive: Not claimed"; return 0, 0, nil
        end
        local cells = h:FindFirstChild("Cells")
        if not cells then
            State.HiveSlotCount, State.HiveBeeCount, State.HiveBlueCount, State.HiveRedCount, State.HiveWhiteCount, State.HiveGiftedCount = 0, 0, 0, 0, 0, 0
            State.HiveBeeCounts = {}
            State.HiveSampleCell, State.HiveEmptyCell, State.HiveRollCell = nil, nil, nil
            State.HiveRollAdvice, State.HiveRollScore = "Cells unavailable", 0
            State.HiveStatsText = "Hive: Cells unavailable"; return 0, 0, nil
        end

        -- Build gifted map from CachedStats.Honeycomb (supports both numeric and string x/y keys)
        local statsGifted, statsHasComb = {}, false
        local st = State.CachedStats
        if type(st) == "table" and type(st.Honeycomb) == "table" then
            statsHasComb = true
            for xk, col in pairs(st.Honeycomb) do
                if type(col) == "table" then
                    local xn = tonumber(string.match(tostring(xk), "(%d+)")) or xk
                    for yk, cData in pairs(col) do
                        if type(cData) == "table" then
                            local yn = tonumber(string.match(tostring(yk), "(%d+)")) or yk
                            local isG = (cData.Gifted == true or cData.G == true or cData.IsGifted == true)
                            if isG then
                                statsGifted[tostring(xk) .. "," .. tostring(yk)] = true
                                statsGifted[tostring(xn) .. "," .. tostring(yn)] = true
                            end
                        end
                    end
                end
            end
        end

        local slotCount, total, blue, redCnt, whiteCnt, giftedCnt = 0, 0, 0, 0, 0, 0
        local buoy, tad, music, baby = 0, 0, 0, 0
        local emptyCell, feedCell = nil, nil
        local beeCounts, giftedCounts, uniqueGifted = {}, {}, {}
        local cellList = {}

        for _, cell in ipairs(cells:GetChildren()) do
            local xS, yS = string.match(cell.Name, "C(%d+),(%d+)")
            local coords = (xS and yS) and { tonumber(xS), tonumber(yS) } or nil
            local ct = cell:FindFirstChild("CellType")
            if coords then slotCount += 1 end
            if ct and ct:IsA("StringValue") and ct.Value ~= "" and ct.Value ~= "Empty" then
                total += 1
                local val = ct.Value
                local bType = cleanBeeType(val)
                if not feedCell and coords then feedCell = coords end

                local gObj = cell:FindFirstChild("Gifted") or cell:FindFirstChild("IsGifted")
                local coordKey = coords and (tostring(coords[1]) .. "," .. tostring(coords[2])) or ""
                local isGifted = (gObj and gObj:IsA("BoolValue") and gObj.Value)
                    or (cell:GetAttribute("Gifted") == true)
                    or (string.find(string.lower(val), "gifted", 1, true) ~= nil)
                    or (coordKey ~= "" and statsGifted[coordKey] == true)
                    or (cell:FindFirstChild("GiftedOutline") ~= nil)

                beeCounts[bType] = (beeCounts[bType] or 0) + 1
                if isGifted then
                    giftedCnt += 1
                    giftedCounts[bType] = (giftedCounts[bType] or 0) + 1
                    uniqueGifted[bType] = true
                end

                if bType == "Buoyant" then buoy += 1
                elseif bType == "Tadpole" then tad += 1
                elseif bType == "Music" then music += 1
                elseif bType == "Baby" then baby += 1 end

                local isBlueCore = false
                for _, k in ipairs(Data.BlueCoreBees) do
                    if bType == k or string.find(val, k, 1, true) then isBlueCore = true; break end
                end
                if isBlueCore then blue += 1 end
                if RedHiveBees[bType] then redCnt += 1
                elseif not BlueHiveBees[bType] then whiteCnt += 1 end

                if coords then
                    table.insert(cellList, {
                        Coords = coords,
                        Raw = val,
                        Type = bType,
                        Gifted = isGifted,
                        Protected = ProtectedBees[bType] == true,
                        IsBlue = BlueHiveBees[bType] == true,
                        IsRed = RedHiveBees[bType] == true,
                    })
                end
            elseif coords and not emptyCell then
                emptyCell = coords
            end
        end

        -- Guarantee State.GiftedTypes is at least the number of unique gifted bee types currently in the hive
        local uniqG = 0
        for _ in pairs(uniqueGifted) do uniqG += 1 end
        if uniqG > (State.GiftedTypes or 0) then State.GiftedTypes = uniqG end

        -- Rank every cell to pick the BEST candidate to replace with Royal Jelly
        local bestRoll, bestScore, bestReason = nil, 0, "Hive balanced"
        if statsHasComb then
            local hasSSA = State.HasSSA or (Config.StarAmuletLocked and Config.StarLockedTierRank >= 5)
            for _, c in ipairs(cellList) do
                if not c.Protected then
                    local cnt = beeCounts[c.Type] or 1
                    local gCnt = giftedCounts[c.Type] or 0
                    local cap = BlueSupportCaps[c.Type]
                    local score, reason = 0, nil

                    if c.Gifted then
                        -- NEVER replace a unique gifted bee; only consider replacing if >= 2 gifted copies of same non-mythic bee
                        if gCnt >= 2 then
                            score = 25 + (gCnt - 1) * 5
                            reason = "Dup Gifted"
                        end
                    else
                        if c.Type == "Basic" then
                            score, reason = 100, "Ungifted Basic"
                        elseif c.IsRed then
                            score = (cnt > 1) and (92 + cnt) or 85
                            reason = (cnt > 1) and "Dup Red" or "Off-color Red"
                        elseif cap then
                            if cnt > cap then
                                score = c.IsBlue and (hasSSA and (35 + (cnt - cap) * 5) or 20) or (72 + (cnt - cap) * 5)
                                reason = string.format("Over cap (%d/%d)", cnt, cap)
                            elseif (not c.IsBlue) and hasSSA and c.Type == "Carpenter" then
                                score, reason = 42, "Post-SSA replace"
                            end
                        else
                            -- Weak/neutral ungifted bees (Brave, Hasty, Bomber, Exhausted, Honey, Demo, Lion, etc.)
                            if cnt > 1 then
                                score, reason = 74 + cnt * 4, "Dup Ungifted"
                            else
                                score, reason = 58, "Weak Ungifted"
                            end
                        end
                    end

                    if score > bestScore then
                        bestScore = score
                        bestRoll = c
                        bestReason = reason
                    end
                end
            end
        end

        State.HiveSlotCount = math.max(slotCount, total)
        State.HiveBeeCount, State.HiveBlueCount, State.HiveRedCount, State.HiveWhiteCount = total, blue, redCnt, whiteCnt
        State.HiveGiftedCount, State.HiveBeeCounts = giftedCnt, beeCounts
        State.HiveSampleCell = feedCell
        State.HiveEmptyCell = emptyCell
        State.HiveRollCell = bestRoll and bestRoll.Coords or nil
        State.HiveRollScore = bestScore
        if not statsHasComb then
            State.HiveRollAdvice = "Waiting stats (gifted safe)"
        elseif bestRoll then
            State.HiveRollAdvice = string.format("%s (%d,%d) [%s]", bestRoll.Type, bestRoll.Coords[1], bestRoll.Coords[2], bestReason or "Replace")
        else
            State.HiveRollAdvice = "None (hive clean)"
        end

        local ssaTag = State.HasSSA and ((State.StarAmuletPassive ~= "" and ("YES: " .. State.StarAmuletPassive)) or "YES") or "NO"
        State.HiveStatsText = table.concat({
            string.format("Bees: %d/%d | Blue:%d Red:%d Wht:%d (Buoy:%d Tad:%d Mus:%d Bab:%d)", total, State.HiveSlotCount, blue, redCnt, whiteCnt, buoy, tad, music, baby),
            string.format("Replace: %s", State.HiveRollAdvice),
            string.format("Gifted: %d/40 (Hive:%d) | SSA: %s | Dia Eggs: %d", State.GiftedTypes, giftedCnt, ssaTag, State.DiamondEggs),
            string.format("Amulets: Star=%s | Moon=%s | %s", Config.StarAmuletLocked and "LOCKED" or "OPEN", Config.MoonAmuletLocked and "LOCKED" or "OPEN", State.DetectedSprinkler),
            "Gear: " .. State.BestGearSummary,
        }, "\n")
        return total, blue, State.HiveSampleCell
    end

    Nav = {}
    function Nav.Char()
        local c = LP.Character
        if not c then return nil, nil, nil end
        local h, r = c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
        if not h or not r or h.Health <= 0 then return nil, nil, nil end
        return c, h, r
    end
    function Nav.GetSpeed(hum) return (hum and hum.WalkSpeed > 0) and math.clamp(hum.WalkSpeed, 14, 200) or 24 end

    function Nav.UprightCFrame(pos, refCf)
        local lv = refCf and refCf.LookVector or Vector3.new(0, 0, -1)
        local flat = Vector3.new(lv.X, 0, lv.Z)
        if flat.Magnitude < 1e-4 then return CFrame.new(pos) end
        return CFrame.lookAt(pos, pos + flat.Unit)
    end

    function Nav.RefreshCharParts(char)
        if not char then State._charCached = nil; State._charParts = {}; return State._charParts end
        if State._charCached == char and #State._charParts > 0 then return State._charParts end
        State._charCached = char
        local list = {}
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then table.insert(list, p) end
        end
        State._charParts = list
        Util.Track(char.DescendantAdded:Connect(function(d)
            if State._charCached == char and d:IsA("BasePart") then
                table.insert(State._charParts, d)
                if State.NoclipApplied or State.FlyPhysicsApplied then d.CanCollide = false end
            end
        end))
        return list
    end

    function Nav.SetFlyPhysics(hum, hrp, active)
        if not hum or not hrp or not hrp.Parent then
            if not active then State.FlyPhysicsApplied = false end
            return
        end
        if active then
            if hum.Sit then hum.Sit = false end
            if not hum.PlatformStand then hum.PlatformStand = true end
            if not State.FlyPhysicsApplied then
                for _, st in ipairs({
                    Enum.HumanoidStateType.FallingDown,
                    Enum.HumanoidStateType.Ragdoll,
                    Enum.HumanoidStateType.Climbing,
                    Enum.HumanoidStateType.Seated,
                    Enum.HumanoidStateType.Swimming,
                    Enum.HumanoidStateType.GettingUp,
                }) do pcall(function() hum:SetStateEnabled(st, false) end) end
            end
            local useSmooth = (Config.FlyPhysicsMode == "Smooth (Align)") and (not State.FreeFlying)
            if useSmooth then
                local bv = hrp:FindFirstChild("AERO_FlyBV")
                if bv then pcall(function() bv:Destroy() end) end
                local att = hrp:FindFirstChild("RootAttachment") or hrp:FindFirstChild("AERO_FaceAtt")
                if not att then att = Instance.new("Attachment"); att.Name = "AERO_FaceAtt"; att.Parent = hrp end
                local ap = hrp:FindFirstChild("AERO_FlyAP")
                if not (ap and ap:IsA("AlignPosition")) then
                    ap = Instance.new("AlignPosition")
                    ap.Name = "AERO_FlyAP"
                    ap.Mode = Enum.PositionAlignmentMode.OneAttachment
                    ap.Attachment0 = att
                    ap.MaxForce = math.huge
                    ap.Responsiveness = 22
                    ap.MaxVelocity = 75
                    ap.Position = hrp.Position
                    ap.Parent = hrp
                end
                local fao = hrp:FindFirstChild("AERO_FlyAO")
                if not (fao and fao:IsA("AlignOrientation")) then
                    fao = Instance.new("AlignOrientation")
                    fao.Name = "AERO_FlyAO"
                    fao.Mode = Enum.OrientationAlignmentMode.OneAttachment
                    fao.Attachment0 = att
                    fao.RigidityEnabled = true
                    fao.CFrame = Nav.UprightCFrame(hrp.Position, hrp.CFrame)
                    fao.Parent = hrp
                end
            else
                local ap = hrp:FindFirstChild("AERO_FlyAP"); if ap then pcall(function() ap:Destroy() end) end
                local fao = hrp:FindFirstChild("AERO_FlyAO"); if fao then pcall(function() fao:Destroy() end) end
                local bv = hrp:FindFirstChild("AERO_FlyBV")
                if not (bv and bv:IsA("BodyVelocity")) then
                    bv = Instance.new("BodyVelocity")
                    bv.Name = "AERO_FlyBV"
                    bv.MaxForce = Vector3.new(1e7, 1e7, 1e7)
                    bv.P = 1e5
                    bv.Velocity = Vector3.zero
                    bv.Parent = hrp
                else
                    if bv.Velocity ~= Vector3.zero then bv.Velocity = Vector3.zero end
                    if bv.MaxForce.X < 1e6 then bv.MaxForce = Vector3.new(1e7, 1e7, 1e7) end
                end
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end
            State.FlyPhysicsApplied = true
        else
            local bv = hrp:FindFirstChild("AERO_FlyBV"); if bv then pcall(function() bv:Destroy() end) end
            local ap = hrp:FindFirstChild("AERO_FlyAP"); if ap then pcall(function() ap:Destroy() end) end
            local fao = hrp:FindFirstChild("AERO_FlyAO"); if fao then pcall(function() fao:Destroy() end) end
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            for _, st in ipairs({
                Enum.HumanoidStateType.FallingDown,
                Enum.HumanoidStateType.Ragdoll,
                Enum.HumanoidStateType.Climbing,
                Enum.HumanoidStateType.Seated,
                Enum.HumanoidStateType.Swimming,
                Enum.HumanoidStateType.GettingUp,
            }) do pcall(function() hum:SetStateEnabled(st, true) end) end
            if hum.PlatformStand then hum.PlatformStand = false end
            local curSt = hum:GetState()
            if curSt == Enum.HumanoidStateType.PlatformStanding or curSt == Enum.HumanoidStateType.FallingDown or curSt == Enum.HumanoidStateType.Ragdoll then
                pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
            end
            State.FlyPhysicsApplied = false
        end
    end

    function Nav.SetNoclip(en)
        local c = LP.Character
        if not c then State.NoclipApplied = false; State.FlyPhysicsApplied = false; return end
        local hum = c:FindFirstChildOfClass("Humanoid")
        local hrp = c:FindFirstChild("HumanoidRootPart")
        local parts = Nav.RefreshCharParts(c)
        if en then
            for i = 1, #parts do
                local p = parts[i]
                if p and p.Parent and p.CanCollide then p.CanCollide = false end
            end
            Nav.SetFlyPhysics(hum, hrp, true)
            State.NoclipApplied = true
            return
        end

        if hrp and Util.IsFiniteVec(hrp.Position) then
            local prm = RayH.GetParams(c)
            local hit = workspace:Raycast(hrp.Position + Vector3.new(0, 5.0, 0), Vector3.new(0, -8.5, 0), prm)
            if hit and hit.Position.Y > (hrp.Position.Y - 2.6) then
                hrp.CFrame = Nav.UprightCFrame(Vector3.new(hrp.Position.X, hit.Position.Y + 3.1, hrp.Position.Z), hrp.CFrame)
            else
                hrp.CFrame = Nav.UprightCFrame(hrp.Position, hrp.CFrame)
            end
        end
        Nav.SetFlyPhysics(hum, hrp, false)
        for i = 1, #parts do
            local p = parts[i]
            if p and p.Parent then
                if p.Name == "HumanoidRootPart" or p.Name == "Torso" or p.Name == "UpperTorso" or p.Name == "LowerTorso" or p.Name == "Head" then
                    p.CanCollide = true
                end
            end
        end
        State.NoclipApplied = false
    end

    function Nav.EnsureFaceAlign(hrp)
        local ao = hrp:FindFirstChild("AERO_FaceAlign")
        if ao and ao:IsA("AlignOrientation") then return ao end
        local att = hrp:FindFirstChild("RootAttachment") or hrp:FindFirstChild("AERO_FaceAtt")
        if not att then
            att = Instance.new("Attachment")
            att.Name = "AERO_FaceAtt"
            att.Parent = hrp
        end
        ao = Instance.new("AlignOrientation")
        ao.Name = "AERO_FaceAlign"
        ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
        ao.Attachment0 = att
        ao.RigidityEnabled = false
        ao.MaxTorque = 350000
        ao.MaxAngularVelocity = 40
        ao.Responsiveness = 45
        ao.Enabled = false
        ao.Parent = hrp
        return ao
    end

    function Nav.RestoreRotate()
        local _, hum, hrp = Nav.Char()
        if hrp then
            local ao = hrp:FindFirstChild("AERO_FaceAlign")
            if ao and ao:IsA("AlignOrientation") then ao.Enabled = false end
        end
        if State.AutoRotateOff then
            if hum then hum.AutoRotate = true end
            State.AutoRotateOff = false
        end
    end

    function Nav.ClearWalkState()
        State.LastPosCheck = nil; State.StuckCount = 0; State.LastMoveToPos = nil
    end

    function Nav.Stop()
        State.NavActive = false; State.NavTarget = nil; State.NavMode = "Walk"; State.NavFastTween = false
        State.NavIsTravel = false; State.FaceTarget = nil; State.FieldWaypoint = nil
        Nav.ClearWalkState(); Nav.RestoreRotate()
        if (State.NoclipApplied or State.FlyPhysicsApplied) and not State.FreeFlying then Nav.SetNoclip(false) end
        local _, _, hrp = Nav.Char()
        if hrp then hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end
    end

    function Nav.Go(pos, modeOverride, isTravel, arrivalTol)
        State.NavTarget = pos
        State.NavArrivalTol = arrivalTol or 1.2
        if modeOverride == "FastTween" then State.NavMode = "Fly"; State.NavFastTween = true
        elseif modeOverride == "Walk" then State.NavMode = "Walk"; State.NavFastTween = false
        else State.NavMode = "Fly"; State.NavFastTween = false end
        State.NavIsTravel = (isTravel == true)
        State.NavActive = true
        if State.NavMode == "Fly" then
            if not State.NoclipApplied then Nav.SetNoclip(true) end
        elseif (State.NoclipApplied or State.FlyPhysicsApplied) and not State.FreeFlying then
            Nav.SetNoclip(false)
            local _, _, hrp = Nav.Char()
            if hrp then hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end
        end
    end

    function Nav.SafeJump(hum)
        if not hum then return end
        local disabled = {}
        if type(getconnections) == "function" then
            pcall(function()
                for _, conn in pairs(getconnections(S.UIS.JumpRequest)) do
                    if conn and conn.Disable then conn:Disable(); table.insert(disabled, conn) end
                end
            end)
        end
        hum.Jump = true
        for _, conn in ipairs(disabled) do pcall(function() conn:Enable() end) end
    end

    function Nav.WaitForLanding(maxSec)
        local t0 = os.clock()
        local limit = maxSec or 2.5
        while not State.Unloaded and not State.FreeFlying and (os.clock() - t0) < limit do
            local char, hum = Nav.Char()
            if not char or not hum then return false end
            local st = hum:GetState()
            if (not hum.Jump) and st ~= Enum.HumanoidStateType.Freefall and st ~= Enum.HumanoidStateType.Landed and not char:FindFirstChild("Glider") then
                return true
            end
            task.wait(0.04)
        end
        return true
    end

    function Nav.HasCaveObstacle(fromPos, toPos)
        if not Config.CaveBypass then return false end
        local cave = workspace:FindFirstChild("Cave")
        if not cave then return false end
        local diff = toPos - fromPos
        if diff.Magnitude < 25 then return false end
        local rp = RaycastParams.new()
        rp.FilterDescendantsInstances = { cave }
        rp.FilterType = Enum.RaycastFilterType.Include
        return workspace:Raycast(fromPos, diff, rp) ~= nil
    end

    function Nav.MoveWait(targetPos, maxSec, arriveDist, _skipCave)
        local limit, tol = maxSec or 30, arriveDist or 7
        local _, _, hrp0 = Nav.Char()
        if (not _skipCave) and hrp0 and Nav.HasCaveObstacle(hrp0.Position, targetPos) then
            local bees = tonumber(State.HiveBeeCount) or 0
            local fz = Util.Folder("FlowerZones")
            local wpField = fz and fz:FindFirstChild(bees >= 25 and "Mountain Top Field" or "Spider Field")
            if wpField and wpField:IsA("BasePart") then
                local arcPos = wpField.Position + Vector3.new(0, bees >= 25 and -16 or 58, 0)
                Nav.MoveWait(arcPos, math.min(limit * 0.5, 14), 8.0, true)
                if State.Unloaded or State.FreeFlying then Nav.Stop(); return false end
            end
        end

        Nav.Go(targetPos, "Fly", true, tol)
        local flatTol = math.min(tol, 2.5)
        local t0 = os.clock()
        while (os.clock() - t0) < limit do
            if State.Unloaded or State.FreeFlying then Nav.Stop(); return false end
            local _, _, hrp = Nav.Char()
            if not hrp then Nav.Stop(); return false end
            if Util.FlatDist(hrp.Position, targetPos) <= flatTol and math.abs(hrp.Position.Y - targetPos.Y) <= 3.5 then Nav.Stop(); return true end
            task.wait(0.03)
        end
        Nav.Stop(); return false
    end

    function Nav.GetCaveSpiders()
        local now = os.clock()
        if (now - (State._lastCaveMobScan or 0)) < 0.25 and type(State._caveMobCache) == "table" then
            return State._caveMobCache
        end
        State._lastCaveMobScan = now
        local out = {}
        for _, folder in ipairs({ Util.Folder("Monsters"), workspace:FindFirstChild("FEMonsters") }) do
            if folder then
                for _, m in ipairs(folder:GetChildren()) do
                    if m and m.Parent and m ~= State._combatMobModel then
                        if string.find(string.lower(m.Name), "cave", 1, true) ~= nil then
                            local hum = m:FindFirstChildOfClass("Humanoid")
                            if not (hum and hum.Health <= 0) then
                                local r = m:FindFirstChild("HumanoidRootPart") or (m:IsA("Model") and m.PrimaryPart) or m:FindFirstChildWhichIsA("BasePart")
                                if r and r:IsA("BasePart") and Util.IsFiniteVec(r.Position) then
                                    table.insert(out, { Pos = r.Position, Rad = 16, IsCave = true })
                                end
                            end
                        end
                    end
                end
            end
        end
        State._caveMobCache = out
        return out
    end

    function Nav.ComputeSafeFlyPos(hrpPos, tgt, step, isTravel)
        local delta = tgt - hrpPos
        if delta.Magnitude <= math.max(step, 1.2) then
            return tgt
        end
        return hrpPos + delta.Unit * step
    end

    function Nav.IssueMoveTo(hum, pos)
        if hum.Sit then hum.Sit = false end
        if hum.PlatformStand then hum.PlatformStand = false end
        local now = os.clock()
        if hum.MoveDirection.Magnitude >= 0.05 and State.LastMoveToPos and Util.FlatDist(State.LastMoveToPos, pos) < 0.7 and (now - State.LastMoveToTime) < 0.05 then
            return
        end
        State.LastMoveToPos = pos; State.LastMoveToTime = now
        hum:MoveTo(pos)
    end

    function Nav.SteerAroundWall(char, hum, hrp, goalPos, allowJump)
        local flatDir = Vector3.new(goalPos.X - hrp.Position.X, 0, goalPos.Z - hrp.Position.Z)
        if flatDir.Magnitude < 1.2 then return goalPos end
        local dir, spd = flatDir.Unit, Nav.GetSpeed(hum)
        local probeLen = math.min(math.clamp(spd * 0.20, 4.0, 12.0), math.max(flatDir.Magnitude - 0.5, 0.5))
        local prm = RayH.GetParams(char)
        local lowHit = workspace:Raycast(hrp.Position - Vector3.new(0, 1.35, 0), dir * probeLen, prm)
        if not lowHit or not lowHit.Instance or not lowHit.Instance.CanCollide then return goalPos end

        local highHit = workspace:Raycast(hrp.Position + Vector3.new(0, 2.5, 0), dir * (probeLen + 1.4), prm)
        if allowJump ~= false and (not highHit or not highHit.Instance or not highHit.Instance.CanCollide) then
            if Config.AutoJump and hum.FloorMaterial ~= Enum.Material.Air and (os.clock() - State.LastJumpTime) >= 0.32 then
                Nav.SafeJump(hum); State.LastJumpTime = os.clock()
            end
            return goalPos
        end

        local rightVec = Vector3.new(-dir.Z, 0, dir.X)
        local sideDist = math.clamp(spd * 0.24, 6.5, 14)
        local rHit = workspace:Raycast(hrp.Position, (dir * 0.5 + rightVec * 0.86).Unit * sideDist, prm)
        local lHit = workspace:Raycast(hrp.Position, (dir * 0.5 - rightVec * 0.86).Unit * sideDist, prm)
        local steerDir = ((rHit and rHit.Distance or sideDist) >= (lHit and lHit.Distance or sideDist)) and rightVec or -rightVec
        return hrp.Position + steerDir * math.clamp(spd * 0.22, 5.5, 11) + dir * 2.2
    end

    function Nav.AvoidSpidersWhileWalking(hrpPos, goalPos)
        local dangers = Nav.GetCaveSpiders()
        if #dangers == 0 then return goalPos end
        for i = 1, #dangers do
            local d = dangers[i]
            local flatM = Util.FlatDist(hrpPos, d.Pos)
            local dy = math.abs(hrpPos.Y - d.Pos.Y)
            if flatM < 16 and dy < 10 then
                local away = Util.SafeFlatUnit(hrpPos - d.Pos)
                if away.Magnitude < 0.1 then away = Vector3.new(1, 0, 0) end
                return Vector3.new(hrpPos.X + away.X * 14, hrpPos.Y, hrpPos.Z + away.Z * 14)
            end
        end
        return goalPos
    end

    function Nav.StepWalk(targetPos)
        local char, hum, hrp = Nav.Char()
        if not char or not hum or not hrp then return end
        local flat = Util.FlatDist(hrp.Position, targetPos)
        local tol = math.min(State.NavArrivalTol or 0.7, 1.3)
        if flat <= tol then
            State.LastPosCheck = nil; State.StuckCount = 0; return
        end
        local flatGoal = Vector3.new(targetPos.X, hrp.Position.Y, targetPos.Z)
        local safeGoal = Nav.AvoidSpidersWhileWalking(hrp.Position, flatGoal)
        local aimPos = (flat > 5.0) and Nav.SteerAroundWall(char, hum, hrp, safeGoal, false) or safeGoal
        Nav.IssueMoveTo(hum, aimPos)
    end

    local Items = {}

    Items.EggKeys = {
        ["Blue Extract"]    = "BlueExtract",
        ["Red Extract"]     = "RedExtract",
        ["Enzymes"]         = "Enzymes",
        ["Oil"]             = "Oil",
        ["Glue"]            = "Glue",
        ["Tropical Drink"]  = "TropicalDrink",
        ["Glitter"]         = "Glitter",
        ["Gumdrops"]        = "Gumdrops",
        ["Field Dice"]      = "FieldDice",
        ["Jelly Beans"]     = "JellyBeans",
        ["Stinger"]         = "Stinger",
        ["Micro-Converter"] = "Micro-Converter",
        ["Cloud Vial"]      = "CloudVial",
        ["Super Smoothie"]  = "SuperSmoothie",
        ["Purple Potion"]   = "PurplePotion",
        ["Smooth Dice"]     = "SmoothDice",
        ["Loaded Dice"]     = "LoadedDice",
        ["RoyalJelly"]      = "RoyalJelly",
    }

    Items.BuffPatterns = {
        ["Blue Extract"]   = "blue extract",
        ["Red Extract"]    = "red extract",
        ["Enzymes"]        = "enzymes",
        ["Oil"]            = "oil",
        ["Glue"]           = "glue",
        ["Tropical Drink"] = "tropical drink",
        ["Stinger"]        = "stinger",
        ["Super Smoothie"] = "super smoothie",
        ["Purple Potion"]  = "purple potion",
        ["Sticker Stack"]  = "sticker stack",
    }

    function Items.GetCount(name)
        if Prog and Prog.GetMatCount then
            return Prog.GetMatCount(name)
        end
        local st = State.CachedStats
        if type(st) ~= "table" or type(st.Eggs) ~= "table" then return nil end
        local k = Items.EggKeys[name]
        local v = st.Eggs[name] or (k and st.Eggs[k])
        if v == nil then
            local noSp = string.gsub(name, "[%s%-]", "")
            v = st.Eggs[noSp]
        end
        return tonumber(v)
    end

    function Items.HasActiveBuff(buffKey)
        local pat = Items.BuffPatterns[buffKey] or string.lower(tostring(buffKey or ""))
        if pat == "" then return false end
        local now = os.clock()
        if (now - (State._lastBuffGridScan or 0)) >= 1.5 or type(State._activeBuffCache) ~= "table" then
            State._lastBuffGridScan = now
            local cache = {}
            local pg = LP:FindFirstChild("PlayerGui")
            local sg = pg and pg:FindFirstChild("ScreenGui")
            local root = sg and sg:FindFirstChild("TileGrid", true) or nil
            if root then
                for _, d in ipairs(root:GetDescendants()) do
                    if d:IsA("GuiObject") and d.Visible then
                        local lowN = string.lower(d.Name)
                        if lowN ~= "" then cache[lowN] = true end
                        if d:IsA("TextLabel") and d.Text ~= "" then cache[string.lower(d.Text)] = true end
                    end
                end
            end
            State._activeBuffCache = cache
        end
        for k, _ in pairs(State._activeBuffCache) do
            if string.find(k, pat, 1, true) then return true end
        end
        return false
    end

    function Items.Use(name, cd, skipBuffCheck)
        local r = Util.Remote("PlayerActives")
        if not r then return false end
        local now = os.clock()
        if State.LastItemUse[name] and (now - State.LastItemUse[name]) < (cd or 5) then return false end
        local cnt = Items.GetCount(name)
        if cnt ~= nil and cnt <= 0 then
            State.LastItemUse[name] = now - (cd or 5) + 15
            return false
        end
        if not skipBuffCheck and Items.BuffPatterns[name] and Items.HasActiveBuff(name) then
            State.LastItemUse[name] = now - (cd or 5) + 10
            return false
        end
        local ok = Util.Call(r, { Name = name })
        if ok then
            State.LastItemUse[name] = now
            return true
        end
        return false
    end

    local Farm = {}
    function Farm.FieldPart(name)
        local fz = Util.Folder("FlowerZones")
        if not fz or not name or name == "" then return nil end
        local p = fz:FindFirstChild(name)
        return (p and p:IsA("BasePart")) and p or nil
    end
    function Farm.FieldGroundY(field) return field.Position.Y + (field.Size.Y * 0.5) + 2.5 end
    function Farm.InField(pos, field, margin)
        local rel, h = field.CFrame:PointToObjectSpace(pos), field.Size * 0.5
        if math.abs(rel.X) > (h.X + margin) or math.abs(rel.Z) > (h.Z + margin) then return false end
        local gy = Farm.FieldGroundY(field)
        return pos.Y >= (gy - 7.5) and pos.Y <= (gy + 36)
    end
    function Farm.FieldAtPos(pos)
        for _, name in ipairs(MainFields) do
            local f = Farm.FieldPart(name)
            if f and Farm.InField(pos, f, 5) then return name end
        end
        return nil
    end
    function Farm.Clamp(pos, field, inset, gy)
        local rel, h = field.CFrame:PointToObjectSpace(pos), field.Size * 0.5
        local w = field.CFrame:PointToWorldSpace(Vector3.new(math.clamp(rel.X, -(h.X - inset), h.X - inset), 0, math.clamp(rel.Z, -(h.Z - inset), h.Z - inset)))
        return Vector3.new(w.X, gy, w.Z)
    end

    function Farm.ParseCustomPattern(str)
        local pts = {}
        if type(str) == "string" then
            for xS, zS in string.gmatch(str, "([%-]?%d+%.?%d*)%s*,%s*([%-]?%d+%.?%d*)") do
                table.insert(pts, { math.clamp(tonumber(xS) or 0, -10, 10), math.clamp(tonumber(zS) or 0, -10, 10) })
            end
        end
        return (#pts > 0) and pts or { {0,0}, {6,0}, {6,6}, {-6,6}, {-6,-6} }
    end
    function Farm.FormatPatternPoints(pts)
        local out = {}
        for _, pt in ipairs(pts) do table.insert(out, string.format("%d,%d", math.floor(pt[1] + 0.5), math.floor(pt[2] + 0.5))) end
        return table.concat(out, "; ")
    end

    function Farm.BalloonInField(field, goldenOnly, hrpPos)
        if not field or not field.Parent then State.BalloonClusterCount = 0; return nil, 0, 0 end
        local bFolder = Util.Folder("Balloons")
        if not bFolder then State.BalloonClusterCount = 0; return nil, 0, 0 end
        local folder = bFolder:FindFirstChild("FieldBalloons") or bFolder
        local gy = Farm.FieldGroundY(field)
        local refPos = hrpPos or field.Position
        local myLow = string.lower(LP.Name)
        local balloons = {}

        for _, b in ipairs(folder:GetChildren()) do
            if b and b.Parent then
                local lowName = string.lower(b.Name)
                local isGold = string.find(lowName, "gold", 1, true) ~= nil
                if goldenOnly and not isGold then continue end
                local anchor = b:FindFirstChild("BalloonRoot") or b:FindFirstChild("BalloonBody")
                    or b:FindFirstChild("BalloonRoot", true) or b:FindFirstChild("BalloonBody", true)
                    or (b:IsA("BasePart") and b or b:FindFirstChildWhichIsA("BasePart", true))
                if anchor and anchor:IsA("BasePart") and anchor.Parent and Util.IsFiniteVec(anchor.Position) then
                    local rel, h = field.CFrame:PointToObjectSpace(anchor.Position), field.Size * 0.5
                    if math.abs(rel.X) <= (h.X + 6) and math.abs(rel.Z) <= (h.Z + 6) then
                        local isMine = string.find(lowName, myLow, 1, true) ~= nil
                        if not isMine then
                            local own = b:FindFirstChild("Owner") or b:FindFirstChild("Player")
                            if own then
                                if own:IsA("ObjectValue") and own.Value == LP then isMine = true
                                elseif own:IsA("StringValue") and string.lower(own.Value) == myLow then isMine = true
                                elseif (own:IsA("IntValue") or own:IsA("NumberValue")) and own.Value == LP.UserId then isMine = true end
                            end
                        end
                        local clamped = Farm.Clamp(Vector3.new(anchor.Position.X, gy, anchor.Position.Z), field, 3, gy)
                        table.insert(balloons, { Pos = clamped, IsMine = isMine, IsGold = isGold })
                    end
                end
            end
        end

        local total = #balloons
        if total == 0 then State.BalloonClusterCount = 0; return nil, 0, 0 end
        if total == 1 then State.BalloonClusterCount = 1; return balloons[1].Pos, 1, 1 end

        -- Cluster density search: find where the MOST balloons are grouped together on the field
        local clusterRad = math.clamp((Config.BalloonFarmRadius or 18) * 1.15, 14, 34)
        local prevAnchor = State._lastBalloonAnchor
        local bestPos, bestCnt, bestScore = balloons[1].Pos, 1, -math.huge

        for i = 1, total do
            local bi = balloons[i]
            local cnt, sumW = 0, 0
            local sumX, sumZ = 0, 0
            local hasMine, hasGold = false, false
            for j = 1, total do
                local bj = balloons[j]
                if Util.FlatDist(bi.Pos, bj.Pos) <= clusterRad then
                    cnt += 1
                    local w = 1.0 + (bj.IsMine and 0.35 or 0) + (bj.IsGold and 0.25 or 0)
                    sumW += w
                    sumX += bj.Pos.X * w
                    sumZ += bj.Pos.Z * w
                    if bj.IsMine then hasMine = true end
                    if bj.IsGold then hasGold = true end
                end
            end
            local cen = Farm.Clamp(Vector3.new(sumX / sumW, gy, sumZ / sumW), field, 3, gy)
            local score = cnt * 1000
                + (hasMine and 260 or 0)
                + (hasGold and 120 or 0)
                + ((prevAnchor and Util.FlatDist(cen, prevAnchor) <= 10) and 140 or 0)
                - Util.FlatDist(refPos, cen) * 1.2
            if score > bestScore then
                bestScore = score
                bestPos = cen
                bestCnt = cnt
            end
        end

        State.BalloonClusterCount = bestCnt
        return bestPos, bestCnt, total
    end

    function Farm.CloudInField(field)
        local gy = Farm.FieldGroundY(field)
        for _, folder in ipairs({ Util.Folder("Clouds"), Util.Folder("Particles") }) do
            if folder then
                for _, o in ipairs(folder:GetChildren()) do
                    if string.find(string.lower(o.Name), "cloud", 1, true) then
                        local p = o:IsA("BasePart") and o or o:FindFirstChildWhichIsA("BasePart")
                        if p then
                            local rel, h = field.CFrame:PointToObjectSpace(p.Position), field.Size * 0.5
                            if math.abs(rel.X) <= (h.X + 6) and math.abs(rel.Z) <= (h.Z + 6) then return Vector3.new(p.Position.X, gy, p.Position.Z) end
                        end
                    end
                end
            end
        end
        return nil
    end

    local function matchColorRGB(c, targetColor)
        if targetColor == "Blue" then return c.B > 0.52 and c.B > (c.R + 0.14) and c.R < 0.55 end
        if targetColor == "Red" or targetColor == "Scarlet" then return c.R > 0.58 and c.R > (c.G + 0.18) and c.B < 0.45 end
        if targetColor == "White" then return c.R > 0.78 and c.G > 0.78 and c.B > 0.78 end
        if targetColor == "Yellow" or targetColor == "Marigold" then return c.R > 0.72 and c.G > 0.52 and c.B < 0.38 end
        if targetColor == "Pink" then return c.R > 0.70 and c.B > 0.48 and c.G < 0.78 end
        if targetColor == "Green" then return c.G > 0.52 and c.G > (c.R + 0.12) and c.B < 0.55 end
        if targetColor == "Cyan" then return c.G > 0.60 and c.B > 0.65 and c.R < 0.50 end
        if targetColor == "Violet" or targetColor == "Periwinkle" then return c.B > 0.52 and c.R > 0.30 and c.G < 0.62 end
        if targetColor == "Black" then return c.R < 0.26 and c.G < 0.26 and c.B < 0.26 end
        if targetColor == "Grey" then return math.abs(c.R - c.G) < 0.14 and math.abs(c.G - c.B) < 0.14 and c.R >= 0.25 and c.R <= 0.78 end
        return false
    end

    function Farm.MatchesBloomColor(obj, targetColor)
        if not targetColor or targetColor == "All" then return true end
        local lowT = string.lower(targetColor)
        if string.find(string.lower(obj.Name), lowT, 1, true) then return true end
        for _, attrVal in pairs(obj:GetAttributes()) do
            if type(attrVal) == "string" and string.find(string.lower(attrVal), lowT, 1, true) then return true end
        end
        local petalParts, otherParts = {}, {}
        if obj:IsA("BasePart") then table.insert(petalParts, obj) end
        for _, d in ipairs(obj:GetDescendants()) do
            if d:IsA("StringValue") and string.find(string.lower(d.Value), lowT, 1, true) then return true
            elseif d:IsA("TextLabel") and string.find(string.lower(d.Text), lowT, 1, true) then return true
            elseif d:IsA("BasePart") and d.Transparency < 0.92 then
                local ln = string.lower(d.Name)
                if string.find(ln, lowT, 1, true) then return true end
                if string.find(ln, "stem", 1, true) or string.find(ln, "stalk", 1, true) or string.find(ln, "root", 1, true) or string.find(ln, "base", 1, true) then
                    table.insert(otherParts, d)
                else
                    table.insert(petalParts, d)
                end
            end
        end
        local checkList = (#petalParts > 0) and petalParts or otherParts
        for _, p in ipairs(checkList) do
            if string.find(string.lower(p.BrickColor.Name), lowT, 1, true) or matchColorRGB(p.Color, targetColor) then
                return true
            end
        end
        return false
    end

    function Farm.GetBloomPart(obj)
        if not obj or not obj.Parent then return nil end
        if obj:IsA("BasePart") then return obj end
        if obj:IsA("Model") and obj.PrimaryPart and obj.PrimaryPart.Parent then return obj.PrimaryPart end
        local p = obj:FindFirstChild("Center", true) or obj:FindFirstChild("Bloom", true)
            or obj:FindFirstChild("Petal", true) or obj:FindFirstChild("Flower", true)
            or obj:FindFirstChild("Stem", true) or obj:FindFirstChildWhichIsA("BasePart", true)
        return (p and p:IsA("BasePart") and p.Parent) and p or nil
    end

    function Farm.FindBloomInField(field, hrpPos)
        if not Config.FarmBlooms or not field then return nil end
        local cs, seenF = {}, {}
        local function addF(f) if f and f.Parent and not seenF[f] then seenF[f] = true; table.insert(cs, f) end end
        local hap = Util.Folder("Happenings")
        if hap then
            addF(hap:FindFirstChild("PoppablePlants"))
            addF(hap:FindFirstChild("Blooms"))
            addF(hap)
        end
        addF(Util.Folder("Blooms"))
        addF(Util.Folder("Particles"))

        local bestP, bestSq = nil, math.huge
        for _, folder in ipairs(cs) do
            local isBloomFolder = (folder.Name == "Blooms" or folder.Name == "PoppablePlants")
            for _, obj in ipairs(folder:GetChildren()) do
                if obj and obj.Parent and not obj:IsA("Folder") then
                    local low = string.lower(obj.Name)
                    local isBloomObj = isBloomFolder or (string.find(low, "bloom", 1, true) and not string.find(low, "brick", 1, true) and not string.find(low, "petal", 1, true))
                    if isBloomObj and Farm.MatchesBloomColor(obj, Config.BloomTargetColor) then
                        local part = Farm.GetBloomPart(obj)
                        if part and Util.IsFiniteVec(part.Position) and Farm.InField(part.Position, field, 8) then
                            local dx, dz = part.Position.X - hrpPos.X, part.Position.Z - hrpPos.Z
                            local dSq = dx * dx + dz * dz
                            if dSq < bestSq then bestSq = dSq; bestP = part end
                        end
                    end
                end
            end
        end
        return bestP
    end

    function Farm.FindBloomPetal(field, hrpPos)
        if not Config.FarmBlooms or not field then return nil end
        local best, bestSq = nil, Config.TokenRadius * Config.TokenRadius
        local cf, hx, hz = field.CFrame, field.Size.X * 0.5 + 6, field.Size.Z * 0.5 + 6
        local gy = Farm.FieldGroundY(field)
        local folders = {}
        local hap = Util.Folder("Happenings")
        if hap then
            if hap:FindFirstChild("Blooms") then table.insert(folders, hap:FindFirstChild("Blooms")) end
            table.insert(folders, hap)
        end
        for _, f in ipairs({ Util.Folder("Blooms"), Util.Folder("Particles"), Util.Folder("Collectibles") }) do
            if f then table.insert(folders, f) end
        end

        for _, folder in ipairs(folders) do
            for _, obj in ipairs(folder:GetChildren()) do
                if obj and obj.Parent and not obj:IsA("Folder") then
                    local low = string.lower(obj.Name)
                    local isPetal = string.find(low, "petal", 1, true) ~= nil
                    if (not isPetal) and folder.Name == "Collectibles" and obj:IsA("BasePart") then
                        local fd = obj:FindFirstChild("FrontDecal")
                        local tex = (fd and fd:IsA("Decal")) and string.lower(fd.Texture or "") or ""
                        if string.find(tex, "petal", 1, true) or string.find(tex, "bloom", 1, true) then isPetal = true end
                    end
                    if isPetal then
                        local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                        if part and part:IsA("BasePart") and part.Transparency < 0.90 and Util.IsFiniteVec(part.Position)
                            and part.Position.Y >= (gy - 6.0) and part.Position.Y <= (gy + 24.0)
                            and Farm.MatchesBloomColor(obj, Config.BloomTargetColor) then
                            local rel = cf:PointToObjectSpace(part.Position)
                            if math.abs(rel.X) <= hx and math.abs(rel.Z) <= hz then
                                local dx, dz = part.Position.X - hrpPos.X, part.Position.Z - hrpPos.Z
                                local dSq = dx * dx + dz * dz
                                if dSq < bestSq then bestSq = dSq; best = part end
                            end
                        end
                    end
                end
            end
        end
        return best
    end

    function Farm.IsFieldUnlocked(fieldName)
        if not fieldName or not Farm.FieldPart(fieldName) then return false end
        local bees = State.HiveBeeCount or 0
        if bees <= 0 then return true end
        local req = (Prog and Prog.FieldMinBees and Prog.FieldMinBees[fieldName]) or 0
        return bees >= req
    end

    function Farm.FindBoostedField()
        if not Config.FarmBoostedFields then return nil end
        local now = os.clock()
        if (now - State._lastBoostedScan) < 2 then return State._boostedCache end
        State._lastBoostedScan = now; State._boostedCache = nil
        local pg = LP:FindFirstChild("PlayerGui")
        local sg = pg and pg:FindFirstChild("ScreenGui")
        local root = sg and sg:FindFirstChild("TileGrid", true)
        if not root then return nil end
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("TextLabel") and d.Visible and d.Text ~= "" and string.find(d.Text, "Boost", 1, true) then
                for _, fn in ipairs(MainFields) do
                    local sh = string.gsub(string.gsub(fn, " Field", ""), " Patch", "")
                    if string.find(d.Text, sh, 1, true)
                        and (Config.BoostedFieldColor == "All" or Data.FieldColors[fn] == Config.BoostedFieldColor)
                        and Farm.IsFieldUnlocked(fn) then
                        State._boostedCache = fn; return fn
                    end
                end
            end
        end
        return nil
    end

    function Farm.HasSproutOnField(field)
        if not field or not field.Parent then return false end
        for _, folder in ipairs({ Util.Folder("Sprouts"), Util.Folder("Particles") }) do
            if folder then
                for _, o in ipairs(folder:GetChildren()) do
                    if string.find(string.lower(o.Name), "sprout", 1, true) then
                        local p = o:IsA("BasePart") and o or o:FindFirstChildWhichIsA("BasePart")
                        if p and p:IsA("BasePart") and Util.IsFiniteVec(p.Position) and Farm.InField(p.Position, field, 8) then
                            return true
                        end
                    end
                end
            end
        end
        return false
    end

    function Farm.FindSproutField()
        local resSprouts = Config.AutoResFarm and Config.ResFarmSprouts
        if not Config.FarmSprouts and not resSprouts then return nil end
        local _, _, hrp = Nav.Char()
        local refPos = hrp and hrp.Position or nil
        local resFieldSet = nil
        if resSprouts and ResFarm and ResFarm.GetPreferredFieldSet then
            resFieldSet = ResFarm.GetPreferredFieldSet()
        end
        local bestF, bestScore = nil, -math.huge
        for _, folder in ipairs({ Util.Folder("Sprouts"), Util.Folder("Particles") }) do
            if folder then
                for _, o in ipairs(folder:GetChildren()) do
                    if string.find(string.lower(o.Name), "sprout", 1, true) then
                        local p = o:IsA("BasePart") and o or o:FindFirstChildWhichIsA("BasePart")
                        if p and p:IsA("BasePart") and Util.IsFiniteVec(p.Position) then
                            local f = Farm.FieldAtPos(p.Position)
                            if f and Farm.IsFieldUnlocked(f) then
                                local matchRes = (resFieldSet ~= nil and resFieldSet[f] == true)
                                -- When only ResFarmSprouts is on (global FarmSprouts off), only chase sprouts on matching resource fields
                                if Config.FarmSprouts or matchRes then
                                    local d = refPos and Util.FlatDist(refPos, p.Position) or 0
                                    local sc = (matchRes and 10000 or 0) - d
                                    if sc > bestScore then bestScore = sc; bestF = f end
                                end
                            end
                        end
                    end
                end
            end
        end
        return bestF
    end

    function Farm.FirefliesWanted()
        if Config.FarmFireflies then return true end
        if Config.AutoResFarm and Config.ResAutoMobs and ResFarm and ResFarm.WantsFireflies and ResFarm.WantsFireflies() then
            return true
        end
        return false
    end

    function Farm.CollectFireflyParts()
        local list = {}
        if not Farm.FirefliesWanted() then return list end
        local seen = {}
        local function addObj(o)
            if not o or seen[o] then return end
            local low = string.lower(o.Name)
            if string.find(low, "firefl", 1, true) then
                local p = o:IsA("BasePart") and o or o:FindFirstChild("Root") or o:FindFirstChild("Body") or o:FindFirstChildWhichIsA("BasePart", true)
                if p and p:IsA("BasePart") and not seen[p] and Util.IsFiniteVec(p.Position) then
                    if p.Position.Y > -30 and p.Position.Y < 320 then
                        local fn = Farm.FieldAtPos(p.Position)
                        local fp = fn and Farm.FieldPart(fn) or nil
                        if (not fp) or (p.Position.Y <= Farm.FieldGroundY(fp) + 24) then
                            seen[o] = true; seen[p] = true
                            table.insert(list, p)
                        end
                    end
                end
            end
        end
        local nb = Util.Folder("NPCBees")
        if nb then for _, o in ipairs(nb:GetChildren()) do addObj(o) end end
        local hap = Util.Folder("Happenings")
        if hap then
            local ffF = hap:FindFirstChild("Fireflies")
            if ffF then
                for _, o in ipairs(ffF:GetChildren()) do
                    local p = o:IsA("BasePart") and o or o:FindFirstChildWhichIsA("BasePart", true)
                    if p and p:IsA("BasePart") and not seen[p] and Util.IsFiniteVec(p.Position) and p.Position.Y < 320 then
                        seen[p] = true; table.insert(list, p)
                    end
                end
            end
            for _, o in ipairs(hap:GetChildren()) do addObj(o) end
        end
        local pt = Util.Folder("Particles")
        if pt then for _, o in ipairs(pt:GetChildren()) do addObj(o) end end
        return list
    end

    function Farm.HasFireflies()
        if not Farm.FirefliesWanted() then return false end
        return #Farm.CollectFireflyParts() > 0
    end

    function Farm.FindFireflyTarget(hrpPos)
        local parts = Farm.CollectFireflyParts()
        if #parts == 0 then return nil, nil, 0 end
        local now = os.clock()
        local sum = Vector3.zero
        local bestP, bestSq = nil, math.huge
        for _, p in ipairs(parts) do
            sum += p.Position
            if now >= (State._fireflyTouched[p] or 0) then
                local dSq = hrpPos and ((p.Position - hrpPos).Magnitude ^ 2) or 0
                if dSq < bestSq then bestSq = dSq; bestP = p end
            end
        end
        return bestP, sum / #parts, #parts
    end

    function Farm.StepFireflies(hrp, hum)
        if not Farm.FirefliesWanted() then
            State.LastFireflyActive = false; State.FireflyLootActive = false; State.LastFireflyPos = nil
        State.RbcActive = false; State.AntActive = false; State.MemMatchActive = false; State.HoneyStormActive = false
            return false
        end
        local now = os.clock()
        local ff, center, count = Farm.FindFireflyTarget(hrp.Position)

        if count > 0 and center then
            State.LastFireflyActive = true
            State.LastFireflyPos = center
            State.FireflyLootActive = false
            State.FaceTarget = nil; Nav.RestoreRotate()

            if Util.FlatDist(hrp.Position, center) <= 55 then
                local nearTok = Farm.FindAnyTokenAround(center, ff and 26 or 52)
                if nearTok and nearTok.Parent then
                    UI.SetStatus("Firefly Loot", "Moon Charm")
                    Nav.Go(Vector3.new(nearTok.Position.X, hrp.Position.Y, nearTok.Position.Z), "Walk", false, 0.7)
                    return true
                end
            end

            if ff and ff.Parent then
                local flatD = Util.FlatDist(hrp.Position, ff.Position)
                local dy = math.abs(hrp.Position.Y - ff.Position.Y)
                local fName = Farm.FieldAtPos(ff.Position) or "Night"
                UI.SetStatus("Fireflies", fName)

                if flatD > 28 or dy > 16 then
                    State._fireflyTouchTarget = nil
                    Nav.Go(ff.Position, nil, true, 3.0)
                else
                    if State.NavIsTravel and State.NavMode == "Fly" then Nav.Stop() end
                    Nav.Go(Vector3.new(ff.Position.X, hrp.Position.Y, ff.Position.Z), "Walk", false, 0.5)
                    if flatD <= 5.0 and dy <= 7.5 then
                        if firetouchinterest then
                            pcall(firetouchinterest, hrp, ff, 0)
                            pcall(firetouchinterest, hrp, ff, 1)
                        end
                        if State._fireflyTouchTarget ~= ff then
                            State._fireflyTouchTarget = ff
                            State._fireflyTouchStart = now
                        elseif (now - State._fireflyTouchStart) >= 0.22 then
                            State._fireflyTouched[ff] = now + 9.5
                            State._fireflyTouchTarget = nil
                        end
                    end
                end
                return true
            else
                if Util.FlatDist(hrp.Position, center) > 10 then
                    UI.SetStatus("Fireflies", "Waiting drops")
                    Nav.Go(Vector3.new(center.X, hrp.Position.Y, center.Z), "Walk", false, 3.0)
                    return true
                end
                return false
            end
        end

        if State.LastFireflyActive and State.LastFireflyPos then
            State.LastFireflyActive = false
            State.FireflyLootActive = true
            State.FireflyLootStart = now
            State.FireflyLootEmptySince = nil
        end

        if State.FireflyLootActive and State.LastFireflyPos then
            local loot = Farm.FindAnyTokenAround(State.LastFireflyPos, 55)
            if loot and loot.Parent and (now - State.FireflyLootStart) < 7 then
                State.FireflyLootEmptySince = nil
                UI.SetStatus("Firefly Loot", "Moon Charm")
                Nav.Go(Vector3.new(loot.Position.X, hrp.Position.Y, loot.Position.Z), "Walk", false, 0.7)
                return true
            else
                if not State.FireflyLootEmptySince then
                    State.FireflyLootEmptySince = now
                    return true
                elseif (now - State.FireflyLootEmptySince) >= 1.6 or (now - State.FireflyLootStart) >= 7 then
                    State.FireflyLootActive = false; State.LastFireflyPos = nil; State.FireflyLootEmptySince = nil
                    return false
                end
                return true
            end
        end
        return false
    end

    function Farm.FindMeteorTarget()
        local pt = Util.Folder("Particles")
        if not Config.FarmMythicMeteors or not pt then return nil end
        for _, o in ipairs(pt:GetChildren()) do
            local isMeteorDisk = (o.Name == "WarningDisk" and o:IsA("BasePart") and o.BrickColor.Name == "Royal purple")
            if isMeteorDisk or string.find(string.lower(o.Name), "meteor", 1, true) then
                local p = o:IsA("BasePart") and o or o:FindFirstChildWhichIsA("BasePart")
                if p and p:IsA("BasePart") and p.Parent then return p end
            end
        end
        return nil
    end

    function Farm.PuffRarityRank(puff)
        local low = string.lower(puff.Name)
        if string.find(low, "mythic", 1, true) then return 5 end
        if string.find(low, "legendary", 1, true) then return 4 end
        if string.find(low, "epic", 1, true) then return 3 end
        if string.find(low, "rare", 1, true) then return 2 end
        for _, d in ipairs(puff:GetDescendants()) do
            if d:IsA("TextLabel") then
                local t = string.lower(d.Text)
                if string.find(t, "mythic", 1, true) then return 5 end
                if string.find(t, "legendary", 1, true) then return 4 end
                if string.find(t, "epic", 1, true) then return 3 end
                if string.find(t, "rare", 1, true) then return 2 end
            end
        end
        return 1
    end

    local PuffBlessingAssetIds = {
        ["15460474729"] = true, -- Puffshroom Blessing (live BSS)
        ["8277781666"] = true,
        ["8277781665"] = true,
        ["8277783113"] = true,
    }

    function Farm.GetPuffBlessingInfo(force)
        local now = os.clock()
        if (not force) and (now - (State._lastPuffBlessScan or 0)) < 0.8 then
            return State.PuffBlessActive, State.PuffBlessStacks or 0
        end
        State._lastPuffBlessScan = now

        local active, stacks = false, 0

        local function isPuffKey(s)
            local c = string.gsub(string.lower(tostring(s or "")), "[%s_%-]", "")
            return string.find(c, "puff", 1, true) ~= nil
        end

        local function extractPuffStacks(v, nowTs, depth)
            depth = depth or 0
            if v == nil or v == false or depth > 3 then return false, 0 end
            if type(v) == "number" then
                if v <= 0 then return false, 0 end
                if v > 0 and v < 1 then return true, math.floor(v * 100 + 0.5) end
                return true, math.floor(v + 0.5)
            end
            if type(v) ~= "table" then return false, 0 end

            local exp = tonumber(v.Expires or v.EndTime or v.E)
            if exp and exp > 1e8 and exp <= nowTs then return false, 0 end
            local sT = tonumber(v.StartTime or v.Start or v.T)
            local dur = tonumber(v.Duration or v.Dur or v.D)
            if sT and sT > 1e8 and dur and dur > 0 and (sT + dur) <= nowTs then return false, 0 end

            local explicitStk = tonumber(v.Stacks or v.Stack or v.Count or v.Level or v.N or v.S or v.Amt or v.Amount)
            if explicitStk ~= nil then
                if explicitStk <= 0 then return false, 0 end
                if explicitStk > 0 and explicitStk < 1 then return true, math.floor(explicitStk * 100 + 0.5) end
                return true, math.floor(explicitStk + 0.5)
            end

            if type(v.Mods) == "table" then
                return extractPuffStacks(v.Mods, nowTs, depth + 1)
            end

            if #v > 0 then
                local anyAct, maxStk = false, 0
                for i = 1, #v do
                    local a, s = extractPuffStacks(v[i], nowTs, depth + 1)
                    if a then anyAct = true; if s > maxStk then maxStk = s end end
                end
                if anyAct then return true, math.max(maxStk, #v) end
                return false, 0
            end

            local tl = tonumber(v.TimeLeft or v.Remaining)
            if tl ~= nil and tl <= 0 then return false, 0 end
            if (exp and exp > nowTs) or (sT and dur and (sT + dur) > nowTs) or (tl and tl > 0) then
                return true, 1
            end
            return false, 0
        end

        -- 1) Live ClientStatCache / Modifiers (supports both dictionary keys and array entries)
        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(false)) or State.CachedStats
        if type(st) == "table" then
            local nowTs = os.time()
            local function scanModContainer(cont, depth)
                if type(cont) ~= "table" or depth > 2 then return end
                for k, v in pairs(cont) do
                    local match = isPuffKey(k)
                    if (not match) and type(v) == "table" then
                        for _, nk in ipairs({ "Name", "Type", "Buff", "Modifier", "Tag", "DisplayName", "Title", "ID" }) do
                            if isPuffKey(v[nk]) then match = true; break end
                        end
                    end
                    if match then
                        local isAct, stk = extractPuffStacks(v, nowTs, 0)
                        if isAct then
                            active = true
                            if stk > stacks then stacks = stk end
                        end
                    elseif type(v) == "table" and depth < 2 and (k == "Buffs" or k == "ActiveBuffs" or k == "Modifiers" or type(k) == "number") then
                        scanModContainer(v, depth + 1)
                    end
                end
            end
            for _, container in ipairs({ st.Modifiers, st.Buffs, st.ActiveBuffs, st.BuffTimers }) do
                scanModContainer(container, 0)
            end
        end

        -- 2) Live PlayerGui TileGrid (reads mapped icon IDs, names, attributes & stack text)
        if Webhook and Webhook.ScanTileGrid then
            for _, t in ipairs(Webhook.ScanTileGrid()) do
                if not t.isChargeCounter then
                    local hit = isPuffKey(t.blob)
                    if not hit then
                        for _, id in ipairs(t.iconIds) do
                            if PuffBlessingAssetIds[id] or isPuffKey(Webhook.GetIconBuffName(id)) then
                                hit = true; break
                            end
                        end
                    end
                    if hit then
                        active = true
                        local parsedStk = t.stack
                        if type(t.blob) == "string" then
                            local xStk = tonumber(string.match(t.blob, "[xX]%s*(%d+)"))
                                or tonumber(string.match(t.blob, "(%d+)%s*[xX]"))
                                or tonumber(string.match(t.blob, "(%d+)%%"))
                            if xStk and xStk > (parsedStk or 0) then parsedStk = xStk end
                        end
                        if parsedStk and parsedStk > 0 then
                            stacks = math.max(stacks, math.floor(parsedStk + 0.5))
                        end
                    end
                end
            end
        end

        State.PuffBlessActive = active
        State.PuffBlessStacks = stacks
        return active, stacks
    end

    function Farm.NeedsPuffBlessing()
        if not Config.PuffMaintain100x then
            State._needsPuffBlessCache = true
            return true
        end
        local active, stacks = Farm.GetPuffBlessingInfo(false)
        -- Stay on normal field farming while x100 Puffshroom Blessing is active; hunt again once x100 expires
        if active and stacks >= 100 then
            State._needsPuffBlessCache = false
            return false
        end
        State._needsPuffBlessCache = true
        return true
    end

    function Farm.IsPuffPriorityField(fieldName)
        if not fieldName or fieldName == "" then return false end
        local raw = tostring(Config.PuffPriorityFields or "")
        if raw == "" then return false end
        for part in string.gmatch(raw, "[^,]+") do
            local trimmed = string.match(part, "^%s*(.-)%s*$")
            if trimmed == fieldName then return true end
        end
        return false
    end

    function Farm.FindPuffshroom(hrpPos)
        if not Config.FarmPuffshrooms or not Farm.NeedsPuffBlessing() then return nil, nil end
        local hap = Util.Folder("Happenings")
        local pf = (hap and hap:FindFirstChild("Puffshrooms")) or workspace:FindFirstChild("Puffshrooms")
        if not pf then return nil, nil end
        local refPos = hrpPos
        if not refPos then local _, _, r = Nav.Char(); refPos = r and r.Position or nil end
        local bestP, bestSc, bestL = nil, nil, 0
        for _, puff in ipairs(pf:GetChildren()) do
            local stem = puff:FindFirstChild("Puffball Stem") or puff:FindFirstChild("Puffball Top") or (puff:IsA("Model") and puff.PrimaryPart) or puff:FindFirstChildWhichIsA("BasePart")
            if stem and stem:IsA("BasePart") and Util.IsFiniteVec(stem.Position) then
                local lvl = nil
                for _, d in ipairs(puff:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Text ~= "" then
                        local n = string.match(d.Text, "[Ll]vl%.?%s*(%d+)") or string.match(d.Text, "[Ll]evel%s*(%d+)")
                        if n then lvl = tonumber(n); break end
                    end
                end
                if not lvl then
                    for _, d in ipairs(puff:GetDescendants()) do
                        if d:IsA("TextLabel") and d.Text ~= "" and not string.find(d.Text, "/", 1, true) and not string.find(d.Text, ",", 1, true) then
                            local n = string.match(d.Text, "^%s*(%d+)%s*$")
                            if n then lvl = tonumber(n); break end
                        end
                    end
                end
                lvl = lvl or 1
                if lvl >= Config.PuffMinLevel and lvl <= Config.PuffMaxLevel then
                    local pField = Farm.FieldAtPos(stem.Position)
                    if pField and not Farm.IsFieldUnlocked(pField) then continue end
                    local rRank = Farm.PuffRarityRank(puff)
                    local fieldBonus = (pField and Farm.IsPuffPriorityField(pField)) and 50000 or 0
                    local rarityScore = ((Config.PuffRarityPriority == "Low to High") and -rRank or rRank) * 1000
                    local levelScore = ((Config.PuffLevelPriority == "Low to High") and -lvl or lvl) * 20
                    local stickyBonus = (State._curPuffObj == stem) and 15 or 0
                    local distPen = refPos and (Util.FlatDist(refPos, stem.Position) * 0.02) or 0
                    local sc = fieldBonus + rarityScore + levelScore + stickyBonus - distPen
                    if bestSc == nil or sc > bestSc then bestSc = sc; bestP = stem; bestL = lvl end
                end
            end
        end
        return bestP, bestL
    end

    function Farm.NextPatternPoint(field, hrpY, hrpPos)
        local gy = hrpY or Farm.FieldGroundY(field)
        local center = Vector3.new(field.Position.X, gy, field.Position.Z)
        local underBalloon = false
        if Config.FarmUnderClouds then
            local c = Farm.CloudInField(field)
            if c then center = Vector3.new(c.X, gy, c.Z) end
        end
        if Config.HiveFarmStyle ~= "Red" and Config.FarmUnderBalloons then
            local b = Farm.BalloonInField(field, false, hrpPos)
            if b then center = Vector3.new(b.X, gy, b.Z); underBalloon = true end
        end

        local r = math.min(Config.PatternRadius, math.min(field.Size.X, field.Size.Z) * 0.44)
        if underBalloon then
            local balRad = Config.BalloonFarmRadius or 18
            r = math.min(r, math.clamp(balRad * 0.55, 6, 11))
        end

        local mode = Config.FarmPattern
        if mode == "Custom" then
            local pts = Farm.ParseCustomPattern(Config.CustomPattern)
            State.PatternStepIdx = (State.PatternStepIdx % #pts) + 1
            local o = pts[State.PatternStepIdx]
            return Farm.Clamp(Vector3.new(center.X + (o[1] / 10) * r, gy, center.Z + (o[2] / 10) * r), field, 3, gy)
        elseif Data.PatternWaypoints[mode] then
            local pts = Data.PatternWaypoints[mode]
            State.PatternStepIdx = (State.PatternStepIdx % #pts) + 1
            local o = pts[State.PatternStepIdx]
            return Farm.Clamp(Vector3.new(center.X + (o[1] / 10) * r, gy, center.Z + (o[2] / 10) * r), field, 3, gy)
        elseif mode == "Sprinkler" then
            State.PatternStepIdx = (State.PatternStepIdx % 6) + 1
            local ang = (State.PatternStepIdx / 6) * math.pi * 2
            local sr = math.min(r, 10)
            return Farm.Clamp(Vector3.new(center.X + math.cos(ang) * sr, gy, center.Z + math.sin(ang) * sr), field, 3, gy)
        elseif mode == "Circle" then
            State.PatternStepIdx = (State.PatternStepIdx % 8) + 1
            local ang = (State.PatternStepIdx / 8) * math.pi * 2
            return Farm.Clamp(Vector3.new(center.X + math.cos(ang) * r, gy, center.Z + math.sin(ang) * r), field, 3, gy)
        else
            local half = field.Size * 0.5
            if underBalloon then
                local ang, rad = math.random() * math.pi * 2, math.random() * r
                return Farm.Clamp(Vector3.new(center.X + math.cos(ang) * rad, gy, center.Z + math.sin(ang) * rad), field, 3, gy)
            end
            local w = field.CFrame:PointToWorldSpace(Vector3.new((math.random() * 2 - 1) * math.max(half.X - 3, 2), 0, (math.random() * 2 - 1) * math.max(half.Z - 3, 2)))
            return Vector3.new(w.X, gy, w.Z)
        end
    end

    Farm.TokenIconMap = {
        ["1629547638"] = { Kind = "Link",     Label = "Token Link" },
        ["2000457501"] = { Kind = "RareBuff", Label = "Inspire" },
        ["253828517"]  = { Kind = "RareBuff", Label = "Melody" },
        ["1472256444"] = { Kind = "RareBuff", Label = "Baby Love" },
        ["2028574353"] = { Kind = "RareBuff", Label = "Bear Morph" },
        ["1629649299"] = { Kind = "CoreBuff", Label = "Focus" },
        ["65867881"]   = { Kind = "Utility",  Label = "Haste" },
        ["1442863423"] = { Kind = "BlueCore", Label = "Blue Boost" },
        ["8054996680"] = { Kind = "BlueCore", Label = "Inflate Balloon" },
        ["8055428094"] = { Kind = "BlueCore", Label = "Surprise Party" },
        ["4528414666"] = { Kind = "BlueCore", Label = "Summon Frog" },
        ["1442725244"] = { Kind = "BlueSub",  Label = "Blue Bomb" },
        ["1442726036"] = { Kind = "Utility",  Label = "Buzz Bomb" },
        ["1442859163"] = { Kind = "RedCore",  Label = "Red Boost" },
        ["8083436978"] = { Kind = "RedCore",  Label = "Target Practice" },
        ["8083943236"] = { Kind = "RedCore",  Label = "Precise Mark" },
        ["4520739302"] = { Kind = "RedCore",  Label = "Inferno" },
        ["1442764904"] = { Kind = "RedSub",   Label = "Red Bomb" },
        ["1952682401"] = { Kind = "CoreBuff", Label = "White Boost" },
        ["4889322534"] = { Kind = "CoreBuff", Label = "Fuzz Bombs" },
        ["2499514197"] = { Kind = "Utility",  Label = "Pollen Mark" },
        ["2499540966"] = { Kind = "Utility",  Label = "Honey Mark" },
        ["1472135114"] = { Kind = "Honey",    Label = "Honey" },
        ["1674871631"] = { Kind = "RareBuff", Label = "Ticket" },
    }
    local TokenMetaCache = setmetatable({}, { __mode = "k" })

    function Farm.GetTokenDecalId(part)
        if not part or not part.Parent then return nil, "" end
        local firstId, firstTex = nil, ""
        local function inspect(inst)
            local asset = nil
            if inst:IsA("Decal") or inst:IsA("Texture") then
                asset = inst.Texture
            elseif inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
                asset = inst.Image
            elseif inst:IsA("StringValue") then
                local n = string.lower(inst.Name)
                if string.find(n, "icon", 1, true) or string.find(n, "image", 1, true)
                    or string.find(n, "texture", 1, true) or string.find(n, "decal", 1, true) then
                    asset = inst.Value
                end
            end
            if type(asset) == "string" and asset ~= "" then
                local id = string.match(asset, "(%d%d%d%d%d+)")
                if id then
                    if Farm.TokenIconMap and Farm.TokenIconMap[id] then return id, asset, true end
                    if not firstId then firstId, firstTex = id, asset end
                end
            end
            return nil, nil, false
        end

        for _, child in ipairs(part:GetChildren()) do
            local id, tex, known = inspect(child)
            if known then return id, tex end
        end
        for _, child in ipairs(part:GetDescendants()) do
            local id, tex, known = inspect(child)
            if known then return id, tex end
        end
        return firstId, firstTex
    end

    function Farm.ClassifyToken(part)
        if not part or not part.Parent then return "Normal", nil end
        local cached = TokenMetaCache[part]
        if cached then
            -- Unknown tokens are rechecked: BSS often creates the Part before the decal/icon replicates.
            if cached[1] ~= "Normal" or (os.clock() - (cached[3] or 0)) < 0.30 then
                return cached[1], cached[2]
            end
        end

        local kind, label = "Normal", nil
        local id, tex = Farm.GetTokenDecalId(part)
        local lowTex = string.lower(tex or "")
        local lowName = string.lower(part.Name)

        if part:FindFirstChild("Spots") or string.find(lowName, "sticker", 1, true) or string.find(lowTex, "sticker", 1, true) then
            kind, label = "Sticker", "Sticker Token"
        elseif string.find(lowName, "dupe", 1, true) or (part.Color.B > 0.80 and part.Color.G > 0.72 and part.Color.R < 0.45 and part.Material == Enum.Material.Neon) then
            kind, label = "Duped", "Duped Token"
        elseif id and Farm.TokenIconMap[id] then
            local entry = Farm.TokenIconMap[id]
            kind, label = entry.Kind, entry.Label
        else
            local mapped = nil
            if id and Webhook and Webhook.GetIconBuffName then
                local ok, value = pcall(Webhook.GetIconBuffName, id)
                if ok and type(value) == "string" and value ~= "" then mapped = value end
            end
            if mapped then
                local lm = string.lower(mapped)
                if string.find(lm, "link", 1, true) then kind, label = "Link", mapped
                elseif string.find(lm, "inspire", 1, true) or string.find(lm, "melody", 1, true)
                    or string.find(lm, "baby love", 1, true) or string.find(lm, "bear morph", 1, true) then
                    kind, label = "RareBuff", mapped
                elseif string.find(lm, "blue", 1, true) or string.find(lm, "balloon", 1, true)
                    or string.find(lm, "frog", 1, true) or string.find(lm, "bubble", 1, true)
                    or string.find(lm, "tide", 1, true) then kind, label = "BlueCore", mapped
                elseif string.find(lm, "red", 1, true) or string.find(lm, "flame", 1, true)
                    or string.find(lm, "precise", 1, true) or string.find(lm, "inferno", 1, true) then
                    kind, label = "RedCore", mapped
                elseif string.find(lm, "focus", 1, true) or string.find(lm, "haste", 1, true)
                    or string.find(lm, "bomb", 1, true) or string.find(lm, "boost", 1, true) then
                    kind, label = "CoreBuff", mapped
                elseif string.find(lm, "ability", 1, true) or string.find(lm, "bee ability", 1, true) then
                    kind, label = "BeeAbility", mapped
                end
            end

            -- Name hints are a last resort for variants that do not expose an icon yet.
            if kind == "Normal" then
                if string.find(lowName, "ability", 1, true) or string.find(lowName, "buff", 1, true)
                    or string.find(lowName, "bee token", 1, true) then
                    kind, label = "BeeAbility", "Bee Ability"
                end
            end

            -- HSV fallback for ability-token rings whose image id is not in the local map.
            if kind == "Normal" then
                local c = part.Color
                local h, sat, v = Color3.toHSV(c)
                if sat <= 0.16 and v >= 0.82 and (string.find(lowName, "ability", 1, true)
                    or string.find(lowTex, "ability", 1, true) or string.find(lowTex, "white", 1, true)) then
                    kind, label = "WhiteAbility", "Ability (White)"
                elseif h >= 0.10 and h <= 0.17 and sat >= 0.55 and v >= 0.72 then
                    kind, label = "Honey", "Honey"
                elseif h >= 0.48 and h <= 0.68 and sat >= 0.25 and v >= 0.50 then
                    kind, label = "BlueSub", "Blue Ability"
                elseif (h <= 0.05 or h >= 0.94) and sat >= 0.35 and v >= 0.45 then
                    kind, label = "RedSub", "Red Ability"
                elseif h > 0.05 and h < 0.10 and sat >= 0.45 and v >= 0.55 then
                    kind, label = "RedSub", "Red/Flame Token"
                elseif h >= 0.22 and h <= 0.44 and sat >= 0.22 and v >= 0.45 then
                    kind, label = "Utility", "Ability"
                end
            end
        end

        TokenMetaCache[part] = { kind, label, os.clock() }
        return kind, label
    end

    function Farm.IsHoneyToken(part)
        local kind = select(1, Farm.ClassifyToken(part))
        return kind == "Honey"
    end
    function Farm.IsDupedToken(part)
        local kind = select(1, Farm.ClassifyToken(part))
        return kind == "Duped"
    end
    function Farm.IsStickerToken(part)
        local kind = select(1, Farm.ClassifyToken(part))
        return kind == "Sticker"
    end

    local BeeAbilityTokenKinds = {
        BeeAbility = true, WhiteAbility = true, BlueCore = true, BlueSub = true,
        RedCore = true, RedSub = true, CoreBuff = true, Utility = true,
        Link = true, RareBuff = true,
    }

    function Farm.IsBeeAbilityToken(part)
        local kind = select(1, Farm.ClassifyToken(part))
        return BeeAbilityTokenKinds[kind] == true
    end

    function Farm.TokenScore(obj, dSq, balPos, hrpPos)
        local dist = math.sqrt(dSq)
        local kind, tag = Farm.ClassifyToken(obj)
        local base, tier = 100, 1

        if Config.AutoStickerTokens and kind == "Sticker" then
            base, tier = 10000, 3
        elseif Config.FarmDupedTokens and kind == "Duped" then
            base, tier = 4000, 3
        elseif Config.PrioritizeAbilityTokens and kind == "Link" then
            base, tier = 1500, 3
        elseif Config.PrioritizeAbilityTokens and kind == "RareBuff" then
            base, tier = 1150, 3
        elseif Config.PrioritizeAbilityTokens and BeeAbilityTokenKinds[kind] then
            -- Every known bee ability class gets a boost; Honey and plain tokens do not.
            base, tier = 620, 2
        else
            local mode = Config.TokenPriority
            if mode ~= "Closest" then
                if kind == "Link" then
                    base, tier = 1400, 3
                elseif kind == "RareBuff" then
                    base, tier = 1050, 3
                elseif mode == "Link & Sticker" then
                    if kind == "WhiteAbility" then base, tier = 760, 3 end
                elseif mode == "Blue Hive" then
                    if kind == "BlueCore" then base, tier = 740, 2
                    elseif kind == "CoreBuff" or kind == "WhiteAbility" then base, tier = 660, 2
                    elseif kind == "BlueSub" then base, tier = 540, 2
                    elseif kind == "Utility" then base, tier = 380, 2 end
                elseif mode == "Red Hive" then
                    if kind == "RedCore" then base, tier = 740, 2
                    elseif kind == "CoreBuff" or kind == "WhiteAbility" then base, tier = 660, 2
                    elseif kind == "RedSub" then base, tier = 540, 2
                    elseif kind == "Utility" then base, tier = 380, 2 end
                elseif mode == "Ability & Rare" then
                    if kind == "WhiteAbility" or kind == "CoreBuff" then base, tier = 700, 2
                    elseif kind == "BlueCore" or kind == "RedCore" then base, tier = 660, 2
                    elseif kind == "BlueSub" or kind == "RedSub" or kind == "Utility" then base, tier = 480, 2 end
                end
            end
        end

        if Config.BuffMaintainer and Config.BuffSaveStacks and type(State.BuffUrgentMap) == "table" then
            local urg = (tag and State.BuffUrgentMap[tag]) or State.BuffUrgentMap[kind] or 0
            if urg > 0 then
                base += urg
                tier = math.max(tier, 3)
            end
        end

        local distMult = (Config.TokenPriority == "Closest") and 6.0 or 4.5
        local score = base - dist * distMult
        if obj == State._curTokenObj then
            score += 65
        end

        if balPos and Config.HiveFarmStyle ~= "Red" and Config.FarmUnderBalloons then
            local bDist = Util.FlatDist(obj.Position, balPos)
            local balRad = Config.BalloonFarmRadius or 18
            local pBalDist = hrpPos and Util.FlatDist(hrpPos, balPos) or bDist
            if tier >= 3 then
                if bDist <= balRad + 6 then score += 45 end
            elseif tier == 2 then
                if bDist <= balRad then
                    score += 115 - bDist * 0.8
                elseif bDist <= (balRad + 14) then
                    score += 35
                else
                    score -= 70 + (bDist - balRad) * 0.8
                end
            else
                if bDist <= balRad then
                    score += 185 - bDist * 1.2
                elseif pBalDist > (balRad + 4) and bDist < (pBalDist - 2) then
                    score += 80 - bDist * 0.8
                elseif bDist <= (balRad + 12) then
                    score += 25 - (bDist - balRad) * 2.0
                else
                    score -= 180 + (bDist - balRad) * 1.5
                end
            end
        end
        return score, tier, tag
    end

    function Farm.FindRareTokenInField(field, hrpPos, mobs)
        if not (Config.AutoStickerTokens or Config.FarmDupedTokens) then return nil, nil end
        local col = Util.Folder("Collectibles")
        if not col or not field or not field.Parent then return nil, nil end
        local best, bestLbl, bestPr, bestSq, now = nil, nil, 0, math.huge, os.clock()
        local cf, hx, hz = field.CFrame, field.Size.X * 0.5 + 2.5, field.Size.Z * 0.5 + 2.5
        local gy = Farm.FieldGroundY(field)
        for _, o in ipairs(col:GetChildren()) do
            if o and o.Parent and o:IsA("BasePart") and o.Transparency < 0.7 and (State._tokenSkip[o] or 0) <= now then
                local pr, lbl = 0, nil
                if Config.AutoStickerTokens and Farm.IsStickerToken(o) then pr, lbl = 2, "Sticker Token"
                elseif Config.FarmDupedTokens and Farm.IsDupedToken(o) then pr, lbl = 1, "Duped Token" end
                if pr > 0 then
                    local pos = o.Position
                    if pos.Y >= (gy - 5.5) and pos.Y <= (gy + 16) then
                        local rel = cf:PointToObjectSpace(pos)
                        if math.abs(rel.X) <= hx and math.abs(rel.Z) <= hz then
                            if not (mobs and #mobs > 0 and Farm.NearMob(pos, mobs, 9)) then
                                local dx, dz = pos.X - hrpPos.X, pos.Z - hrpPos.Z
                                local dSq = dx * dx + dz * dz
                                if pr > bestPr or (pr == bestPr and dSq < bestSq) then
                                    best, bestLbl, bestPr, bestSq = o, lbl, pr, dSq
                                end
                            end
                        end
                    end
                end
            end
        end
        if Config.FarmDupedTokens then
            local cam = workspace.CurrentCamera
            for _, dRoot in ipairs({ cam and cam:FindFirstChild("DupedTokens"), workspace:FindFirstChild("DupedTokens") }) do
                if dRoot then
                    for _, o in ipairs(dRoot:GetChildren()) do
                        if o and o.Parent and (State._tokenSkip[o] or 0) <= now then
                            local part = o:IsA("BasePart") and o or o:FindFirstChildWhichIsA("BasePart", true)
                            if part and part:IsA("BasePart") and part.Transparency < 0.85 and Util.IsFiniteVec(part.Position) then
                                local pos = part.Position
                                if pos.Y >= (gy - 5.5) and pos.Y <= (gy + 16) then
                                    local rel = cf:PointToObjectSpace(pos)
                                    if math.abs(rel.X) <= hx and math.abs(rel.Z) <= hz and not (mobs and #mobs > 0 and Farm.NearMob(pos, mobs, 9)) then
                                        local fd = o:FindFirstChild("FrontDecal", true)
                                        local tex = (fd and fd:IsA("Decal")) and tostring(fd.Texture or "") or ""
                                        local isSmiley = string.find(tex, "5877939956", 1, true) ~= nil or string.find(string.lower(o.Name), "smile", 1, true) ~= nil
                                        local pr = isSmiley and 3 or 1
                                        local lbl = isSmiley and "Smiley Token" or "Duped Token"
                                        local dx, dz = pos.X - hrpPos.X, pos.Z - hrpPos.Z
                                        local dSq = dx * dx + dz * dz
                                        if pr > bestPr or (pr == bestPr and dSq < bestSq) then
                                            best, bestLbl, bestPr, bestSq = part, lbl, pr, dSq
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        return best, bestLbl
    end

    function Farm.GetFieldMobs(field)
        local list, threats = {}, {}
        if not Config.AvoidMobs or not field or not field.Parent then return list, threats end

        local now = os.clock()
        if State._mobCacheField == field and (now - (State._mobCacheAt or 0)) < 0.16 and State._mobCacheList then
            return State._mobCacheList, State._mobCacheThreats
        end

        local folders = {}
        local monsters = Util.Folder("Monsters")
        local feMonsters = workspace:FindFirstChild("FEMonsters")
        if monsters then table.insert(folders, monsters) end
        if feMonsters and feMonsters ~= monsters then table.insert(folders, feMonsters) end

        local gy = Farm.FieldGroundY(field)
        local seenMob = {}
        for _, folder in ipairs(folders) do
            for _, ch in ipairs(folder:GetChildren()) do
                local batch = ch:IsA("Folder") and ch:GetChildren() or { ch }
                for _, m in ipairs(batch) do
                    if m:IsA("Model") and not seenMob[m] then
                        seenMob[m] = true
                        local lowName = string.lower(m.Name)
                        if not string.find(lowName, "cave", 1, true) then
                            local hum = m:FindFirstChildOfClass("Humanoid")
                            if not (hum and hum.Health <= 0) then
                                local root = m:FindFirstChild("HumanoidRootPart")
                                    or m.PrimaryPart
                                    or m:FindFirstChildWhichIsA("BasePart")
                                if root and root:IsA("BasePart") and root.Parent and Util.IsFiniteVec(root.Position) then
                                    local pos = root.Position
                                    if math.abs(pos.Y - gy) <= 22 and Farm.InField(pos, field, 18) then
                                        table.insert(list, pos)
                                        local vel = root.AssemblyLinearVelocity
                                        vel = Vector3.new(vel.X, 0, vel.Z)
                                        if vel.Magnitude > 36 then vel = vel.Unit * 36 end
                                        local radius = 17
                                        if string.find(lowName, "spider", 1, true) then
                                            radius = 25
                                        elseif string.find(lowName, "mantis", 1, true) or string.find(lowName, "werewolf", 1, true) then
                                            radius = 21
                                        end
                                        table.insert(threats, { Pos = pos, Velocity = vel, Radius = radius, Name = m.Name })
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        State._mobCacheField = field
        State._mobCacheAt = now
        State._mobCacheList = list
        State._mobCacheThreats = threats
        return list, threats
    end

    function Farm.NearMob(pos, mobs, rad)
        for _, mp in ipairs(mobs) do
            local mobPos = (type(mp) == "table" and mp.Pos) or mp
            if typeof(mobPos) == "Vector3" and Util.FlatDist(pos, mobPos) < rad then return true end
        end
        return false
    end

    function Farm.MobEvadePos(field, hrp, hum, mobs)
        if not field or not hrp or type(mobs) ~= "table" or #mobs == 0 then
            State._mobEvadeTarget = nil
            return nil
        end

        local now, gy = os.clock(), Farm.FieldGroundY(field)
        local threats, closestCenter = {}, math.huge
        for _, entry in ipairs(mobs) do
            local pos, vel, radius
            if type(entry) == "table" and entry.Pos then
                pos, vel, radius = entry.Pos, entry.Velocity or Vector3.zero, entry.Radius or 15
            else
                pos, vel, radius = entry, Vector3.zero, 15
            end
            if typeof(pos) == "Vector3" then
                local predicted = pos + Vector3.new(vel.X, 0, vel.Z) * 0.65
                local dNow = Util.FlatDist(hrp.Position, pos)
                local dPred = Util.FlatDist(hrp.Position, predicted)
                closestCenter = math.min(closestCenter, dNow, dPred)
                table.insert(threats, { Pos = pos, Predicted = predicted, Radius = radius })
            end
        end
        if #threats == 0 then State._mobEvadeTarget = nil; return nil end

        local cached = State._mobEvadeTarget
        if closestCenter >= 48 then
            State._mobEvadeTarget = nil
            return nil
        end

        local function clearanceAt(point)
            local minClear = math.huge
            for _, threat in ipairs(threats) do
                local d1 = Util.FlatDist(point, threat.Pos) - threat.Radius
                local d2 = Util.FlatDist(point, threat.Predicted) - threat.Radius
                minClear = math.min(minClear, d1, d2)
            end
            return minClear
        end

        -- Keep a chosen escape point for a short window. Re-picking it every frame
        -- caused left/right jitter and made the character trail behind moving mobs.
        if cached and cached.Field == field.Name and cached.Pos and now < (cached.Until or 0)
            and Util.FlatDist(hrp.Position, cached.Pos) > 5 then
            local safe = clearanceAt(cached.Pos)
            if safe >= 14 and now - (cached.Created or 0) < 1.6 then
                return cached.Pos
            end
        end

        local bestPos, bestScore = nil, -math.huge
        local baseAway = Vector3.zero
        for _, threat in ipairs(threats) do
            local away = Util.SafeFlatUnit(hrp.Position - threat.Predicted)
            local d = Util.FlatDist(hrp.Position, threat.Predicted)
            if d < 42 and away.Magnitude > 0.05 then
                baseAway += away * (42 - d)
            end
        end
        if baseAway.Magnitude < 0.05 then baseAway = Vector3.new(1, 0, 0) end
        local baseAngle = math.atan2(baseAway.Z, baseAway.X)

        -- Check both shorter and longer escape distances in 24 directions.
        for _, radius in ipairs({ 30, 40, 48 }) do
            for i = 0, 31 do
                local angle = baseAngle + (i / 32) * math.pi * 2
                local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
                local raw = hrp.Position + dir * radius
                local candidate = Farm.Clamp(Vector3.new(raw.X, gy, raw.Z), field, 2.5, gy)
                if candidate then
                    local clear = clearanceAt(candidate)
                    local travel = Util.FlatDist(hrp.Position, candidate)
                    local score = clear * 2.3 - travel * 0.62
                    -- Slightly prefer the side that moves away from the mobs' current direction.
                    score += Util.SafeFlatUnit(candidate - hrp.Position):Dot(baseAway.Unit) * 4
                    if score > bestScore then bestScore, bestPos = score, candidate end
                end
            end
        end

        if not bestPos then
            State._mobEvadeTarget = nil
            return nil
        end
        State._mobEvadeTarget = { Field = field.Name, Pos = bestPos, Created = now, Until = now + 1.6 }
        return bestPos
    end

    function Farm.FindTokenInField(field, hrpPos, mobs, balPos)
        local col = Util.Folder("Collectibles")
        if not col or not field or not field.Parent then return nil, 0, nil end
        local best, bestSc, bestTier, bestTag, now = nil, -math.huge, 0, nil, os.clock()
        local maxSq = Config.TokenRadius * Config.TokenRadius
        local cf, hx, hz = field.CFrame, field.Size.X * 0.5 + 1.5, field.Size.Z * 0.5 + 1.5
        local gy = Farm.FieldGroundY(field)
        local balRad = Config.BalloonFarmRadius or 18
        local useBal = (balPos ~= nil and Config.HiveFarmStyle ~= "Red" and Config.FarmUnderBalloons)
        local pBalDist = useBal and Util.FlatDist(hrpPos, balPos) or 0
        for _, o in ipairs(col:GetChildren()) do
            if o and o.Parent and o:IsA("BasePart") and o.Transparency < 0.7 then
                if (State._tokenSkip[o] or 0) > now then continue end
                local pos = o.Position
                if pos.Y < (gy - 5.5) or pos.Y > (gy + 14) then continue end
                local rel = cf:PointToObjectSpace(pos)
                if math.abs(rel.X) <= hx and math.abs(rel.Z) <= hz then
                    if Config.IgnoreHoneyTokens and Farm.IsHoneyToken(o) then continue end
                    if mobs and #mobs > 0 and Farm.NearMob(pos, mobs, 10) then continue end
                    local dx, dz = pos.X - hrpPos.X, pos.Z - hrpPos.Z
                    local dSq = dx * dx + dz * dz
                    if dSq <= maxSq then
                        local sc, tier, tag = Farm.TokenScore(o, dSq, useBal and balPos or nil, hrpPos)
                        -- Only push ordinary (tier 1) tokens outside the balloon cluster back; NEVER suppress Priority/Rare tokens!
                        if useBal and tier < 2 and dSq > (16 * 16) then
                            local bDist = Util.FlatDist(pos, balPos)
                            if bDist > (balRad + 16) and bDist >= pBalDist then
                                sc -= 260
                            end
                        end
                        if sc > bestSc then bestSc = sc; best = o; bestTier = tier; bestTag = tag end
                    end
                end
            end
        end
        return best, bestTier, bestTag
    end

    function Farm.FindAnyTokenAround(centerPos, rad, refPos)
        local col = Util.Folder("Collectibles")
        if not col or not centerPos then return nil end
        local best, bestSc, radSq, now = nil, -math.huge, rad * rad, os.clock()
        local origin = refPos or centerPos
        for _, o in ipairs(col:GetChildren()) do
            if o and o.Parent and o:IsA("BasePart") and o.Transparency < 0.7
                and math.abs(o.Position.Y - centerPos.Y) <= 36 then
                if (State._tokenSkip[o] or 0) > now then continue end
                local cx, cz = o.Position.X - centerPos.X, o.Position.Z - centerPos.Z
                if (cx * cx + cz * cz) <= radSq then
                    local dx, dz = o.Position.X - origin.X, o.Position.Z - origin.Z
                    local dist = math.sqrt(dx * dx + dz * dz)
                    local _, tier = Farm.TokenScore(o, dist * dist, nil, origin)
                    local score = -dist * 2.1 + (tier or 1) * 24
                    if o == State._curTokenObj then score += 12 end
                    if score > bestSc then bestSc = score; best = o end
                end
            end
        end
        return best
    end

    function Farm.TryTouchToken(tok, hrp)
        if not tok or not tok.Parent or not hrp or not hrp.Parent then return false end
        local now = os.clock()
        local dist = (hrp.Position - tok.Position).Magnitude
        if dist <= 14 and firetouchinterest then
            local same = State._lastTouchedToken == tok
            if (not same) or (now - (State._lastTouchedTokenAt or 0)) >= 0.13 then
                State._lastTouchedToken = tok
                State._lastTouchedTokenAt = now
                pcall(firetouchinterest, hrp, tok, 0)
                pcall(firetouchinterest, hrp, tok, 1)
            end
        end
        return not tok.Parent
    end

    function Farm.FlyCollectLoot(centerPos, lootRad, hrp, statusTitle, statusSub, sweepElapsed)
        local loot = Farm.FindAnyTokenAround(centerPos, lootRad, hrp.Position)
        if loot and loot.Parent then
            if Farm.TrackTokenStuck(loot, hrp.Position) then return true, true end
            local lPos = loot.Position
            local flatD = Util.FlatDist(hrp.Position, lPos)
            Farm.TryTouchToken(loot, hrp)
            UI.SetStatus(statusTitle or "Loot Sweep", statusSub or "Drops")
            -- Use a fast approach at range, then a controlled pass through the hitbox.
            local mode = firetouchinterest and (flatD > 18 and "FastTween" or "Fly") or "Walk"
            Nav.Go(Vector3.new(lPos.X, lPos.Y + 0.45, lPos.Z), mode, false, 1.15)
            return true, false
        end

        -- No visible drop right now: orbit-sweep around the drop area so newly scattered/falling drops are caught!
        State._curTokenObj = nil
        local lootFieldName = Farm.FieldAtPos(centerPos)
        local lootField = lootFieldName and Farm.FieldPart(lootFieldName) or nil
        local groundY = lootField and Farm.FieldGroundY(lootField) or (centerPos.Y + 2.0)
        local t = sweepElapsed or 0
        local ang = t * 3.6
        local rad = 7 + (t % 2.5) * 7.5
        local rawPt = Vector3.new(centerPos.X + math.cos(ang) * rad, groundY + 0.8, centerPos.Z + math.sin(ang) * rad)
        local sweepPt = lootField and Farm.Clamp(rawPt, lootField, 2, groundY + 0.8) or rawPt
        UI.SetStatus("Scanning Loot", statusSub or "Drops")
        Nav.Go(sweepPt, "FastTween", false, 1.5)
        return false, false
    end

    local PopStarAssetIds = {
        ["5101328809"] = true, -- Pop Star Aura (live BSS)
        ["5226791124"] = true,
        ["7052520309"] = true, -- Tidal Surge
    }

    function Farm.IsSSAActive(field)
        local now = os.clock()
        if (now - (State._lastSSACheck or 0)) < 0.25 then return State._ssaActiveCache end
        State._lastSSACheck = now

        local active = false
        local function isPopName(s)
            local c = string.gsub(string.lower(tostring(s or "")), "[%s_%-]", "")
            return string.find(c, "popstar", 1, true) ~= nil
        end

        -- 1) Check Particles / Happenings (including subfolders like PopStars) for spawned Pop Star on field
        local function scanFolderForPop(folder)
            if not folder then return false end
            for _, obj in ipairs(folder:GetChildren()) do
                if isPopName(obj.Name) then
                    if obj:IsA("Folder") then
                        for _, sub in ipairs(obj:GetChildren()) do
                            local part = sub:IsA("BasePart") and sub or sub:FindFirstChildWhichIsA("BasePart", true)
                            if (not field) or (not part) or Farm.InField(part.Position, field, 38) then return true end
                        end
                    else
                        local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                        if (not field) or (not part) or Farm.InField(part.Position, field, 38) then return true end
                    end
                end
            end
            return false
        end
        active = scanFolderForPop(Util.Folder("Particles")) or scanFolderForPop(Util.Folder("Happenings"))

        -- 2) Check live ClientStatCache modifiers for active PopStar buff (dict + array entries)
        if not active and Webhook and Webhook.GetLiveStats and Webhook.ExtractModEntry then
            local st = Webhook.GetLiveStats(false)
            if type(st) == "table" then
                local nowTs = os.time()
                for _, cont in ipairs({ st.Modifiers, st.Buffs, st.ActiveBuffs, st.Passives }) do
                    if type(cont) == "table" then
                        for k, v in pairs(cont) do
                            local hit = isPopName(k)
                            if (not hit) and type(v) == "table" then
                                for _, nk in ipairs({ "Name", "Type", "Buff", "Modifier", "Tag", "DisplayName" }) do
                                    if isPopName(v[nk]) then hit = true; break end
                                end
                            end
                            if hit then
                                local isAct = select(1, Webhook.ExtractModEntry(v, nowTs, 0))
                                if isAct then active = true; break end
                            end
                        end
                    end
                    if active then break end
                end
            end
        end

        -- 3) Check TileGrid for active Pop Star tile (explicitly ignore passive charge counter tiles like "14/30")
        if not active and Webhook and Webhook.ScanTileGrid then
            for _, t in ipairs(Webhook.ScanTileGrid()) do
                if not t.isChargeCounter then
                    local hit = isPopName(t.blob)
                    if not hit then
                        for _, id in ipairs(t.iconIds) do
                            if PopStarAssetIds[id] or isPopName(Webhook.GetIconBuffName(id)) then hit = true; break end
                        end
                    end
                    if hit then active = true; break end
                end
            end
        end

        State._ssaActiveCache = active
        return active
    end
    function Farm.FindFieldEvent(field, hrpPos, mobs, allowBubbles, ssaActive, balPos)
        local pt = Util.Folder("Particles")
        local cf, hx, hz, maxSq = field.CFrame, field.Size.X * 0.5 + 5, field.Size.Z * 0.5 + 5, Config.TokenRadius * Config.TokenRadius
        local bestP, bestK, bestM, bestPr, bestSq = nil, nil, "Walk", -1, maxSq

        local function consider(part, k, pr, m, scoreAdjSq)
            if not part or not part.Parent or not part:IsA("BasePart") then return end
            if mobs and #mobs > 0 and Farm.NearMob(part.Position, mobs, 9) then return end
            local pos = part.Position
            local rel = cf:PointToObjectSpace(pos)
            if math.abs(rel.X) <= hx and math.abs(rel.Z) <= hz then
                local dx, dz = pos.X - hrpPos.X, pos.Z - hrpPos.Z
                local dSq = dx * dx + dz * dz
                local effSq = dSq + (scoreAdjSq or 0)
                if dSq < maxSq and (pr > bestPr or (pr == bestPr and effSq < bestSq)) then
                    bestP, bestK, bestM, bestPr, bestSq = part, k, m, pr, effSq
                end
            end
        end

        local balRad = Config.BalloonFarmRadius or 18
        if pt then
            for _, p in ipairs(pt:GetChildren()) do
                local name = p.Name
                local catchM = "Walk"
                if Config.HiveFarmStyle == "Red" and Config.SmartCrosshair and (name == "Crosshair" or string.find(name, "Precise", 1, true)) then
                    consider(p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart"), "Crosshair", 10, catchM)
                elseif name == "WarningDisk" or name == "WarningDisc" then
                    local part = p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart")
                    if part and part:IsA("BasePart") then
                        local sx = part.Size.X
                        local isMeteor = (part.BrickColor.Name == "Royal purple")
                        if isMeteor and Config.FarmMythicMeteors then
                            consider(part, "Meteor", 9, catchM)
                        elseif (not isMeteor) and sx < 10 and Config.FarmShowers then
                            consider(part, "Shower", 9, catchM)
                        elseif (not isMeteor) and sx > 20 and sx < 40 and (Config.FarmCoconuts or (Config.AutoResFarm and ResFarm and ResFarm.WantsCoconuts and ResFarm.WantsCoconuts())) then
                            local isCombo = (p:FindFirstChild("GuiAttach") ~= nil or part:FindFirstChild("GuiAttach") ~= nil)
                            consider(part, isCombo and "Combo Coconut" or "Coconut", isCombo and 9.6 or 9, catchM)
                        end
                    end
                elseif Config.HiveFarmStyle == "Red" and Config.AutoTriangulate and (name == "Triangle" or string.find(name, "Triangulate", 1, true)) then
                    consider(p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart"), "Triangulate", 8, "Walk")
                elseif Config.FarmBubbles and (allowBubbles ~= false) and name == "Bubble" then
                    local bPart = p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart")
                    local bPr = ssaActive and 8.5 or 6
                    local bAdj = 0
                    if bPart and balPos and Util.FlatDist(bPart.Position, balPos) > (balRad + 14) then
                        bAdj = 225
                    end
                    consider(bPart, "Bubble", bPr, "Walk", bAdj)
                elseif Config.FarmFuzzyBombs and (name == "DustBunnyInstance" or string.find(name, "Fuzz", 1, true)) then
                    consider(p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart"), "Fuzzy Bomb", 5, "Walk")
                elseif (Config.HiveFarmStyle == "Red" or Config.AutoScorchingStar) and (Config.FarmFlames or Config.AutoScorchingStar) and name == "Flame" then
                    local scAct = Config.AutoScorchingStar and Farm.IsPassiveAuraActive("5101329167", "scorching")
                    consider(p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart"), "Flame", scAct and 8.8 or 4, "Walk")
                elseif (Config.FarmLeaves or (Config.AutoResFarm and Config.ResFarmLeaves)) and string.find(name, "Leaf", 1, true) then
                    local leafPr = (Config.AutoResFarm and Config.ResFarmLeaves) and 7.5 or 3
                    consider(p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart"), "Leaf", leafPr, "Walk")
                end
            end
        end

        if Config.HiveFarmStyle == "Red" and Config.FarmFlames then
            local pf = workspace:FindFirstChild("PlayerFlames")
            if pf then
                for _, fl in ipairs(pf:GetChildren()) do
                    consider(fl:IsA("BasePart") and fl or fl:FindFirstChildWhichIsA("BasePart"), "Flame", 4, "Walk")
                end
            end
        end

        if Config.FarmPuppyBall then
            for _, ch in ipairs(workspace:GetChildren()) do
                if ch.Name == "TennisBall" or ch.Name == "ReindeerBall" then
                    consider(ch:IsA("BasePart") and ch or ch:FindFirstChildWhichIsA("BasePart"), "Puppy Ball", 7, "Walk")
                end
            end
        end

        return bestP, bestK, bestM
    end

    function Farm.PassThroughPos(hrpPos, targetPos, field, overshoot)
        local flat = Vector3.new(targetPos.X - hrpPos.X, 0, targetPos.Z - hrpPos.Z)
        local dir = (flat.Magnitude >= 0.35) and flat.Unit or Util.SafeFlatUnit(hrpPos - field.Position)
        if dir.Magnitude < 0.1 then dir = Vector3.new(1, 0, 0) end
        local dest = Vector3.new(targetPos.X, hrpPos.Y, targetPos.Z) + dir * (overshoot or 2.8)
        return Farm.Clamp(dest, field, 1.5, hrpPos.Y)
    end

    function Farm.UpdateAutoFace(field)
        local mode = Config.AutoFaceMode or "Off"
        if mode == "Off" then State.FaceTarget = nil; Nav.RestoreRotate(); return end
        if mode == "Golden Balloons" then
            local g = Farm.BalloonInField(field, true)
            if g then State.FaceTarget = g; return end
        elseif mode == "Balloons" then
            local b = Farm.BalloonInField(field, false)
            if b then State.FaceTarget = b; return end
        elseif mode == "Bubbles" then
            local ptFolder = Util.Folder("Particles")
            if ptFolder then
                for _, p in ipairs(ptFolder:GetChildren()) do
                    if p.Name == "Bubble" then
                        local pt = p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart")
                        if pt and Farm.InField(pt.Position, field, 4) then State.FaceTarget = pt.Position; return end
                    end
                end
            end
        elseif mode == "Flames" then
            for _, folder in ipairs({ workspace:FindFirstChild("PlayerFlames"), Util.Folder("Particles") }) do
                if folder then
                    for _, p in ipairs(folder:GetChildren()) do
                        if folder.Name == "PlayerFlames" or p.Name == "Flame" then
                            local pt = p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart")
                            if pt and Farm.InField(pt.Position, field, 4) then State.FaceTarget = pt.Position; return end
                        end
                    end
                end
            end
        elseif mode == "Field Center" then
            State.FaceTarget = field.Position; return
        end
        State.FaceTarget = nil; Nav.RestoreRotate()
    end

    function Farm.FindCollector(char)
        if not char then return nil, nil end
        if State._digChar == char then
            local tOk = State._digTool and State._digTool.Parent == char
            local eOk = State._digClickEv and State._digClickEv.Parent ~= nil and State._digClickEv:IsDescendantOf(char)
            if tOk or eOk then return State._digTool, State._digClickEv end
        end
        State._digChar = char; State._digTool = nil; State._digClickEv = nil

        for _, ch in ipairs(char:GetChildren()) do
            if ch:IsA("Tool") or ch:IsA("Model") then
                local ce = ch:FindFirstChild("ClickEvent", true)
                if ce and ce:IsA("RemoteEvent") then
                    State._digTool = ch; State._digClickEv = ce
                    return ch, ce
                end
            end
        end
        local tool = char:FindFirstChildOfClass("Tool")
        if tool then
            State._digTool = tool
            return tool, tool:FindFirstChild("ClickEvent", true)
        end

        local now = os.clock()
        if (now - State._lastDigEquip) >= 2 then
            State._lastDigEquip = now
            local bp = LP:FindFirstChild("Backpack")
            local hum = char:FindFirstChildOfClass("Humanoid")
            if bp and hum then
                for _, item in ipairs(bp:GetChildren()) do
                    if item:IsA("Tool") and item:FindFirstChild("ClickEvent", true) then
                        pcall(function() hum:EquipTool(item) end)
                        State._digTool = item
                        State._digClickEv = item:FindFirstChild("ClickEvent", true)
                        return State._digTool, State._digClickEv
                    end
                end
            end
        end
        return nil, nil
    end

    function Farm.DoDig()
        local now = os.clock()
        local minGap = Config.SafeAntiReset and (State.NextDigDelay or 0.24) or 0.18
        if (now - (State._lastDoDig or 0)) < minGap then return end
        State._lastDoDig = now
        if Config.SafeAntiReset then
            -- Humanized collector cadence (0.21..0.30s) reduces remote burst detection risk
            State.NextDigDelay = 0.21 + math.random() * 0.09
        end

        local c, hum = LP.Character, nil
        if c then hum = c:FindFirstChildOfClass("Humanoid") end
        local tool, clickEv
        if c then tool, clickEv = Farm.FindCollector(c) end

        local fired = false
        local lcMod = Util.GetBssMod("Collectors.LocalCollect")
        if type(lcMod) == "table" and type(lcMod.Run) == "function" then
            local okL = Util.SecureCall(lcMod.Run)
            if okL then fired = true end
        end
        if (not fired) and clickEv and clickEv:IsA("RemoteEvent") then
            local ok = Util.Call(clickEv)
            fired = ok == true
        end
        if tool and tool:IsA("Tool") then
            if hum and tool.Parent ~= c then pcall(function() hum:EquipTool(tool) end) end
            pcall(function() tool:Activate() end)
            fired = true
        end

        -- In Safe Anti-Reset mode only fall back to ToolCollect when ClickEvent did not fire (halves remote traffic)
        if (not Config.SafeAntiReset) or (not fired) then
            local collectRemote = Util.Remote("ToolCollect")
            if collectRemote then
                local ok = Util.Call(collectRemote)
                fired = fired or ok == true
            end
        end
        State._digStatus = fired and (tool and tool.Name or "ToolCollect") or "Collector remote/tool not found"
    end

    function Farm.GetAutoSprinklerCount()
        local eqS = (type(State.CachedStats) == "table" and type(State.CachedStats.EquippedSprinkler) == "string") and State.CachedStats.EquippedSprinkler or ""
        if eqS ~= "" then State.OwnedGear[eqS] = true end
        if State.OwnedGear["The Supreme Saturator"] or State.OwnedGear["Supreme Saturator"] then
            State.DetectedSprinkler = "Supreme Saturator (1)"; return 1
        elseif State.OwnedGear["Diamond Drenchers"] then
            State.DetectedSprinkler = "Diamond Drenchers (4)"; return 4
        elseif State.OwnedGear["Golden Gushers"] then
            State.DetectedSprinkler = "Golden Gushers (3)"; return 3
        elseif State.OwnedGear["Silver Soakers"] then
            State.DetectedSprinkler = "Silver Soakers (2)"; return 2
        elseif State.OwnedGear["Basic Sprinkler"] then
            State.DetectedSprinkler = "Basic Sprinkler (1)"; return 1
        end
        if type(State.CachedStats) == "table" then
            State.DetectedSprinkler = "None owned (0)"; return 0
        end
        State.DetectedSprinkler = "Auto (waiting stats)"; return 1
    end

    function Farm.SprinklerTargetPos(field, gy)
        local xOff = 0
        if Config.SprinklerPosition == "Left" then xOff = -field.Size.X * 0.30
        elseif Config.SprinklerPosition == "Right" then xOff = field.Size.X * 0.30 end
        local w = field.CFrame:PointToWorldSpace(Vector3.new(xOff, 0, 0))
        return Vector3.new(w.X, gy, w.Z)
    end

    function Farm.CountFieldSprinklers(field)
        if not field or not field.Parent then return nil end
        local gadgets = workspace:FindFirstChild("Gadgets")
        if not gadgets then return nil end
        local cnt = 0
        for _, g in ipairs(gadgets:GetChildren()) do
            if g and g.Parent then
                local low = string.lower(g.Name)
                if string.find(low, "sprinkler", 1, true) or string.find(low, "saturator", 1, true)
                    or string.find(low, "drencher", 1, true) or string.find(low, "gusher", 1, true)
                    or string.find(low, "soaker", 1, true) then
                    local p = g:IsA("BasePart") and g or (g:IsA("Model") and g.PrimaryPart) or g:FindFirstChildWhichIsA("BasePart", true)
                    if p and p:IsA("BasePart") and Util.IsFiniteVec(p.Position) and Farm.InField(p.Position, field, 8) then
                        cnt += 1
                    end
                end
            end
        end
        return cnt
    end

    function Farm.WaitGroundedForSprinkler(maxSec)
        Nav.Stop()
        local _, hum, hrp = Nav.Char()
        if not hum or not hrp then return false end
        pcall(function() hum:MoveTo(hrp.Position) end)
        hrp.AssemblyLinearVelocity = Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
        local t0 = os.clock()
        local limit = maxSec or 1.4
        while not State.Unloaded and not State.FreeFlying and (os.clock() - t0) < limit do
            local _, h2, r2 = Nav.Char()
            if not h2 or not r2 then return false end
            if h2.FloorMaterial ~= Enum.Material.Air and math.abs(r2.AssemblyLinearVelocity.Y) < 1.8 then
                task.wait(0.08)
                return true
            end
            task.wait(0.04)
        end
        local _, hEnd = Nav.Char()
        return hEnd ~= nil and hEnd.FloorMaterial ~= Enum.Material.Air
    end

    function Farm.FireSprinklerOnce(actR, sprR)
        if actR then
            Util.Call(actR, { Name = "Sprinkler Builder" })
            return true
        elseif sprR then
            Util.Call(sprR, "Place")
            return true
        end
        return false
    end

    function Farm.EnsureSprinkler(field, hrp, customPos)
        local sprinklerEnabled = Config.AutoSprinkler or (Config.AutoProgress and Config.ProgAutoSprinkler)
        if not sprinklerEnabled or not field or not hrp then return false end
        if State.SprinklerField == field.Name and State.SprinklerPlaced then return false end
        if Farm.GetAutoSprinklerCount() <= 0 then return false end

        local now = os.clock()
        if State.SprinklerTryField ~= field.Name then
            State.SprinklerTryField = field.Name
            State.SprinklerTryStart = 0
            State.SprinklerFailCount = 0
            State.SprinklerNextTry = 0
        end
        if now < (State.SprinklerNextTry or 0) then return false end

        local gy = Farm.FieldGroundY(field)
        local spot = customPos and Farm.Clamp(Vector3.new(customPos.X, gy, customPos.Z), field, 4, gy) or Farm.SprinklerTargetPos(field, gy)
        if State.SprinklerTryStart == 0 then State.SprinklerTryStart = now end

        local flatD = Util.FlatDist(hrp.Position, spot)
        local dy = math.abs(hrp.Position.Y - gy)
        local strictlyIn = Farm.InField(hrp.Position, field, 0)

        if (flatD > 5.0 or dy > 6.5 or not strictlyIn) and (now - State.SprinklerTryStart) < 7.0 then
            if dy > 8.0 or not Farm.InField(hrp.Position, field, 5) then
                Nav.Go(spot, "Fly", false, 1.8)
            else
                Nav.Go(Vector3.new(spot.X, hrp.Position.Y, spot.Z), "Walk", false, 1.5)
            end
            return true
        end

        local actR, sprR = Util.Remote("PlayerActives"), Util.Remote("PlayerSprinkler")
        if not actR and not sprR then
            State.SprinklerTryStart = 0; State.SprinklerNextTry = os.clock() + 5; return false
        end
        if not Farm.InField(hrp.Position, field, 2) then
            State.SprinklerTryStart = 0; State.SprinklerNextTry = os.clock() + 1.5; return false
        end

        -- Stop Fly / Noclip and land solidly on the field before firing Sprinkler Builder
        Farm.WaitGroundedForSprinkler(1.4)
        if State.Unloaded or State.FreeFlying then State.SprinklerTryStart = 0; return false end
        local _, hum, hrpNow = Nav.Char()
        if not hum or not hrpNow or not Farm.InField(hrpNow.Position, field, 3) then
            State.SprinklerTryStart = 0; State.SprinklerNextTry = os.clock() + 1.5; return false
        end

        local beforeCnt = Farm.CountFieldSprinklers(field)
        local cnt = Farm.GetAutoSprinklerCount()
        local offsets = { {0, 0}, {10, 0}, {-10, 0}, {0, 10} }
        local anchor = Farm.Clamp(Vector3.new(hrpNow.Position.X, gy, hrpNow.Position.Z), field, 4, gy)

        for i = 1, cnt do
            if State.Unloaded or State.FreeFlying then break end
            if i > 1 then
                local off = offsets[i] or { 8, 8 }
                local nextPt = Farm.Clamp(Vector3.new(anchor.X + off[1], gy, anchor.Z + off[2]), field, 4, gy)
                Nav.Go(Vector3.new(nextPt.X, hrpNow.Position.Y, nextPt.Z), "Walk", false, 1.5)
                local tw = os.clock()
                while not State.Unloaded and not State.FreeFlying and (os.clock() - tw) < 1.2 do
                    local _, _, rCur = Nav.Char()
                    if not rCur or Util.FlatDist(rCur.Position, nextPt) <= 2.5 then break end
                    task.wait(0.05)
                end
                Farm.WaitGroundedForSprinkler(0.8)
                if State.Unloaded or State.FreeFlying then break end
            end
            Farm.FireSprinklerOnce(actR, sprR)
            task.wait(0.24)
        end

        -- Verify placement via workspace.Gadgets when available
        local afterCnt = Farm.CountFieldSprinklers(field)
        if beforeCnt ~= nil and afterCnt ~= nil and afterCnt <= beforeCnt then
            -- One immediate retry pulse (covers brief server/ground lag or alternate remote)
            Farm.WaitGroundedForSprinkler(0.6)
            if not State.Unloaded and not State.FreeFlying then
                if actR then Util.Call(actR, { Name = "Sprinkler Builder" }) end
                if sprR then Util.Call(sprR, "Place") end
                task.wait(0.26)
                afterCnt = Farm.CountFieldSprinklers(field)
            end
        end

        if beforeCnt ~= nil and afterCnt ~= nil and afterCnt <= beforeCnt then
            State.SprinklerFailCount = (State.SprinklerFailCount or 0) + 1
            State.SprinklerTryStart = 0
            if State.SprinklerFailCount >= 3 then
                -- Avoid stalling if player has no sprinkler or field blocks sprinklers (e.g. Hub Field)
                State.SprinklerField = field.Name; State.SprinklerPlaced = true; State.SprinklerFailCount = 0
            else
                State.SprinklerNextTry = os.clock() + 2.0
            end
            return false
        end

        State.SprinklerField = field.Name
        State.SprinklerPlaced = true
        State.SprinklerTryStart = 0
        State.SprinklerFailCount = 0
        State.SprinklerNextTry = 0
        return false
    end

    function Farm.FindQuestField()
        if not (Config.AutoQuests or (Config.AutoProgress and Config.ProgAutoQuests)) then return nil end
        if not Config.QuestCollectPollen and not Config.QuestCollectGoo then return nil end
        if Quests and Quests.GetTargetField then return Quests.GetTargetField() end
        return nil
    end

    function Farm.FindGuidingStarField()
        if not Config.AutoGuidingStar then return nil end
        local pt = Util.Folder("Particles")
        if not pt then return nil end
        for _, o in ipairs(pt:GetChildren()) do
            if o.Name == "Guiding Star" or string.find(string.lower(o.Name), "guiding star", 1, true) then
                local p = o:IsA("BasePart") and o or o:FindFirstChildWhichIsA("BasePart", true)
                if p and Util.IsFiniteVec(p.Position) then
                    local fn = Farm.FieldAtPos(p.Position)
                    if fn and Farm.IsFieldUnlocked(fn) then return fn end
                end
            end
        end
        return nil
    end

    function Farm.FindPreciseMark(field, hrpPos)
        if not field then return nil end
        local stations = workspace:FindFirstChild("Stations")
        if not stations then return nil end
        local best, bestSq = nil, math.huge
        for _, st in ipairs(stations:GetChildren()) do
            local sign = st:FindFirstChild("Sign")
            local fd = sign and sign:FindFirstChild("FrontDecal")
            local tex = (fd and fd:IsA("Decal")) and tostring(fd.Texture or "") or ""
            if string.find(tex, "8173559749", 1, true) or string.find(string.lower(st.Name), "precise", 1, true) then
                local p = (st:IsA("BasePart") and st) or (st:IsA("Model") and st.PrimaryPart) or sign or st:FindFirstChildWhichIsA("BasePart", true)
                if p and p:IsA("BasePart") and Util.IsFiniteVec(p.Position) and Farm.InField(p.Position, field, 5) then
                    local d = hrpPos and Util.FlatDist(hrpPos, p.Position) or 0
                    if d < bestSq then bestSq = d; best = p end
                end
            end
        end
        return best
    end

    function Farm.IsPassiveAuraActive(iconId, namePat)
        if Webhook and Webhook.ScanTileGrid then
            for _, t in ipairs(Webhook.ScanTileGrid()) do
                if not t.isChargeCounter then
                    if namePat and string.find(t.blob or "", namePat, 1, true) then return true end
                    for _, id in ipairs(t.iconIds or {}) do
                        if id == iconId then return true end
                    end
                end
            end
        end
        return false
    end

    function Farm.FindFollowPlayerField()
        if not Config.AutoFollowPlayer then return nil end
        local targetName = string.match(tostring(Config.FollowPlayerName or ""), "^%s*(.-)%s*$")
        if targetName == "" then return nil end
        local lowT = string.lower(targetName)
        for _, plr in ipairs(S.Players:GetPlayers()) do
            if plr ~= LP and (string.lower(plr.Name) == lowT or string.lower(plr.DisplayName or "") == lowT or string.find(string.lower(plr.Name), lowT, 1, true)) then
                local ch = plr.Character
                local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
                if hrp and Util.IsFiniteVec(hrp.Position) then
                    local fn = Farm.FieldAtPos(hrp.Position)
                    if fn and Farm.IsFieldUnlocked(fn) then return fn end
                end
            end
        end
        return nil
    end

    function Farm.FindBadgeFarmField()
        if not Config.AutoBadgeFarm then return nil end
        local now = os.clock()
        if (now - (State.LastBadgeFarmScan or 0)) < 15 and State.BadgeFarmField then
            return State.BadgeFarmField
        end
        State.LastBadgeFarmScan = now
        local bMod = Util.GetBssMod("Badges")
        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(false)) or State.CachedStats
        if type(bMod) ~= "table" or type(bMod.GetSets) ~= "function" or type(bMod.GetSetData) ~= "function" or type(st) ~= "table" then
            return State.BadgeFarmField
        end
        local okS, sets = Util.SecureCall(bMod.GetSets)
        if not okS or type(sets) ~= "table" then return State.BadgeFarmField end
        local bestF, bestRem, bestName = nil, math.huge, nil
        for k in pairs(sets) do
            local fn = Quests and Quests.MatchFieldInText and Quests.MatchFieldInText(tostring(k)) or nil
            if fn and Farm.FieldPart(fn) and Farm.IsFieldUnlocked(fn) then
                local okD, bd = Util.SecureCall(bMod.GetSetData, k, st)
                if okD and type(bd) == "table" and bd.NextTier and tonumber(bd.GoalAmount) and tonumber(bd.CurrentAmount) then
                    local rem = math.max(0, bd.GoalAmount - bd.CurrentAmount)
                    if rem > 0 and rem < bestRem then
                        bestRem = rem; bestF = fn; bestName = tostring(bd.TierName or fn)
                    end
                end
            end
        end
        State.BadgeFarmField = bestF
        State.BadgeFarmLabel = bestF and (bestName .. " (" .. Util.FmtNum(bestRem) .. " left)") or "All badges maxed"
        return bestF
    end

    function Farm.ResolveTargetField()
        if State.BoostActive and State.BoostField and Farm.FieldPart(State.BoostField) then return State.BoostField end
        if Config.AutoGummyBeacon and State.GummyBeaconField and os.clock() < (State.GummyBeaconUntil or 0) and Farm.IsFieldUnlocked(State.GummyBeaconField) then
            return State.GummyBeaconField
        end
        local followF = Farm.FindFollowPlayerField()
        if followF then return followF end
        local sp = Farm.FindSproutField()
        if sp and Farm.IsFieldUnlocked(sp) then return sp end
        local gs = Farm.FindGuidingStarField()
        if gs then return gs end
        if Config.AutoResFarm and ResFarm and ResFarm.GetTargetField then
            local rf = ResFarm.GetTargetField()
            if rf and Farm.FieldPart(rf) and Farm.IsFieldUnlocked(rf) then return rf end
        end
        local qf = Farm.FindQuestField()
        if qf and Farm.IsFieldUnlocked(qf) then return qf end
        local badgeF = Farm.FindBadgeFarmField()
        if badgeF then return badgeF end
        local bf = Farm.FindBoostedField()
        if bf and Farm.IsFieldUnlocked(bf) then return bf end
        return Config.SelectedField
    end

    local Combat = {}

    function Combat.MobFolders()
        local out = {}
        local m1 = Util.Folder("Monsters"); if m1 then table.insert(out, m1) end
        local m2 = workspace:FindFirstChild("FEMonsters"); if m2 then table.insert(out, m2) end
        return out
    end

    function Combat.MobRoot(m)
        if not m or not m.Parent then return nil end
        local h = m:FindFirstChildOfClass("Humanoid")
        if h and h.Health <= 0 then return nil end
        local r = m:FindFirstChild("HumanoidRootPart") or (m:IsA("Model") and m.PrimaryPart)
        if r and r:IsA("BasePart") and r.Parent and Util.IsFiniteVec(r.Position) then return r end
        local p = m:FindFirstChildWhichIsA("BasePart")
        if p and p:IsA("BasePart") and p.Parent and Util.IsFiniteVec(p.Position) then return p end
        return nil
    end

    function Combat.FindMob(pat)
        local low = string.lower(pat)
        for _, folder in ipairs(Combat.MobFolders()) do
            for _, m in ipairs(folder:GetChildren()) do
                if string.find(string.lower(m.Name), low, 1, true) then
                    local r = Combat.MobRoot(m)
                    if r then return m, r end
                end
            end
        end
        return nil, nil
    end

    function Combat.HpPct(mod)
        local h = mod and mod:FindFirstChildOfClass("Humanoid")
        return (h and h.MaxHealth > 0) and (h.Health / h.MaxHealth) * 100 or 100
    end

    function Combat.FindVicious()
        local _, r = Combat.FindMob("Vicious")
        if r then return r, true end
        local pt = Util.Folder("Particles")
        if not pt then return nil, false end

        local function findPart(obj)
            if not obj then return nil end
            if obj:IsA("BasePart") then return obj end
            return obj:FindFirstChildWhichIsA("BasePart", true)
        end

        -- Vicious spawn markers can be nested under particle folders; checking only
        -- direct children misses the marker on some client builds.
        local seen = {}
        for _, obj in ipairs(pt:GetDescendants()) do
            local name = string.lower(obj.Name)
            if (obj.Name == "Vicious" or string.find(name, "vicious", 1, true)) and not seen[obj] then
                seen[obj] = true
                local part = findPart(obj)
                if part and part.Parent and Util.IsFiniteVec(part.Position) then
                    return part, false
                end
            end
        end
        for _, obj in ipairs(pt:GetChildren()) do
            local name = string.lower(obj.Name)
            if (obj.Name == "Vicious" or string.find(name, "vicious", 1, true)) and not seen[obj] then
                local part = findPart(obj)
                if part and part.Parent and Util.IsFiniteVec(part.Position) then
                    return part, false
                end
            end
        end
        return nil, false
    end

    function Combat.FindWindy()
        local _, r = Combat.FindMob("Windy"); if r then return r end
        local nb = Util.Folder("NPCBees")
        if nb then
            for _, b in ipairs(nb:GetChildren()) do
                if string.find(string.lower(b.Name), "windy", 1, true) then
                    local r2 = Combat.MobRoot(b)
                    if r2 then return r2 end
                end
            end
        end
        return nil
    end

    function Combat.FieldMobAllowed(low)
        if Config.MobLadybug and string.find(low, "ladybug", 1, true) then return "Ladybug" end
        if Config.MobRhino and string.find(low, "rhino", 1, true) then return "Rhino Beetle" end
        if Config.MobMantis and string.find(low, "mantis", 1, true) then return "Mantis" end
        if Config.MobScorpion and string.find(low, "scorpion", 1, true) then return "Scorpion" end
        if Config.MobSpider and string.find(low, "spider", 1, true) then return "Spider" end
        if Config.MobWerewolf and string.find(low, "werewolf", 1, true) then return "Werewolf" end
        return nil
    end

    function Combat.FindFieldMob(hrpPos, specificMob)
        local best, bestMod, bestSq, bn = nil, nil, math.huge, nil
        local lowSpec = specificMob and string.lower(specificMob) or nil
        for _, folder in ipairs(Combat.MobFolders()) do
            for _, m in ipairs(folder:GetChildren()) do
                local mLow = string.lower(m.Name)
                local name = nil
                if lowSpec then
                    if string.find(mLow, lowSpec, 1, true) or (lowSpec == "rhino beetle" and string.find(mLow, "rhino", 1, true)) then
                        name = specificMob
                    end
                else
                    name = Combat.FieldMobAllowed(mLow)
                end
                if name then
                    local r = Combat.MobRoot(m)
                    if r and Combat.CanAccessMob(name, r.Position) then
                        local d = r.Position - hrpPos; local dSq = d.X * d.X + d.Y * d.Y + d.Z * d.Z
                        if dSq < bestSq then bestSq = dSq; best = r; bestMod = m; bn = name end
                    end
                end
            end
        end
        return bn, best, bestMod
    end

    function Combat.FindAnyNear(hrpPos, rad)
        local best, bestName, bestSq = nil, nil, rad * rad
        for _, folder in ipairs(Combat.MobFolders()) do
            for _, m in ipairs(folder:GetChildren()) do
                local r = Combat.MobRoot(m)
                if r then
                    local d = r.Position - hrpPos; local dSq = d.X * d.X + d.Y * d.Y + d.Z * d.Z
                    if dSq < bestSq then bestSq = dSq; best = r; bestName = m.Name end
                end
            end
        end
        return best, bestName
    end

    function Combat.CollectFieldHazards(field)
        local out = {}
        if not field or not field.Parent then return out end
        local pt = Util.Folder("Particles")
        if not pt then return out end
        for _, o in ipairs(pt:GetChildren()) do
            local n = o.Name
            if n == "WarningDisk" or n == "WarningDisc" or string.find(string.lower(n), "coconut", 1, true) then
                local p = o:IsA("BasePart") and o or o:FindFirstChildWhichIsA("BasePart")
                if p and p:IsA("BasePart") and p.Parent and Util.IsFiniteVec(p.Position) and Farm.InField(p.Position, field, 10) then
                    local rad = math.max(p.Size.X * 0.5 + 7, 15)
                    table.insert(out, { Pos = p.Position, Rad = rad })
                end
            end
        end
        return out
    end

    function Combat.DodgeFieldHazards(field, mobPos, hoverY, baseRadius, hrpPos)
        local hazards = Combat.CollectFieldHazards(field)
        local refDir = Util.SafeFlatUnit((hrpPos or field.Position) - mobPos)
        if refDir.Magnitude < 0.1 then
            refDir = Util.SafeFlatUnit(field.Position - mobPos)
        end
        if refDir.Magnitude < 0.1 then refDir = Vector3.new(1, 0, 0) end

        local bestPos, bestScore = nil, -math.huge
        local curPos = hrpPos or mobPos

        -- Sample 12 angles around the boss at baseRadius and baseRadius + 8, clamped inside field so bees stay aggroed
        for _, rad in ipairs({ baseRadius, baseRadius + 8 }) do
            for k = 0, 11 do
                local ang = (k / 12) * math.pi * 2
                local ca, sa = math.cos(ang), math.sin(ang)
                local dir = Vector3.new(refDir.X * ca - refDir.Z * sa, 0, refDir.X * sa + refDir.Z * ca)
                local cand = Farm.Clamp(Vector3.new(mobPos.X + dir.X * rad, hoverY, mobPos.Z + dir.Z * rad), field, 5, hoverY)
                local dMob = Util.FlatDist(cand, mobPos)
                if dMob >= 11 then
                    local minHazClear = 100
                    for _, h in ipairs(hazards) do
                        local clr = Util.FlatDist(cand, h.Pos) - h.Rad
                        if clr < minHazClear then minHazClear = clr end
                    end
                    local score = 0
                    if minHazClear < 0 then
                        score -= 10000 - minHazClear * 120
                    else
                        score += math.min(minHazClear, 24) * 18
                    end
                    -- Prefer ideal bee-range distance from boss (baseRadius) and minimal unnecessary jitter from current player pos
                    score -= math.abs(dMob - baseRadius) * 4.5
                    score -= Util.FlatDist(cand, curPos) * 0.65
                    if score > bestScore then bestScore = score; bestPos = cand end
                end
            end
        end
        return bestPos or Farm.Clamp(Vector3.new(mobPos.X + refDir.X * baseRadius, hoverY, mobPos.Z + refDir.Z * baseRadius), field, 5, hoverY)
    end

    function Combat.TunnelBearFrontPos(mobRoot, rawPos, hrpPos)
        local fwd = Vector3.zero
        if mobRoot and mobRoot:IsA("BasePart") then
            local vel = mobRoot.AssemblyLinearVelocity
            local flatVel = Vector3.new(vel.X, 0, vel.Z)
            if flatVel.Magnitude > 1.5 then
                fwd = flatVel.Unit
            else
                fwd = Util.SafeFlatUnit(mobRoot.CFrame.LookVector)
            end
        end
        if fwd.Magnitude < 0.1 and hrpPos then
            fwd = Util.SafeFlatUnit(hrpPos - rawPos)
        end
        if fwd.Magnitude < 0.1 then fwd = Vector3.new(0, 0, 1) end

        -- Check tunnel wall ahead so we never clip outside the tunnel (which could despawn/reset Tunnel Bear)
        local char = LP.Character
        local prm = RayH.GetParams(char)
        local probeOrigin = Vector3.new(rawPos.X, rawPos.Y + 5.5, rawPos.Z)
        local wallHit = workspace:Raycast(probeOrigin, fwd * 26, prm)

        local frontDist = 22
        local hoverY = rawPos.Y + 6.5
        if wallHit and wallHit.Distance < 16 then
            -- Bear is near the tunnel end wall: keep safe vertical clearance inside tunnel
            frontDist = math.max(wallHit.Distance - 3.5, 5)
            hoverY = rawPos.Y + 12.5
        elseif wallHit and wallHit.Distance < 25 then
            frontDist = math.max(wallHit.Distance - 3.5, 16)
        end

        local target = Vector3.new(rawPos.X + fwd.X * frontDist, hoverY, rawPos.Z + fwd.Z * frontDist)

        -- Anti-passthrough safety: if player is behind/beside Tunnel Bear, arc OVER its head first instead of flying through it
        if hrpPos then
            local toPlr = Vector3.new(hrpPos.X - rawPos.X, 0, hrpPos.Z - rawPos.Z)
            local flatD = toPlr.Magnitude
            local aheadDot = (flatD > 0.1) and toPlr.Unit:Dot(fwd) or 0
            if aheadDot < 0.25 and flatD < 32 then
                return Vector3.new(target.X, rawPos.Y + 14.5, target.Z)
            end
            if flatD < 15 and math.abs(hrpPos.Y - rawPos.Y) < 11 then
                return Vector3.new(rawPos.X + fwd.X * (frontDist + 4), rawPos.Y + 9.5, rawPos.Z + fwd.Z * (frontDist + 4))
            end
        end

        return target
    end

    function Combat.FieldMobHover(rawPos, mobRoot, hrpPos)
        local forward = Vector3.zero
        if mobRoot and mobRoot.Parent then
            local velocity = mobRoot.AssemblyLinearVelocity
            local flatVelocity = Vector3.new(velocity.X, 0, velocity.Z)
            if flatVelocity.Magnitude >= 2 then forward = flatVelocity.Unit end
        end

        local toPlayer = hrpPos and Vector3.new(hrpPos.X - rawPos.X, 0, hrpPos.Z - rawPos.Z) or Vector3.zero
        if forward.Magnitude < 0.05 then
            -- When the mob is stationary, approach from its side rather than
            -- hovering low directly over/behind its current position.
            if toPlayer.Magnitude > 0.05 then
                local towardPlayer = toPlayer.Unit
                forward = Vector3.new(-towardPlayer.Z, 0, towardPlayer.X)
            else
                forward = Vector3.new(1, 0, 0)
            end
        end

        local side = Vector3.new(-forward.Z, 0, forward.X)
        local sideSign = (toPlayer.Magnitude > 0.05 and toPlayer:Dot(side) < 0) and -1 or 1
        local offset = forward * 9 + side * (sideSign * 6)
        return rawPos + offset + Vector3.new(0, 19, 0)
    end

    function Combat.ViciousHover(rawPos, mobRoot, hrpPos)
        local velocity = Vector3.zero
        if mobRoot and mobRoot.Parent then
            pcall(function() velocity = mobRoot.AssemblyLinearVelocity end)
        end
        velocity = Vector3.new(velocity.X, 0, velocity.Z)
        if velocity.Magnitude > 32 then velocity = velocity.Unit * 32 end
        local predicted = rawPos + velocity * 0.22
        local toPlayer = hrpPos and Vector3.new(hrpPos.X - predicted.X, 0, hrpPos.Z - predicted.Z) or Vector3.zero
        if toPlayer.Magnitude < 0.05 then toPlayer = Vector3.new(1, 0, 0) end
        local radial = toPlayer.Unit
        local side = Vector3.new(-radial.Z, 0, radial.X)

        local fieldName = Farm.FieldAtPos(rawPos)
        local field = fieldName and Farm.FieldPart(fieldName) or nil
        local hoverY = field and (Farm.FieldGroundY(field) + 24) or (predicted.Y + 22)
        local sign = 1
        if field then
            if State._viciousHoverField ~= field.Name then
                State._viciousHoverField = field.Name
                State._viciousHoverSide = (toPlayer.Z >= 0) and 1 or -1
            end
            sign = State._viciousHoverSide or 1
        end
        local desired = predicted + radial * 19 + side * (sign * 7) + Vector3.new(0, 24, 0)
        desired = Vector3.new(desired.X, hoverY, desired.Z)
        if field then
            desired = Farm.Clamp(desired, field, 5, hoverY)
            -- Move to the clearest point around the bee if an obvious warning circle exists.
            desired = Combat.DodgeFieldHazards(field, predicted, hoverY, 20, hrpPos or desired)
        end
        return desired
    end

    function Combat.SafeHover(name, rawPos, mobRoot, hrpPos)
        if name == "Coconut Crab" then
            local cf = Farm.FieldPart("Coconut Field")
            if cf then
                local hoverY = Farm.FieldGroundY(cf) + 26
                return Combat.DodgeFieldHazards(cf, rawPos, hoverY, 18, hrpPos)
            end
            return rawPos + Vector3.new(16, 26, 0)
        elseif name == "Stump Snail" then
            local sf = Farm.FieldPart("Stump Field")
            if sf then return Farm.Clamp(rawPos, sf, 4, Farm.FieldGroundY(sf) + 10) end
            return rawPos + Vector3.new(0, 10, 0)
        elseif name == "Tunnel Bear" then
            return Combat.TunnelBearFrontPos(mobRoot, rawPos, hrpPos)
        elseif name == "King Beetle" then
            return Combat.FieldMobHover(rawPos, mobRoot, hrpPos)
        elseif name == "Mondo Chick" then
            local mf = Farm.FieldPart("Mountain Top Field")
            if mf then
                local gy = Farm.FieldGroundY(mf)
                local isBless = (Config.MondoMode == "Blessing Only")
                local hoverY = isBless and (gy + 28) or math.clamp(math.max(gy + 25, rawPos.Y + 17), gy + 25, gy + 32)
                return Combat.DodgeFieldHazards(mf, rawPos, hoverY, isBless and 22 or 16, hrpPos)
            end
            return rawPos + Vector3.new(16, 26, 0)
        elseif name == "Werewolf" or name == "Ladybug" or name == "Rhino Beetle"
            or name == "Mantis" or name == "Scorpion" or name == "Spider" then
            return Combat.FieldMobHover(rawPos, mobRoot, hrpPos)
        end
        return Combat.FieldMobHover(rawPos, mobRoot, hrpPos)
    end

    Combat.MobMinBees = {
        ["Coconut Crab"]   = 35,
        ["Mondo Chick"]    = 25,
        ["Werewolf"]       = 15,
        ["Scorpion"]       = 15,
        ["Tunnel Bear"]    = 10,
        ["Stump Snail"]    = 10,
        ["Mantis"]         = 10,
        ["Commando Chick"] = 5,
        ["Spider"]         = 5,
        ["King Beetle"]    = 0,
        ["Ladybug"]        = 0,
        ["Rhino Beetle"]   = 0,
    }

    function Combat.CanAccessMob(name, pos)
        local bees = tonumber(State.HiveBeeCount) or 0
        if bees > 0 then
            local req = Combat.MobMinBees[name]
            if req and req > 0 and bees < req then return false end
            if pos and typeof(pos) == "Vector3" then
                local fName = Farm.FieldAtPos(pos)
                if fName and not Farm.IsFieldUnlocked(fName) then return false end
            end
        end
        return true
    end

    function Combat.IsBossTier(name)
        return name == "Vicious Bee" or name == "Windy Bee" or name == "Mondo Chick"
            or name == "Tunnel Bear" or name == "Coconut Crab" or name == "King Beetle" or name == "Commando Chick"
    end

    function Combat.IsTargetEnabled(name, questMob)
        if not name then return false end
        local resVicious = (Config.AutoResFarm and Config.ResAutoMobs and ResFarm and ResFarm.WantsVicious and ResFarm.WantsVicious()) == true
        if name == "Vicious Bee" then return Config.AutoVicious or questMob == "Vicious Bee" or resVicious end
        if name == "Windy Bee" then return Config.AutoWindy or questMob == "Windy Bee" end
        if name == "Mondo Chick" then return Config.AutoMondo or questMob == "Mondo Chick" end
        if name == "Tunnel Bear" then return Config.AutoTunnelBear or questMob == "Tunnel Bear" end
        if name == "Coconut Crab" then return Config.AutoCocoCrab or questMob == "Coconut Crab" end
        if name == "King Beetle" then return Config.AutoKingBeetle or questMob == "King Beetle" end
        if name == "Commando Chick" then return Config.AutoCommando end
        if name == "Stump Snail" then return Config.AutoStumpSnail end
        if name == "Aphid" then return Config.AutoAphid end
        if name == "Snowbear" then return Config.AutoSnowbear end
        if string.find(tostring(name), "Party ", 1, true) then return Config.AutoRoboParty end
        if questMob and name == questMob then return true end
        if Config.AutoResFarm and Config.ResAutoMobs and ResFarm and ResFarm.IsMobWanted and ResFarm.IsMobWanted(name) then return true end
        if Config.AutoFieldMobs then return Combat.FieldMobAllowed(string.lower(name)) ~= nil end
        return false
    end

    function Combat.GetTarget(hrpPos, tierFilter)
        local questsOn = Config.AutoQuests or (Config.AutoProgress and Config.ProgAutoQuests)
        local questMob = (questsOn and Config.QuestDefeatMobs) and State.QuestTargetMob or nil
        local inBoost = State.BoostActive == true

        -- Keep target lock ONLY if still alive, still enabled, and matches the requested priority tier!
        if State._combatMobModel and State._combatMobModel.Parent then
            local lockedR = Combat.MobRoot(State._combatMobModel)
            local lname = State.LastBossName or State._combatMobModel.Name
            if lockedR and Combat.IsTargetEnabled(lname, questMob) then
                local isBoss = Combat.IsBossTier(lname)
                local tierOk = (tierFilter == nil) or (tierFilter == "Boss" and isBoss) or (tierFilter == "Low" and not isBoss)
                local boostOk = (not inBoost) or (lname == "Vicious Bee" or lname == "Windy Bee" or lname == "Mondo Chick")
                if tierOk and boostOk then
                    local lockHover = (lname == "Vicious Bee") and Combat.ViciousHover(lockedR.Position, lockedR, hrpPos)
                        or Combat.SafeHover(lname, lockedR.Position, lockedR, hrpPos)
                    return lname, lockHover, lockedR.Position, State._combatMobModel
                end
            elseif not Combat.IsTargetEnabled(lname, questMob) then
                State._combatMobModel = nil; State.LastBossActive = false; State._combatMissSince = nil
            end
        end

        local resVicious = (Config.AutoResFarm and Config.ResAutoMobs and ResFarm and ResFarm.WantsVicious and ResFarm.WantsVicious()) == true
        if tierFilter ~= "Low" then
            if Config.AutoAphid then
                local mod, r = Combat.FindMob("Aphid")
                if r and Combat.CanAccessMob("Aphid", r.Position) then
                    return "Aphid", Combat.FieldMobHover(r.Position, r, hrpPos), r.Position, mod
                end
            end
            if Config.AutoSnowbear then
                local mod, r = Combat.FindMob("Snowbear")
                if r then return "Snowbear", Combat.FieldMobHover(r.Position, r, hrpPos), r.Position, mod end
            end
            if Config.AutoRoboParty then
                for _, pm in ipairs({ "Party Mega Mechsquito", "Party Cogturret", "Party Mechsquito", "Party Cogmower" }) do
                    local found = workspace:FindFirstChild(pm)
                    local r = found and Combat.MobRoot(found) or nil
                    if r then return pm, Combat.FieldMobHover(r.Position, r, hrpPos), r.Position, found end
                end
            end
            if Config.AutoVicious or questMob == "Vicious Bee" or resVicious then
                local mod, rMob = Combat.FindMob("Vicious")
                if rMob and Combat.CanAccessMob("Vicious Bee", rMob.Position) then return "Vicious Bee", Combat.ViciousHover(rMob.Position, rMob, hrpPos), rMob.Position, mod end
                local r, isSpawned = Combat.FindVicious()
                if r and Combat.CanAccessMob("Vicious Bee", r.Position) then
                    local hover = isSpawned and Combat.ViciousHover(r.Position, r, hrpPos) or (r.Position + Vector3.new(0, 23, 0))
                    return "Vicious Bee", hover, r.Position, nil
                end
            end
            if Config.AutoWindy or questMob == "Windy Bee" then
                local mod, rMob = Combat.FindMob("Windy")
                if rMob and Combat.CanAccessMob("Windy Bee", rMob.Position) then return "Windy Bee", Combat.FieldMobHover(rMob.Position, rMob, hrpPos), rMob.Position, mod end
                local r = Combat.FindWindy()
                if r and Combat.CanAccessMob("Windy Bee", r.Position) then return "Windy Bee", Combat.FieldMobHover(r.Position, r, hrpPos), r.Position, r.Parent end
            end
            if (Config.AutoMondo or questMob == "Mondo Chick") and Combat.CanAccessMob("Mondo Chick", nil) then
                local mod, r = Combat.FindMob("Mondo Chick")
                if mod and r then
                    if not State.MondoFirstSeen then State.MondoFirstSeen = os.clock() end
                    if (os.clock() - State.MondoFirstSeen) >= Config.MondoWaitSec and Combat.HpPct(mod) <= Config.MondoMaxHpPct then
                        return "Mondo Chick", Combat.SafeHover("Mondo Chick", r.Position, r, hrpPos), r.Position, mod
                    end
                else State.MondoFirstSeen = nil end
            end
            if not inBoost then
                if (Config.AutoTunnelBear or questMob == "Tunnel Bear") and Combat.CanAccessMob("Tunnel Bear", nil) then local mod, r = Combat.FindMob("Tunnel Bear"); if r then return "Tunnel Bear", Combat.SafeHover("Tunnel Bear", r.Position, r, hrpPos), r.Position, mod end end
                if (Config.AutoCocoCrab or questMob == "Coconut Crab") and Combat.CanAccessMob("Coconut Crab", nil) then local mod, r = Combat.FindMob("Coconut Crab"); if r then return "Coconut Crab", Combat.SafeHover("Coconut Crab", r.Position, r, hrpPos), r.Position, mod end end
                if (Config.AutoKingBeetle or questMob == "King Beetle") and Combat.CanAccessMob("King Beetle", nil) then local mod, r = Combat.FindMob("King Beetle"); if r then return "King Beetle", Combat.SafeHover("King Beetle", r.Position, r, hrpPos), r.Position, mod end end
                if Config.AutoCommando and Combat.CanAccessMob("Commando Chick", nil) then local mod, r = Combat.FindMob("Commando Chick"); if r then return "Commando Chick", Combat.FieldMobHover(r.Position, r, hrpPos), r.Position, mod end end
            end
        end

        if tierFilter ~= "Boss" and not inBoost then
            if questMob then
                local qn, qr, qm = Combat.FindFieldMob(hrpPos, questMob)
                if qr then return qn, Combat.SafeHover(qn, qr.Position, qr, hrpPos), qr.Position, qm end
                local fields = Data.MobSpawnFields and Data.MobSpawnFields[questMob]
                if fields and #fields > 0 then
                    local now = os.clock()
                    State._mobFieldCooldown = State._mobFieldCooldown or {}
                    for _, fName in ipairs(fields) do
                        local key = questMob .. ":" .. fName
                        if now >= (State._mobFieldCooldown[key] or 0) and Farm.IsFieldUnlocked(fName) then
                            local fPart = Farm.FieldPart(fName)
                            if fPart then
                                if Util.FlatDist(hrpPos, fPart.Position) <= 22 then
                                    State._mobFieldCooldown[key] = now + 55
                                else
                                    return "Seek " .. questMob, Vector3.new(fPart.Position.X, Farm.FieldGroundY(fPart) + 2, fPart.Position.Z), nil, nil
                                end
                            end
                        end
                    end
                end
            end

            if Config.AutoResFarm and Config.ResAutoMobs and ResFarm and ResFarm.GetWantedMobs then
                local rmList = ResFarm.GetWantedMobs()
                if rmList and #rmList > 0 then
                    for _, rmName in ipairs(rmList) do
                        local rn, rr, rm = Combat.FindFieldMob(hrpPos, rmName)
                        if rr then return rn, Combat.SafeHover(rn, rr.Position, rr, hrpPos), rr.Position, rm end
                    end
                end
            end

            if Config.AutoFieldMobs then
                local n, r, fm = Combat.FindFieldMob(hrpPos, nil)
                if r then return n, Combat.SafeHover(n, r.Position, r, hrpPos), r.Position, fm end
            end

            -- Stump Snail is an AFK hours-long boss -> lowest combat priority so it yields to Balloon Blessing, timed bosses, & Puffshrooms!
            if Config.AutoStumpSnail and Combat.CanAccessMob("Stump Snail", nil) then
                local mod, r = Combat.FindMob("Stump Snail")
                if r then return "Stump Snail", Combat.SafeHover("Stump Snail", r.Position, r, hrpPos), r.Position, mod end
            end
        end
        return nil, nil, nil, nil
    end
    local Planters = {}

    function Planters.NormalizeName(raw)
        if type(raw) ~= "string" or raw == "" then return "Planter" end
        local s = string.match(raw, "^%s*(.-)%s*$")
        local low = string.lower(string.gsub(s, "[^%w]", ""))
        local map = {
            plastic = "Plastic Planter", plasticplanter = "Plastic Planter",
            candy = "Candy Planter", candyplanter = "Candy Planter",
            redclay = "Red Clay Planter", redclayplanter = "Red Clay Planter",
            blueclay = "Blue Clay Planter", blueclayplanter = "Blue Clay Planter",
            tacky = "Tacky Planter", tackyplanter = "Tacky Planter",
            pesticide = "Pesticide Planter", pesticideplanter = "Pesticide Planter",
            heattreated = "Heat-Treated Planter", heattreatedplanter = "Heat-Treated Planter",
            hydroponic = "Hydroponic Planter", hydroponicplanter = "Hydroponic Planter",
            petal = "Petal Planter", petalplanter = "Petal Planter",
            planterofplenty = "Planter of Plenty", plenty = "Planter of Plenty",
            paper = "Paper Planter", paperplanter = "Paper Planter",
            ticket = "Ticket Planter", ticketplanter = "Ticket Planter",
            festive = "Festive Planter", festiveplanter = "Festive Planter",
        }
        if map[low] then return map[low] end
        if string.find(string.lower(s), "planter", 1, true) then return s end
        return s .. " Planter"
    end

    function Planters.ReadPos(v)
        if typeof(v) == "Vector3" then return Util.IsFiniteVec(v) and v or nil end
        if typeof(v) == "CFrame" then return Util.IsFiniteVec(v.Position) and v.Position or nil end
        if type(v) == "table" then
            local x = tonumber(v.X or v.x or v[1])
            local y = tonumber(v.Y or v.y or v[2])
            local z = tonumber(v.Z or v.z or v[3])
            if x and y and z then
                local p = Vector3.new(x, y, z)
                return Util.IsFiniteVec(p) and p or nil
            end
        end
        return nil
    end

    function Planters.ReadStatPct(v, nowTs)
        if type(v) ~= "table" then return 0 end
        for _, k in ipairs({ "GrowthPercent", "Percent", "Growth", "Progress", "Pct" }) do
            local n = tonumber(v[k])
            if n ~= nil then
                if n > 0 and n <= 1.001 and k ~= "Percent" and k ~= "Pct" then return math.clamp(n * 100, 0, 100) end
                return math.clamp(n, 0, 100)
            end
        end
        local gStart = tonumber(v.GrowthStart or v.TimePlanted or v.PlantedAt or v.StartTime)
        local gFull = tonumber(v.FullTime or v.EndTime or v.HarvestTime)
        local gDur = tonumber(v.GrowthTime or v.Duration or v.MaxGrowth)
        if gStart and gFull and gFull > gStart then
            return math.clamp(((nowTs - gStart) / (gFull - gStart)) * 100, 0, 100)
        elseif gStart and gDur and gDur > 0 then
            return math.clamp(((nowTs - gStart) / gDur) * 100, 0, 100)
        end
        return 0
    end

    function Planters.ReadStatPlanters()
        local out = {}
        local nowTs = os.time()

        local function ingestTable(tbl, depth)
            if type(tbl) ~= "table" or depth > 2 then return end
            for k, v in pairs(tbl) do
                if type(v) == "table" then
                    local rawType = v.Type or v.Planter or v.PlanterType or v.Name
                    local pos = Planters.ReadPos(v.Pos or v.Position or v.CFrame)
                    local pot = (typeof(v.PotModel) == "Instance" and v.PotModel.Parent) and v.PotModel or nil
                    local bulb = (typeof(v.BulbPart) == "Instance" and v.BulbPart.Parent) and v.BulbPart or nil
                    if not pos then
                        if bulb and bulb:IsA("BasePart") then pos = bulb.Position
                        elseif pot then
                            local pp = pot:IsA("BasePart") and pot or (pot:IsA("Model") and pot.PrimaryPart) or pot:FindFirstChildWhichIsA("BasePart", true)
                            if pp then pos = pp.Position end
                        end
                    end
                    local zone = (type(v.Zone) == "string" and v.Zone ~= "" and v.Zone)
                        or (type(v.Field) == "string" and v.Field ~= "" and v.Field)
                        or (pos and Farm.FieldAtPos(pos)) or nil
                    if rawType and (pos or zone) then
                        local actorId = v.ActorID or v.ActorId or v.ID or v.Id or (type(k) == "number" and k or nil)
                        local part = bulb or (pot and (pot:IsA("BasePart") and pot or (pot:IsA("Model") and pot.PrimaryPart) or pot:FindFirstChildWhichIsA("BasePart", true))) or nil
                        local pct = Planters.ReadStatPct(v, nowTs)
                        if bulb then pct = math.max(pct, Planters.GrowthPct(bulb)) end
                        if pot then pct = math.max(pct, Planters.GrowthPct(pot)) end
                        table.insert(out, {
                            Model = pot or bulb,
                            Bulb = bulb,
                            Part = part,
                            Pos = pos or (zone and Farm.FieldPart(zone) and Farm.FieldPart(zone).Position) or nil,
                            Name = Planters.NormalizeName(tostring(rawType)),
                            Pct = pct,
                            Field = zone or "Unknown",
                            ActorID = actorId,
                        })
                    elseif depth < 2 and not rawType then
                        ingestTable(v, depth + 1)
                    end
                end
            end
        end

        -- 1) Try LocalPlanters module (direct table / GetAll / upvalues)
        local lpMod = S.RS:FindFirstChild("LocalPlanters")
        if lpMod and lpMod:IsA("ModuleScript") then
            local okR, res = pcall(require, lpMod)
            if okR and type(res) == "table" then
                if type(res.GetAll) == "function" then
                    local okA, allP = pcall(function() return res.GetAll() end)
                    if okA and type(allP) == "table" then ingestTable(allP, 0) end
                end
                local getUp = (debug and debug.getupvalues) or getupvalues
                if type(getUp) == "function" then
                    for _, fn in pairs(res) do
                        if type(fn) == "function" then
                            local okU, ups = pcall(getUp, fn)
                            if okU and type(ups) == "table" then
                                for _, u in pairs(ups) do
                                    if type(u) == "table" then ingestTable(u, 0) end
                                end
                            end
                        end
                    end
                end
                ingestTable(res, 0)
            end
        end

        -- 2) Try ClientStatCache / RetrievePlayerStats
        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(false)) or State.CachedStats
        if type(st) == "table" then
            for _, key in ipairs({ "Planters", "ActivePlanters", "PlanterData" }) do
                if type(st[key]) == "table" then ingestTable(st[key], 0) end
            end
        end

        return out
    end

    function Planters.GrowthPct(obj)
        if not obj or not obj.Parent then return 0 end
        for _, d in ipairs(obj:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text ~= "" then
                local pct = tonumber(string.match(d.Text, "([%d%.]+)%%"))
                if pct then return math.clamp(pct, 0, 100) end
                local lowT = string.lower(d.Text)
                if string.find(lowT, "ready", 1, true) or string.find(lowT, "full", 1, true) then return 100 end
            end
        end
        for _, k in ipairs({ "Growth", "Progress", "Percent", "GrowthPercent" }) do
            local v = obj:GetAttribute(k)
            if type(v) == "number" then
                return (v > 0 and v <= 1 and k ~= "Percent" and k ~= "GrowthPercent") and (v * 100) or math.clamp(v, 0, 100)
            end
            local nv = obj:FindFirstChild(k, true)
            if nv and nv:IsA("NumberValue") then
                return (nv.Value > 0 and nv.Value <= 1 and k ~= "Percent" and k ~= "GrowthPercent") and (nv.Value * 100) or math.clamp(nv.Value, 0, 100)
            elseif nv and nv:IsA("IntValue") then
                return math.clamp(nv.Value, 0, 100)
            end
        end
        return 0
    end

    function Planters.GuessNameFromObj(obj)
        if not obj then return "Planter" end
        local low = string.lower(obj.Name)
        if not string.find(low, "bulb", 1, true) and low ~= "planter" then
            return Planters.NormalizeName(obj.Name)
        end
        for _, d in ipairs(obj:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text ~= "" then
                for _, pType in ipairs(Data.PlanterTypes) do
                    local sh = string.lower(string.gsub(pType, "%s*Planter$", ""))
                    if sh ~= "" and string.find(string.lower(d.Text), sh, 1, true) then return pType end
                end
            end
        end
        for _, attrVal in pairs(obj:GetAttributes()) do
            if type(attrVal) == "string" and attrVal ~= "" then
                for _, pType in ipairs(Data.PlanterTypes) do
                    local sh = string.lower(string.gsub(pType, "%s*Planter$", ""))
                    if sh ~= "" and string.find(string.lower(attrVal), sh, 1, true) then return pType end
                end
            end
        end
        return Planters.NormalizeName(obj.Name)
    end

    function Planters.IsMine(obj, fieldName, statEntries)
        if not obj or not obj.Parent then return false end
        local myName = string.lower(LP.Name)
        local myDisp = string.lower(LP.DisplayName or LP.Name)
        local myId = tostring(LP.UserId)

        local part = obj:IsA("BasePart") and obj or (obj:IsA("Model") and obj.PrimaryPart) or obj:FindFirstChildWhichIsA("BasePart", true)
        if part and statEntries and #statEntries > 0 then
            for _, se in ipairs(statEntries) do
                if se.Model == obj or se.Bulb == obj or (se.Pos and Util.FlatDist(part.Position, se.Pos) <= 14) then
                    return true
                end
            end
        end

        local o = obj:FindFirstChild("Owner") or obj:FindFirstChild("Player")
        if o then
            if o:IsA("ObjectValue") then return o.Value == LP end
            if o:IsA("StringValue") then
                local ov = string.lower(o.Value)
                return ov == myName or ov == myDisp
            end
            if o:IsA("IntValue") or o:IsA("NumberValue") then return o.Value == LP.UserId end
        end

        for _, attrVal in pairs(obj:GetAttributes()) do
            if type(attrVal) == "string" then
                local la = string.lower(attrVal)
                if la == myName or la == myDisp or string.find(la, myName, 1, true) then return true end
            elseif type(attrVal) == "number" and attrVal == LP.UserId then
                return true
            end
        end

        if string.find(string.lower(obj.Name), myName, 1, true) or string.find(obj.Name, myId, 1, true) then return true end
        for _, d in ipairs(obj:GetDescendants()) do
            if d:IsA("ObjectValue") and d.Value == LP then return true end
            if d:IsA("StringValue") and (string.find(string.lower(d.Value), myName, 1, true) or string.find(string.lower(d.Value), myDisp, 1, true)) then return true end
            if d:IsA("TextLabel") and d.Text ~= "" then
                local lt = string.lower(d.Text)
                if string.find(lt, myName, 1, true) or string.find(lt, myDisp, 1, true) or string.find(lt, "your ", 1, true) then return true end
            end
        end

        local tr = fieldName and State.PlantedTracker[fieldName] or nil
        if tr then
            if tr.ModelRef and tr.ModelRef == obj then return true end
            if type(tr.Planter) == "string" then
                local short = string.lower(string.gsub(tr.Planter, "%s*Planter$", ""))
                if short ~= "" and string.find(string.lower(obj.Name), short, 1, true) then
                    tr.ModelRef = obj; return true
                end
            end
        end

        -- On a solo / private VIP server, any planter on a field belongs to LP
        if #S.Players:GetPlayers() <= 1 and fieldName and fieldName ~= "Unknown" then
            return true
        end
        return false
    end

    function Planters.GetActive()
        local list = {}
        local statList = Planters.ReadStatPlanters()

        local function findMatch(pos, fieldName)
            for _, item in ipairs(list) do
                if pos and item.Pos and Util.FlatDist(pos, item.Pos) <= 12 then return item end
                if fieldName and fieldName ~= "Unknown" and item.Field == fieldName then return item end
            end
            return nil
        end

        for _, se in ipairs(statList) do
            local ex = findMatch(se.Pos, se.Field)
            if ex then
                if se.Pct > ex.Pct then ex.Pct = se.Pct end
                if not ex.ActorID and se.ActorID then ex.ActorID = se.ActorID end
                if not ex.Model and se.Model then ex.Model = se.Model end
                if not ex.Bulb and se.Bulb then ex.Bulb = se.Bulb end
                if not ex.Part and se.Part then ex.Part = se.Part end
                if not ex.Pos and se.Pos then ex.Pos = se.Pos end
            else
                table.insert(list, se)
            end
        end

        for _, fObj in ipairs({ Util.Folder("Planters"), workspace:FindFirstChild("PlanterModels") }) do
            if fObj then
                for _, p in ipairs(fObj:GetChildren()) do
                    if p and p.Parent then
                        local part = p:IsA("BasePart") and p or (p:IsA("Model") and p.PrimaryPart) or p:FindFirstChildWhichIsA("BasePart", true)
                        if part and Util.IsFiniteVec(part.Position) then
                            local fName = Farm.FieldAtPos(part.Position) or "Unknown"
                            local isBulb = string.find(string.lower(p.Name), "bulb", 1, true) ~= nil
                            local ex = findMatch(part.Position, fName)
                            if ex then
                                if isBulb then ex.Bulb = p else ex.Model = p end
                                if not ex.Part then ex.Part = part end
                                if not ex.Pos then ex.Pos = part.Position end
                                local gPct = Planters.GrowthPct(p)
                                if gPct > ex.Pct then ex.Pct = gPct end
                                if ex.Name == "Planter" or ex.Name == "PlanterBulb Planter" then
                                    local gn = Planters.GuessNameFromObj(p)
                                    if not string.find(string.lower(gn), "bulb", 1, true) then ex.Name = gn end
                                end
                            elseif Planters.IsMine(p, fName, statList) then
                                local tr = State.PlantedTracker[fName]
                                local pName = Planters.GuessNameFromObj(p)
                                if string.find(string.lower(pName), "bulb", 1, true) and tr and tr.Planter then
                                    pName = Planters.NormalizeName(tr.Planter)
                                end
                                table.insert(list, {
                                    Model = isBulb and nil or p,
                                    Bulb = isBulb and p or nil,
                                    Part = part,
                                    Pos = part.Position,
                                    Name = pName,
                                    Pct = Planters.GrowthPct(p),
                                    Field = fName,
                                    ActorID = nil,
                                })
                            end
                        end
                    end
                end
            end
        end
        return list
    end

    function Planters.CountMineOnField(fieldName)
        local cnt = 0
        for _, a in ipairs(Planters.GetActive()) do
            if a.Field == fieldName then cnt += 1 end
        end
        return cnt
    end

    function Planters.FireBtn(btn)
        if not btn or not btn.Parent then return false end
        if Quests and Quests.FireGuiBtn then return Quests.FireGuiBtn(btn) end
        if firesignal then pcall(firesignal, btn.MouseButton1Click); pcall(firesignal, btn.Activated); return true end
        return false
    end

    function Planters.ConfirmHarvestDialog()
        local pg = LP:FindFirstChild("PlayerGui")
        local sg = pg and pg:FindFirstChild("ScreenGui")
        if not sg then return false end
        for _, d in ipairs(sg:GetDescendants()) do
            if d:IsA("TextButton") and d.Visible then
                local t = string.lower(d.Text or "")
                if t == "yes" or string.find(t, "harvest", 1, true) then
                    local par = d.Parent
                    if par then
                        for _, lbl in ipairs(par:GetDescendants()) do
                            if lbl:IsA("TextLabel") and string.find(string.lower(lbl.Text or ""), "planter", 1, true) then
                                Planters.FireBtn(d); return true
                            end
                        end
                    end
                end
            end
        end
        return false
    end

    function Planters.ClickActivateHarvest()
        local pg = LP:FindFirstChild("PlayerGui")
        local sg = pg and pg:FindFirstChild("ScreenGui")
        local actBtn = sg and sg:FindFirstChild("ActivateButton")
        if actBtn and actBtn:IsA("GuiObject") and actBtn.Visible then
            local tb = actBtn:FindFirstChild("TextBox") or actBtn:FindFirstChildWhichIsA("TextLabel", true)
            local txt = (tb and (tb:IsA("TextLabel") or tb:IsA("TextBox"))) and string.lower(tb.Text or "") or ""
            if string.find(txt, "harvest", 1, true) or string.find(txt, "planter", 1, true) then
                Planters.FireBtn(actBtn)
                return true
            end
        end
        return false
    end

    function Planters.UseFromInventory(planterName)
        local pg = LP:FindFirstChild("PlayerGui")
        local sg = pg and pg:FindFirstChild("ScreenGui")
        if not sg then return false end
        local menus = sg:FindFirstChild("Menus")
        local ch = menus and menus:FindFirstChild("Children")
        local eggsMenu = ch and ch:FindFirstChild("Eggs")
        local wasOpen = eggsMenu and eggsMenu:IsA("GuiObject") and eggsMenu.Visible
        local invToggle = nil
        for _, d in ipairs(sg:GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible then
                local n = string.lower(d.Name)
                if n == "eggs" or n == "inventory" or n == "items" or string.find(n, "eggbutton", 1, true) then invToggle = d; break end
            end
        end
        if invToggle and not wasOpen then Planters.FireBtn(invToggle); task.wait(0.35) end
        local lowName, clicked, root = string.lower(planterName), false, eggsMenu or menus or sg
        for _, d in ipairs(root:GetDescendants()) do
            if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible and string.find(string.lower(d.Text or ""), lowName, 1, true) then
                local btn = d:IsA("GuiButton") and d or d:FindFirstAncestorWhichIsA("GuiButton")
                if not btn and d.Parent then btn = d.Parent:FindFirstChildWhichIsA("TextButton") or d.Parent:FindFirstChildWhichIsA("ImageButton") end
                if btn then Planters.FireBtn(btn); clicked = true; task.wait(0.25); break end
            end
        end
        if clicked then
            for _, d in ipairs(sg:GetDescendants()) do
                if d:IsA("TextButton") and d.Visible then
                    local t = string.lower(d.Text or "")
                    if t == "use" or t == "plant" or t == "yes" or string.find(t, "plant", 1, true) then Planters.FireBtn(d); task.wait(0.2); break end
                end
            end
        end
        if invToggle and not wasOpen and invToggle.Parent then task.wait(0.15); Planters.FireBtn(invToggle) end
        return clicked
    end

    function Planters.GetSlots()
        if Config.PlanterNectarPreset ~= "Custom" then return Data.NectarPresets[Config.PlanterNectarPreset] or Data.NectarPresets["Blue (4 Nectars)"] end
        local slots = {}
        for idx = 1, 3 do
            if Config["Planter" .. idx .. "Enabled"] then
                local fs = {}
                for fi = 1, 4 do local fn = Config["Planter" .. idx .. "Field" .. fi]; if fn and fn ~= "None" and fn ~= "" then table.insert(fs, fn) end end
                if #fs > 0 then table.insert(slots, { SlotIndex = idx, Planter = Config["PlanterSlot" .. idx], Fallback = "Plastic Planter", Fields = fs }) end
            end
        end
        return slots
    end

    function Planters.UpdateSummary(active)
        local maxP = math.clamp(Config.MaxActivePlanters, 1, 3)
        State.PlanterActiveCount = #active
        State.PlanterStatusText = string.format("Active %d/%d (%s)", #active, maxP, Config.PlanterNectarPreset)
        if #active == 0 then State.PlanterListText = "No active planters"; return end
        local lines = {}
        for i, a in ipairs(active) do table.insert(lines, string.format("%d. %s | %s | %.0f%%", i, a.Name, a.Field, a.Pct)) end
        State.PlanterListText = table.concat(lines, "\n")
    end

    function Planters.IsStillPresent(entry)
        -- Check live workspace instances FIRST (never trust stale State.CachedStats!)
        if entry.Model and entry.Model.Parent then return true end
        if entry.Bulb and entry.Bulb.Parent then return true end
        if entry.Pos then
            for _, fObj in ipairs({ Util.Folder("Planters"), workspace:FindFirstChild("PlanterModels") }) do
                if fObj then
                    for _, p in ipairs(fObj:GetChildren()) do
                        if p and p.Parent then
                            local part = p:IsA("BasePart") and p or (p:IsA("Model") and p.PrimaryPart) or p:FindFirstChildWhichIsA("BasePart", true)
                            if part and Util.IsFiniteVec(part.Position) and Util.FlatDist(part.Position, entry.Pos) <= 10 then
                                return true
                            end
                        end
                    end
                end
            end
        end
        -- Check live LocalPlanters module if available (without stale CachedStats)
        local lpMod = S.RS:FindFirstChild("LocalPlanters")
        if lpMod and lpMod:IsA("ModuleScript") then
            local okR, res = pcall(require, lpMod)
            if okR and type(res) == "table" and type(res.GetAll) == "function" then
                local okA, allP = pcall(function() return res.GetAll() end)
                if okA and type(allP) == "table" then
                    for k, v in pairs(allP) do
                        if type(v) == "table" then
                            local aid = v.ActorID or v.ActorId or v.ID or v.Id or (type(k) == "number" and k or nil)
                            if entry.ActorID and aid == entry.ActorID then return true end
                            local vp = Planters.ReadPos(v.Pos or v.Position or v.CFrame)
                            if vp and entry.Pos and Util.FlatDist(vp, entry.Pos) <= 10 then return true end
                        end
                    end
                end
            end
        end
        return false
    end

    function Planters.WaitUntilGone(entry, maxWait)
        local t0 = os.clock()
        while not State.Unloaded and not State.FreeFlying and (os.clock() - t0) < (maxWait or 1.6) do
            if not Planters.IsStillPresent(entry) then return true end
            task.wait(0.12)
        end
        return not Planters.IsStillPresent(entry)
    end

    function Planters.HarvestOne(entry)
        local pos = (entry.Part and entry.Part.Parent and entry.Part.Position) or entry.Pos
        if not pos then return false end
        State.PlanterStatusText = "Harvesting (" .. entry.Field .. ")"
        if UI and UI.SetStatus then UI.SetStatus("Harvest Planter", entry.Field) end
        if not Nav.MoveWait(Vector3.new(pos.X, pos.Y + 2.5, pos.Z), 30, 5.5) then return false end
        Nav.Stop()
        task.wait(0.35)

        -- Snapshot existing collectible parts near planter so we can detect fresh planter loot burst immediately
        local preToks = {}
        local colF = Util.Folder("Collectibles")
        if colF then
            for _, o in ipairs(colF:GetChildren()) do
                if o:IsA("BasePart") and Util.FlatDist(o.Position, pos) <= 60 then preToks[o] = true end
            end
        end
        local function hasNewBurstTokens()
            local cf = Util.Folder("Collectibles")
            if not cf then return false end
            local newCnt = 0
            for _, o in ipairs(cf:GetChildren()) do
                if o and o.Parent and o:IsA("BasePart") and o.Transparency < 0.7 and (not preToks[o]) and Util.FlatDist(o.Position, pos) <= 68 then
                    newCnt += 1
                    if newCnt >= 2 then return true end
                end
            end
            return false
        end

        local harvR = Util.Remote("PlanterHarvest")
        if harvR then
            if entry.ActorID ~= nil then
                Util.Call(harvR, entry.ActorID)
                Planters.WaitUntilGone(entry, 1.3)
            end
            if Planters.IsStillPresent(entry) and entry.Model and entry.Model.Parent then
                Util.Call(harvR, entry.Model); Util.Call(harvR, entry.Model.Name)
                Planters.WaitUntilGone(entry, 1.0)
            end
        end
        if Planters.IsStillPresent(entry) and not hasNewBurstTokens() then
            for _, obj in ipairs({ entry.Model, entry.Bulb }) do
                if obj and obj.Parent then
                    local pr = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                    if pr and fireproximityprompt then pcall(fireproximityprompt, pr) end
                    local cd = obj:FindFirstChildWhichIsA("ClickDetector", true)
                    if cd and fireclickdetector then pcall(fireclickdetector, cd, 0) end
                end
            end
            if not Planters.ClickActivateHarvest() and Quests and Quests.PressKeyE then
                Quests.PressKeyE()
            end
            task.wait(0.35)
            Planters.ConfirmHarvestDialog()
            Planters.WaitUntilGone(entry, 1.8)
        end

        local harvested = (not Planters.IsStillPresent(entry)) or hasNewBurstTokens()
        if not harvested then
            State.PlanterStatusText = "Harvest failed: " .. entry.Field
            return false
        end

        State.PlantedTracker[entry.Field] = nil
        State.LastStatsFetch = 0 -- invalidate stale stats cache after harvest

        if Config.PlanterLootTokens then
            -- Wait briefly for the planter explosion burst to spawn nectar & loot tokens
            local waitStart = os.clock()
            while not State.Unloaded and not State.FreeFlying and (os.clock() - waitStart) < 1.2 and not hasNewBurstTokens() do
                task.wait(0.08)
            end

            local t0, emptySince, seenAny = os.clock(), nil, false
            while not State.Unloaded and not State.FreeFlying and (os.clock() - t0) < 22 do
                local _, _, hrp = Nav.Char()
                if not hrp then break end
                local now = os.clock()
                local foundTok = select(1, Farm.FlyCollectLoot(pos, 80, hrp, "Planter Loot", entry.Field, emptySince and (now - emptySince) or 0))
                if foundTok then
                    seenAny = true
                    emptySince = nil
                    task.wait(0.03)
                else
                    if not emptySince then emptySince = now end
                    local grace = seenAny and 3.0 or 4.5
                    if (now - emptySince) >= grace then break end
                    task.wait(0.04)
                end
            end
            Nav.Stop()
        end

        Planters.RecordWaxHarvest(entry.Name, entry.Field)
        State.PlanterHarvestCount = (State.PlanterHarvestCount or 0) + 1
        Util.PushProgLog("Planter harvested: " .. entry.Field)
        return true
    end

    Planters.OwnedFallbackOrder = {
        "Planter of Plenty", "Petal Planter", "Hydroponic Planter", "Heat-Treated Planter",
        "Pesticide Planter", "Tacky Planter", "Blue Clay Planter", "Red Clay Planter",
        "Candy Planter", "Plastic Planter", "Festive Planter", "Ticket Planter", "Paper Planter",
    }

    function Planters.GetOwnedCount(planterName)
        if type(planterName) ~= "string" or planterName == "" then return 0 end
        local canon = Planters.NormalizeName(planterName)
        if Prog and Prog.GetMatCount then
            local c = Prog.GetMatCount(canon)
            if c ~= nil then
                if c > 0 then return c end
                local noSp = string.gsub(canon, "[%s%-]", "")
                local c2 = Prog.GetMatCount(noSp)
                if c2 ~= nil and c2 > 0 then return c2 end
                return 0
            end
        end
        local st = State.CachedStats
        if type(st) ~= "table" then return nil end
        local normT = string.lower(string.gsub(canon, "[^%w]", ""))
        for _, bKey in ipairs({ "Eggs", "Inventory", "Items", "OwnedPlanters" }) do
            local b = st[bKey]
            if type(b) == "table" then
                for k, v in pairs(b) do
                    if type(k) == "string" and string.lower(string.gsub(k, "[^%w]", "")) == normT then
                        if v == true then return 1 end
                        local n = tonumber(v)
                        if n then return math.max(math.floor(n), 0) end
                    end
                end
            end
        end
        return State.HasMatData and 0 or nil
    end

    function Planters.IsAlreadyActive(planterName, active)
        if type(planterName) ~= "string" or planterName == "" then return false end
        local want = string.lower(string.gsub(Planters.NormalizeName(planterName), "%s*Planter$", ""))
        for _, item in ipairs(active or {}) do
            local act = string.lower(tostring(item.Name or ""))
            if want ~= "" and string.find(act, want, 1, true) then return true end
        end
        return false
    end

    function Planters.ResolveOwnedPlanter(preferred, fallback, active)
        if (not State.HasMatData) and Prog and Prog.RefreshStats then
            pcall(Prog.RefreshStats, false)
        end
        if not State.HasMatData then
            return nil, "waiting inventory stats"
        end
        local now = os.clock()
        State._planterFailUntil = State._planterFailUntil or {}
        local tried, order = {}, {}
        local function addCand(p)
            if type(p) == "string" and p ~= "" then
                local norm = Planters.NormalizeName(p)
                if not tried[norm] then tried[norm] = true; table.insert(order, norm) end
            end
        end
        addCand(preferred)
        addCand(fallback)
        for _, p in ipairs(Planters.OwnedFallbackOrder) do addCand(p) end

        for _, pName in ipairs(order) do
            if now >= (State._planterFailUntil[pName] or 0) and not Planters.IsAlreadyActive(pName, active) then
                local cnt = Planters.GetOwnedCount(pName)
                if cnt ~= nil and cnt > 0 then
                    return pName, nil
                end
            end
        end
        return nil, "no owned unplanted planters"
    end

    function Planters.PlantOne(name, fb, fieldName)
        local field = Farm.FieldPart(fieldName)
        if not field or not Farm.IsFieldUnlocked(fieldName) then
            State.PlanterStatusText = "Plant skipped: field locked"
            return false
        end
        local liveActive = Planters.GetActive()
        local maxActive = math.clamp(Config.MaxActivePlanters, 1, 3)
        if #liveActive >= maxActive then
            State.PlanterStatusText = "Plant skipped: active limit reached"
            return false
        end
        if Planters.CountMineOnField(fieldName) > 0 then
            State.PlanterStatusText = "Plant skipped: field already occupied"
            return false
        end

        local ownedPlanter, ownErr = Planters.ResolveOwnedPlanter(name, fb, liveActive)
        if not ownedPlanter then
            State.PlanterStatusText = "Skip plant (" .. tostring(ownErr or "not owned") .. ")"
            return false
        end
        local candidates = { ownedPlanter }

        State.PlanterStatusText = "Planting " .. candidates[1] .. " @ " .. fieldName
        if UI and UI.SetStatus then UI.SetStatus("Plant Planter", fieldName) end
        if not Nav.MoveWait(Vector3.new(field.Position.X, Farm.FieldGroundY(field), field.Position.Z), 30, 6) then
            State.PlanterStatusText = "Plant failed: travel"; return false
        end
        Nav.Stop()
        local _, hum, hrp = Nav.Char()
        if hrp and hum then
            hrp.AssemblyLinearVelocity = Vector3.zero
            local tWait = os.clock()
            while not State.Unloaded and not State.FreeFlying and hum.FloorMaterial == Enum.Material.Air and (os.clock() - tWait) < 1.2 do task.wait(0.08) end
        end
        task.wait(0.35)

        local folder = Util.Folder("Planters")
        local existing = {}
        if folder then for _, ch in ipairs(folder:GetChildren()) do existing[ch] = true end end
        local function findNewModel()
            if folder then
                for _, ch in ipairs(folder:GetChildren()) do
                    if not existing[ch] then
                        local part = ch:IsA("BasePart") and ch or (ch:IsA("Model") and ch.PrimaryPart) or ch:FindFirstChildWhichIsA("BasePart", true)
                        if part and Farm.FieldAtPos(part.Position) == fieldName then return ch end
                    end
                end
            end
            if Planters.CountMineOnField(fieldName) > 0 then return true end
            return nil
        end

        local actR = Util.Remote("PlayerActives")
        for _, pName in ipairs(candidates) do
            for attempt = 1, 2 do
                if State.Unloaded or State.FreeFlying then return false end
                if attempt == 1 and actR then Util.Call(actR, { Name = pName }); task.wait(0.75) end
                local created = findNewModel()
                if created then
                    State.PlantedTracker[fieldName] = { Planter = pName, Time = os.clock(), ModelRef = (typeof(created) == "Instance") and created or nil }
                    Util.PushProgLog("Planted: " .. pName .. " -> " .. fieldName); return true
                end
                Planters.UseFromInventory(pName); task.wait(0.75)
                created = findNewModel()
                if created then
                    State.PlantedTracker[fieldName] = { Planter = pName, Time = os.clock(), ModelRef = (typeof(created) == "Instance") and created or nil }
                    Util.PushProgLog("Planted (Inv): " .. pName .. " -> " .. fieldName); return true
                end
            end
            State._planterFailUntil[pName] = os.clock() + 300
        end
        State.PlanterStatusText = "Plant failed: " .. tostring(name); return false
    end

    local WAX_TIMER_FILE = "AERO_WaxTimers.json"

    Planters.NectarFields = {
        Comforting   = { "Pine Tree Forest", "Bamboo Field", "Dandelion Field" },
        Motivating   = { "Rose Field", "Spider Field", "Stump Field", "Mushroom Field" },
        Satisfying   = { "Pumpkin Patch", "Pineapple Patch", "Sunflower Field" },
        Refreshing   = { "Coconut Field", "Strawberry Field", "Blue Flower Field" },
        Invigorating = { "Pepper Patch", "Mountain Top Field", "Cactus Field", "Clover Field" },
    }
    Planters.NectarPreferredPlanters = {
        Comforting   = { "Hydroponic Planter", "Petal Planter", "Blue Clay Planter", "Tacky Planter", "Plastic Planter" },
        Motivating   = { "Heat-Treated Planter", "Pesticide Planter", "Candy Planter", "Tacky Planter", "Plastic Planter" },
        Satisfying   = { "Petal Planter", "Pesticide Planter", "Red Clay Planter", "Tacky Planter", "Plastic Planter" },
        Refreshing   = { "Hydroponic Planter", "Blue Clay Planter", "Tacky Planter", "Plastic Planter" },
        Invigorating = { "Heat-Treated Planter", "Red Clay Planter", "Pesticide Planter", "Plastic Planter" },
    }
    Planters.SwirledWaxPairs = {
        { Planter = "Plastic Planter",      Field = "Coconut Field",     Cooldown = 2628000 },
        { Planter = "Candy Planter",        Field = "Cactus Field",      Cooldown = 3110400 },
        { Planter = "Red Clay Planter",     Field = "Sunflower Field",   Cooldown = 2628000 },
        { Planter = "Blue Clay Planter",    Field = "Spider Field",      Cooldown = 2628000 },
        { Planter = "Tacky Planter",        Field = "Pumpkin Patch",     Cooldown = 2628000 },
        { Planter = "Pesticide Planter",    Field = "Strawberry Field",  Cooldown = 3110400 },
        { Planter = "Heat-Treated Planter", Field = "Blue Flower Field", Cooldown = 3110400 },
        { Planter = "Hydroponic Planter",   Field = "Mushroom Field",    Cooldown = 3110400 },
        { Planter = "Petal Planter",        Field = "Strawberry Field",  Cooldown = 2628000 },
    }
    Planters.CausticWaxPairs = {
        { Planter = "Plastic Planter",      Field = "Rose Field",         Cooldown = 2628000 },
        { Planter = "Candy Planter",        Field = "Mountain Top Field", Cooldown = 3110400 },
        { Planter = "Red Clay Planter",     Field = "Clover Field",       Cooldown = 2628000 },
        { Planter = "Blue Clay Planter",    Field = "Clover Field",       Cooldown = 2628000 },
        { Planter = "Tacky Planter",        Field = "Bamboo Field",       Cooldown = 2628000 },
        { Planter = "Heat-Treated Planter", Field = "Coconut Field",      Cooldown = 3110400 },
        { Planter = "Hydroponic Planter",   Field = "Coconut Field",      Cooldown = 3110400 },
        { Planter = "Petal Planter",        Field = "Dandelion Field",    Cooldown = 2628000 },
    }

    function Planters.LoadWaxTimers()
        local rf, isf = (getgenv and getgenv().readfile) or readfile, (getgenv and getgenv().isfile) or isfile
        if type(rf) ~= "function" then return end
        if type(isf) == "function" and not isf(WAX_TIMER_FILE) then return end
        local ok, raw = pcall(rf, WAX_TIMER_FILE)
        if not ok or type(raw) ~= "string" or raw == "" then return end
        local dok, dec = pcall(function() return S.Http:JSONDecode(raw) end)
        if dok and type(dec) == "table" then
            State.WaxTimers = {
                swirled = type(dec.swirled) == "table" and dec.swirled or {},
                caustic = type(dec.caustic) == "table" and dec.caustic or {},
            }
        end
    end

    function Planters.SaveWaxTimers()
        local wf = (getgenv and getgenv().writefile) or writefile
        if type(wf) ~= "function" then return end
        local ok, enc = pcall(function() return S.Http:JSONEncode(State.WaxTimers) end)
        if ok then pcall(wf, WAX_TIMER_FILE, enc) end
    end

    function Planters.RecordWaxHarvest(planterName, fieldName)
        if not planterName or not fieldName then return end
        local norm = Planters.NormalizeName(planterName)
        local nowTs, changed = os.time(), false
        for _, pair in ipairs(Planters.SwirledWaxPairs) do
            if pair.Planter == norm and pair.Field == fieldName then
                State.WaxTimers.swirled[norm] = nowTs; changed = true
            end
        end
        for _, pair in ipairs(Planters.CausticWaxPairs) do
            if pair.Planter == norm and pair.Field == fieldName then
                State.WaxTimers.caustic[norm] = nowTs; changed = true
            end
        end
        if changed then Planters.SaveWaxTimers() end
    end

    function Planters.FindWaxPair(active, usedF)
        if not Config.PlanterAutoWax then return nil, nil end
        local nowTs = os.time()
        for _, group in ipairs({ { key = "caustic", list = Planters.CausticWaxPairs }, { key = "swirled", list = Planters.SwirledWaxPairs } }) do
            local tMap = State.WaxTimers[group.key] or {}
            for _, pair in ipairs(group.list) do
                local lastAt = tonumber(tMap[pair.Planter]) or 0
                if (nowTs - lastAt) >= pair.Cooldown and (not usedF[pair.Field])
                    and Farm.IsFieldUnlocked(pair.Field) and Farm.FieldPart(pair.Field)
                    and Planters.CountMineOnField(pair.Field) == 0
                    and not Planters.IsAlreadyActive(pair.Planter, active) then
                    local cnt = Planters.GetOwnedCount(pair.Planter)
                    if cnt and cnt > 0 then
                        return { SlotIndex = 1, Planter = pair.Planter, Fallback = pair.Planter, Fields = { pair.Field } }, pair.Field
                    end
                end
            end
        end
        return nil, nil
    end

    function Planters.FindNectarPriorityTarget(active, usedF)
        local nMap = (Webhook and Webhook.ScanNectarMap and select(1, Webhook.ScanNectarMap(false))) or {}
        local order = { "Comforting", "Motivating", "Satisfying", "Refreshing", "Invigorating" }
        table.sort(order, function(a, b) return (nMap[a] or 0) < (nMap[b] or 0) end)
        for _, nName in ipairs(order) do
            local pList = Planters.NectarPreferredPlanters[nName] or {}
            local fList = Planters.NectarFields[nName] or {}
            local chosenP = nil
            for _, pCand in ipairs(pList) do
                local resolved = select(1, Planters.ResolveOwnedPlanter(pCand, "Plastic Planter", active))
                if resolved then chosenP = resolved; break end
            end
            if chosenP then
                for _, fName in ipairs(fList) do
                    if (not usedF[fName]) and Farm.IsFieldUnlocked(fName) and Farm.FieldPart(fName) and Planters.CountMineOnField(fName) == 0 then
                        return { SlotIndex = 1, Planter = chosenP, Fallback = "Plastic Planter", Fields = fList }, fName
                    end
                end
            end
        end
        return nil, nil
    end

    function Planters.FindPlantTarget(active)
        active = active or Planters.GetActive()
        local maxP = math.clamp(Config.MaxActivePlanters, 1, 3)
        if #active >= maxP then return nil, nil, "active planter limit reached" end

        local usedF = {}
        for _, item in ipairs(active) do
            if item.Field then usedF[item.Field] = true end
        end

        local waxSlot, waxField = Planters.FindWaxPair(active, usedF)
        if waxSlot and waxField then return waxSlot, waxField, nil end

        if Config.PlanterNectarPreset == "Nectar Priority" then
            local npSlot, npField = Planters.FindNectarPriorityTarget(active, usedF)
            if npSlot and npField then return npSlot, npField, nil end
        end

        local slots = Planters.GetSlots()
        local lastErr = "no free configured planter field"
        for idx, slot in ipairs(slots) do
            -- Verify BEFORE choosing a field that we actually own the requested (or fallback) planter!
            local chosenPlanter, err = Planters.ResolveOwnedPlanter(slot.Planter, slot.Fallback, active)
            if not chosenPlanter then
                lastErr = err or "no owned planters"
            elseif type(slot.Fields) == "table" and #slot.Fields > 0 then
                local sid = slot.SlotIndex or idx
                for _ = 1, #slot.Fields do
                    State.PlanterSlotCursor[sid] = ((State.PlanterSlotCursor[sid] or 0) % #slot.Fields) + 1
                    local fieldName = slot.Fields[State.PlanterSlotCursor[sid]]
                    if fieldName and not usedF[fieldName] and Farm.IsFieldUnlocked(fieldName)
                        and Farm.FieldPart(fieldName) and Planters.CountMineOnField(fieldName) == 0 then
                        return { SlotIndex = sid, Planter = chosenPlanter, Fallback = slot.Fallback, Fields = slot.Fields }, fieldName, nil
                    end
                end
            end
        end
        return nil, nil, lastErr
    end

    function Planters.Step(forceHarvest)
        local en = Config.AutoPlanters or (Config.AutoProgress and Config.ProgAutoPlanters)
        if not en and not forceHarvest then return end
        if State.IsConverting or State.LastBossActive or State.BossLootActive or State.LastPuffActive or State.PuffLootActive or State.LastFireflyActive or State.FireflyLootActive or State.BoostActive or State.DispatchLock or State.FreeFlying then return end
        local now = os.clock()
        if not forceHarvest and (now - State.LastPlanterCheck) < 18 then return end
        State.LastPlanterCheck = now

        local active = Planters.GetActive()
        Planters.UpdateSummary(active)

        local harvestedAny = false
        for _, item in ipairs(active) do
            if State.Unloaded or State.FreeFlying then break end
            if forceHarvest or item.Pct >= Config.PlanterHarvestPct then
                Util.WithDispatchLock(function() Nav.Stop(); Planters.HarvestOne(item) end)
                harvestedAny = true
                if not forceHarvest then break end
            end
        end
        if harvestedAny then
            Planters.UpdateSummary(Planters.GetActive())
            if UI and UI.RefreshActiveTabUI then UI.RefreshActiveTabUI() end
            return
        end

        if not forceHarvest then
            local slot, fieldName, reason = Planters.FindPlantTarget(active)
            if slot and fieldName then
                State.PlanterStatusText = "Ready: " .. tostring(slot.Planter) .. " -> " .. fieldName
                Util.WithDispatchLock(function()
                    Nav.Stop()
                    Planters.PlantOne(slot.Planter, slot.Fallback, fieldName)
                end)
            elseif reason and #active < math.clamp(Config.MaxActivePlanters, 1, 3) then
                State.PlanterStatusText = string.format("Active %d/%d (%s)", #active, math.clamp(Config.MaxActivePlanters, 1, 3), reason)
            end
        end
        Planters.UpdateSummary(Planters.GetActive())
    end
    local Amulets = {}

    Amulets.TierRankMap = {
        bronze = 1, silver = 2, gold = 3, diamond = 4, supreme = 5,
    }

    function Amulets.GetTierInfo(name)
        if name == "Auto (Best)" or name == "Auto" or not name then
            return Amulets.BestTierForGifted(State.GiftedTypes or 0) or Data.StarTiers[1]
        end
        for _, t in ipairs(Data.StarTiers) do if t.Name == name then return t end end
        return Data.StarTiers[5]
    end

    function Amulets.BestTierForGifted(g)
        local b = nil
        for _, t in ipairs(Data.StarTiers) do if (g or 0) >= t.Gifted then b = t end end
        return b
    end

    function Amulets.MatchesPassive(txt)
        local low = string.lower(txt or "")
        if Config.TargetStarPassive == "Any" then return true end
        if Config.TargetStarPassive == "Pop Star" then return string.find(low, "pop star", 1, true) ~= nil end
        if Config.TargetStarPassive == "Pop + Shower" then return string.find(low, "pop star", 1, true) ~= nil and string.find(low, "star shower", 1, true) ~= nil end
        if Config.TargetStarPassive == "Pop + Guiding" then return string.find(low, "pop star", 1, true) ~= nil and string.find(low, "guiding star", 1, true) ~= nil end
        return false
    end

    local function hasGenericPollen(low)
        for line in string.gmatch(low, "[^\n]+") do
            if string.find(line, "pollen", 1, true)
                and not string.find(line, "blue pollen", 1, true)
                and not string.find(line, "red pollen", 1, true)
                and not string.find(line, "white pollen", 1, true)
                and not string.find(line, "honey per pollen", 1, true)
                and not string.find(line, "pollen from", 1, true) then
                return true
            end
        end
        return false
    end

    function Amulets.ParseCapacity(txt)
        if type(txt) ~= "string" or txt == "" then return 0 end
        local low = string.lower(txt)
        for line in string.gmatch(low, "[^\n]+") do
            if string.find(line, "capacity", 1, true) then
                local numS, suf = string.match(line, "%+?([%d%,%.]+)%s*([kmb]?)")
                if numS then
                    local n = tonumber((string.gsub(numS, ",", "")))
                    if n then
                        if suf == "k" then n *= 1e3 elseif suf == "m" then n *= 1e6 elseif suf == "b" then n *= 1e9 end
                        return math.floor(n + 0.5)
                    end
                end
            end
        end
        return 0
    end

    function Amulets.ParseTierRank(txt)
        if type(txt) ~= "string" or txt == "" then return 0, nil end
        local low = string.lower(txt)
        for _, name in ipairs({ "Supreme", "Diamond", "Gold", "Silver", "Bronze" }) do
            if string.find(low, string.lower(name), 1, true) then
                return Amulets.TierRankMap[string.lower(name)] or 0, name
            end
        end
        return 0, nil
    end

    function Amulets.DetectKind(lowText)
        if type(lowText) ~= "string" then return State.LastAmuletKind or "Star" end
        if string.find(lowText, "moon amulet", 1, true) then return "Moon" end
        if string.find(lowText, "star amulet", 1, true) then return "Star" end
        if string.find(lowText, "king beetle", 1, true) then return "King Beetle" end
        if string.find(lowText, "shell amulet", 1, true) then return "Shell" end
        if string.find(lowText, "ant amulet", 1, true) then return "Ant" end
        if string.find(lowText, "stick bug", 1, true) then return "Stick Bug" end
        if string.find(lowText, "cog amulet", 1, true) then return "Cog" end
        return State.LastAmuletKind or "Star"
    end

    function Amulets.ScoreNew(txt, kind, tier)
        local low, sc, hits = string.lower(txt or ""), 0, {}
        local isRed = (Config.HiveFarmStyle == "Red")
        local function add(p, pts, tag)
            if string.find(low, p, 1, true) then sc += pts; table.insert(hits, tag) end
        end

        if kind == "Moon" then
            local cap = Amulets.ParseCapacity(txt)
            add("bond from treats", 2, "Bond"); add("honey per pollen", 2, "HPP"); add("instant conversion", 1.5, "IC")
            add(isRed and "red pollen" or "blue pollen", 1.5, isRed and "Red" or "Blue")
            add("white pollen", 1.0, "White")
            if hasGenericPollen(low) then sc += 1; table.insert(hits, "Pollen") end
            local capMaxed = (cap == 0) or (cap >= 250000)
            local tagStr = (cap > 0 and (Util.FmtNum(cap) .. " ") or "") .. table.concat(hits, "+")
            return sc, (capMaxed and sc >= Config.MoonMinScore), tagStr, cap
        elseif kind == "Star" then
            add(isRed and "red pollen" or "blue pollen", 2, isRed and "Red" or "Blue")
            add("convert rate", isRed and 1.2 or 2.0, "Conv")
            add("bee ability rate", 2, "BAR")
            add("critical chance", 1.5, "Crit")
            add("instant conversion", isRed and 2.0 or 1.2, "IC")
            if hasGenericPollen(low) then sc += 1; table.insert(hits, "Pollen") end
            if tier == "Supreme" then
                local p = Amulets.MatchesPassive(low)
                return sc, (p and sc >= Config.StarMinScore), (p and "Passive+" or "NoPassive:") .. table.concat(hits, "+"), 0
            end
            return sc, (sc >= math.max(Config.StarMinScore - 1, 1)), table.concat(hits, "+"), 0
        elseif kind == "King Beetle" then
            add("convert rate", 2.0, "Conv")
            add("bamboo", isRed and 0.5 or 2.0, "Bam")
            add("blue flower", isRed and 0.5 or 1.8, "BlueFl")
            add("strawberry", isRed and 2.0 or 0.5, "Straw")
            add("mushroom", isRed and 1.8 or 0.5, "Mush")
            add("bee attack", 1.5, "Atk")
            add("clover", 0.8, "Clov")
            return sc, (sc >= 3), table.concat(hits, "+"), 0
        elseif kind == "Shell" then
            add("convert amount", 2.0, "Conv")
            add("goo", 2.0, "Goo")
            add("stump", 1.5, "Stump")
            add("pineapple", 1.2, "Pine")
            add("white pollen", 1.2, "White")
            add("pollen from bees", 1.0, "BeePol")
            return sc, (sc >= 3), table.concat(hits, "+"), 0
        elseif kind == "Ant" then
            add("critical chance", 2.0, "CritC")
            add("critical power", 2.0, "CritP")
            add("pollen", 1.5, "Pollen")
            add(isRed and "red pollen" or "blue pollen", 2.0, isRed and "Red" or "Blue")
            add("convert rate", 1.5, "Conv")
            add("player movespeed", 1.0, "Spd")
            return sc, (sc >= 4), table.concat(hits, "+"), 0
        elseif kind == "Stick Bug" then
            add("convert rate", 2.0, "Conv")
            add("bee attack", 1.5, "Atk")
            add(isRed and "red pollen" or "blue pollen", 2.0, isRed and "Red" or "Blue")
            add("bomb pollen", 1.5, "Bomb")
            add("pine tree", isRed and 0.5 or 1.8, "PineT")
            add("pepper", isRed and 1.8 or 0.5, "Pepp")
            return sc, (sc >= 3.5), table.concat(hits, "+"), 0
        elseif kind == "Cog" then
            add(isRed and "red pollen" or "blue pollen", 2.0, isRed and "Red" or "Blue")
            add("bee ability rate", 2.0, "BAR")
            add("critical", 1.5, "Crit")
            add("instant", 1.5, "IC")
            add("convert", 1.5, "Conv")
            return sc, (sc >= 3.5), table.concat(hits, "+"), 0
        else
            add("convert", 1.5, "Conv"); add("pollen", 1.5, "Pollen"); add("critical", 1.5, "Crit")
            return sc, (sc >= 2), table.concat(hits, "+"), 0
        end
    end

    local function isGuiVisible(obj)
        local cur = obj
        while cur do
            if cur:IsA("ScreenGui") then return cur.Enabled end
            if cur:IsA("GuiObject") and not cur.Visible then return false end
            cur = cur.Parent
        end
        return false
    end

    local function getBtnText(btn)
        if btn:IsA("TextButton") and btn.Text ~= "" then return btn.Text end
        local lbl = btn:FindFirstChildWhichIsA("TextLabel", true)
        return (lbl and lbl.Text) or ""
    end

    local function commonAncestor(a, b, stopAt)
        local chain = {}
        local cur = a
        while cur and cur ~= stopAt do chain[cur] = true; cur = cur.Parent end
        cur = b
        while cur and cur ~= stopAt do
            if chain[cur] then return cur end
            cur = cur.Parent
        end
        return stopAt
    end

    function Amulets.Click(btn)
        if not btn or not btn.Parent then return false end
        if Quests and Quests.FireGuiBtn then return Quests.FireGuiBtn(btn) end
        local ok = false
        if firesignal then
            if pcall(firesignal, btn.MouseButton1Click) then ok = true end
            if pcall(firesignal, btn.Activated) then ok = true end
        end
        return ok
    end

    function Amulets.HandlePrompt(forceHandle)
        local autoPromptAllowed = forceHandle or Config.AutoAmulets or (Config.AutoProgress and Config.ProgAutoAmulets) or Config.AutoKingBeetle or Config.AutoStumpSnail
        if not autoPromptAllowed then return false end
        local now = os.clock()
        if not forceHandle and (now - State.LastAmuletPrompt) < 1.0 then return false end
        local pg = LP:FindFirstChild("PlayerGui"); if not pg then return false end

        for _, gui in ipairs(pg:GetChildren()) do
            if gui:IsA("ScreenGui") and gui.Enabled and gui ~= ScreenGui then
                local keepB, repB, claimB = nil, nil, nil
                for _, d in ipairs(gui:GetDescendants()) do
                    if (d:IsA("TextButton") or d:IsA("ImageButton")) and isGuiVisible(d) then
                        local t = string.lower(getBtnText(d))
                        if string.find(t, "keep old", 1, true) or t == "keep" then keepB = d
                        elseif string.find(t, "replace", 1, true) or string.find(t, "keep new", 1, true) then repB = d
                        elseif t == "accept" or t == "claim" or t == "ok" then claimB = d end
                    end
                end
                if (keepB or claimB) and not repB then
                    local b = keepB or claimB
                    local nearAmulet = false
                    local par = b.Parent and b.Parent.Parent or gui
                    for _, lbl in ipairs(par:GetDescendants()) do
                        if lbl:IsA("TextLabel") and isGuiVisible(lbl) and string.find(string.lower(lbl.Text or ""), "amulet", 1, true) then
                            nearAmulet = true; break
                        end
                    end
                    if nearAmulet then
                        State.LastAmuletPrompt = now
                        Amulets.Click(b)
                        task.wait(0.2)
                        if b.Parent and isGuiVisible(b) then Util.Call(Util.Remote("AcceptAmulet")) end
                        State.AmuletStatusText = "Claimed First Amulet"
                        return true
                    end
                end
                if keepB and repB then
                    State.LastAmuletPrompt = now
                    local promptRoot = commonAncestor(keepB, repB, gui)
                    local splitX = math.abs(repB.AbsolutePosition.X - keepB.AbsolutePosition.X) > 40
                        and ((keepB.AbsolutePosition.X + keepB.AbsoluteSize.X * 0.5 + repB.AbsolutePosition.X + repB.AbsoluteSize.X * 0.5) * 0.5) or nil
                    local isRight = repB.AbsolutePosition.X > keepB.AbsolutePosition.X
                    local oldP, newP, allP = {}, {}, {}
                    for _, d in ipairs(promptRoot:GetDescendants()) do
                        if d:IsA("TextLabel") and isGuiVisible(d) and d.Text ~= "" then
                            table.insert(allP, d.Text)
                            if splitX then
                                local lx = d.AbsolutePosition.X + d.AbsoluteSize.X * 0.5
                                if (isRight and lx >= splitX) or ((not isRight) and lx <= splitX) then
                                    table.insert(newP, d.Text)
                                else
                                    table.insert(oldP, d.Text)
                                end
                            end
                        end
                    end
                    local allT = table.concat(allP, "\n")
                    local oldT = (#oldP > 0) and table.concat(oldP, "\n") or ""
                    local newT = (#newP > 0) and table.concat(newP, "\n") or allT
                    local lowAll = string.lower(allT)
                    local kind = Amulets.DetectKind(lowAll)
                    local newRank, newTier = Amulets.ParseTierRank(newT)
                    local oldRank = select(1, Amulets.ParseTierRank(oldT))
                    local tier = newTier or ((kind == "Star") and State.LastAmuletTier or kind)

                    local locked = (kind == "Moon" and Config.MoonAmuletLocked)
                        or (kind == "Star" and Config.StarAmuletLocked and (newRank > 0 and newRank or Amulets.GetTierInfo(tier).Rank) <= (Config.StarLockedTierRank or 0))
                    if locked then
                        State.AmuletStatusText = kind .. " LOCKED (Kept)"
                        Amulets.Click(keepB)
                        task.wait(0.2)
                        if keepB.Parent and isGuiVisible(keepB) then Util.Call(Util.Remote("RejectAmulet")) end
                        return true
                    end

                    local sc, ok, tags, newCap = Amulets.ScoreNew(newT, kind, tier)
                    local oldSc = (oldT ~= "") and select(1, Amulets.ScoreNew(oldT, kind, tier)) or 0
                    local oldCap = (kind == "Moon" and oldT ~= "") and Amulets.ParseCapacity(oldT) or 0
                    if kind == "Moon" and newCap and newCap > (State.MoonAmuletCap or 0) then
                        State.MoonAmuletCap = newCap
                    end

                    State.LastAmuletScoreText = string.format("%s (%s): %.1f vs %.1f [%s]", kind, tostring(tier), sc, oldSc, tags)

                    local replace = false
                    local shouldLock = false
                    if Config.AmuletKeepPolicy == "Always Replace" then
                        replace = true
                    elseif Config.AmuletKeepPolicy == "Keep Old" then
                        replace = false
                    elseif kind == "Moon" then
                        if newCap > 0 and newCap < 250000 then
                            replace = (newCap >= oldCap)
                            shouldLock = false
                        elseif oldCap > 0 and newCap > oldCap then
                            replace = true
                            shouldLock = ok
                        else
                            replace = ok or (oldT ~= "" and sc > oldSc)
                            shouldLock = ok
                        end
                    elseif kind == "Star" then
                        if newRank > oldRank and oldRank > 0 then
                            replace = true
                            local bestT = Amulets.BestTierForGifted(State.GiftedTypes or 0)
                            shouldLock = ok and (tier == "Supreme" or newRank >= (bestT and bestT.Rank or 1))
                        else
                            replace = ok or (tier ~= "Supreme" and oldT ~= "" and sc > oldSc)
                            shouldLock = ok
                        end
                    else
                        if newRank > oldRank then
                            replace = true
                        elseif newRank < oldRank then
                            replace = false
                        else
                            replace = (oldT == "") and ok or (sc >= oldSc)
                        end
                    end

                    if replace then
                        Amulets.Click(repB)
                        task.wait(0.2)
                        if repB.Parent and isGuiVisible(repB) then Util.Call(Util.Remote("AcceptAmulet")) end
                        if Config.AmuletKeepPolicy == "Keep & Lock" and shouldLock then
                            if kind == "Moon" then
                                Config.MoonAmuletLocked = true
                                Util.SyncUI(); State.AmuletStatusText = "Moon LOCKED (" .. tags .. ")"
                                Util.PushProgLog("Amulet LOCKED: Moon")
                            elseif kind == "Star" then
                                Config.StarAmuletLocked = true
                                Config.StarLockedTierRank = (newRank > 0) and newRank or Amulets.GetTierInfo(tier).Rank
                                Util.SyncUI(); State.AmuletStatusText = "Star LOCKED (" .. tags .. ")"
                                Util.PushProgLog("Amulet LOCKED: Star " .. tostring(tier))
                            else
                                State.AmuletStatusText = "Upgraded " .. kind
                                Util.PushProgLog("Amulet Replaced: " .. kind)
                            end
                        else
                            State.AmuletStatusText = "Replaced " .. kind .. " (" .. string.format("%.1f", sc) .. ")"
                            Util.PushProgLog("Amulet Replaced: " .. kind .. " (" .. tostring(tier) .. ")")
                        end
                    else
                        Amulets.Click(keepB)
                        task.wait(0.2)
                        if keepB.Parent and isGuiVisible(keepB) then Util.Call(Util.Remote("RejectAmulet")) end
                        State.AmuletStatusText = "Kept Old " .. kind .. " (" .. string.format("%.1f", sc) .. ")"
                    end
                    return true
                end
            end
        end
        return false
    end

    function Amulets.RollGenerator(toyName, kind, tierName, fallbackPos)
        local toyR = Util.Remote("ToyEvent")
        if not toyR then return false end
        State.LastAmuletKind = kind; State.LastAmuletTier = tierName or Config.StarAmuletTier
        local toysFolder = Util.Folder("Toys")
        local toyObj = toysFolder and toysFolder:FindFirstChild(toyName)
        local pos = fallbackPos
        if toyObj then
            local pt = toyObj:FindFirstChild("Platform") or toyObj:FindFirstChildWhichIsA("BasePart", true)
            if pt and pt:IsA("BasePart") and Util.IsFiniteVec(pt.Position) then pos = pt.Position + Vector3.new(0, 4, 0) end
        end
        if pos then
            if UI and UI.SetStatus then UI.SetStatus("Amulet", tierName or kind) end
            local arrived = Nav.MoveWait(pos, 25, 6)
            if not arrived or State.Unloaded or State.FreeFlying then
                State.AmuletStatusText = "Travel failed: " .. (tierName or kind)
                return false
            end
            task.wait(0.45)
        end
        if State.Unloaded or State.FreeFlying then return false end
        State.AmuletStatusText = "Rolling " .. (tierName or kind)
        State.LastAmuletPrompt = 0
        Util.Call(toyR, toyName)
        local t0, handled = os.clock(), false
        while not State.Unloaded and not State.FreeFlying and (os.clock() - t0) < 4.0 do
            if Amulets.HandlePrompt(true) then handled = true; break end
            task.wait(0.22)
        end
        if not handled then State.LastAmuletFailTime = os.clock() end
        return handled
    end

    function Amulets.Step()
        Amulets.HandlePrompt(false)
        if not Config.AutoAmulets then return end
        local now = os.clock()
        if (now - State.LastAmuletCheck) < 20 or (now - State.LastAmuletFailTime) < 60
            or State.IsConverting or State.LastBossActive or State.BossLootActive or State.LastPuffActive or State.PuffLootActive or State.LastFireflyActive or State.FireflyLootActive or State.BoostActive or State.DispatchLock or State.FreeFlying then return end
        State.LastAmuletCheck = now
        if not State.CachedStats and Prog and Prog.RefreshStats then Prog.RefreshStats(true) end
        local honey = Refs.Honey and Refs.Honey.Value or 0
        local bees = tonumber(State.HiveBeeCount) or 0
        local statuses = {}

        if Config.AutoStarAmulet then
            local info = Amulets.GetTierInfo(Config.StarAmuletTier)
            if not State.CachedStats then
                table.insert(statuses, "Waiting stats...")
            elseif (State.GiftedTypes or 0) < info.Gifted then
                table.insert(statuses, string.format("Need %d Gifted (%d)", info.Gifted, State.GiftedTypes or 0))
            elseif Config.StarAmuletLocked and (Config.StarLockedTierRank or 0) >= info.Rank then
                table.insert(statuses, "Star LOCKED (" .. info.Name .. ")")
            elseif honey >= info.Cost then
                Util.WithDispatchLock(function() Nav.Stop(); Amulets.RollGenerator(info.Toy, "Star", info.Name, info.Pos) end)
                return
            else
                table.insert(statuses, string.format("Need %s (%s)", Util.FmtNum(info.Cost), info.Name))
            end
        end

        if Config.AutoMoonAmulet then
            if Config.MoonAmuletLocked then
                table.insert(statuses, "Moon LOCKED")
            elseif not State.CachedStats then
                table.insert(statuses, "Waiting stats...")
            elseif bees > 0 and bees < 15 then
                table.insert(statuses, string.format("Moon: need 15 bees (%d)", bees))
            elseif State.MoonCharms < 100 then
                table.insert(statuses, string.format("Need 100 Moons (%d)", State.MoonCharms))
            else
                Util.WithDispatchLock(function() Nav.Stop(); Amulets.RollGenerator("Moon Amulet Generator", "Moon", "Moon", Data.MapCoords.MoonGen) end)
                return
            end
        end
        if #statuses > 0 then State.AmuletStatusText = table.concat(statuses, " | ") end
    end

    Webhook = {}
    local DAILY_LOG_FILE = "AERO_DailyHoney.json"

    -- Можно заменить эмодзи на кастомные Discord ID формата "<:Satisfying:1234567890>"
    Webhook.Emojis = {
        Nectars = {
            Satisfying   = "🩷", Comforting = "🩵", Motivating = "💜", Refreshing = "💚", Invigorating = "❤️",
        },
        NectarsCustom = {
            Comforting   = "<:Comforting:1281650571295719465>",
            Motivating   = "<:Motivating:1281650572386107473>",
            Satisfying   = "<:Satisfying:1281650573606781039>",
            Refreshing   = "<:Refreshing:1281650568460242985>",
            Invigorating = "<:Invigorating:1281650569735442462>",
        },
        Fields = {
            ["Sunflower Field"] = "🌻", ["Dandelion Field"] = "🌼", ["Mushroom Field"] = "🍄",
            ["Blue Flower Field"] = "🔵", ["Clover Field"] = "🍀", ["Strawberry Field"] = "🍓",
            ["Spider Field"] = "🕷️", ["Bamboo Field"] = "🎋", ["Pineapple Patch"] = "🍍",
            ["Stump Field"] = "🪵", ["Cactus Field"] = "🌵", ["Pumpkin Patch"] = "🎃",
            ["Pine Tree Forest"] = "🌲", ["Rose Field"] = "🌹", ["Mountain Top Field"] = "⛰️",
            ["Pepper Patch"] = "🌶️", ["Coconut Field"] = "🥥",
        },
        FieldsCustom = {
            ["Bamboo Field"]       = "<:Bamboo:1291117918691528704>",
            ["Blue Flower Field"]  = "<:BlueFlower:1291117953722486835>",
            ["Cactus Field"]       = "<:Cactus:1291117876631175221>",
            ["Clover Field"]       = "<:Clover:1291117828887285902>",
            ["Coconut Field"]      = "<:Coconut:1291117831596806296>",
            ["Dandelion Field"]    = "<:Dandelion:1291117956574478336>",
            ["Mountain Top Field"] = "<:MountainTop:1291117830389108768>",
            ["Mushroom Field"]     = "<:Mushroom:1291117955387494400>",
            ["Pepper Patch"]       = "<:PepperPatch:1291117871178715318>",
            ["Pine Tree Forest"]   = "<:PineTreeForest:1291117872419962981>",
            ["Pineapple Patch"]    = "<:Pineapple:1291117915721957437>",
            ["Pumpkin Patch"]      = "<:PumpkinPatch:1291117875117031467>",
            ["Rose Field"]         = "<:Rose:1291117873724522546>",
            ["Spider Field"]       = "<:Spider:1291117919920722083>",
            ["Strawberry Field"]   = "<:Strawberry:1291117952434966580>",
            ["Stump Field"]        = "<:Stump:1291117917261266985>",
            ["Sunflower Field"]    = "<:Sunflower:1291117957660807300>",
        },
        Planters = {
            ["Plastic Planter"] = "🪴", ["Candy Planter"] = "🍬", ["Red Clay Planter"] = "🏺",
            ["Blue Clay Planter"] = "🏺", ["Tacky Planter"] = "🧴", ["Pesticide Planter"] = "🧪",
            ["Heat-Treated Planter"] = "🔥", ["Hydroponic Planter"] = "💧", ["Petal Planter"] = "🌸",
            ["Planter of Plenty"] = "🌈", ["Paper Planter"] = "📄", ["Ticket Planter"] = "🎟️", ["Festive Planter"] = "🎄",
        },
        PlantersCustom = {
            ["Paper Planter"]        = "<:Paper:1304867679072555012>",
            ["Ticket Planter"]       = "<:Ticket:1277726200524963996>",
            ["Sticker Planter"]      = "<:Sticker:1277726199069540353>",
            ["Festive Planter"]      = "<:Festive:1301689282469171272>",
            ["Plastic Planter"]      = "<:Plastic:1276233244626522176>",
            ["Candy Planter"]        = "<:Candy:1276233242848133203>",
            ["Red Clay Planter"]     = "<:RedClay:1276233241229131927>",
            ["Blue Clay Planter"]    = "<:BlueClay:1276233239769387090>",
            ["Tacky Planter"]        = "<:Tacky:1276233237815103518>",
            ["Pesticide Planter"]    = "<:Pesticide:1276233235676008500>",
            ["Petal Planter"]        = "<:Petal:1276233230927794216>",
            ["Heat-Treated Planter"] = "<:HeatTreated:1276233234224517282>",
            ["Hydroponic Planter"]   = "<:Hydroponic:1276233232794255463>",
            ["Planter of Plenty"]    = "<:ThePlanterOfPlenty:1276233229178896386>",
        },
        Drives = {
            [1] = "<:RedDrive:1324186975573508126>",
            [2] = "<:WhiteDrive:1324187006598905876>",
            [3] = "<:BlueDrive:1324186900382351421>",
            [4] = "<:GlitchedDrive:1324186946313912381>",
        },
        DrivesFallback = { [1] = "🔴 Red", [2] = "⚪ White", [3] = "🔵 Blue", [4] = "🟣 Glitched" },
    }

    function Webhook.Icon(group, key, fallback)
        if Config.WebhookCustomEmojis then
            local cTbl = Webhook.Emojis[group .. "Custom"]
            if cTbl and cTbl[key] then return cTbl[key] end
        end
        local bTbl = Webhook.Emojis[group]
        return (bTbl and bTbl[key]) or fallback or ""
    end

    Webhook.TrackedBuffs = {
        { key = "focus",       label = "Focus",        pat = "focus",        color = "#22ff06" },
        { key = "haste",       label = "Haste",        pat = "haste",        color = "#f0f0f0" },
        { key = "blueboost",   label = "Blue Boost",   pat = "blue boost",   color = "#56a4e4" },
        { key = "redboost",    label = "Red Boost",    pat = "red boost",    color = "#e46156" },
        { key = "whiteboost",  label = "White Boost",  pat = "white boost",  color = "#e6e6e6" },
        { key = "bombcombo",   label = "Bomb Combo",   pat = "bomb combo",   color = "#a0a0a0" },
        { key = "balloonaura", label = "Balloon Aura", pat = "balloon aura", color = "#3350c3" },
        { key = "inspire",     label = "Inspire",      pat = "inspire",      color = "#f4ef14" },
        { key = "melody",      label = "Melody",       pat = "melody",       color = "#cfd3e3" },
        { key = "babylove",    label = "Baby Love",    pat = "baby love",    color = "#8de4f3" },
        { key = "bear",        label = "Bear Morph",   pat = "bear",         color = "#b26f3e" },
    }

    function Webhook.GetReq()
        local g = getgenv and getgenv() or nil
        return (g and (g.request or g.http_request or (g.http and g.http.request) or (g.syn and g.syn.request) or (g.fluxus and g.fluxus.request)))
            or (syn and syn.request) or http_request or request or (http and http.request) or (fluxus and fluxus.request)
    end

    function Webhook.LoadDaily()
        local rf, isf = (getgenv and getgenv().readfile) or readfile, (getgenv and getgenv().isfile) or isfile
        if type(rf) ~= "function" then return end
        if type(isf) == "function" and not isf(DAILY_LOG_FILE) then return end
        local ok, raw = pcall(rf, DAILY_LOG_FILE)
        if not ok or type(raw) ~= "string" or raw == "" then return end
        local dok, dec = pcall(function() return S.Http:JSONDecode(raw) end)
        if not dok or type(dec) ~= "table" then return end
        local cutoff = os.time() - 86400
        local clean = {}
        for _, item in ipairs(dec) do
            if type(item) == "table" then
                local ts, dh = tonumber(item.ts), tonumber(item.dh)
                if ts and dh and dh > 0 and ts >= cutoff then
                    table.insert(clean, { ts = ts, dh = dh })
                end
            end
        end
        State.WhDailyLog = clean
    end

    function Webhook.SaveDaily()
        local wf = (getgenv and getgenv().writefile) or writefile
        if type(wf) ~= "function" then return end
        local cutoff = os.time() - 86400
        local pruned = {}
        for _, item in ipairs(State.WhDailyLog) do
            if item.ts and item.ts >= cutoff and item.dh and item.dh > 0 then
                table.insert(pruned, item)
            end
        end
        State.WhDailyLog = pruned
        local ok, enc = pcall(function() return S.Http:JSONEncode(pruned) end)
        if ok then pcall(wf, DAILY_LOG_FILE, enc) end
    end

    function Webhook.RecordDelta(deltaHoney)
        if type(deltaHoney) ~= "number" or deltaHoney <= 0 then return end
        State.SessionHoneyEarned = (State.SessionHoneyEarned or 0) + deltaHoney
        local nowTs = os.time()
        local bucketTs = math.floor(nowTs / 300) * 300
        local log = State.WhDailyLog
        local last = log[#log]
        if last and last.ts == bucketTs then
            last.dh += deltaHoney
        else
            table.insert(log, { ts = bucketTs, dh = deltaHoney })
        end
        local cutoff = nowTs - 86400
        while #log > 0 and (log[1].ts or 0) < cutoff do table.remove(log, 1) end
        local clk = os.clock()
        if (clk - (State.WhLastDailySave or 0)) >= 120 then
            State.WhLastDailySave = clk
            Webhook.SaveDaily()
        end
    end

    function Webhook.GetSessionGained()
        ensureCoreStats()
        local cur = (Refs.Honey and Refs.Honey.Value) or State.StartHoney or 0
        local net = math.max(cur - (State.StartHoney or 0), 0)
        return math.max(net, State.SessionHoneyEarned or 0)
    end

    function Webhook.GetDailyExact()
        local cutoff = os.time() - 86400
        local sum = 0
        for _, item in ipairs(State.WhDailyLog) do
            if item.ts and item.ts >= cutoff and item.dh and item.dh > 0 then
                sum += item.dh
            end
        end
        return math.max(sum, Webhook.GetSessionGained())
    end

    Webhook.FallbackIconNames = {
        -- Core farming/combat buffs
        ["1629649299"]  = "Focus",
        ["65867881"]    = "Haste",
        ["1442863423"]  = "Blue Boost",
        ["1442859163"]  = "Red Boost",
        ["1952682401"]  = "White Boost",
        ["1442725244"]  = "Bomb Combo",
        ["8277780065"]  = "Balloon Aura",
        ["2000457501"]  = "Inspire",
        ["253828517"]   = "Melody",
        ["1472256444"]  = "Baby Love",
        ["2028574353"]  = "Bear Morph",
        -- Static buffs (Clock, Blessing, Bloat, Tide, Mondo)
        ["1674871631"]  = "Wealth Clock",
        ["3877732821"]  = "Wealth Clock",
        ["3835877932"]  = "Wealth Clock",
        ["8277901755"]  = "Balloon Blessing",
        ["8277778300"]  = "Balloon Blessing",
        ["13183294435"] = "Balloon Blessing",
        ["8277901756"]  = "Balloon Blessing",
        ["8172818074"]  = "Balloon Blessing",
        ["4889322534"]  = "Bubble Bloat",
        ["5144657109"]  = "Bubble Bloat",
        ["8277902546"]  = "Tide Blessing",
        ["8277901844"]  = "Tide Blessing",
        ["4018299324"]  = "Mondo Blessing",
        ["4519523935"]  = "Mondo Blessing",
        ["8277781666"]  = "Puffshroom Blessing",
        -- SSA Passives
        ["5226791124"]  = "Pop Star",
        ["5226791345"]  = "Star Shower",
        ["5226790920"]  = "Guiding Star",
        ["5226791568"]  = "Gummy Star",
        ["5226790677"]  = "Scorching Star",
        ["5226791779"]  = "Star Saw",
        -- Exact live BSS Icon IDs (verified from Client BuffTile)
        ["8083443467"]  = "Balloon Blessing",
        ["8083447646"]  = "Balloon Aura",
        ["5101328809"]  = "Pop Star",
        ["5101329167"]  = "Scorching Star",
        ["5101329457"]  = "Gummy Star",
        ["5101691186"]  = "Guiding Star",
        ["15460474729"] = "Puffshroom Blessing",
        ["6299503651"]  = "Nymph Blessing",
        ["8172818074"]  = "Precision",
        ["5144723635"]  = "Bubble Bloat",
        ["7052520309"]  = "Tide Blessing",
        ["247421299"]   = "Wealth Clock",
        ["4866023853"]  = "Mondo Blessing",
        ["15943639398"] = "Sticker Stack",
        ["2495936060"]  = "Blue Extract",
        ["2495935291"]  = "Red Extract",
        ["2584584968"]  = "Enzymes",
        ["2545746569"]  = "Oil",
        ["2504978518"]  = "Glue",
        ["2314214749"]  = "Stinger",
        ["8137322789"]  = "Comforting Nectar",
        ["8137317537"]  = "Motivating Nectar",
        ["8137320184"]  = "Satisfying Nectar",
        ["8137318809"]  = "Refreshing Nectar",
        ["8137321630"]  = "Invigorating Nectar",
        ["8251613112"]  = "Satisfying Nectar",
        ["8251613375"]  = "Comforting Nectar",
        ["8251613667"]  = "Motivating Nectar",
        ["8251613965"]  = "Refreshing Nectar",
        ["8251614217"]  = "Invigorating Nectar",
    }
    Webhook.BuffKeyAliases = {
        focus       = { "focus" },
        haste       = { "haste" },
        blueboost   = { "blueboost", "blue boost", "bluepollen" },
        redboost    = { "redboost", "red boost" },
        whiteboost  = { "whiteboost", "white boost" },
        bombcombo   = { "bombcombo", "bomb combo" },
        balloonaura = { "balloonaura", "balloon aura" },
        inspire     = { "inspire" },
        melody      = { "melody" },
        babylove    = { "babylove", "baby love" },
        bear        = { "bearmorph", "bear morph", "sciencebear", "brownbear", "blackbear", "polarbear", "pandabear", "motherbear" },
    }

    function Webhook.BuildIconMap()
        if State._buffIconScanned then return State.BuffIconMap end
        State._buffIconScanned = true
        if Quests and Quests.EnsureModules then pcall(Quests.EnsureModules) end

        local map = {}
        for id, nm in pairs(Webhook.FallbackIconNames) do map[id] = nm end

        local imgKeys = { "Image", "Icon", "Texture", "Thumbnail", "BuffImage", "IconId", "Sprite", "Img" }
        local nameKeys = { "Name", "DisplayName", "Title", "BuffName", "Modifier", "Type", "Label" }
        local visited, ops = {}, 0

        local function walkMod(tbl, parentName, depth)
            if type(tbl) ~= "table" or depth > 5 or visited[tbl] or ops > 4500 then return end
            visited[tbl] = true
            ops += 1

            local ownName = parentName
            for _, nk in ipairs(nameKeys) do
                local nv = rawget(tbl, nk)
                if type(nv) == "string" and #nv >= 2 and #nv <= 60 then ownName = nv; break end
            end
            if type(ownName) == "string" and ownName ~= "" then
                for _, ik in ipairs(imgKeys) do
                    local iv = rawget(tbl, ik)
                    if type(iv) == "string" or type(iv) == "number" then
                        local digits = string.match(tostring(iv), "(%d%d%d%d%d+)")
                        if digits then map[digits] = ownName end
                    end
                end
            end
            for k, v in pairs(tbl) do
                if type(v) == "table" and ops <= 4500 then
                    local nextName = (type(k) == "string" and #k >= 2 and #k <= 50) and k or ownName
                    walkMod(v, nextName, depth + 1)
                elseif type(k) == "string" and type(v) == "string" then
                    local digits = string.match(v, "rbxassetid://(%d%d%d%d%d+)") or string.match(v, "id=(%d%d%d%d%d+)")
                    if digits and not map[digits] then map[digits] = k end
                end
            end
        end

        local scannedMods = {}
        local function tryScanMod(mod)
            if not mod or not mod:IsA("ModuleScript") or scannedMods[mod] then return end
            scannedMods[mod] = true
            local ok, res = pcall(require, mod)
            if not ok or type(res) ~= "table" then return end
            walkMod(res, mod.Name, 0)
            for _, fnName in ipairs({ "GetAll", "GetTypes", "GetList", "All" }) do
                local fn = rawget(res, fnName)
                if type(fn) == "function" then
                    local okA, allT = pcall(fn)
                    if (not okA or type(allT) ~= "table") then okA, allT = pcall(function() return fn(res) end) end
                    if okA and type(allT) == "table" then walkMod(allT, mod.Name, 0) end
                end
            end
        end

        for _, mName in ipairs({ "BuffTile", "Modifiers", "ModifierList", "NectarTypes", "Nectar", "Buffs", "StarPassives", "Passives", "Abilities", "StatusEffects" }) do
            local m = S.RS:FindFirstChild(mName)
            if m then tryScanMod(m) end
        end
        for _, ch in ipairs(S.RS:GetDescendants()) do
            if ch:IsA("ModuleScript") and not scannedMods[ch] then
                local ln = string.lower(ch.Name)
                if ln ~= "clientstatcache" and (string.find(ln, "buff", 1, true) or string.find(ln, "mod", 1, true)
                    or string.find(ln, "nectar", 1, true) or string.find(ln, "passive", 1, true) or string.find(ln, "tile", 1, true)
                    or string.find(ln, "puff", 1, true) or string.find(ln, "bless", 1, true)) then
                    tryScanMod(ch)
                end
            end
        end

        State.BuffIconMap = map
        return map
    end

    function Webhook.GetIconBuffName(assetId)
        if not assetId or assetId == "" then return nil end
        if not State._buffIconScanned then Webhook.BuildIconMap() end
        return State.BuffIconMap[assetId] or Webhook.FallbackIconNames[assetId]
    end

    function Webhook.GetLiveStats(allowRemote)
        if Quests and Quests.EnsureModules then pcall(Quests.EnsureModules) end
        if State._qCacheMod and type(State._qCacheMod.Get) == "function" then
            local ok, st = pcall(function() return State._qCacheMod:Get() end)
            if (not ok or type(st) ~= "table") then ok, st = pcall(State._qCacheMod.Get) end
            if ok and type(st) == "table" then State.CachedStats = st; return st end
        end
        local now = os.clock()
        if allowRemote or (not State.CachedStats) or (now - (State._lastRemoteStatsWh or 0)) >= 20 then
            State._lastRemoteStatsWh = now
            local retR = Util.Remote("RetrieveStats")
            if retR then
                local ok, st = Util.Call(retR)
                if ok and type(st) == "table" then State.CachedStats = st; return st end
            end
        end
        return State.CachedStats
    end

    function Webhook.ExtractModEntry(v, nowTs, depth)
        depth = depth or 0
        if v == nil or v == false or depth > 3 then return false, nil, nil end
        if v == true then return true, 1, nil end
        if type(v) == "number" then
            if v <= 0 then return false, nil, nil end
            return true, v, v
        end
        if type(v) ~= "table" then return false, nil, nil end

        if type(v.Mods) == "table" then
            local act, stk, rem = Webhook.ExtractModEntry(v.Mods, nowTs, depth + 1)
            if act then
                local topStk = tonumber(v.Stacks or v.Stack or v.Count or v.Level or v.N or v.S)
                return true, topStk or stk, rem
            end
            return false, nil, nil
        end

        if #v > 0 then
            local anyAct, countAct, sumStk, maxRem = false, 0, 0, nil
            for i = 1, #v do
                local a, s, r = Webhook.ExtractModEntry(v[i], nowTs, depth + 1)
                if a then
                    anyAct = true
                    countAct += 1
                    sumStk += (tonumber(s) or 1)
                    if r and (not maxRem or r > maxRem) then maxRem = r end
                end
            end
            if anyAct then
                return true, math.max(countAct, sumStk), maxRem
            end
            return false, nil, nil
        end

        local exp = tonumber(v.Expires or v.EndTime or v.E)
        local startT = tonumber(v.StartTime or v.Start or v.T)
        local dur = tonumber(v.Duration or v.Dur or v.D)
        local tl = tonumber(v.TimeLeft or v.Remaining or v.Left or v.Time or v.Current or v.Amount or v.Amt or v.Value)
        local remSec = nil
        if exp and exp > 1e8 then
            remSec = exp - nowTs
            if remSec <= 0 then return false, nil, nil end
        elseif startT and startT > 1e8 and dur and dur > 0 then
            remSec = (startT + dur) - nowTs
            if remSec <= 0 then return false, nil, nil end
        elseif tl ~= nil then
            if tl <= 0 then return false, nil, nil end
            remSec = tl
        elseif dur and dur > 0 then
            remSec = dur
        end

        local stk = tonumber(v.Stacks or v.Stack or v.Count or v.Level or v.N or v.S or v.M or v.Power or v.Mult or v.Multiplier)
        if stk ~= nil and stk <= 0 and remSec == nil then return false, nil, nil end
        if remSec ~= nil or (stk ~= nil and stk > 0) then
            return true, stk or 1, remSec
        end

        for _, sub in pairs(v) do
            if type(sub) == "table" then
                local a, s, r = Webhook.ExtractModEntry(sub, nowTs, depth + 1)
                if a then return true, s, r end
            end
        end
        return false, nil, nil
    end

    local function parseDurationSec(txt)
        if type(txt) ~= "string" or txt == "" then return nil end
        local hh, mm, ss = string.match(txt, "(%d+):(%d+):(%d+)")
        if hh and mm and ss then return (tonumber(hh) or 0) * 3600 + (tonumber(mm) or 0) * 60 + (tonumber(ss) or 0) end
        local h = tonumber(string.match(txt, "(%d+)%s*[Hh]"))
        local m = tonumber(string.match(txt, "(%d+)%s*[Mm]"))
        local s = tonumber(string.match(txt, "(%d+)%s*[Ss]"))
        if h or m or s then return (h or 0) * 3600 + (m or 0) * 60 + (s or 0) end
        local m2, s2 = string.match(txt, "(%d+):(%d+)")
        if m2 and s2 then return (tonumber(m2) or 0) * 60 + (tonumber(s2) or 0) end
        return nil
    end

    local function parseTileStack(txt)
        if type(txt) ~= "string" or txt == "" then return nil, false end
        if string.find(txt, "/", 1, true) then return nil, true end
        local s = string.match(txt, "^%s*[xX]([%d%.]+)%s*$")
            or string.match(txt, "^%s*([%d%.]+)[xX]%s*$")
            or string.match(txt, "^%s*([%d%.]+)%%%s*$")
            or string.match(txt, "^%s*(%d+)%s*$")
        return s and tonumber(s) or nil, false
    end

    function Webhook.ScanTileGrid()
        local now = os.clock()
        if State._tileGridCache and (now - (State._lastTileGridScan or 0)) < 0.45 then
            return State._tileGridCache
        end
        if not State._buffIconScanned then Webhook.BuildIconMap() end
        local out = {}
        local pg = LP:FindFirstChild("PlayerGui")
        local sg = pg and pg:FindFirstChild("ScreenGui")
        local root = sg and (sg:FindFirstChild("TileGrid") or sg:FindFirstChild("TileGrid", true))
        if not root then return out end

        for _, tile in ipairs(root:GetChildren()) do
            if tile:IsA("GuiObject") and tile.Visible then
                local parts, iconIds, seenId = { string.lower(tile.Name) }, {}, {}
                local stackNum, isCharge, durSec = nil, false, nil

                local function inspectTileNode(node)
                    for _, av in pairs(node:GetAttributes()) do
                        if type(av) == "string" and av ~= "" then table.insert(parts, string.lower(av)) end
                    end
                    if node:IsA("ImageLabel") or node:IsA("ImageButton") then
                        local id = string.match(node.Image or "", "(%d%d%d%d%d+)")
                        if id and not seenId[id] then
                            seenId[id] = true
                            table.insert(iconIds, id)
                            local mapped = Webhook.GetIconBuffName(id)
                            if mapped then table.insert(parts, string.lower(mapped)) end
                        end
                    elseif node:IsA("TextLabel") and node.Text ~= "" then
                        table.insert(parts, string.lower(node.Text))
                        local stN, chg = parseTileStack(node.Text)
                        if chg then isCharge = true end
                        if stN and stN > (stackNum or 0) then stackNum = stN end
                        if not durSec then
                            local ds = parseDurationSec(node.Text)
                            if ds and ds > 0 then durSec = ds end
                        end
                    elseif node:IsA("StringValue") and node.Value ~= "" then
                        table.insert(parts, string.lower(node.Value))
                    end
                end
                inspectTileNode(tile)
                for _, ch in ipairs(tile:GetDescendants()) do inspectTileNode(ch) end

                local bar = tile:FindFirstChild("Bar", true) or tile:FindFirstChild("Fill", true)
                local barRatio = Hive.ReadTileBarRatio(bar)
                table.insert(out, {
                    tile = tile,
                    blob = table.concat(parts, " "),
                    iconIds = iconIds,
                    stack = stackNum,
                    isChargeCounter = isCharge,
                    durSec = durSec,
                    barRatio = barRatio,
                })
            end
        end
        State._lastTileGridScan = now
        State._tileGridCache = out
        return out
    end

    function Webhook.SampleBuffs(force)
        local now = os.clock()
        if (not force) and (now - (State.WhLastBuffSample or 0)) < 6 then return end
        State.WhLastBuffSample = now

        if not force then
            State.WhBuffSamples = (State.WhBuffSamples or 0) + 1
        elseif (State.WhBuffSamples or 0) == 0 then
            State.WhBuffSamples = 1
        end

        local seen = {}
        local staticNow = { clock = 0, blessing = 0, bloat = 0, tide = 0, mondo = 0 }
        local function markBuff(key)
            if key and not seen[key] then
                seen[key] = true
                State.WhBuffActive[key] = (State.WhBuffActive[key] or 0) + 1
            end
        end
        local function matchBlob(blob, stackNum)
            if not blob or blob == "" then return end
            local compact = string.gsub(blob, "[%s_%-]", "")
            for bKey, pats in pairs(Webhook.BuffKeyAliases) do
                if not seen[bKey] then
                    for _, pat in ipairs(pats) do
                        if string.find(blob, pat, 1, true) or string.find(compact, pat, 1, true) then
                            markBuff(bKey); break
                        end
                    end
                end
            end
            local sVal = tonumber(stackNum)
            if string.find(compact, "wealthclock", 1, true) or (string.find(blob, "clock", 1, true) and not string.find(compact, "lock", 1, true)) then
                staticNow.clock = math.max(staticNow.clock, sVal or 1)
            elseif string.find(compact, "balloonbless", 1, true) then
                staticNow.blessing = math.max(staticNow.blessing, sVal or (State._blessingStack or 1))
            elseif string.find(compact, "bubblebloat", 1, true) or string.find(compact, "bloat", 1, true) then
                staticNow.bloat = math.max(staticNow.bloat, sVal or 1)
            elseif string.find(compact, "tidebless", 1, true) then
                staticNow.tide = math.max(staticNow.tide, sVal or 1)
            elseif string.find(compact, "mondobless", 1, true) or string.find(compact, "mondo", 1, true) then
                staticNow.mondo = math.max(staticNow.mondo, sVal or 1)
            end
        end

        local st = Webhook.GetLiveStats(force == true)
        if type(st) == "table" then
            local nowTs = os.time()
            for _, cont in ipairs({ st.Modifiers, st.Buffs, st.ActiveBuffs, st.BuffTimers }) do
                if type(cont) == "table" then
                    for k, v in pairs(cont) do
                        local isAct, stk = Webhook.ExtractModEntry(v, nowTs, 0)
                        if isAct then
                            matchBlob(string.lower(tostring(k)), stk)
                        end
                    end
                end
            end
        end

        for _, t in ipairs(Webhook.ScanTileGrid()) do
            if not t.isChargeCounter then
                matchBlob(t.blob, t.stack)
            end
        end

        local _, hasBlessTile = Hive.GetBalloonBlessingMin()
        if hasBlessTile and State._blessingStack and State._blessingStack > staticNow.blessing then
            staticNow.blessing = State._blessingStack
        end
        State.WhStaticBuffs = staticNow
    end

    function Webhook.Sample(force)
        local now = os.clock()
        local dtAct = math.clamp(now - (State.WhLastActivityTick or now), 0, 5)
        State.WhLastActivityTick = now
        if dtAct > 0 then
            if State.IsConverting then
                State.WhTimeConvert += dtAct
                State.WhHourConvert += dtAct
            elseif (Config.AutoFarm or Config.AutoProgress or Config.AutoQuests or Config.AutoBoost or Config.AutoResFarm)
                and (not State.DispatchLock) and (not State.FreeFlying) and (not State.LastBossActive) and (not State.NavIsTravel) then
                State.WhTimeGather += dtAct
                State.WhHourGather += dtAct
            else
                State.WhTimeOther += dtAct
                State.WhHourOther += dtAct
            end
        end

        Webhook.SampleBuffs(force == true)
        if (not force) and (now - (State.WhLastSample or 0)) < 60 then return end
        State.WhLastSample = now
        ensureCoreStats()
        local curHoney = (Refs.Honey and Refs.Honey.Value) or 0
        local _, _, pct = Hive.PollenRatio()
        local mode = State.IsConverting and 2 or ((Config.AutoFarm or Config.AutoProgress or Config.AutoQuests) and (not State.NavIsTravel) and 1 or 0)
        local log = State.WhHoneyLog
        local prev = log[#log]
        local rateSec = 0
        if prev and (now - prev.t) >= 5 then
            local dh = curHoney - prev.honey
            if dh > 0 then
                rateSec = dh / (now - prev.t)
            else
                rateSec = (Prog and Prog.EffectiveRate and Prog.EffectiveRate()) or 0
            end
        else
            local el = math.max(now - State.SessionStart, 1)
            rateSec = Webhook.GetSessionGained() / el
        end
        table.insert(log, {
            t = now,
            lbl = Util.SafeDate("%H:%M"),
            honey = curHoney,
            rateSec = math.max(rateSec, 0),
            bp = math.clamp(math.floor(pct + 0.5), 0, 100),
            mode = mode,
        })
        while #log > 60 do table.remove(log, 1) end
    end

    function Webhook.FmtNectarTime(sec)
        sec = math.max(math.floor(tonumber(sec) or 0), 0)
        local h = math.floor(sec / 3600)
        local m = math.floor((sec % 3600) / 60)
        local s = sec % 60
        return string.format("%d:%02d:%02d", h, m, s)
    end

    function Webhook.ScanNectarMap(allowRemote)
        local order = { "Satisfying", "Comforting", "Motivating", "Refreshing", "Invigorating" }
        local found = {}
        local nowTs = os.time()

        local function recordNectar(name, val)
            local n = tonumber(val)
            if not n or n <= 0 then return end
            local sec = (n <= 1.001) and (n * 86400) or n
            found[name] = math.max(found[name] or 0, math.min(sec, 86400))
        end

        local function scanNectarContainer(tbl, depth)
            if type(tbl) ~= "table" or depth > 2 then return end
            for k, v in pairs(tbl) do
                local lowK = string.lower(tostring(k))
                local matched = nil
                for _, name in ipairs(order) do
                    if string.find(lowK, string.lower(name), 1, true) then matched = name; break end
                end
                if matched then
                    local isAct, stk, rem = Webhook.ExtractModEntry(v, nowTs, 0)
                    if isAct then
                        recordNectar(matched, rem or stk)
                    elseif type(v) == "number" and v > 0 then
                        recordNectar(matched, v)
                    end
                elseif type(v) == "table" and (string.find(lowK, "nectar", 1, true) or lowK == "buffs") then
                    scanNectarContainer(v, depth + 1)
                end
            end
        end

        local st = Webhook.GetLiveStats(allowRemote == true)
        if type(st) == "table" then
            for _, cont in ipairs({ st.Nectars, st.Nectar, st.NectarTypes, st.Modifiers, st.Buffs, st.ActiveBuffs, st.BuffTimers }) do
                if type(cont) == "table" then scanNectarContainer(cont, 0) end
            end
        end

        for _, t in ipairs(Webhook.ScanTileGrid()) do
            for _, name in ipairs(order) do
                if string.find(t.blob, string.lower(name), 1, true) then
                    local sec = t.durSec
                    if not sec and t.barRatio and t.barRatio > 0 then
                        sec = t.barRatio * 86400
                    end
                    if sec and sec > 0 then recordNectar(name, sec) end
                end
            end
        end

        State.WhLastNectars = found
        return found, order
    end

    function Webhook.ReadNectars(allowRemote)
        local found, order = Webhook.ScanNectarMap(allowRemote)
        local lines = {}
        for _, name in ipairs(order) do
            local sec = found[name]
            if sec and sec >= 1 then
                local icon = Webhook.Icon("Nectars", name, "🌺")
                local pct = math.floor((sec / 86400) * 100 + 0.5)
                table.insert(lines, string.format("%s %s: **%s** (`%d%%`)", icon, name, Webhook.FmtNectarTime(sec), pct))
            end
        end
        return (#lines > 0) and table.concat(lines, "\n") or "None active"
    end

    function Webhook.FormatStaticBuffs()
        local sb = State.WhStaticBuffs or {}
        local parts = {}
        local function fmtStack(v)
            local n = tonumber(v) or 0
            if n <= 0 then return nil end
            if math.abs(n - math.floor(n)) < 0.01 then return "x" .. tostring(math.floor(n)) end
            return string.format("x%.2f", n)
        end
        local clk = fmtStack(sb.clock);    if clk then table.insert(parts, "⏰ Clock: **" .. clk .. "**") end
        local bls = fmtStack(sb.blessing); if bls then table.insert(parts, "🎈 Blessing: **" .. bls .. "**") end
        local blt = fmtStack(sb.bloat);    if blt then table.insert(parts, "🫧 Bloat: **" .. blt .. "**") end
        local mnd = fmtStack(sb.mondo);    if mnd then table.insert(parts, "🐣 Mondo: **" .. mnd .. "**") end
        local tid = fmtStack(sb.tide);     if tid then table.insert(parts, "🌊 Tide: **" .. tid .. "**") end
        return (#parts > 0) and table.concat(parts, " | ") or "None active"
    end

    function Webhook.FmtPctClean(pct)
        local p = math.clamp(tonumber(pct) or 0, 0, 100)
        local r = math.floor(p * 10 + 0.5) / 10
        if math.abs(r - math.floor(r)) < 0.05 then return string.format("%.0f%%", r) end
        return string.format("%.1f%%", r)
    end

    function Webhook.FormatPlanters()
        local active = (Planters and Planters.GetActive) and Planters.GetActive() or {}
        if #active == 0 then
            local st = Webhook.GetLiveStats(false)
            local pTbl = type(st) == "table" and (st.Planters or st.ActivePlanters) or nil
            if type(pTbl) == "table" then
                for k, v in pairs(pTbl) do
                    if type(v) == "table" then
                        local pName = tostring(v.Type or v.Planter or v.Name or k)
                        local fName = tostring(v.Zone or v.Field or "Unknown")
                        if fName == "Unknown" and typeof(v.Pos) == "Vector3" then fName = Farm.FieldAtPos(v.Pos) or "Unknown" end
                        local pct = tonumber(v.Growth or v.Percent or v.Progress or 0) or 0
                        if pct > 0 and pct <= 1.001 then pct *= 100 end
                        if pName ~= "" and fName ~= "" then
                            table.insert(active, { Name = pName, Field = fName, Pct = math.clamp(pct, 0, 100) })
                        end
                    end
                end
            end
        end
        if #active == 0 then return "No active planters" end
        local lines = {}
        for _, a in ipairs(active) do
            local fName = tostring(a.Field or "Unknown")
            local pName = tostring(a.Name or "Planter")
            local fIcon = Webhook.Icon("Fields", fName, "🌱")
            local pIcon = Webhook.Icon("Planters", pName, "🪴")
            if pIcon == "🪴" and Webhook.Emojis.Planters then
                local lowP = string.lower(pName)
                for k, _ in pairs(Webhook.Emojis.Planters) do
                    local sh = string.lower(string.gsub(k, "%s*Planter$", ""))
                    if sh ~= "" and string.find(lowP, sh, 1, true) then pIcon = Webhook.Icon("Planters", k, "🪴"); break end
                end
            end
            table.insert(lines, string.format("%s %s %s (%s) — **%s**", fIcon, pIcon, fName, pName, Webhook.FmtPctClean(a.Pct)))
        end
        return table.concat(lines, "\n")
    end
    function Webhook.SplitPct(g, c, o)
        local tot = math.max((g or 0) + (c or 0) + (o or 0), 1)
        local gP = math.floor(((g or 0) / tot) * 100 + 0.5)
        local cP = math.floor(((c or 0) / tot) * 100 + 0.5)
        local oP = math.max(0, 100 - gP - cP)
        return gP, cP, oP
    end

    function Webhook.RenderQuickChart(req, cfg, w, h)
        if type(req) == "function" then
            local okEnc, body = pcall(function()
                return S.Http:JSONEncode({ version = "3", width = w or 960, height = h or 440, backgroundColor = "#141418", chart = cfg })
            end)
            if okEnc and body then
                local okReq, res = pcall(req, {
                    Url = "https://quickchart.io/chart/create",
                    Method = "POST",
                    Headers = { ["Content-Type"] = "application/json" },
                    Body = body,
                })
                if okReq and type(res) == "table" and type(res.Body) == "string" then
                    local okDec, dec = pcall(function() return S.Http:JSONDecode(res.Body) end)
                    if okDec and type(dec) == "table" and dec.success and type(dec.url) == "string" and dec.url ~= "" then
                        return dec.url
                    end
                end
            end
        end
        local okE2, rawJson = pcall(function() return S.Http:JSONEncode(cfg) end)
        if okE2 and type(rawJson) == "string" then
            local url = string.format("https://quickchart.io/chart?v=3&w=%d&h=%d&bkg=%%23141418&c=%s", w or 860, h or 390, S.Http:UrlEncode(rawJson))
            if #url <= 1980 then return url end
        end
        return nil
    end

    function Webhook.BuildHourlyHoneyChart(maxPts)
        Webhook.Sample(#State.WhHoneyLog == 0)
        local log = State.WhHoneyLog
        local pts = {}
        if #log == 0 then
            local nowLbl = Util.SafeDate("%H:%M")
            local _, _, bp = Hive.PollenRatio()
            pts = { { lbl = nowLbl, rateSec = 0, bp = math.floor(bp + 0.5), mode = 0 }, { lbl = nowLbl, rateSec = 0, bp = math.floor(bp + 0.5), mode = 0 } }
        elseif #log == 1 then
            pts = { log[1], log[1] }
        else
            local step = math.max(1, math.ceil(#log / (maxPts or 30)))
            for i = 1, #log, step do table.insert(pts, log[i]) end
            if pts[#pts] ~= log[#log] then table.insert(pts, log[#log]) end
        end

        local maxRate = 0
        for _, pt in ipairs(pts) do if pt.rateSec > maxRate then maxRate = pt.rateSec end end
        local div, unit = 1, "/s"
        if maxRate >= 1e12 then div, unit = 1e12, "T/s"
        elseif maxRate >= 1e9 then div, unit = 1e9, "B/s"
        elseif maxRate >= 1e6 then div, unit = 1e6, "M/s"
        elseif maxRate >= 1e3 then div, unit = 1e3, "K/s" end

        local labels, rates, bps, ptColors = {}, {}, {}, {}
        for _, pt in ipairs(pts) do
            table.insert(labels, pt.lbl)
            table.insert(rates, math.floor((pt.rateSec / div) * 100 + 0.5) / 100)
            table.insert(bps, pt.bp)
            table.insert(ptColors, (pt.mode == 1) and "#a6ff7c" or ((pt.mode == 2) and "#feca40" or "#859aad"))
        end

        local gP, cP, oP = Webhook.SplitPct(State.WhHourGather, State.WhHourConvert, State.WhHourOther)
        return {
            type = "line",
            data = {
                labels = labels,
                datasets = {
                    {
                        label = "Honey/sec (" .. unit .. ")",
                        data = rates,
                        yAxisID = "y",
                        borderColor = "#a6ff7c",
                        backgroundColor = "rgba(166,255,124,0.22)",
                        pointBackgroundColor = ptColors,
                        pointBorderColor = ptColors,
                        fill = true,
                        tension = 0.3,
                        pointRadius = 3,
                        borderWidth = 2.5,
                    },
                    {
                        label = "Backpack %",
                        data = bps,
                        yAxisID = "y1",
                        borderColor = "#feca40",
                        backgroundColor = "rgba(254,202,64,0.10)",
                        fill = true,
                        tension = 0.25,
                        pointRadius = 0,
                        borderWidth = 2,
                        borderDash = { 5, 4 },
                    },
                },
            },
            options = {
                plugins = {
                    title = {
                        display = true,
                        text = string.format("HONEY/SEC & BACKPACK (1H)  |  Gather %d%% · Convert %d%% · Other %d%%", gP, cP, oP),
                        color = "#ffffff",
                        font = { size = 14, weight = "bold" },
                    },
                    legend = { labels = { color = "#cfd3e3", font = { size = 12 } } },
                },
                scales = {
                    x = { ticks = { color = "#9aa0b8", maxTicksLimit = 12 }, grid = { color = "rgba(255,255,255,0.06)" } },
                    y = { type = "linear", position = "left", beginAtZero = true, ticks = { color = "#a6ff7c" }, grid = { color = "rgba(255,255,255,0.08)" } },
                    y1 = { type = "linear", position = "right", min = 0, max = 100, ticks = { color = "#feca40" }, grid = { drawOnChartArea = false } },
                },
            },
        }
    end

    function Webhook.BuildBuffUptimeChart()
        local tot = math.max(State.WhBuffSamples or 0, 1)
        local labels, vals, colors = {}, {}, {}
        for _, b in ipairs(Webhook.TrackedBuffs) do
            local pct = math.clamp(math.floor(((State.WhBuffActive[b.key] or 0) / tot) * 100 + 0.5), 0, 100)
            table.insert(labels, b.label)
            table.insert(vals, pct)
            table.insert(colors, b.color)
        end
        return {
            type = "bar",
            data = {
                labels = labels,
                datasets = { {
                    label = "Uptime %",
                    data = vals,
                    backgroundColor = colors,
                    borderRadius = 4,
                } },
            },
            options = {
                indexAxis = "y",
                plugins = {
                    title = { display = true, text = "BUFF UPTIME (% OF LAST HOUR)", color = "#ffffff", font = { size = 14, weight = "bold" } },
                    legend = { display = false },
                },
                scales = {
                    x = { min = 0, max = 100, ticks = { color = "#9aa0b8" }, grid = { color = "rgba(255,255,255,0.08)" } },
                    y = { ticks = { color = "#e8eaf2", font = { size = 12 } }, grid = { display = false } },
                },
            },
        }
    end

    function Webhook.PostPayload(embeds, force, content, sync)
        local url = tostring(Config.WebhookUrl or "")
        if url == "" or not string.find(url, "http", 1, true) then return false end
        local now = os.clock()
        if (not force) and (now - State.LastWebhookSend) < 4 then return false end
        local req = Webhook.GetReq()
        if type(req) ~= "function" then return false end
        State.LastWebhookSend = now
        local function doSend()
            local payload = { username = "AERO.bss" }
            if type(content) == "string" and content ~= "" then payload.content = content end
            if type(embeds) == "table" and #embeds > 0 then payload.embeds = embeds end
            local ok, body = pcall(function() return S.Http:JSONEncode(payload) end)
            if not ok then return end
            pcall(req, { Url = url, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = body })
        end
        if sync then
            pcall(doSend)
        else
            Util.SafeSpawn(doSend, "webhook")
        end
        return true
    end

    function Webhook.SendReconnectAlert(reason, mode, actionDesc, isTest)
        if (not isTest) and (not Config.WebhookReconnectNotify) then return false end
        local url = tostring(Config.WebhookUrl or "")
        if url == "" or not string.find(url, "http", 1, true) then return false end

        local style = tostring(Config.WebhookReconnectStyle or "Detailed Alert")
        local cleanReason = tostring(reason or "Disconnected / Kicked")
        if #cleanReason > 220 then cleanReason = string.sub(cleanReason, 1, 217) .. "..." end
        local cleanMode = tostring(mode or Config.ReconnectMode or "VIP Link")
        local cleanAction = tostring(actionDesc or "Reconnecting...")
        local nowStr = Util.SafeDate("%H:%M:%S")
        local el = math.max(os.clock() - State.SessionStart, 1)
        local gained = Webhook.GetSessionGained()
        local prefix = isTest and "[TEST] " or ""

        if style == "Compact Alert" then
            local embed = {
                title = prefix .. "🔄 Auto Reconnect",
                color = 15105570,
                description = string.format("**%s** kicked (`%s`)\nMode: **%s** → %s", LP.Name, cleanReason, cleanMode, cleanAction),
                footer = { text = "AERO.bss Reconnect · " .. nowStr },
            }
            return Webhook.PostPayload({ embed }, true, nil, not isTest)
        elseif style == "Custom Text" then
            local tmpl = tostring(Config.WebhookReconnectCustom or "Kicked ({reason})! Reconnecting via {mode}...")
            if tmpl == "" then tmpl = "Kicked ({reason})! Reconnecting via {mode}..." end
            local msg = tmpl
            msg = string.gsub(msg, "{player}", function() return LP.Name end)
            msg = string.gsub(msg, "{reason}", function() return cleanReason end)
            msg = string.gsub(msg, "{mode}", function() return cleanMode end)
            msg = string.gsub(msg, "{action}", function() return cleanAction end)
            msg = string.gsub(msg, "{time}", function() return nowStr end)
            local embed = {
                title = prefix .. "🔄 Reconnect Notice",
                color = 15158332,
                description = msg,
                footer = { text = LP.Name .. " · " .. nowStr },
            }
            return Webhook.PostPayload({ embed }, true, nil, not isTest)
        end

        local embed = {
            title = prefix .. "⚠️ Kick Detected — Auto Reconnect",
            color = 15158332,
            fields = {
                { name = "Reason", value = "`" .. cleanReason .. "`", inline = false },
                { name = "VIP Mode", value = "**" .. cleanMode .. "**", inline = true },
                { name = "Action", value = cleanAction, inline = true },
                {
                    name = "Session",
                    value = string.format("Player: **%s**\nUptime: **%s** | Honey: **+%s** | Reconnects: **%d**", LP.Name, Util.FmtTime(el), Util.FmtNum(gained), State.ReconnectCount or 0),
                    inline = false,
                },
            },
            footer = { text = "AERO.bss Auto Reconnect · " .. nowStr },
        }
        local pingContent = (style == "Ping (@everyone)") and "@everyone" or nil
        return Webhook.PostPayload({ embed }, true, pingContent, not isTest)
    end

    function Webhook.FetchInventoryMap()
        local st = Webhook.GetLiveStats(false)
        if type(st) ~= "table" or type(st.Eggs) ~= "table" then return nil end
        local eggMod = Util.GetBssMod("EggTypes")
        local names = nil
        if type(eggMod) == "table" and type(eggMod.GetTypes) == "function" then
            local okE, et = Util.SecureCall(eggMod.GetTypes)
            if okE and type(et) == "table" then
                names = {}
                for k, v in pairs(et) do
                    if type(v) == "table" and type(v.DisplayName) == "string" then names[k] = v.DisplayName end
                end
            end
        end
        local out = {}
        for k, cnt in pairs(st.Eggs) do
            local n = tonumber(cnt)
            if n and n > 0 then
                local disp = (names and names[k]) or tostring(k)
                out[disp] = n
            end
        end
        return out
    end

    function Webhook.BuildItemsDelta()
        local cur = Webhook.FetchInventoryMap()
        if not cur then return nil end
        if not State.WhStartInventory then
            State.WhStartInventory = cur
            return nil
        end
        local startInv = State.WhStartInventory
        local treatSet = { Treat = true, ["Sunflower Seed"] = true, Strawberry = true, Pineapple = true, Blueberry = true, Bitterberry = true, Neonberry = true, ["Moon Charm"] = true }
        local rareSet = { ["Gingerbread Bear"] = true, ["Tropical Drink"] = true, ["Marshmallow Bee"] = true, ["Super Smoothie"] = true, ["Purple Potion"] = true, ["Loaded Dice"] = true, ["Blue Extract"] = true, ["Red Extract"] = true, ["Atomic Treat"] = true, ["Star Treat"] = true, ["Magic Bean"] = true, Enzymes = true, Glitter = true, Glue = true, Oil = true, Stinger = true, Ticket = true }
        local eggs, treats, waxes, rares, others = {}, {}, {}, {}, {}
        local function addLine(k, delta)
            if delta == 0 then return end
            local low = string.lower(k)
            if string.find(low, "planter", 1, true) or string.find(low, "token", 1, true) or string.find(low, "beequip", 1, true) or string.find(low, "cheater", 1, true) then return end
            local txt = string.format("%s: %s%d", k, delta > 0 and "+" or "", delta)
            if string.find(k, "Egg", 1, true) or (string.find(k, "Jelly", 1, true) and not string.find(k, "Bean", 1, true)) then table.insert(eggs, txt)
            elseif treatSet[k] then table.insert(treats, txt)
            elseif string.find(k, "Wax", 1, true) or string.find(k, "Turpentine", 1, true) then table.insert(waxes, txt)
            elseif rareSet[k] then table.insert(rares, txt)
            else table.insert(others, txt) end
        end
        for k, cnt in pairs(cur) do addLine(k, cnt - (startInv[k] or 0)) end
        for k, cnt in pairs(startInv) do if not cur[k] then addLine(k, -cnt) end end
        local secs = {}
        local function push(title, arr)
            if #arr > 0 then table.sort(arr); table.insert(secs, title .. ":\n" .. table.concat(arr, "\n")) end
        end
        push("Eggs/RJ", eggs); push("Treats", treats); push("Waxes", waxes); push("Rares", rares); push("Others", others)
        if #secs == 0 then return nil end
        local res = table.concat(secs, "\n\n")
        if #res > 950 then res = string.sub(res, 1, 947) .. "..." end
        return res
    end

    function Webhook.FormatBalloonField()
        local sp = Hive.MySpawn()
        local polTxt = "0"
        if sp then
            local hasB, bal = Hive.MyBalloonInfo(sp)
            if hasB and bal then
                local raw = Hive.GetBalloonText(bal)
                if raw then
                    local num = tonumber((string.gsub(raw, "[^%d%.]", "")))
                    polTxt = num and Util.FmtNum(num) or raw
                end
            end
        end
        local bMin = select(1, Hive.GetBalloonBlessingMin())
        local stk = State._blessingStack or (State.WhStaticBuffs and State.WhStaticBuffs.blessing) or 0
        return string.format("Pollen: **%s**\nBlessing: **x%s**%s", polTxt, tostring(stk), bMin and string.format(" (`%.0fm`)", bMin) or "")
    end

    function Webhook.FormatDrives()
        local st = Webhook.GetLiveStats(false)
        local counts = type(st) == "table" and type(st.MiscInfo) == "table" and type(st.MiscInfo.DBDrives) == "table" and st.MiscInfo.DBDrives.Counts or nil
        if type(counts) ~= "table" then return nil end
        local lines = {}
        for i = 1, 4 do
            local cnt = tonumber(counts[i])
            if cnt ~= nil then
                local em = Config.WebhookCustomEmojis and Webhook.Emojis.Drives[i] or Webhook.Emojis.DrivesFallback[i]
                table.insert(lines, string.format("%s **x%d**", em, math.min(cnt, 500)))
            end
        end
        return (#lines > 0) and table.concat(lines, " · ") or nil
    end

    function Webhook.FormatDapperShop()
        local mod = Util.GetBssMod("ShopTools.CyclingShopTools")
        if type(mod) ~= "table" or type(mod.GetCache) ~= "function" then return nil end
        local ok, cache = Util.SecureCall(mod.GetCache)
        if not ok or type(cache) ~= "table" then return nil end
        local lines, nextUpd = {}, nil
        for k, item in pairs(cache) do
            if type(item) == "table" and item.DisplayName then
                local idx = tonumber(string.match(tostring(k), "(%d+)")) or (#lines + 1)
                if idx == 1 and item.NextUpdate then nextUpd = tonumber(item.NextUpdate) end
                local q = (type(item.Packs) == "table" and type(item.Packs[1]) == "table" and tonumber(item.Packs[1].Quality)) or 0
                local pot = math.floor(q * 50 + 0.5) / 10
                lines[idx] = string.format("• %s — **%.1f★**", tostring(item.DisplayName), pot)
            end
        end
        local ordered = {}
        for i = 1, 10 do if lines[i] then table.insert(ordered, lines[i]) end end
        if #ordered == 0 then return nil end
        local hdr = nextUpd and ("Resets <t:" .. tostring(math.floor(nextUpd)) .. ":R>\n") or ""
        return hdr .. table.concat(ordered, "\n")
    end

    function Webhook.FormatSnailHP()
        local mod = select(1, Combat.FindMob("Stump Snail"))
        if not mod then return nil end
        local hum = mod:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then return Util.FmtNum(hum.Health) .. " / " .. Util.FmtNum(hum.MaxHealth) end
        return nil
    end

    function Webhook.SendInstantEvent(title, desc, color)
        if not Config.WebhookEnabled then return false end
        local embed = {
            title = title,
            color = color or 5793266,
            description = desc,
            footer = { text = LP.Name .. " · " .. Util.SafeDate("%H:%M:%S") },
        }
        return Webhook.PostPayload({ embed }, true)
    end

    function Webhook.BindAlertWatcher()
        pcall(function()
            local pg = LP:FindFirstChild("PlayerGui")
            local sg = pg and pg:FindFirstChild("ScreenGui")
            local alerts = sg and sg:FindFirstChild("Alerts")
            if not alerts then return end
            Util.Track(alerts.ChildAdded:Connect(function(ch)
                if State.Unloaded or not Config.WebhookEnabled or not Config.WebhookStickerAlerts then return end
                task.wait(0.08)
                if not ch or not ch.Parent or not ch:IsA("TextLabel") then return end
                local txt = tostring(ch.Text or "")
                if Config.AutoGummyBeacon and string.find(txt, "Sights set on", 1, true) then
                    local gf = Quests and Quests.MatchFieldInText and Quests.MatchFieldInText(txt) or nil
                    if gf then
                        State.GummyBeaconField = gf
                        State.GummyBeaconUntil = os.clock() + 62
                        Util.PushProgLog("Gummy Beacon -> " .. gf)
                    end
                end
                if string.find(txt, "Sticker", 1, true)
                    and not string.find(txt, "Sticker Sprout", 1, true)
                    and not string.find(txt, "Sticker Stacker", 1, true)
                    and not string.find(txt, "Badge", 1, true) then
                    local now = os.clock()
                    if (now - (State.WhLastStickerAlert or 0)) >= 2.0 then
                        State.WhLastStickerAlert = now
                        local clean = string.gsub(string.gsub(txt, "%(Sent To Sticker Inbox%)", ""), "%(from Sprout%)", "")
                        Webhook.SendInstantEvent("🎨 Sticker Collected", clean .. "\n<t:" .. tostring(os.time()) .. ":R>", 10181046)
                    end
                end
            end))
        end)
    end

    function Webhook.SendHoneyUpdate(force)
        Webhook.SampleBuffs(true)
        local el = math.max(os.clock() - State.SessionStart, 1)
        local curHoney = (Refs.Honey and Refs.Honey.Value) or State.StartHoney or 0
        local gained = Webhook.GetSessionGained()
        local hourlyAvg = (gained / el) * 3600
        local dailyExact = Webhook.GetDailyExact()
        local buffsTxt = Webhook.FormatStaticBuffs()
        local nectarsTxt = Webhook.ReadNectars(true)
        local plantersTxt = Webhook.FormatPlanters()

        local embed = {
            title = "🍯 Honey Update",
            color = 15844367,
            fields = {
                {
                    name = "📊 Session Stats",
                    value = string.format("Honey Gained: **%s**\nTokens Collected: **%s** (%.1f/m)\nUptime: **%s**", Util.FmtNum(gained), Util.FmtNum(State.TokensCollectedSession or 0), ((State.TokensCollectedSession or 0) / el) * 60, Util.FmtTime(el)),
                    inline = false,
                },
                {
                    name = "🏦 Current Stats",
                    value = string.format("Current Honey: **%s**", Util.FmtNum(curHoney)),
                    inline = false,
                },
                {
                    name = "📈 Honey Rates",
                    value = string.format("Hourly Avg: **%s**\nDaily Exact: **%s**", Util.FmtNum(hourlyAvg), Util.FmtNum(dailyExact)),
                    inline = false,
                },
                {
                    name = "✨ Buffs",
                    value = buffsTxt,
                    inline = false,
                },
                {
                    name = "🌺 Nectars",
                    value = nectarsTxt,
                    inline = false,
                },
                {
                    name = "🪴 Planters",
                    value = plantersTxt,
                    inline = false,
                },
            },
            footer = { text = LP.Name .. " · " .. Util.SafeDate("%H:%M:%S") },
        }
        if Config.WebhookIncludeBalloon then
            table.insert(embed.fields, { name = "🎈 Hive Balloon", value = Webhook.FormatBalloonField(), inline = true })
        end
        local snailHp = Webhook.FormatSnailHP()
        if snailHp then
            table.insert(embed.fields, { name = "🐌 Stump Snail", value = snailHp, inline = true })
        end
        if Config.WebhookIncludeDrives then
            local dr = Webhook.FormatDrives()
            if dr then table.insert(embed.fields, { name = "💾 Robo Drives", value = dr, inline = true }) end
        end
        if Config.WebhookIncludeDapper then
            local dp = Webhook.FormatDapperShop()
            if dp then table.insert(embed.fields, { name = "🧸 Dapper Bear Shop", value = dp, inline = false }) end
        end
        if Config.WebhookIncludeItems then
            local deltaTxt = Webhook.BuildItemsDelta()
            if deltaTxt then table.insert(embed.fields, { name = "🎒 Session Item Changes", value = "```" .. deltaTxt .. "```", inline = false }) end
        end
        return Webhook.PostPayload({ embed }, force)
    end

    function Webhook.SendHourlyReport(force, resetHour)
        local url = tostring(Config.WebhookUrl or "")
        if url == "" or not string.find(url, "http", 1, true) then return false end
        local req = Webhook.GetReq()
        if type(req) ~= "function" then return false end

        Webhook.SampleBuffs(true)
        local now = os.clock()
        local elSess = math.max(now - State.SessionStart, 1)
        local curHoney = (Refs.Honey and Refs.Honey.Value) or State.StartHoney or 0
        local sessGained = Webhook.GetSessionGained()
        local hourEarned = math.max(sessGained - (State.WhHourStartEarned or 0), 0)
        local hourlyAvg = (sessGained / elSess) * 3600
        local avgDeltaTxt = "(+0%)"
        if (State.WhLastHourlyAvg or 0) > 0 then
            local d = math.floor(((hourlyAvg - State.WhLastHourlyAvg) / State.WhLastHourlyAvg) * 100 + 0.5)
            avgDeltaTxt = (d >= 0) and string.format("(+%d%%)", d) or string.format("(%d%%)", d)
        end
        local trendArrow = (hourEarned >= (State.WhLastHourEarned or 0)) and "▲" or "▼"

        local hgP, hcP, hoP = Webhook.SplitPct(State.WhHourGather, State.WhHourConvert, State.WhHourOther)
        local sgP, scP, soP = Webhook.SplitPct(State.WhTimeGather, State.WhTimeConvert, State.WhTimeOther)
        local nMap = select(1, Webhook.ScanNectarMap(true))
        local function nPct(k) return math.floor(((nMap[k] or 0) / 86400) * 100 + 0.5) end
        local sb = State.WhStaticBuffs or {}
        local plantersTxt = Webhook.FormatPlanters()
        local timeHeader = Util.SafeDate("%H:%M:00")

        local honeyCfg = Webhook.BuildHourlyHoneyChart(30)
        local buffCfg = Config.WebhookHourlyBuffGraph and Webhook.BuildBuffUptimeChart() or nil

        local snapHG, snapHC, snapHO = State.WhHourGather or 0, State.WhHourConvert or 0, State.WhHourOther or 0
        local snapHourTok = State.TokensCollectedHour or 0
        if resetHour then
            State.WhLastHourEarned = hourEarned
            State.WhLastHourlyAvg = hourlyAvg
            State.WhHourStart = now
            State.WhHourStartEarned = sessGained
            State.WhHourGather, State.WhHourConvert, State.WhHourOther = 0, 0, 0
            State.WhBuffSamples = 0
            State.WhBuffActive = {}
            State.TokensCollectedHour = 0
        end

        Util.SafeSpawn(function()
            local gUrl1 = Webhook.RenderQuickChart(req, honeyCfg, 960, 440)
            local gUrl2 = buffCfg and Webhook.RenderQuickChart(req, buffCfg, 960, 340) or nil
            local embeds = {
                {
                    title = string.format("[%s] Hourly Report", timeHeader),
                    color = 14052794,
                    fields = {
                        {
                            name = "LAST HOUR",
                            value = string.format(
                                "Honey Earned: **%s** %s\nHourly Avg: **%s** %s\nGather: `%s` (%d%%) | Convert: `%s` (%d%%) | Other: `%s` (%d%%)",
                                Util.FmtNum(hourEarned), trendArrow, Util.FmtNum(hourlyAvg), avgDeltaTxt,
                                Util.FmtTime(snapHG), hgP,
                                Util.FmtTime(snapHC), hcP,
                                Util.FmtTime(snapHO), hoP
                            ),
                            inline = false,
                        },
                        {
                            name = "SESSION",
                            value = string.format(
                                "Current Honey: **%s**\nSession Honey: **%s** | Time: **%s**\nGather: %d%% | Convert: %d%% | Other: %d%%",
                                Util.FmtNum(curHoney), Util.FmtNum(sessGained), Util.FmtTime(elSess), sgP, scP, soP
                            ),
                            inline = false,
                        },
                        {
                            name = "BUFFS & NECTARS",
                            value = string.format(
                                "Clock: **x%s** | Blessing: **x%s** | Bloat: **x%s** | Mondo: **x%s**\nCOM `%d%%` · MOT `%d%%` · SAT `%d%%` · REF `%d%%` · INV `%d%%`",
                                tostring(sb.clock or 0), tostring(sb.blessing or 0), tostring(sb.bloat or 0), tostring(sb.mondo or 0),
                                nPct("Comforting"), nPct("Motivating"), nPct("Satisfying"), nPct("Refreshing"), nPct("Invigorating")
                            ),
                            inline = false,
                        },
                        {
                            name = "PLANTERS & STATS",
                            value = string.format(
                                "%s\nTokens (1h / Sess): **%s** / **%s**\nBoss Kills: **%d** | Planters: **%d** | Quests: **%d**",
                                plantersTxt, Util.FmtNum(snapHourTok), Util.FmtNum(State.TokensCollectedSession or 0), State.CombatKillCount or 0, State.PlanterHarvestCount or 0, State.QuestCompletedCount or 0
                            ),
                            inline = false,
                        },
                    },
                    image = gUrl1 and { url = gUrl1 } or nil,
                    footer = { text = "AERO.bss Hourly Report · " .. LP.Name .. " · " .. Util.SafeDate("%d.%m.%Y") },
                },
            }
            if gUrl2 then
                table.insert(embeds, {
                    title = "Buff Uptime (Last Hour)",
                    color = 8159458,
                    image = { url = gUrl2 },
                })
            end
            Webhook.PostPayload(embeds, true)
        end, "hourly_report")
        return true
    end

    function Webhook.Tick()
        Webhook.Sample(false)
        if not Config.WebhookEnabled then return end
        local now = os.clock()
        local iv = math.clamp(tonumber(Config.WebhookIntervalMin) or 15, 1, 180) * 60
        if (now - State.LastWebhookTime) >= iv then
            State.LastWebhookTime = now
            Webhook.SendHoneyUpdate(false)
        end
        if Config.WebhookHourlyReport and (now - (State.WhLastHourlySent or now)) >= 3600 then
            State.WhLastHourlySent = now
            Webhook.SendHourlyReport(false, true)
        end
    end

    local Reconnect = {}

    function Reconnect.GetErrorPrompt()
        local pg = S.CoreGui:FindFirstChild("RobloxPromptGui")
        local ov = pg and pg:FindFirstChild("promptOverlay")
        return ov and ov:FindFirstChild("ErrorPrompt") or nil
    end

    function Reconnect.ReadKickReason(fallbackMsg)
        if type(fallbackMsg) == "string" and fallbackMsg ~= "" then return fallbackMsg end
        local okG, gMsg = pcall(function() return S.Gui:GetErrorMessage() end)
        if okG and type(gMsg) == "string" and gMsg ~= "" then return gMsg end
        local ep = Reconnect.GetErrorPrompt()
        if ep then
            local msgLbl = ep:FindFirstChild("ErrorMessage", true)
            if msgLbl and msgLbl:IsA("TextLabel") and msgLbl.Text ~= "" then return msgLbl.Text end
            for _, d in ipairs(ep:GetDescendants()) do
                if d:IsA("TextLabel") and d.Visible and d.Text ~= "" and #d.Text > 8 then
                    return d.Text
                end
            end
        end
        return "Disconnected / Kicked"
    end

    function Reconnect.FindPromptReconnectBtn()
        local ep = Reconnect.GetErrorPrompt()
        if not ep then return nil end
        for _, d in ipairs(ep:GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible then
                local lowN = string.lower(d.Name)
                local lbl = d:IsA("TextButton") and d.Text or ""
                if lbl == "" then
                    local tl = d:FindFirstChildWhichIsA("TextLabel", true)
                    if tl then lbl = tl.Text or "" end
                end
                local lowT = string.lower(lbl)
                if string.find(lowN, "reconnect", 1, true) or string.find(lowN, "rejoin", 1, true)
                    or string.find(lowT, "reconnect", 1, true) or string.find(lowT, "rejoin", 1, true) then
                    return d
                end
            end
        end
        return nil
    end

    function Reconnect.ClickPromptButton()
        local btn = Reconnect.FindPromptReconnectBtn()
        if not btn or not btn.Parent then return false end
        local clicked = false
        if firesignal then
            if pcall(firesignal, btn.MouseButton1Click) then clicked = true end
            if pcall(firesignal, btn.Activated) then clicked = true end
        end
        if S.VIM and btn:IsA("GuiObject") and btn.Visible then
            local okI, tl = pcall(function() return S.Gui:GetGuiInset() end)
            local insetY = (okI and tl) and tl.Y or 36
            local p, sz = btn.AbsolutePosition, btn.AbsoluteSize
            if sz.X > 2 and sz.Y > 2 then
                local cx, cy = p.X + sz.X * 0.5, p.Y + sz.Y * 0.5 + insetY
                pcall(function()
                    S.VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
                    task.wait(0.05)
                    S.VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
                end)
                clicked = true
            end
            pcall(function()
                S.Gui.SelectedObject = btn
                task.wait(0.04)
                S.VIM:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
                task.wait(0.05)
                S.VIM:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
            end)
        end
        return clicked
    end

    function Reconnect.ParseVipLink(raw)
        local url = string.match(tostring(raw or ""), "^%s*(.-)%s*$")
        if url == "" then return nil, nil end
        if string.sub(string.lower(url), 1, 9) == "roblox://" then
            return url, url
        end
        local linkCode = string.match(url, "privateServerLinkCode=([%w_%-%+%%]+)")
        if linkCode and linkCode ~= "" then
            local pid = string.match(url, "/games/(%d+)") or tostring(game.PlaceId)
            return "roblox://placeId=" .. tostring(pid) .. "&linkCode=" .. linkCode, url
        end
        local shareCode = string.match(url, "[%?&]code=([%w_%-%+%%]+)")
        if shareCode and shareCode ~= "" then
            return "roblox://navigation/share_links?code=" .. shareCode .. "&type=Server", url
        end
        return nil, url
    end

    function Reconnect.LaunchVipLink(raw)
        local deepUrl, webUrl = Reconnect.ParseVipLink(raw)
        if not deepUrl and not webUrl then return false end
        local launched = false
        local targetDeep = deepUrl or webUrl
        local targetWeb = webUrl or deepUrl

        local okLS, ls = pcall(function() return game:GetService("LinkingService") end)
        if okLS and ls and targetDeep then
            local okOpen = pcall(function() ls:OpenUrl(targetDeep) end)
            if okOpen then launched = true end
        end
        if not launched then
            local okBS, bs = pcall(function() return game:GetService("BrowserService") end)
            if okBS and bs and targetWeb then
                local okB = pcall(function() bs:OpenBrowserWindow(targetWeb) end)
                if okB then launched = true end
            end
        end
        if not launched and targetWeb then
            local okG = pcall(function() S.Gui:OpenBrowserWindow(targetWeb) end)
            if okG then launched = true end
        end
        if not launched then
            local g = getgenv and getgenv() or nil
            local openFn = (g and (g.openurl or g.open_url)) or openurl or open_url
            if type(openFn) == "function" then
                local okFn = pcall(openFn, targetDeep or targetWeb)
                if okFn then launched = true end
            end
        end
        return launched
    end

    function Reconnect.Execute(reasonText)
        if State.Reconnecting or State.Unloaded then return end
        State.Reconnecting = true
        Util.SafeSpawn(function()
            local reason = Reconnect.ReadKickReason(reasonText)
            State.LastKickReason = reason
            State.ReconnectCount = (State.ReconnectCount or 0) + 1

            local mode = Config.ReconnectMode or "VIP Link"
            if mode == "Personal VIP (Rejoin)" then mode = "Personal VIP" end
            local vipLink = string.match(tostring(Config.ReconnectVipLink or ""), "^%s*(.-)%s*$")
            local useLink = (mode == "VIP Link" and vipLink ~= "")
            local actionDesc = useLink and "Joining VIP server via link" or "Clicking Reconnect (Personal VIP)"

            if UI and UI.SetStatus then UI.SetStatus("Kick Detected", mode) end
            pcall(Webhook.SendReconnectAlert, reason, mode, actionDesc, false)

            local delaySec = math.clamp(tonumber(Config.ReconnectDelay) or 5, 1, 30)
            if UI and UI.SetStatus then UI.SetStatus("Reconnect in " .. tostring(delaySec) .. "s", mode) end
            task.wait(delaySec)
            if State.Unloaded then State.Reconnecting = false; return end

            if UI and UI.SetStatus then UI.SetStatus("Reconnecting...", mode) end

            if useLink then
                Reconnect.LaunchVipLink(vipLink)
                task.wait(3.5)
                -- Backup if client blocked external/deep URL launch
                if not State.Unloaded and Reconnect.GetErrorPrompt() then
                    if not Reconnect.ClickPromptButton() and game.JobId ~= "" then
                        pcall(function() S.Teleport:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
                    end
                end
            else
                local clicked = Reconnect.ClickPromptButton()
                task.wait(2.5)
                if not State.Unloaded and Reconnect.GetErrorPrompt() then
                    if not clicked then Reconnect.ClickPromptButton() end
                    task.wait(1.5)
                    if not State.Unloaded and Reconnect.GetErrorPrompt() then
                        local okTp = false
                        if game.JobId ~= "" then
                            okTp = pcall(function() S.Teleport:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
                        end
                        if not okTp then
                            pcall(function() S.Teleport:Teleport(game.PlaceId, LP) end)
                        end
                    end
                end
            end

            task.wait(8)
            State.Reconnecting = false
        end, "reconnect")
    end

    Util.Track(S.Teleport.TeleportInitFailed:Connect(function(plr)
        if plr == LP and not State.Unloaded and Config.AutoReconnect then
            task.delay(3, function()
                if not State.Unloaded and Config.AutoReconnect then
                    State.Reconnecting = false
                    Reconnect.Execute("Teleport failed")
                end
            end)
        end
    end))
    Util.Track(S.Gui.ErrorMessageChanged:Connect(function(m)
        if Config.AutoReconnect and not State.Unloaded and m and m ~= "" then
            Reconnect.Execute(m)
        end
    end))
    do
        local function bindOverlay(ov)
            if not ov then return end
            Util.Track(ov.ChildAdded:Connect(function(ch)
                if Config.AutoReconnect and not State.Unloaded and ch.Name == "ErrorPrompt" then
                    task.wait(0.25)
                    Reconnect.Execute(nil)
                end
            end))
        end
        local pg = S.CoreGui:FindFirstChild("RobloxPromptGui")
        local ov = pg and pg:FindFirstChild("promptOverlay")
        if ov then
            bindOverlay(ov)
        elseif pg then
            Util.Track(pg.ChildAdded:Connect(function(ch)
                if ch.Name == "promptOverlay" then bindOverlay(ch) end
            end))
        end
    end

    function Items.RunAuto(inCombat, onField)
        if State.IsConverting or State.DispatchLock or State.NavIsTravel then return end
        local farmingNow = (onField == true)
        local fightingNow = (inCombat == true)
        if Config.ItemsOnlyFarming and not (farmingNow or fightingNow) then return end

        local canUseBuffs = farmingNow or (not Config.ItemsOnlyFarming)
        if canUseBuffs then
            if Config.ItemBlueExtract then Items.Use("Blue Extract", 605) end
            if Config.ItemRedExtract then Items.Use("Red Extract", 605) end
            if Config.ItemEnzymes then Items.Use("Enzymes", 605) end
            if Config.ItemOil then Items.Use("Oil", 605) end
            if Config.ItemGlue then Items.Use("Glue", 605) end
            if Config.ItemTropicalDrink then Items.Use("Tropical Drink", 605) end
            if Config.ItemFieldDice then Items.Use("Field Dice", 905, true) end
            if Config.ItemJellyBeans then Items.Use("Jelly Beans", 45, true) end
            if farmingNow then
                if Config.ItemGlitter then Items.Use("Glitter", 905, true) end
                local questsOn = Config.AutoQuests or (Config.AutoProgress and Config.ProgAutoQuests)
                if Config.ItemGumdrops or (questsOn and Config.QuestCollectGoo and Config.QuestGooMethod == "Use Gumdrops" and State.QuestTargetGoo) then
                    Items.Use("Gumdrops", 4.5, true)
                end
                if questsOn and Config.QuestUseItems and State.QuestTargetUseItem then
                    Items.Use(State.QuestTargetUseItem, 15, true)
                end
            end
        end
        if Config.ItemStingerCombat and fightingNow then Items.Use("Stinger", 31) end
    end

    local TOY_CD_FILE = "AERO_ToyCooldowns.json"

    function Items.LoadToyCooldowns()
        local rf, isf = (getgenv and getgenv().readfile) or readfile, (getgenv and getgenv().isfile) or isfile
        if type(rf) ~= "function" then return end
        if type(isf) == "function" and not isf(TOY_CD_FILE) then return end
        local ok, raw = pcall(rf, TOY_CD_FILE)
        if not ok or type(raw) ~= "string" or raw == "" then return end
        local dok, dec = pcall(function() return S.Http:JSONDecode(raw) end)
        if not dok or type(dec) ~= "table" then return end
        local nowTs = os.time()
        for name, readyAt in pairs(dec) do
            local ts = tonumber(readyAt)
            if type(name) == "string" and ts and ts > nowTs then
                State.ToyReadyAt[name] = math.max(State.ToyReadyAt[name] or 0, ts)
            end
        end
    end

    function Items.SaveToyCooldowns()
        local wf = (getgenv and getgenv().writefile) or writefile
        if type(wf) ~= "function" then return end
        local nowTs, clean = os.time(), {}
        for name, readyAt in pairs(State.ToyReadyAt) do
            if type(readyAt) == "number" and readyAt > nowTs then
                clean[name] = math.floor(readyAt)
            end
        end
        local ok, enc = pcall(function() return S.Http:JSONEncode(clean) end)
        if ok then pcall(wf, TOY_CD_FILE, enc) end
        State.ToyLastFileSave = os.clock()
    end

    function Items.SyncToyTimesFromStats(st)
        if type(st) ~= "table" or type(st.ToyTimes) ~= "table" then return end
        local nowTs, changed = os.time(), false
        for name, lastUse in pairs(st.ToyTimes) do
            local cd = Data.ToyCooldowns[name]
            local lu = tonumber(lastUse)
            if cd and lu and lu > 0 then
                local readyAt = lu + cd
                if readyAt > nowTs and readyAt > (State.ToyReadyAt[name] or 0) then
                    State.ToyReadyAt[name] = readyAt
                    changed = true
                end
            end
        end
        if changed then Items.SaveToyCooldowns() end
    end

    function Items.ReadToyLabelSec(name)
        local tFolder = Util.Folder("Toys")
        local t = tFolder and tFolder:FindFirstChild(name)
        if not t then return nil end
        for _, d in ipairs(t:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text ~= "" then
                local txt = d.Text
                local hh, mm, ss = string.match(txt, "(%d+):(%d+):(%d+)")
                if hh and mm and ss then
                    local tot = (tonumber(hh) or 0) * 3600 + (tonumber(mm) or 0) * 60 + (tonumber(ss) or 0)
                    if tot > 0 then return tot end
                end
                local m2, s2 = string.match(txt, "(%d+):(%d+)")
                if m2 and s2 then
                    local tot = (tonumber(m2) or 0) * 60 + (tonumber(s2) or 0)
                    if tot > 0 then return tot end
                end
                local h = tonumber(string.match(txt, "(%d+)%s*[Hh]"))
                local m = tonumber(string.match(txt, "(%d+)%s*[Mm]"))
                local s = tonumber(string.match(txt, "(%d+)%s*[Ss]"))
                if h or m or s then
                    local tot = (h or 0) * 3600 + (m or 0) * 60 + (s or 0)
                    if tot > 0 then return tot end
                end
            end
        end
        return nil
    end

    function Items.GetToyRemainingSec(name)
        local nowTs = os.time()
        local cached = State.ToyReadyAt[name]
        if cached and cached > nowTs then return cached - nowTs end
        local st = State.CachedStats
        if type(st) == "table" and type(st.ToyTimes) == "table" then
            local lu = tonumber(st.ToyTimes[name])
            local cd = Data.ToyCooldowns[name]
            if lu and cd and (lu + cd) > nowTs then
                State.ToyReadyAt[name] = lu + cd
                return (lu + cd) - nowTs
            end
        end
        return 0
    end

    function Items.ToyReady(name)
        local nowTs = os.time()
        local readyAt = State.ToyReadyAt[name]
        if readyAt and nowTs < readyAt then return false end

        local rem = Items.GetToyRemainingSec(name)
        if rem > 0 then return false end

        local labelSec = Items.ReadToyLabelSec(name)
        if labelSec and labelSec > 0 then
            State.ToyReadyAt[name] = nowTs + labelSec
            Items.SaveToyCooldowns()
            return false
        end
        return true
    end

    function Items.ToyPos(name)
        local tFolder = Util.Folder("Toys")
        local t = tFolder and tFolder:FindFirstChild(name)
        if t then
            local pt = t:FindFirstChild("Platform") or t:FindFirstChildWhichIsA("BasePart", true)
            if pt and pt:IsA("BasePart") and pt.Position.Y < 5000 then return pt.Position + Vector3.new(0, 3.5, 0) end
        end
        return Data.ToyCoords[name]
    end

    Items.ToyRequirements = {
        ["Wealth Clock"]               = { MinBees = 0 },
        ["Honey Dispenser"]            = { MinBees = 0 },
        ["Free Royal Jelly Dispenser"] = { MinBees = 0 },
        ["Blueberry Dispenser"]        = { Shop = "BlueHQ" },
        ["Blue Field Booster"]         = { Shop = "BlueHQ" },
        ["Strawberry Dispenser"]       = { Shop = "RedHQ" },
        ["Red Field Booster"]          = { Shop = "RedHQ" },
        ["Treat Dispenser"]            = { MinBees = 10 },
        ["Sticker Stack"]              = { MinBees = 15 },
        ["Glue Dispenser"]             = { MinBees = 20 },
        ["Field Booster"]              = { MinBees = 25 },
        ["Coconut Dispenser"]          = { MinBees = 35 },
        ["Ant Pass Dispenser"]         = { MinBees = 20 },
        ["Free Robo Pass Dispenser"]   = { MinBees = 30 },
        ["Wind Shrine"]                = { MinBees = 35 },
        ["Honey Storm"]                = { MinBees = 0 },
        ["Memory Match"]               = { MinBees = 10 },
        ["Mega Memory Match"]          = { MinBees = 15 },
        ["Night Memory Match"]         = { MinBees = 30 },
        ["Extreme Memory Match"]       = { MinBees = 35 },
        ["Samovar"]                    = { MinBees = 0, RequireInWorkspace = true },
        ["Stockings"]                  = { MinBees = 0, RequireInWorkspace = true },
        ["Gingerbread House"]          = { MinBees = 0, RequireInWorkspace = true },
        ["Honeyday Candles"]           = { MinBees = 0, RequireInWorkspace = true },
        ["Beesmas Feast"]              = { MinBees = 0, RequireInWorkspace = true },
        ["Onett's Lid Art"]            = { MinBees = 30, RequireInWorkspace = true },
        ["Sticker Printer"]            = { MinBees = 0, RequireInWorkspace = true },
        ["Nectar Condenser"]           = { MinBees = 10 },
        ["Sprout Summoner"]            = { MinBees = 15 },
        ["Mythic Meteor Shower"]       = { MinBees = 15 },
        ["Winter Memory Match"]        = { MinBees = 15, RequireInWorkspace = true },
        ["Snow Machine"]               = { MinBees = 0, RequireInWorkspace = true },
    }

    function Items.CanUseToy(name, stats)
        local req = Items.ToyRequirements[name]
        if not req then return true end
        if req.RequireInWorkspace then
            local tFolder = Util.Folder("Toys")
            if not (tFolder and tFolder:FindFirstChild(name)) then return false end
        end
        local bees = tonumber(State.HiveBeeCount) or 0
        if bees > 0 and (req.MinBees or 0) > 0 and bees < req.MinBees then
            return false
        end
        if req.Shop and Prog and Prog.CanAccessShop then
            local ok = select(1, Prog.CanAccessShop(req.Shop, bees, stats or State.CachedStats))
            if not ok then return false end
        end
        return true
    end

    function Items.RunToys(forceAll)
        local now = os.clock()
        if not forceAll and (now - State.LastToyCheck) < 12 then return end
        State.LastToyCheck = now
        local toyR = Util.Remote("ToyEvent")
        if not toyR or State.IsConverting or State.LastBossActive or State.BossLootActive or State.LastPuffActive or State.PuffLootActive or State.LastFireflyActive or State.FireflyLootActive or State.BoostActive or State.DispatchLock or State.FreeFlying then return end
        local q, seen = {}, {}
        local function addToy(n) if n and not seen[n] then seen[n] = true; table.insert(q, n) end end
        local questsOn = Config.AutoQuests or (Config.AutoProgress and Config.ProgAutoQuests)
        local qToys = (questsOn and Config.QuestUseToys)
        if forceAll or Config.AutoWealthClock then addToy("Wealth Clock") end
        if forceAll or Config.AutoHoneyDisp then addToy("Honey Dispenser") end
        if forceAll or Config.AutoBlueberryDisp then addToy("Blueberry Dispenser") end
        if forceAll or Config.AutoStrawberryDisp then addToy("Strawberry Dispenser") end
        if forceAll or Config.AutoCocoDisp then addToy("Coconut Dispenser") end
        if forceAll or Config.AutoGlueDisp then addToy("Glue Dispenser") end
        if forceAll or Config.AutoTreatDisp then addToy("Treat Dispenser") end
        if forceAll or Config.AutoRJDisp then addToy("Free Royal Jelly Dispenser") end
        if Config.AutoBlueBooster then addToy("Blue Field Booster") end
        if Config.AutoRedBooster then addToy("Red Field Booster") end
        if Config.AutoWhiteBooster then addToy("Field Booster") end
        if Config.AutoAntPassDisp or (Config.AutoAnt and Config.AntUseFreePass) then addToy("Ant Pass Dispenser") end
        if Config.AutoRoboPassDisp or (Config.AutoRbc and Config.RbcUseFreePass) then addToy("Free Robo Pass Dispenser") end
        if Config.AutoSproutSummoner then addToy("Sprout Summoner") end
        if Config.AutoMeteorSummoner then addToy("Mythic Meteor Shower") end
        if Config.AutoBeesmasToys then
            for _, bt in ipairs({ "Stockings", "Gingerbread House", "Samovar", "Honeyday Candles", "Beesmas Feast", "Onett's Lid Art", "Snow Machine" }) do
                addToy(bt)
            end
        end
        if qToys and type(State.QuestNeedsToys) == "table" then
            for _, tn in ipairs(State.QuestNeedsToys) do addToy(tn) end
        end
        if Config.AutoResFarm and Config.ResAutoDispenser and ResFarm and ResFarm.GetDispenser then
            local rd = ResFarm.GetDispenser()
            if rd then addToy(rd) end
        end

        local stats = (Quests and Quests.GetStats and Quests.GetStats()) or State.CachedStats
        local ready = {}
        for _, name in ipairs(q) do
            if Items.CanUseToy(name, stats) and Items.ToyReady(name) then
                table.insert(ready, name)
            end
        end
        if #ready == 0 then return end

        Util.WithDispatchLock(function()
            Nav.Stop()
            for _, name in ipairs(ready) do
                if State.Unloaded or State.FreeFlying then break end
                local pos = Items.ToyPos(name)
                if pos and name ~= "Glue Dispenser" then
                    if UI and UI.SetStatus then UI.SetStatus("Dispenser", name) end
                    local arrived = Nav.MoveWait(pos, 22, 4.5)
                    if not arrived or State.Unloaded or State.FreeFlying then
                        State.ToyReadyAt[name] = os.time() + 60
                        continue
                    end
                    task.wait(0.22)
                end
                if State.Unloaded or State.FreeFlying then break end
                Util.Call(toyR, name)
                task.wait(0.35)
                local labelSec = Items.ReadToyLabelSec(name)
                local cdSec = (labelSec and labelSec > 0) and labelSec or (Data.ToyCooldowns[name] or 3600)
                State.ToyReadyAt[name] = os.time() + cdSec
            end
            Items.SaveToyCooldowns()
        end)
    end

    function Items.RunStickers(forceH)
        local now = os.clock()
        if not forceH and (now - State.LastStickerScan) < 30 then return end
        State.LastStickerScan = now

        local hs = Util.Folder("HiddenStickers")
        local hsR = Util.Remote("HiddenSticker")
        if (forceH or Config.AutoHiddenStickers) and hs and not State._hiddenStickerBusy then
            State._hiddenStickerBusy = true
            Util.SafeSpawn(function()
                for _, st in ipairs(hs:GetChildren()) do
                    if State.Unloaded or State.FreeFlying then break end
                    if st and st.Parent and not (st:IsA("BasePart") and st.Transparency >= 0.99) then
                        local cd = st:FindFirstChildOfClass("ClickDetector") or st:FindFirstChildWhichIsA("ClickDetector", true)
                        if cd and fireclickdetector then
                            pcall(fireclickdetector, cd, 0)
                            task.wait(0.28)
                        elseif hsR then
                            Util.Call(hsR, st)
                            task.wait(0.28)
                        end
                    end
                end
                State._hiddenStickerBusy = false
            end, "hiddenStickers")
        end

        if Config.AutoStickerStack and Items.CanUseToy("Sticker Stack", State.CachedStats) and not State.IsConverting and not State.LastBossActive and not State.BossLootActive and not State.LastPuffActive and not State.PuffLootActive and not State.LastFireflyActive and not State.FireflyLootActive and not State.BoostActive and not State.DispatchLock and not State.FreeFlying
            and (now - State.LastStickerStackTry) >= 180 and not Items.HasActiveBuff("Sticker Stack") then
            State.LastStickerStackTry = now
            local ssR, toyR = Util.Remote("StickerStack"), Util.Remote("ToyEvent")
            if ssR or toyR then
                Util.WithDispatchLock(function()
                    Nav.Stop()
                    local pos = Items.ToyPos("Sticker Stack")
                    if pos then
                        if UI and UI.SetStatus then UI.SetStatus("Sticker Stack", "Stack") end
                        local arrived = Nav.MoveWait(pos, 25, 4.5)
                        if not arrived or State.Unloaded or State.FreeFlying then return end
                        task.wait(0.45)
                    end
                    if State.Unloaded or State.FreeFlying then return end
                    if ssR then
                        if Config.StickerStackUseTickets and ((Prog and Prog.GetMatCount and Prog.GetMatCount("Ticket")) or 0) >= 25 then
                            Util.Call(ssR, "Tickets")
                        else
                            Util.Call(ssR)
                        end
                    end
                    if toyR then Util.Call(toyR, "Sticker Stack") end
                    task.wait(0.45)
                end)
            end
        end
    end

    function Items.ClaimBadges()
        if not Config.AutoClaimBadges then return end
        local now = os.clock()
        if (now - (State.LastBadgeClaim or 0)) < 15 then return end
        State.LastBadgeClaim = now
        local badgeR = Util.Remote("BadgeEvent")
        local bMod = Util.GetBssMod("Badges")
        if not badgeR or type(bMod) ~= "table" or type(bMod.GetSets) ~= "function" or type(bMod.GetSetData) ~= "function" then return end
        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(false)) or State.CachedStats
        if type(st) ~= "table" then return end
        local okS, sets = Util.SecureCall(bMod.GetSets)
        if not okS or type(sets) ~= "table" then return end
        for k in pairs(sets) do
            if State.Unloaded then break end
            local okD, bData = Util.SecureCall(bMod.GetSetData, k, st)
            if okD and type(bData) == "table" and bData.NextTier and bData.PercentProgress == 1 then
                Util.Call(badgeR, "Collect", k)
                Util.PushProgLog("Claimed Badge: " .. tostring(bData.TierName or k))
                task.wait(0.45)
            end
        end
    end

    function Items.RunStickerPrinter()
        if not Config.AutoStickerPrinter then return end
        local now = os.clock()
        if (now - (State.LastStickerPrinter or 0)) < 45 then return end
        State.LastStickerPrinter = now
        local spR = Util.Remote("StickerPrinterActivate")
        if not spR then return end
        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(false)) or State.CachedStats
        local pTime = type(st) == "table" and type(st.SystemTimes) == "table" and tonumber(st.SystemTimes.StickerPrinter) or nil
        if pTime and (workspace:GetServerTimeNow() - pTime) <= 3600 then return end
        local eggName = tostring(Config.StickerPrinterEgg or "Basic Egg")
        local cnt = (Prog and Prog.GetMatCount and Prog.GetMatCount(eggName)) or 0
        if cnt <= 0 then return end
        local eggKey = string.gsub(eggName, "%s+Egg$", "")
        if eggKey == "Basic" or eggKey == "Silver" or eggKey == "Gold" or eggKey == "Diamond" or eggKey == "Mythic" or eggKey == "Star" then
            Util.WithDispatchLock(function()
                Nav.Stop()
                local pos = Items.ToyPos("Sticker Printer")
                if pos and not Nav.MoveWait(pos, 25, 5.5) then return end
                Nav.Stop(); task.wait(0.25)
                Util.Call(spR, eggKey)
                Util.PushProgLog("Sticker Printer used: " .. eggName)
                task.wait(1.0)
            end)
        end
    end

    function Items.RunNectarCondenser()
        if not Config.AutoNectarCondenser then return end
        local now = os.clock()
        if (now - (State.LastCondenser or 0)) < 60 then return end
        State.LastCondenser = now
        local ncR = Util.Remote("NectarCondenser")
        if not ncR then return end
        local bees = tonumber(State.HiveBeeCount) or 0
        if bees > 0 and bees < 10 then return end
        local nectar = tostring(Config.CondenserNectar or "Comforting")
        local vialCnt = (Prog and Prog.GetMatCount and Prog.GetMatCount(nectar .. " Vial")) or 0
        if vialCnt >= 10 then return end -- max 10 vials of one type
        local nMap = Webhook and Webhook.ScanNectarMap and select(1, Webhook.ScanNectarMap(false)) or {}
        if (nMap[nectar] or 0) < 14400 then return end -- need >= 4h nectar before condensing
        Util.WithDispatchLock(function()
            Nav.Stop()
            local pos = Items.ToyPos("Nectar Condenser")
            if pos and not Nav.MoveWait(pos, 25, 5.5) then return end
            Nav.Stop(); task.wait(0.3)
            Util.Call(ncR, nectar)
            Util.PushProgLog("Condensed Nectar: " .. nectar)
            task.wait(0.5)
        end)
    end

    Items.PromoCodes = {
        "38217", "Bopmaster", "Buzz", "Cog", "Connoisseur", "Crawlers",
        "Nectar", "Roof", "Wax", "Wink", "15MMembers", "ClubBean", "ClubConverters",
        "BeesBuzz123", "GumdropsForScience", "Marshmallow", "SecretProfileCode", "Sure",
    }

    function Items.RedeemPromoCodes(force)
        if not force and not Config.AutoPromoCodes then return end
        local now = os.clock()
        if not force and (now - (State.LastPromoCheck or 0)) < 600 then return end
        State.LastPromoCheck = now
        local pcR = Util.Remote("PromoCodeEvent")
        if not pcR then return end
        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(true)) or State.CachedStats
        local redeemed = {}
        if type(st) == "table" and type(st.Codes) == "table" then
            for _, c in ipairs(st.Codes) do redeemed[string.lower(tostring(c))] = true end
        end
        local count = 0
        for _, c in ipairs(Items.PromoCodes) do
            if State.Unloaded then break end
            if not redeemed[string.lower(c)] then
                Util.Call(pcR, c)
                count += 1
                task.wait(0.45)
            end
        end
        if count > 0 then Util.PushProgLog("Promo codes checked: " .. tostring(count)) end
    end

    Quests = {}
    Quests.NpcFlags = {
        ["Bucko Bee"]    = "QuestBucko",
        ["Riley Bee"]    = "QuestRiley",
        ["Polar Bear"]   = "QuestPolar",
        ["Black Bear"]   = "QuestBlack",
        ["Brown Bear"]   = "QuestBrown",
        ["Science Bear"] = "QuestScience",
        ["Panda Bear"]   = "QuestPanda",
        ["Spirit Bear"]  = "QuestSpirit",
        ["Mother Bear"]  = "QuestMother",
        ["Onett"]        = "QuestOnett",
        ["Dapper Bear"]  = "QuestDapper",
        ["Bee Bear"]     = "QuestBeeBear",
    }
    Quests.PoolAliases = {
        ["Bucko Bee"]  = { "Bucko Bee" },
        ["Riley Bee"]  = { "Riley Bee" },
        ["Polar Bear"] = { "Polar Bear" },
        ["Brown Bear"] = { "Brown Bear", "Brown Bear 2" },
        ["Bee Bear"]   = { "Bee Bear" },
        ["Black Bear"] = { "Black Bear" },
    }
    Quests.FieldAliases = {
        { "Sunflower",    "Sunflower Field" },
        { "Dandelion",    "Dandelion Field" },
        { "Mushroom",     "Mushroom Field" },
        { "Blue Flower",  "Blue Flower Field" },
        { "Clover",       "Clover Field" },
        { "Strawberry",   "Strawberry Field" },
        { "Spider",       "Spider Field" },
        { "Bamboo",       "Bamboo Field" },
        { "Pineapple",    "Pineapple Patch" },
        { "Stump",        "Stump Field" },
        { "Cactus",       "Cactus Field" },
        { "Pumpkin",      "Pumpkin Patch" },
        { "Pine Tree",    "Pine Tree Forest" },
        { "Rose",         "Rose Field" },
        { "Mountain Top", "Mountain Top Field" },
        { "Pepper",       "Pepper Patch" },
        { "Coconut",      "Coconut Field" },
    }
    Quests.MobPatterns = {
        { "ladybug",       "Ladybug" },
        { "rhino",         "Rhino Beetle" },
        { "mantis",        "Mantis" },
        { "scorpion",      "Scorpion" },
        { "spider",        "Spider" },
        { "werewolf",      "Werewolf" },
        { "king beetle",   "King Beetle" },
        { "tunnel bear",   "Tunnel Bear" },
        { "mondo",         "Mondo Chick" },
        { "coconut crab",  "Coconut Crab" },
        { "vicious",       "Vicious Bee" },
        { "windy",         "Windy Bee" },
    }
    Quests.FeedPatterns = {
        { "blueberr",    "Blueberry" },
        { "strawberr",   "Strawberry" },
        { "sunflower",   "SunflowerSeed" },
        { "pineapple",   "Pineapple" },
        { "bitterberr",  "Bitterberry" },
        { "moon charm",  "MoonCharm" },
        { "gingerbread", "GingerbreadBear" },
        { "treat",       "Treat" },
    }
    Quests.ItemPatterns = {
        { "field dice",      "Field Dice" },
        { "glitter",         "Glitter" },
        { "gumdrop",         "Gumdrops" },
        { "jelly bean",      "Jelly Beans" },
        { "enzyme",          "Enzymes" },
        { "blue extract",    "Blue Extract" },
        { "red extract",     "Red Extract" },
        { "oil",             "Oil" },
        { "glue",            "Glue" },
        { "tropical drink",  "Tropical Drink" },
        { "magic bean",      "Magic Bean" },
        { "micro-converter", "Micro-Converter" },
        { "cloud vial",      "Cloud Vial" },
    }
    Quests.ToyPatterns = {
        { "wealth clock",         "Wealth Clock" },
        { "honey dispenser",      "Honey Dispenser" },
        { "blueberry dispenser",  "Blueberry Dispenser" },
        { "strawberry dispenser", "Strawberry Dispenser" },
        { "coconut dispenser",    "Coconut Dispenser" },
        { "glue dispenser",       "Glue Dispenser" },
        { "treat dispenser",      "Treat Dispenser" },
        { "royal jelly",          "Free Royal Jelly Dispenser" },
        { "blue field booster",   "Blue Field Booster" },
        { "red field booster",    "Red Field Booster" },
        { "field booster",        "Field Booster" },
    }
    Quests.QuestToNpc = {}
    Quests.NpcQuestDefs = {}

    function Quests.NormalizeNpc(raw)
        if type(raw) ~= "string" or raw == "" then return nil end
        if Quests.NpcFlags[raw] then return raw end
        local low = string.lower(raw)
        for npc, _ in pairs(Quests.NpcFlags) do
            if string.find(low, string.lower(npc), 1, true) then return npc end
        end
        if string.find(low, "bucko", 1, true) then return "Bucko Bee" end
        if string.find(low, "riley", 1, true) then return "Riley Bee" end
        if string.find(low, "polar", 1, true) then return "Polar Bear" end
        if string.find(low, "brown bear", 1, true) then return "Brown Bear" end
        if string.find(low, "black bear", 1, true) then return "Black Bear" end
        if string.find(low, "science", 1, true) then return "Science Bear" end
        if string.find(low, "panda", 1, true) then return "Panda Bear" end
        if string.find(low, "spirit", 1, true) then return "Spirit Bear" end
        if string.find(low, "bee bear", 1, true) or string.find(low, "beesmas", 1, true) then return "Bee Bear" end
        if string.find(low, "mother bear", 1, true) then return "Mother Bear" end
        if string.find(low, "onett", 1, true) then return "Onett" end
        if string.find(low, "dapper", 1, true) then return "Dapper Bear" end
        if string.find(low, "honey bee", 1, true) then return "Honey Bee" end
        if string.find(low, "robo bear", 1, true) then return "Robo Bear" end
        return nil
    end

    function Quests.RegisterQuestNpc(qName, npcName)
        if type(qName) ~= "string" or qName == "" then return end
        local norm = Quests.NormalizeNpc(npcName)
        if not norm then return end
        Quests.QuestToNpc[qName] = norm
        Quests.QuestToNpc[string.lower(qName)] = norm
    end

    function Quests.EnsureModules()
        if State._questModsTried then return end
        State._questModsTried = true
        local function tryReq(name)
            local mod = S.RS:FindFirstChild(name)
            if not mod or not mod:IsA("ModuleScript") then return nil end
            local ok, res = pcall(require, mod)
            return (ok and type(res) == "table") and res or nil
        end
        State._qCacheMod = tryReq("ClientStatCache")
        State._qDataMod  = tryReq("Quests")
        State._qNpcMod   = tryReq("NPCs")

        if State._qNpcMod then
            local okAll, allNpcs = pcall(function()
                if type(State._qNpcMod.GetAll) == "function" then return State._qNpcMod.GetAll() end
                if type(State._qNpcMod.Get) == "function" then
                    local map = {}
                    for npcName, _ in pairs(Quests.NpcFlags) do
                        local okOne, d = pcall(State._qNpcMod.Get, npcName)
                        if okOne and type(d) == "table" then map[npcName] = d end
                    end
                    return map
                end
                return nil
            end)
            if okAll and type(allNpcs) == "table" then
                for key, npcDef in pairs(allNpcs) do
                    if type(npcDef) == "table" then
                        local rawName = (type(npcDef.Name) == "string" and npcDef.Name) or (type(key) == "string" and key) or nil
                        local npcName = Quests.NormalizeNpc(rawName) or rawName
                        if npcName then
                            local singles, pools, seenS, seenP, seenT = {}, {}, {}, {}, {}
                            local function walk(tbl, depth)
                                if type(tbl) ~= "table" or depth > 6 or seenT[tbl] then return end
                                seenT[tbl] = true
                                for k, v in pairs(tbl) do
                                    if (k == "Quest" or k == "GiveQuest" or k == "CompleteQuest") and type(v) == "string" and v ~= "" then
                                        Quests.RegisterQuestNpc(v, npcName)
                                        if not seenS[v] then seenS[v] = true; table.insert(singles, v) end
                                    elseif (k == "QuestPool" or k == "Pool") and type(v) == "string" and v ~= "" then
                                        if not seenP[v] then seenP[v] = true; table.insert(pools, v) end
                                    elseif type(v) == "table" then
                                        walk(v, depth + 1)
                                    end
                                end
                            end
                            walk(npcDef, 1)
                            Quests.NpcQuestDefs[npcName] = { Singles = singles, Pools = pools }
                        end
                    end
                end
            end
        end

        if State._qDataMod and type(State._qDataMod.GetAll) == "function" then
            local okQ, allQ = pcall(function() return State._qDataMod.GetAll() end)
            if not okQ or type(allQ) ~= "table" then okQ, allQ = pcall(function() return State._qDataMod:GetAll() end) end
            if okQ and type(allQ) == "table" then
                for k, qDef in pairs(allQ) do
                    if type(qDef) == "table" then
                        local qName = (type(qDef.Name) == "string" and qDef.Name) or (type(k) == "string" and k) or nil
                        local owner = qDef.NPC or qDef.QuestGiver or qDef.Giver or qDef.QuestPool or qDef.Pool
                        if qName and owner then
                            Quests.RegisterQuestNpc(qName, owner)
                            if type(qDef.DisplayName) == "string" then Quests.RegisterQuestNpc(qDef.DisplayName, owner) end
                        end
                    end
                end
            end
        end
    end

    function Quests.GetStats()
        Quests.EnsureModules()
        if State._qCacheMod and type(State._qCacheMod.Get) == "function" then
            local ok, st = pcall(function() return State._qCacheMod:Get() end)
            if ok and type(st) == "table" then return st end
            local ok2, st2 = pcall(State._qCacheMod.Get)
            if ok2 and type(st2) == "table" then return st2 end
        end
        local retR = Util.Remote("RetrieveStats")
        if retR then
            local ok, st = Util.Call(retR)
            if ok and type(st) == "table" then State.CachedStats = st; return st end
        end
        return State.CachedStats
    end

    function Quests.IsNpcEnabled(npc)
        if npc == "Bee Bear" and Config.IgnoreBeesmasQuests then return false end
        local flag = Quests.NpcFlags[npc]
        return (flag and Config[flag]) == true
    end

    function Quests.GetEnabledNpcs()
        local list = {}
        for _, npc in ipairs({ "Bucko Bee", "Riley Bee", "Polar Bear", "Black Bear", "Brown Bear", "Science Bear", "Panda Bear", "Spirit Bear", "Mother Bear", "Onett", "Dapper Bear", "Bee Bear" }) do
            if Quests.IsNpcEnabled(npc) then
                if npc == Config.QuestPriorityNpc then table.insert(list, 1, npc) else table.insert(list, npc) end
            end
        end
        return list
    end

    function Quests.FindNpcModel(npcName)
        local npcsFolder = workspace:FindFirstChild("NPCs")
        if not npcsFolder then return nil end
        if npcName == "Onett" then
            local ows = npcsFolder:FindFirstChild("Onett With Stickers")
            if ows then return ows end
        end
        local direct = npcsFolder:FindFirstChild(npcName)
        if direct then return direct end
        local lowTarget = string.lower(npcName)
        for _, child in ipairs(npcsFolder:GetChildren()) do
            if string.find(string.lower(child.Name), lowTarget, 1, true) then return child end
        end
        return nil
    end

    function Quests.NpcHasAlert(npcName)
        local m = Quests.FindNpcModel(npcName)
        if not m then return nil end
        local ok, transp = pcall(function()
            return m.Platform.AlertPos.AlertGui.ImageLabel.ImageTransparency
        end)
        if ok and type(transp) == "number" then return transp == 0 end
        return nil
    end

    function Quests.NpcPos(npcName)
        local child = Quests.FindNpcModel(npcName)
        if child then
            local pt = child:FindFirstChild("Platform") or child:FindFirstChild("Circle") or child:FindFirstChild("HumanoidRootPart") or child:FindFirstChildWhichIsA("BasePart", true)
            if pt and pt:IsA("BasePart") and Util.IsFiniteVec(pt.Position) then
                return pt.Position + Vector3.new(0, 3.5, 0), child
            end
        end
        if npcName == "Bee Bear" then return nil, nil end
        return Data.NpcCoords[npcName], nil
    end

    function Quests.FireGuiBtn(btn)
        if not btn or not btn.Parent then return false end
        local fired = false
        if firesignal then
            if pcall(firesignal, btn.MouseButton1Click) then fired = true end
            if pcall(firesignal, btn.Activated) then fired = true end
        end
        if not fired and S.VIM and btn:IsA("GuiObject") and btn.Visible then
            local p, sz = btn.AbsolutePosition, btn.AbsoluteSize
            if sz.X > 2 and sz.Y > 2 then
                local cx, cy = p.X + sz.X * 0.5, p.Y + sz.Y * 0.5 + 36
                pcall(function()
                    S.VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
                    task.wait(0.04)
                    S.VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
                end)
                fired = true
            end
        end
        return fired
    end

    function Quests.PressKeyE()
        if S.VIM then
            pcall(function()
                S.VIM:SendKeyEvent(true, Enum.KeyCode.E, false, game)
                task.wait(0.06)
                S.VIM:SendKeyEvent(false, Enum.KeyCode.E, false, game)
            end)
        end
    end

    function Quests.DialogMeansBusy(txt)
        if type(txt) ~= "string" or txt == "" then return false end
        local low = string.lower(txt)
        for _, pat in ipairs({
            "still working", "haven't finished", "not finished", "come back",
            "already have", "already on", "left to go", "keep going",
            "you still", "unfinished", "need more bees", "discover", "hours", "minutes",
        }) do
            if string.find(low, pat, 1, true) then return true end
        end
        return false
    end

    function Quests.DialogMeansUnavailable(txt)
        if type(txt) ~= "string" or txt == "" then return false end
        local low = string.lower(txt)
        for _, pat in ipairs({
            "translator", "discover 4 blue", "four blue", "4 blue bee", "blue bee types",
            "need more blue", "not enough bees", "need 4 bees", "requires 4 bees",
            "can't enter", "cannot enter", "unlocked this area", "unlock this area",
        }) do
            if string.find(low, pat, 1, true) then return true end
        end
        return false
    end

    function Quests.TalkToNpc(npcName, travelLimit)
        local pos, npcModel = Quests.NpcPos(npcName)
        if not pos then return false, "" end
        if UI and UI.SetStatus then UI.SetStatus("Talk NPC", npcName) end
        -- Do not let a locked/hidden NPC hold the automation dispatch lock for half a minute.
        local arrived = Nav.MoveWait(pos, math.clamp(tonumber(travelLimit) or 12, 5, 16), 5.5)
        Nav.Stop()
        if not arrived then return false, "" end
        task.wait(0.60)

        local pg = LP:FindFirstChild("PlayerGui")
        local sg = pg and pg:FindFirstChild("ScreenGui")
        if not sg then return false, "" end

        local npcGui = sg:FindFirstChild("NPC")
        if npcModel and not (npcGui and npcGui:IsA("GuiObject") and npcGui.Visible) then
            local npcAct = Util.GetBssMod("Activatables.NPCs")
            if type(npcAct) == "table" and type(npcAct.ButtonEffect) == "function" then
                Util.SecureCall(npcAct.ButtonEffect, LP, npcModel)
                task.wait(0.32)
            end
        end
        local actBtn = sg:FindFirstChild("ActivateButton")
        if not (npcGui and npcGui:IsA("GuiObject") and npcGui.Visible) and actBtn and actBtn:IsA("GuiObject") and actBtn.Visible then
            local txt = ""
            local tb = actBtn:FindFirstChild("TextBox") or actBtn:FindFirstChildWhichIsA("TextLabel", true)
            if tb and (tb:IsA("TextLabel") or tb:IsA("TextBox")) then txt = string.lower(tb.Text or "") end
            if txt == "" or (not string.find(txt, "honey", 1, true) and not string.find(txt, "claim", 1, true)) then
                Quests.FireGuiBtn(actBtn)
                task.wait(0.35)
            end
        end

        if not (npcGui and npcGui:IsA("GuiObject") and npcGui.Visible) then
            Quests.PressKeyE()
            task.wait(0.35)
        end
        if npcModel and not (npcGui and npcGui:IsA("GuiObject") and npcGui.Visible) then
            local pr = npcModel:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pr and fireproximityprompt then pcall(fireproximityprompt, pr); task.wait(0.30) end
            local cd = npcModel:FindFirstChildWhichIsA("ClickDetector", true)
            if cd and fireclickdetector then pcall(fireclickdetector, cd, 0); task.wait(0.30) end
        end

        local tWait = os.clock()
        while not State.Unloaded and not State.FreeFlying and npcGui and (not npcGui.Visible) and (os.clock() - tWait) < 1.2 do
            task.wait(0.1)
        end

        local talked, dialogLines, seenD = false, {}, {}
        if npcGui and npcGui:IsA("GuiObject") and npcGui.Visible then
            talked = true
            local t0, clicks = os.clock(), 0
            while not State.Unloaded and not State.FreeFlying and npcGui.Visible and clicks < 32 and (os.clock() - t0) < 10 do
                for _, d in ipairs(npcGui:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Visible and d.Text ~= "" and not seenD[d.Text] then
                        seenD[d.Text] = true
                        table.insert(dialogLines, d.Text)
                    end
                end
                local overlay = npcGui:FindFirstChild("ButtonOverlay") or npcGui:FindFirstChildWhichIsA("TextButton", true) or npcGui:FindFirstChildWhichIsA("ImageButton", true)
                if overlay then Quests.FireGuiBtn(overlay) else Quests.PressKeyE() end
                clicks += 1
                task.wait(0.28)
            end
        end
        task.wait(0.35)
        return talked, table.concat(dialogLines, " ")
    end

    function Quests.ParseShortNum(str)
        if type(str) ~= "string" then return nil end
        local clean = string.gsub(string.gsub(str, ",", ""), "%s+", "")
        local numS, suf = string.match(clean, "^([%d%.]+)([KkMmBbTt]?)$")
        local n = tonumber(numS)
        if not n then return nil end
        local ls = string.lower(suf or "")
        if ls == "k" then n *= 1e3 elseif ls == "m" then n *= 1e6 elseif ls == "b" then n *= 1e9 elseif ls == "t" then n *= 1e12 end
        return n
    end

    function Quests.IsTaskLineDone(text)
        if type(text) ~= "string" or text == "" then return true end
        local low = string.lower(text)
        if string.find(low, "complete", 1, true) or string.find(low, "100%%") then return true end
        local a, b = string.match(text, "([%d%,%.]+[KkMmBbTt]?)%s*/%s*([%d%,%.]+[KkMmBbTt]?)")
        if a and b then
            local na, nb = Quests.ParseShortNum(a), Quests.ParseShortNum(b)
            if na and nb and nb > 0 and na >= nb then return true end
        end
        return false
    end

    function Quests.DetectNpcInText(text)
        if type(text) ~= "string" or text == "" then return nil end
        local direct = Quests.QuestToNpc[text] or Quests.QuestToNpc[string.lower(text)]
        if direct then return direct end
        local prefix = string.match(text, "^([^:]+):")
        if prefix then
            local pn = Quests.NormalizeNpc(prefix)
            if pn then return pn end
        end
        return Quests.NormalizeNpc(text)
    end

    function Quests.MatchFieldInText(text)
        if type(text) ~= "string" or text == "" then return nil end
        for _, fn in ipairs(MainFields) do
            if string.find(text, fn, 1, true) then return fn end
        end
        local low = string.lower(text)
        for _, pair in ipairs(Quests.FieldAliases) do
            if string.find(low, string.lower(pair[1]), 1, true) and Farm.FieldPart(pair[2]) then
                return pair[2]
            end
        end
        if string.find(low, "blue", 1, true) and Farm.FieldPart(Config.BestBlueField) then return Config.BestBlueField end
        if string.find(low, "red", 1, true) and Farm.FieldPart(Config.BestRedField) then return Config.BestRedField end
        if string.find(low, "white", 1, true) and Farm.FieldPart(Config.BestWhiteField) then return Config.BestWhiteField end
        return nil
    end

    function Quests.PeekQuestMenu(sg)
        local now = os.clock()
        if (now - State._lastQuestGuiPeek) < 15 then return end
        State._lastQuestGuiPeek = now
        local menus = sg and sg:FindFirstChild("Menus")
        if not menus then return end
        local qBtn = nil
        for _, d in ipairs(menus:GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and string.find(string.lower(d.Name), "quest", 1, true) then
                qBtn = d; break
            end
        end
        if qBtn then
            Quests.FireGuiBtn(qBtn)
            task.wait(0.22)
            Quests.FireGuiBtn(qBtn)
        end
    end

    function Quests.GetActiveQuestTable(stats)
        if type(stats) ~= "table" then return nil end
        local q = type(stats.Quests) == "table" and stats.Quests or nil
        local qd = type(stats.QuestData) == "table" and stats.QuestData or nil
        local candidate = q and q.Active
        if type(candidate) == "table" then return candidate end
        candidate = stats.ActiveQuests
        if type(candidate) == "table" then return candidate end
        candidate = qd and (qd.Active or qd.ActiveQuests)
        if type(candidate) == "table" then return candidate end
        -- Some cache versions expose active quests directly under Quests instead
        -- of Quests.Active. Accept only entries that resemble quest records.
        if type(stats.Quests) == "table" then
            local found = {}
            for k, entry in pairs(stats.Quests) do
                if type(entry) == "string" and entry ~= "" then
                    found[k] = entry
                elseif type(entry) == "table" and (type(entry.Name) == "string" or type(entry.Quest) == "string") then
                    found[k] = entry
                end
            end
            if next(found) then return found end
        end
        return nil
    end

    function Quests.ScanFromStats(stats)
        local blocks = {}
        local activeQuests = Quests.GetActiveQuestTable(stats)
        if not activeQuests then return blocks end
        local qMod = State._qDataMod

        for k, entry in pairs(activeQuests) do
            local qName = (type(entry) == "table" and (entry.Name or entry.Quest))
                or (type(entry) == "string" and entry)
                or (type(k) == "string" and k)
                or nil
            if type(qName) == "string" and qName ~= "" then
                local qDef = nil
                if qMod and type(qMod.Get) == "function" then
                    local okG, d = pcall(function() return qMod:Get(qName) end)
                    if not okG or type(d) ~= "table" then okG, d = pcall(qMod.Get, qName) end
                    if okG and type(d) == "table" then qDef = d end
                end

                local dispName = (qDef and type(qDef.DisplayName) == "string" and qDef.DisplayName) or qName
                local npc = (qDef and Quests.NormalizeNpc(qDef.NPC or qDef.QuestGiver or qDef.Giver or qDef.QuestPool or qDef.Pool))
                    or Quests.DetectNpcInText(qName)
                    or Quests.DetectNpcInText(dispName)
                    or (type(entry) == "table" and Quests.NormalizeNpc(entry.NPC or entry.Giver or entry.Pool))
                if npc then Quests.RegisterQuestNpc(qName, npc) end

                local canComp = (type(entry) == "table" and (entry.Completed == true or entry.Ready == true or entry.CanComplete == true)) or false
                local progList = nil
                if qMod then
                    if (not canComp) and type(qMod.CanComplete) == "function" then
                        local okC, resC = pcall(function() return qMod:CanComplete(qName, stats) end)
                        if (not okC or resC == nil) then okC, resC = pcall(qMod.CanComplete, qName, stats) end
                        if (not okC or resC == nil) then okC, resC = pcall(function() return qMod:CanComplete(qName, LP) end) end
                        if okC and resC == true then canComp = true end
                    end
                    if type(qMod.Progress) == "function" then
                        local okP, resP = pcall(function() return qMod:Progress(qName, stats) end)
                        if not okP or type(resP) ~= "table" then okP, resP = pcall(qMod.Progress, qName, stats) end
                        if not okP or type(resP) ~= "table" then okP, resP = pcall(function() return qMod:Progress(qName, LP) end) end
                        if okP and type(resP) == "table" then progList = resP end
                    end
                end

                local tasks, rawTasks = {}, {}
                local defTasks = (qDef and type(qDef.Tasks) == "table") and qDef.Tasks or nil
                local hasProg = (progList ~= nil)
                if defTasks then
                    local allDone = hasProg and (#defTasks > 0)
                    for idx, tDef in ipairs(defTasks) do
                        local frac = 0
                        if progList and progList[idx] ~= nil then
                            local p = progList[idx]
                            if type(p) == "number" then
                                frac = p
                            elseif type(p) == "boolean" then
                                frac = p and 1 or 0
                            elseif type(p) == "table" then
                                if p.Complete == true or p.Completed == true or p.Done == true then
                                    frac = 1
                                elseif type(p[1]) == "number" then
                                    if type(p[2]) == "number" and p[2] > 0 then
                                        frac = p[1] / p[2]
                                    else
                                        frac = p[1]
                                    end
                                elseif type(p.Progress) == "number" then
                                    frac = p.Progress
                                elseif type(p.Amount) == "number" and type(p.Goal) == "number" and p.Goal > 0 then
                                    frac = p.Amount / p.Goal
                                end
                            end
                        end
                        if frac < 0.999 then
                            allDone = false
                            table.insert(rawTasks, tDef)
                            local desc = (type(tDef.Description) == "string" and tDef.Description)
                                or ((tostring(tDef.Type or "Task")) .. " " .. tostring(tDef.Zone or tDef.Color or tDef.MonsterType or tDef.Treat or tDef.Item or tDef.Toy or tDef.TokenType or ""))
                            table.insert(tasks, string.format("%s (%.0f%%)", desc, math.clamp(frac * 100, 0, 100)))
                        end
                    end
                    if allDone then canComp = true end
                end

                table.insert(blocks, {
                    Npc = npc,
                    QuestName = qName,
                    Title = dispName,
                    Tasks = tasks,
                    RawTasks = rawTasks,
                    HasStatsProgress = hasProg,
                    Ready = canComp,
                    Pool = (qDef and qDef.Repeatable and npc) and (Data.QuestPoolNpcs[npc] or npc) or nil,
                })
            end
        end
        return blocks
    end

    function Quests.ScanFromGui()
        local blocks = {}
        local pg = LP:FindFirstChild("PlayerGui")
        if not pg then return blocks end
        local screenGuis = {}
        for _, child in ipairs(pg:GetChildren()) do
            if child:IsA("ScreenGui") then table.insert(screenGuis, child) end
        end
        local questRoot, ownerGui = nil, nil
        local function findQuestRoot(root)
            if not root then return nil end
            if string.find(string.lower(root.Name), "quest", 1, true) then return root end
            local direct = root:FindFirstChild("Quests")
            if direct then return direct end
            for _, d in ipairs(root:GetDescendants()) do
                if d:IsA("GuiObject") then
                    local n = string.lower(d.Name)
                    if n == "quests" or n == "questlist" or n == "questmenu" or n == "questpanel" or string.find(n, "quest", 1, true) then
                        return d
                    end
                end
            end
            return nil
        end
        for _, sg in ipairs(screenGuis) do
            local menus = sg:FindFirstChild("Menus")
            local ch = menus and menus:FindFirstChild("Children")
            questRoot = (ch and findQuestRoot(ch)) or findQuestRoot(sg)
            if questRoot then ownerGui = sg; break end
        end
        if not questRoot then return blocks end

        local content = questRoot:FindFirstChild("Content", true) or questRoot
        local listHost = content:FindFirstChild("Frame", true) or content
        if listHost:IsA("ScrollingFrame") and listHost:FindFirstChild("Frame") then
            listHost = listHost:FindFirstChild("Frame")
        end

        local boxes, boxSeen = {}, {}
        local function addBox(obj)
            if obj and obj:IsA("GuiObject") and not boxSeen[obj] and #obj:GetDescendants() > 0 then
                boxSeen[obj] = true; table.insert(boxes, obj)
            end
        end
        -- Newer UI layouts nest each quest card several frames deep. Prefer the
        -- deepest container that owns a TitleBar so the whole list is not parsed as
        -- one giant quest when an outer ScrollingFrame wraps multiple cards.
        for _, d in ipairs(listHost:GetDescendants()) do
            if d:IsA("GuiObject") and d:FindFirstChild("TitleBar", true) then
                local hasNestedCard = false
                for _, nested in ipairs(d:GetDescendants()) do
                    if nested:IsA("GuiObject") and nested ~= d and nested:FindFirstChild("TitleBar", true) then
                        hasNestedCard = true; break
                    end
                end
                if not hasNestedCard then addBox(d) end
            end
        end
        if #boxes == 0 then
            for _, child in ipairs(listHost:GetChildren()) do addBox(child) end
        end
        if #boxes == 0 and ownerGui then
            Quests.PeekQuestMenu(ownerGui)
            for _, d in ipairs(listHost:GetDescendants()) do
                if d:IsA("GuiObject") and d:FindFirstChild("TitleBar", true) then addBox(d) end
            end
            if #boxes == 0 then for _, child in ipairs(listHost:GetChildren()) do addBox(child) end end
        end

        for _, box in ipairs(boxes) do
            local title, explicitReady = nil, false
            local tbObj = box:FindFirstChild("TitleBar", true)
            if tbObj then
                if tbObj:IsA("GuiObject") then
                    local c = tbObj.BackgroundColor3
                    if c.G > 0.55 and c.G > (c.R + 0.14) and c.G > (c.B + 0.14) then explicitReady = true end
                end
                if (tbObj:IsA("TextLabel") or tbObj:IsA("TextButton")) and tbObj.Text ~= "" then
                    title = tbObj.Text
                else
                    local inner = tbObj:FindFirstChildWhichIsA("TextLabel", true)
                    if inner and inner.Text ~= "" then title = inner.Text end
                end
            end

            local labels = {}
            for _, d in ipairs(box:GetDescendants()) do
                if d:IsA("TextLabel") and d.Text ~= "" then
                    local lo = d.LayoutOrder
                    if lo == 0 and d.Parent and d.Parent:IsA("GuiObject") then lo = d.Parent.LayoutOrder end
                    table.insert(labels, { Obj = d, Par = d.Parent, Y = d.AbsolutePosition.Y, LO = lo, Text = d.Text })
                end
            end
            if #labels > 0 then
                table.sort(labels, function(a, b)
                    if math.abs(a.Y - b.Y) > 1 then return a.Y < b.Y end
                    return a.LO < b.LO
                end)
                if not title then
                    for _, l in ipairs(labels) do
                        if not string.find(l.Text, "/", 1, true) then title = l.Text; break end
                    end
                    title = title or labels[1].Text
                end

                -- Check TitleBar text itself for "(Complete!)" / "Complete" / "Ready" before skipping title row
                if title then
                    local lowT = string.lower(title)
                    if string.find(lowT, "complete", 1, true) or string.find(lowT, "return to", 1, true) or string.find(lowT, "ready", 1, true) then
                        explicitReady = true
                    end
                end

                local npc = Quests.DetectNpcInText(title) or Quests.DetectNpcInText(box.Name)
                local rowMap, rowOrder = {}, {}

                for _, l in ipairs(labels) do
                    if l.Text == title then continue end
                    local low = string.lower(l.Text)
                    if not npc then npc = Quests.DetectNpcInText(l.Text) end
                    if string.find(low, "return to ", 1, true) or string.find(low, "talk to ", 1, true)
                        or string.find(low, "quest complete", 1, true) or string.find(low, "complete!", 1, true)
                        or string.find(low, "claim reward", 1, true) then
                        explicitReady = true
                    else
                        local rowKey = (l.Par and l.Par ~= box) and l.Par or l.Obj
                        if not rowMap[rowKey] then
                            rowMap[rowKey] = { Parts = {}, Container = rowKey }
                            table.insert(rowOrder, rowKey)
                        end
                        table.insert(rowMap[rowKey].Parts, l.Text)
                    end
                end

                local tasks, totalTasks, doneTasks = {}, 0, 0
                for _, rk in ipairs(rowOrder) do
                    local row = rowMap[rk]
                    local txt = table.concat(row.Parts, " ")
                    local low = string.lower(txt)
                    local isTask = string.find(txt, "/", 1, true) or string.find(low, "pollen", 1, true) or string.find(low, "goo", 1, true)
                        or string.find(low, "defeat", 1, true) or string.find(low, "collect", 1, true) or string.find(low, "feed", 1, true)
                        or string.find(low, "use ", 1, true) or string.find(low, "token", 1, true) or string.find(low, "convert", 1, true)
                        or string.find(low, "pop ", 1, true) or string.find(low, "share ", 1, true)
                    if isTask then
                        totalTasks += 1
                        local barDone = false
                        local c = row.Container
                        local fill = c and (c:FindFirstChild("FillBar") or c:FindFirstChild("Fill") or c:FindFirstChild("Bar"))
                        if (not fill) and c and c.Parent and c.Parent ~= box then
                            fill = c.Parent:FindFirstChild("FillBar") or c.Parent:FindFirstChild("Fill") or c.Parent:FindFirstChild("Bar")
                        end
                        if fill and fill:IsA("GuiObject") and fill.Size.X.Scale >= 0.995 then barDone = true end
                        if barDone or Quests.IsTaskLineDone(txt) then doneTasks += 1 else table.insert(tasks, txt) end
                    end
                end

                if title or totalTasks > 0 or explicitReady then
                    local isReady = explicitReady or (totalTasks > 0 and doneTasks >= totalTasks)
                    local qKey = (box.Name ~= "" and box.Name ~= "Frame" and box.Name ~= "QuestBox") and box.Name or title
                    if npc and qKey then Quests.RegisterQuestNpc(qKey, npc) end
                    table.insert(blocks, {
                        Npc = npc,
                        QuestName = qKey,
                        Title = title or qKey or "Quest",
                        Tasks = tasks,
                        RawTasks = {},
                        HasStatsProgress = false,
                        Ready = isReady,
                    })
                end
            end
        end
        return blocks
    end

    local function normQuestKey(s)
        if type(s) ~= "string" then return "" end
        local stripped = string.match(s, "^[^:]+:%s*(.+)$") or s
        stripped = string.gsub(stripped, "%s*%(%s*[Cc]omplete!?%s*%)", "")
        return string.lower(string.gsub(stripped, "%s+", " "))
    end

    function Quests.ScanActiveTasks(force)
        local now = os.clock()
        if not force and (now - State.LastQuestLogScan) < 2.0 then return end
        State.LastQuestLogScan = now

        local prevQuestField = State.QuestTargetField
        State.QuestTargetField = nil
        State.QuestTargetMob = nil
        State.QuestTargetGoo = false
        State.QuestTargetFeedItem = nil
        State.QuestTargetUseItem = nil
        State.QuestNeedsToys = {}
        State._questActiveByNpc = {}
        State._questReadyList = {}

        local stats = Quests.GetStats()
        local rawBlocks = Quests.ScanFromStats(stats)
        local guiBlocks = Quests.ScanFromGui()

        for _, gb in ipairs(guiBlocks) do
            if gb.Npc then State._questActiveByNpc[gb.Npc] = true end
        end

        if #rawBlocks == 0 then
            rawBlocks = guiBlocks
        elseif #guiBlocks > 0 then
            local byKey = {}
            for _, gb in ipairs(guiBlocks) do
                byKey[string.lower(gb.Title or "")] = gb
                byKey[string.lower(gb.QuestName or "")] = gb
                byKey[normQuestKey(gb.Title)] = gb
                byKey[normQuestKey(gb.QuestName)] = gb
            end
            for _, rb in ipairs(rawBlocks) do
                local k1 = string.lower(rb.Title or "")
                local k2 = string.lower(rb.QuestName or "")
                local k3 = normQuestKey(rb.Title)
                local k4 = normQuestKey(rb.QuestName)
                local match = byKey[k1] or byKey[k2] or byKey[k3] or byKey[k4]
                if not match and k3 ~= "" then
                    for _, gb in ipairs(guiBlocks) do
                        local gk = string.lower(gb.Title or "")
                        if gk ~= "" and (string.find(gk, k3, 1, true) or string.find(k3, normQuestKey(gb.Title), 1, true)) then
                            match = gb; break
                        end
                    end
                end
                if match then
                    if (not rb.HasStatsProgress or #rb.Tasks == 0) and (#match.Tasks > 0 or match.Ready) then
                        rb.Tasks = match.Tasks
                        if not rb.HasStatsProgress then rb.RawTasks = {} end
                    end
                    if not rb.Npc and match.Npc then
                        rb.Npc = match.Npc
                        Quests.RegisterQuestNpc(rb.QuestName, match.Npc)
                    end
                    if match.Ready then rb.Ready = true end
                end
            end
        end

        local questBlocks, unmappedCount = {}, 0
        for _, b in ipairs(rawBlocks) do
            local npc = b.Npc
            if npc then
                State._questActiveByNpc[npc] = true
            else
                unmappedCount += 1
            end
            local lowTitle = string.lower(b.Title or "")
            if Config.IgnoreBeesmasQuests and (npc == "Bee Bear" or string.find(lowTitle, "beesmas", 1, true)) then continue end
            -- Always allow completed (Ready) quests to turn in when QuestTurnInAll is enabled!
            local allowReadyTurnIn = b.Ready and Config.QuestTurnInAll
            if npc and (not Quests.IsNpcEnabled(npc)) and (not allowReadyTurnIn) then continue end
            b.Priority = (b.Ready and 200 or 0) + ((npc == Config.QuestPriorityNpc) and 100 or (npc and 50 or 20))
            table.insert(questBlocks, b)
        end
        State._questTotalActive = #rawBlocks
        State._questUnmappedActive = unmappedCount
        table.sort(questBlocks, function(a, b) return a.Priority > b.Priority end)

        local readyList, summaryLines = {}, {}
        local pickedField, pickedMob, pickedGoo, pickedFeed, pickedUseItem = nil, nil, false, nil, nil

        for _, qb in ipairs(questBlocks) do
            if qb.Ready then
                table.insert(readyList, qb)
                table.insert(summaryLines, "[READY] " .. (qb.Npc or "NPC") .. " — " .. qb.Title)
            else
                local lineHead = qb.Tasks[1] or "In progress"
                table.insert(summaryLines, (qb.Npc or "Quest") .. ": " .. lineHead)

                for _, tDef in ipairs(qb.RawTasks or {}) do
                    local tType = string.lower(tostring(tDef.Type or ""))
                    if not pickedMob and Config.QuestDefeatMobs and (string.find(tType, "monster", 1, true) or string.find(tType, "defeat", 1, true)) then
                        local mt = tostring(tDef.MonsterType or tDef.Monster or "")
                        if mt ~= "" then pickedMob = mt end
                    end
                    if not pickedFeed and Config.QuestFeedBees and string.find(tType, "feed", 1, true) then
                        pickedFeed = tostring(tDef.Treat or tDef.Item or tDef.Food or "Treat")
                    end
                    if not pickedUseItem and Config.QuestUseItems and string.find(tType, "item", 1, true) and type(tDef.Item) == "string" then
                        pickedUseItem = tDef.Item
                    end
                    if Config.QuestUseToys and string.find(tType, "toy", 1, true) and type(tDef.Toy or tDef.ToyName) == "string" then
                        table.insert(State.QuestNeedsToys, tDef.Toy or tDef.ToyName)
                    end
                    if not pickedField then
                        local zoneField = (type(tDef.Zone) == "string" and (Farm.FieldPart(tDef.Zone) and tDef.Zone or Quests.MatchFieldInText(tDef.Zone))) or nil
                        local colorField = (type(tDef.Color) == "string" and Quests.MatchFieldInText(tDef.Color)) or nil
                        if Config.QuestCollectGoo and string.find(tType, "goo", 1, true) then
                            pickedGoo = true
                            pickedField = zoneField or colorField or Config.SelectedField
                        elseif Config.QuestCollectPollen and (string.find(tType, "pollen", 1, true) or string.find(tType, "token", 1, true)) then
                            pickedField = zoneField or colorField
                                or (type(tDef.TokenType) == "string" and Quests.MatchFieldInText(tDef.TokenType))
                                or (type(tDef.Description) == "string" and Quests.MatchFieldInText(tDef.Description))
                                or (string.find(tType, "pollen", 1, true) and Config.SelectedField or nil)
                        end
                    end
                end

                for _, tLine in ipairs(qb.Tasks) do
                    local low = string.lower(tLine)
                    if not pickedMob and Config.QuestDefeatMobs and (string.find(low, "defeat", 1, true) or string.find(low, "kill", 1, true) or string.find(low, "slay", 1, true)) then
                        for _, mp in ipairs(Quests.MobPatterns) do
                            if string.find(low, mp[1], 1, true) then pickedMob = mp[2]; break end
                        end
                    end
                    if not pickedFeed and Config.QuestFeedBees and string.find(low, "feed", 1, true) then
                        pickedFeed = "Treat"
                        for _, fp in ipairs(Quests.FeedPatterns) do
                            if string.find(low, fp[1], 1, true) then pickedFeed = fp[2]; break end
                        end
                    end
                    if not pickedUseItem and Config.QuestUseItems and string.find(low, "use ", 1, true) then
                        for _, ip in ipairs(Quests.ItemPatterns) do
                            if string.find(low, ip[1], 1, true) then pickedUseItem = ip[2]; break end
                        end
                    end
                    if Config.QuestUseToys then
                        for _, tp in ipairs(Quests.ToyPatterns) do
                            if string.find(low, tp[1], 1, true) then table.insert(State.QuestNeedsToys, tp[2]) end
                        end
                    end
                    if not pickedField then
                        if Config.QuestCollectGoo and string.find(low, "goo", 1, true) then
                            pickedGoo = true
                            pickedField = Quests.MatchFieldInText(tLine) or Config.SelectedField
                        elseif Config.QuestCollectPollen and (string.find(low, "pollen", 1, true) or string.find(low, "token", 1, true)) then
                            pickedField = Quests.MatchFieldInText(tLine) or (string.find(low, "pollen", 1, true) and Config.SelectedField or nil)
                        end
                    end
                end
            end
        end

        if prevQuestField and pickedField and prevQuestField ~= pickedField then
            State.FieldWaypoint = nil; State.SprinklerPlaced = false
        end
        State.QuestTargetField = pickedField
        State.QuestTargetMob = pickedMob
        State.QuestTargetGoo = pickedGoo
        State.QuestTargetFeedItem = pickedFeed
        State.QuestTargetUseItem = pickedUseItem
        State._questReadyList = readyList

        if #readyList > 0 then
            local names = {}
            for _, r in ipairs(readyList) do table.insert(names, r.Npc or r.Title) end
            State.QuestStatusText = "Ready Turn-In: " .. table.concat(names, ", ")
        elseif pickedMob then
            State.QuestStatusText = "Hunt: " .. pickedMob .. (pickedField and (" | Next: " .. pickedField) or "")
        elseif pickedField then
            State.QuestStatusText = (pickedGoo and "Goo @ " or "Pollen @ ") .. pickedField
        else
            State.QuestStatusText = string.format("Scanning (%d completed)", State.QuestCompletedCount)
        end
        State.QuestActiveSummary = (#summaryLines > 0) and table.concat(summaryLines, "\n") or "No active incomplete quests found"
    end

    function Quests.GetTargetField()
        Quests.ScanActiveTasks(false)
        return State.QuestTargetField
    end

    function Quests.NextSingleQuestForNpc(npcName, stats)
        local defs = Quests.NpcQuestDefs[npcName]
        if not defs or #defs.Singles == 0 then return nil end
        local comp = (type(stats) == "table" and type(stats.Quests) == "table" and stats.Quests.Completed) or {}
        local activeSet = {}
        local activeQuests = Quests.GetActiveQuestTable(stats)
        if type(activeQuests) == "table" then
            for k, a in pairs(activeQuests) do
                local n = (type(a) == "table" and (a.Name or a.Quest)) or (type(a) == "string" and a) or (type(k) == "string" and k) or nil
                if n then activeSet[n] = true end
            end
        end
        for _, qName in ipairs(defs.Singles) do
            if not comp[qName] and not activeSet[qName] then return qName end
        end
        return nil
    end

    function Quests.FireRemotesForNpc(npcName, readyQuestName, doComplete, doAccept)
        local qcPool = Util.Remote("QuestComplete")
        local qcSingle = Util.Remote("QuestCompleteAlt")
        local qaPool = Util.Remote("QuestAccept")
        local qaSingle = Util.Remote("QuestAcceptAlt")

        local pools = (npcName and Quests.NpcQuestDefs[npcName] and #Quests.NpcQuestDefs[npcName].Pools > 0)
            and Quests.NpcQuestDefs[npcName].Pools or (npcName and Quests.PoolAliases[npcName]) or nil
        local fired = false

        if doComplete then
            if readyQuestName and readyQuestName ~= "" then
                Util.Call(qcSingle, readyQuestName); fired = true
            end
            if pools then
                for _, poolName in ipairs(pools) do Util.Call(qcPool, poolName); fired = true end
            end
            if fired then task.wait(0.35) end
        end

        if doAccept and npcName and (doComplete or not State._questActiveByNpc[npcName]) then
            local accepted = false
            if pools then
                for _, poolName in ipairs(pools) do Util.Call(qaPool, poolName); accepted = true end
            end
            local nextSingle = Quests.NextSingleQuestForNpc(npcName, Quests.GetStats())
            if nextSingle then Util.Call(qaSingle, nextSingle); accepted = true end
            if accepted then fired = true; task.wait(0.35) end
        end
        return fired
    end

    function Quests.IsQuestStillActive(qName)
        if not qName or qName == "" then return false end
        local targetNorm = normQuestKey(qName)
        local st = Quests.GetStats()
        if type(st) == "table" and type(st.Quests) == "table" and type(st.Quests.Active) == "table" then
            for k, a in pairs(st.Quests.Active) do
                local n = (type(a) == "table" and (a.Name or a.Quest)) or (type(a) == "string" and a) or (type(k) == "string" and k) or nil
                if n and (n == qName or normQuestKey(n) == targetNorm) then return true end
            end
            return false
        end
        for _, gb in ipairs(Quests.ScanFromGui()) do
            if normQuestKey(gb.QuestName) == targetNorm or normQuestKey(gb.Title) == targetNorm then return true end
        end
        return nil
    end

    Quests.NpcRequirements = {
        ["Black Bear"]   = { MinBees = 0 },
        ["Mother Bear"]  = { MinBees = 0 },
        ["Brown Bear"]   = { MinBees = 0 },
        ["Panda Bear"]   = { MinBees = 5 },
        ["Science Bear"] = { MinBees = 10 },
        ["Dapper Bear"]  = { MinBees = 10 },
        ["Polar Bear"]   = { MinBees = 15 },
        ["Onett"]        = { MinBees = 30 },
        ["Spirit Bear"]  = { MinBees = 35 },
        ["Bucko Bee"]    = { MinBees = 0, NeedColor = "Blue", NeedColorCount = 4, NeedTranslator = true },
        ["Riley Bee"]    = { MinBees = 0, NeedColor = "Red",  NeedColorCount = 4, NeedTranslator = true },
        ["Bee Bear"]     = { MinBees = 0, RequireInWorkspace = true },
    }

    local BLUE_BEES = {
        ["Cool Bee"] = true, ["Bumble Bee"] = true, ["Bucko Bee"] = true, ["Bubble Bee"] = true,
        ["Diamond Bee"] = true, ["Frosty Bee"] = true, ["Ninja Bee"] = true, ["Cobalt Bee"] = true,
        ["Tadpole Bee"] = true, ["Buoyant Bee"] = true,
    }
    local RED_BEES = {
        ["Rad Bee"] = true, ["Rascal Bee"] = true, ["Riley Bee"] = true, ["Fire Bee"] = true,
        ["Rage Bee"] = true, ["Shy Bee"] = true, ["Demon Bee"] = true, ["Crimson Bee"] = true,
        ["Spicy Bee"] = true, ["Precise Bee"] = true,
    }

    function Quests.GetFastBeeCount(stats)
        if (tonumber(State.HiveBeeCount) or 0) <= 0 and Hive and Hive.ScanBees then
            pcall(Hive.ScanBees, false)
        end
        local best = tonumber(State.HiveBeeCount) or 0
        if type(stats) == "table" then
            if type(stats.Honeycomb) == "table" then
                local n = 0
                for _, col in pairs(stats.Honeycomb) do
                    if type(col) == "table" then
                        for _, cell in pairs(col) do
                            if type(cell) == "table" and cell.Type and cell.Type ~= "" and cell.Type ~= "Empty" then
                                n += 1
                            end
                        end
                    end
                end
                if n > best then best = n end
            end
            if type(stats.BeeTypes) == "table" then
                local n = 0
                for _, cnt in pairs(stats.BeeTypes) do
                    if type(cnt) == "number" and cnt > 0 then n += cnt end
                end
                if n > best then best = n end
            end
        end
        return best
    end

    function Quests.GetDiscoveredColorCount(stats, color)
        local ref = (color == "Blue") and BLUE_BEES or RED_BEES
        local seen = {}
        local hasSource = false

        local function addBeeName(raw)
            if type(raw) ~= "string" or raw == "" then return end
            local clean = string.gsub(raw, "^Gifted%s+", "")
            if ref[clean] then
                seen[clean] = true
            elseif ref[clean .. " Bee"] then
                seen[clean .. " Bee"] = true
            end
        end

        if type(stats) == "table" then
            local disc = stats.DiscoveredBees or stats.BeeTypes
            if type(disc) == "table" then
                hasSource = true
                for k, v in pairs(disc) do
                    if type(k) == "string" then
                        if v == true or (type(v) == "number" and v > 0) then addBeeName(k) end
                    elseif type(v) == "string" then
                        addBeeName(v)
                    end
                end
            end
            if type(stats.Honeycomb) == "table" then
                hasSource = true
                for _, col in pairs(stats.Honeycomb) do
                    if type(col) == "table" then
                        for _, cell in pairs(col) do
                            if type(cell) == "table" and type(cell.Type) == "string" then
                                addBeeName(cell.Type)
                            end
                        end
                    end
                end
            end
        end

        -- Also check physical hive cells in workspace if claimed
        if Hive and Hive.MyModel then
            local h = Hive.MyModel()
            local cells = h and h:FindFirstChild("Cells")
            if cells then
                hasSource = true
                for _, cell in ipairs(cells:GetChildren()) do
                    local ct = cell:FindFirstChild("CellType")
                    if ct and ct:IsA("StringValue") and ct.Value ~= "" and ct.Value ~= "Empty" then
                        addBeeName(ct.Value)
                    end
                end
            end
        end

        if not hasSource then return nil end
        local count = 0
        for _ in pairs(seen) do count += 1 end
        return count
    end

    function Quests.HasTranslatorAccess(npcName, stats)
        if type(stats) ~= "table" then return nil end
        if type(stats.NPCs) == "table" then
            local nd = stats.NPCs[npcName]
            if type(nd) == "table" and (nd.Translated == true or nd.Translator == true or nd.HasTranslator == true) then
                return true
            end
        end
        if type(stats.TranslatedNPCs) == "table" then
            if stats.TranslatedNPCs[npcName] == true then return true end
            for _, v in pairs(stats.TranslatedNPCs) do
                if v == npcName then return true end
            end
        end
        local comp = type(stats.Quests) == "table" and stats.Quests.Completed
        if type(comp) == "table" then
            local lowNpc = string.lower(npcName)
            for k, v in pairs(comp) do
                local qn = (type(k) == "string" and k) or (type(v) == "string" and v) or ""
                if qn ~= "" and string.find(string.lower(qn), lowNpc, 1, true) then
                    return true
                end
            end
        end
        if type(stats.Eggs) == "table" and (tonumber(stats.Eggs.Translator) or 0) > 0 then
            return true
        end
        return false
    end

    function Quests.NpcExistsInWorld(npcName)
        local npcsFolder = workspace:FindFirstChild("NPCs")
        if not npcsFolder then return false end
        local lowTarget = string.lower(npcName)
        for _, child in ipairs(npcsFolder:GetChildren()) do
            local lowN = string.lower(child.Name)
            if lowN == lowTarget or string.find(lowN, lowTarget, 1, true) then
                return true
            end
        end
        return false
    end

    function Quests.CanTakeNpcQuest(npcName, stats)
        local req = Quests.NpcRequirements[npcName]
        if not req then return true, "ok" end

        if req.RequireInWorkspace and not Quests.NpcExistsInWorld(npcName) then
            return false, "not in workspace"
        end

        local bees = Quests.GetFastBeeCount(stats)
        if (req.MinBees or 0) > 0 and bees < req.MinBees then
            return false, string.format("need %d bees (have %d)", req.MinBees, bees)
        end

        if req.NeedColor then
            local cCount = Quests.GetDiscoveredColorCount(stats, req.NeedColor)
            if cCount ~= nil and cCount < (req.NeedColorCount or 4) then
                return false, string.format("need %d %s bees (have %d)", req.NeedColorCount or 4, req.NeedColor, cCount)
            end
        end

        if req.NeedTranslator then
            local hasTr = Quests.HasTranslatorAccess(npcName, stats)
            if hasTr == false then
                return false, "no translator"
            end
        end

        local defs = Quests.NpcQuestDefs[npcName]
        local aliases = Quests.PoolAliases[npcName]
        local hasPools = (defs and type(defs.Pools) == "table" and #defs.Pools > 0) or (type(aliases) == "table" and #aliases > 0)
        if not hasPools and defs and type(defs.Singles) == "table" and #defs.Singles > 0 then
            if Quests.NextSingleQuestForNpc(npcName, stats) == nil then
                return false, "all quests completed"
            end
        end

        return true, "ok"
    end

    function Quests.TurnInEntry(entry)
        State.QuestNpcNextTry = State.QuestNpcNextTry or {}
        State._questActiveByNpc = State._questActiveByNpc or {}
        local npcName = entry.Npc or Quests.DetectNpcInText(entry.Title) or Quests.DetectNpcInText(entry.QuestName)
        local qName = entry.QuestName
        local doAccept = (not npcName) or Quests.IsNpcEnabled(npcName)

        -- 1. Try instant remote completion first
        if npcName or qName then
            Quests.FireRemotesForNpc(npcName, qName, true, doAccept)
            task.wait(0.45)
        end

        local stillActive = Quests.IsQuestStillActive(qName)
        if stillActive == nil then stillActive = true end

        -- 2. If quest is still active (most story/bear quests require talking in person), travel to NPC & talk!
        local talked = false
        if stillActive and npcName and Config.QuestTravelToNpc then
            talked = select(1, Quests.TalkToNpc(npcName, 14))
            -- Fire completion/acceptance remotes again right beside the NPC
            Quests.FireRemotesForNpc(npcName, qName, true, doAccept)
            task.wait(0.45)
            local check2 = Quests.IsQuestStillActive(qName)
            if check2 ~= nil then stillActive = check2 else stillActive = false end
            -- If dialog ended after turn-in and we want the next quest, talk once more only if NPC can give one
            if (not stillActive) and doAccept and (not State._questActiveByNpc[npcName]) and Quests.CanTakeNpcQuest(npcName, Quests.GetStats()) then
                task.wait(0.25)
                Quests.TalkToNpc(npcName)
            end
        end

        if (not stillActive) or talked then
            State.QuestCompletedCount = (State.QuestCompletedCount or 0) + 1
            if npcName then State.QuestNpcNextTry[npcName] = 0 end
            local label = npcName or qName or "Quest"
            Util.PushProgLog("Quest turn-in: " .. label)
            if Config.WebhookQuestDone and Webhook and Webhook.SendInstantEvent then
                Webhook.SendInstantEvent("✅ Quest Completed", "**" .. tostring(label) .. "**\nTotal Done: **" .. tostring(State.QuestCompletedCount) .. "**", 3066993)
            end
        end
    end

    function Quests.Step(force)
        local enabled = Config.AutoQuests or (Config.AutoProgress and Config.ProgAutoQuests)
        if not enabled and not force then return end
        if State.IsConverting or State.LastBossActive or State.BossLootActive or State.LastPuffActive or State.PuffLootActive or State.LastFireflyActive or State.FireflyLootActive or State.BoostActive or State.DispatchLock or State.FreeFlying then return end

        State.QuestNpcNextTry = State.QuestNpcNextTry or {}
        State.QuestNpcRemoteNextTry = State.QuestNpcRemoteNextTry or {}
        State._questActiveByNpc = State._questActiveByNpc or {}

        Quests.ScanActiveTasks(force)
        local now = os.clock()

        local ready = State._questReadyList
        if ready and #ready > 0 then
            Util.WithDispatchLock(function()
                Nav.Stop()
                for _, entry in ipairs(ready) do
                    if State.Unloaded or State.FreeFlying then break end
                    Quests.TurnInEntry(entry)
                end
            end)
            Quests.ScanActiveTasks(true)
            return
        end

        if force or (now - (State.LastQuestCheck or 0)) >= 35 then
            State.LastQuestCheck = now
            local stats = Quests.GetStats()
            local npcs = Quests.GetEnabledNpcs()

            -- Fast pre-flight filter: skip locked zones, missing Translator, missing seasonal NPCs, or completed questlines without flying
            local eligible = {}
            for _, npc in ipairs(npcs) do
                if not State._questActiveByNpc[npc] then
                    local okNpc, reason = Quests.CanTakeNpcQuest(npc, stats)
                    if okNpc then
                        table.insert(eligible, npc)
                    else
                        if (State.QuestNpcNextTry[npc] or 0) < now then
                            local skipSec = (reason == "all quests completed" or reason == "not in workspace") and 1800 or 300
                            State.QuestNpcNextTry[npc] = now + skipSec
                            Util.PushProgLog("Quest skip (" .. reason .. "): " .. npc)
                        end
                    end
                end
            end

            local anyFired = false
            for _, npc in ipairs(eligible) do
                if State.Unloaded or State.FreeFlying then break end
                local remoteRetryAt = State.QuestNpcRemoteNextTry[npc] or 0
                if (not State._questActiveByNpc[npc]) and now >= remoteRetryAt then
                    if Quests.FireRemotesForNpc(npc, nil, false, true) then
                        anyFired = true
                        State.QuestNpcRemoteNextTry[npc] = os.clock() + 60
                    end
                end
            end
            if anyFired then
                task.wait(0.55)
                Quests.ScanActiveTasks(true)
            end

            if Config.QuestTravelToNpc then
                for _, npc in ipairs(eligible) do
                    if State.Unloaded or State.FreeFlying then break end
                    local retryAt = State.QuestNpcNextTry[npc] or 0
                    if (not State._questActiveByNpc[npc]) and now >= retryAt then
                        local hasAlert = Quests.NpcHasAlert(npc)
                        if not Quests.NpcExistsInWorld(npc) then
                            State.QuestNpcNextTry[npc] = os.clock() + 1800
                        elseif hasAlert == false and npc ~= "Polar Bear" then
                            State.QuestNpcNextTry[npc] = os.clock() + 90
                        else
                            local beforeTotal = State._questTotalActive or 0
                            local talked, dialogText = false, ""
                            Util.WithDispatchLock(function()
                                Nav.Stop()
                                talked, dialogText = Quests.TalkToNpc(npc, 6)
                            end)
                            task.wait(0.45)
                            Quests.ScanActiveTasks(true)

                            if State._questActiveByNpc[npc] then
                                State.QuestNpcNextTry[npc] = os.clock() + 60
                            elseif (State._questTotalActive or 0) > beforeTotal then
                                State._questActiveByNpc[npc] = true
                                State.QuestNpcNextTry[npc] = os.clock() + 300
                            elseif Quests.DialogMeansUnavailable(dialogText) then
                                State.QuestNpcNextTry[npc] = os.clock() + 3600
                                Util.PushProgLog("NPC locked; skip for 60m: " .. npc)
                            elseif talked or Quests.DialogMeansBusy(dialogText) then
                                State.QuestNpcNextTry[npc] = os.clock() + 420
                            else
                                State.QuestNpcNextTry[npc] = os.clock() + 900
                                Util.PushProgLog("NPC unavailable; skip for 15m: " .. npc)
                            end
                            break
                        end
                    end
                end
            end
        end

        if enabled and Config.QuestFeedBees and State.QuestTargetFeedItem and (now - (State.LastQuestFeed or 0)) >= 4.0 then
            if not State.HiveSampleCell and Hive and Hive.ScanBees then pcall(Hive.ScanBees, true) end
            if type(State.HiveSampleCell) == "table" and State.HiveSampleCell[1] ~= nil and State.HiveSampleCell[2] ~= nil then
                State.LastQuestFeed = now
                Util.Call(Util.Remote("ConstructCell"), State.HiveSampleCell[1], State.HiveSampleCell[2], State.QuestTargetFeedItem, 5, false)
            end
        end
    end

    function Items.RunQuests()
        Quests.Step(false)
    end

    Prog = {}
    Prog.Weights = { Collector = 10, Mask = 9, Backpack = 8, Sprinkler = 8, Boots = 7, Belt = 6, GuardL = 6, GuardR = 6, Glider = 5 }

    -- Blue Hive Meta Progression Catalog (exact BSS costs + real crafting material requirements)
    Prog.GearCatalog = {
        Collector = {
            { Name = "Scooper",          Category = "Collector", Cost = 0,             MinBees = 0 },
            { Name = "Rake",             Category = "Collector", Cost = 800,           MinBees = 0 },
            { Name = "Vacuum",           Category = "Collector", Cost = 14000,         MinBees = 0 },
            { Name = "Pulsar",           Category = "Collector", Cost = 125000,        MinBees = 5 },
            { Name = "Honey Dipper",     Category = "Collector", Cost = 1500000,       MinBees = 10 },
            { Name = "Bubble Wand",      Category = "Collector", Cost = 3500000,       MinBees = 10 },
            { Name = "Golden Rake",      Category = "Collector", Cost = 20000000,      MinBees = 15 },
            { Name = "Porcelain Dipper", Category = "Collector", Cost = 150000000,     MinBees = 25 },
            { Name = "Petal Wand",       Category = "Collector", Cost = 1500000000,    MinBees = 35, Mats = { SpiritPetal = 1, StarJelly = 10, Glitter = 25, Enzymes = 75 }, Craft = "Enzymes" },
            { Name = "Tide Popper",      Category = "Collector", Cost = 2500000000000, MinBees = 45, Shop = "BlueHQ", Mats = { BlueExtract = 1500, Stinger = 150, TropicalDrink = 150, SwirledWax = 75, SuperSmoothie = 50 }, Craft = "Blue Extract" },
        },
        Backpack = {
            { Name = "Pouch",                 Category = "Accessory", Cost = 0,           MinBees = 0 },
            { Name = "Jar",                   Category = "Accessory", Cost = 650,         MinBees = 0 },
            { Name = "Backpack",              Category = "Accessory", Cost = 5500,        MinBees = 0 },
            { Name = "Canister",              Category = "Accessory", Cost = 22000,       MinBees = 0 },
            { Name = "Mega-Jug",              Category = "Accessory", Cost = 50000,       MinBees = 5 },
            { Name = "Compressor",            Category = "Accessory", Cost = 160000,      MinBees = 5 },
            { Name = "Elite Barrel",          Category = "Accessory", Cost = 650000,      MinBees = 10 },
            { Name = "Port-O-Hive",           Category = "Accessory", Cost = 1250000,     MinBees = 10 },
            { Name = "Blue Port-O-Hive",      Category = "Accessory", Cost = 12500000,    MinBees = 15, Shop = "BlueHQ" },
            { Name = "Porcelain Port-O-Hive", Category = "Accessory", Cost = 250000000,   MinBees = 25, Mats = { Glitter = 3, SoftWax = 3, MoonCharm = 10 }, Craft = "Glitter" },
            { Name = "Coconut Canister",      Category = "Accessory", Cost = 25000000000, MinBees = 35, Mats = { Coconut = 250, TropicalDrink = 150, BlueExtract = 150, RedExtract = 150 }, Craft = "Tropical Drink" },
        },
        Mask = {
            { Name = "Helmet",            Category = "Accessory", Cost = 30000,      MinBees = 5 },
            { Name = "Propeller Hat",     Category = "Accessory", Cost = 2500000,    MinBees = 10 },
            { Name = "Beekeeper's Mask",  Category = "Accessory", Cost = 20000000,   MinBees = 25 },
            { Name = "Honey Mask",         Category = "Accessory", Cost = 100000000,  MinBees = 25, Mats = { Treat = 9999, Oil = 50, Enzymes = 25, GoldEgg = 5 }, Craft = "Oil" },
            { Name = "Bubble Mask",       Category = "Accessory", Cost = 100000000,  MinBees = 15, Shop = "BlueHQ", Mats = { Blueberry = 500, BlueExtract = 50, Oil = 25, Glitter = 15 }, Craft = "Blue Extract" },
            { Name = "Diamond Mask",      Category = "Accessory", Cost = 5000000000, MinBees = 30, Mats = { Diamond = 5, BlueExtract = 250, Oil = 150, Glitter = 100 }, Craft = "Blue Extract" },
        },
        Boots = {
            { Name = "Basic Boots",       Category = "Accessory", Cost = 4400,         MinBees = 0 },
            { Name = "Hiking Boots",      Category = "Accessory", Cost = 2200000,      MinBees = 10 },
            { Name = "Beekeeper's Boots", Category = "Accessory", Cost = 15000000,     MinBees = 25, Mats = { Oil = 5, RedExtract = 3, BlueExtract = 3 }, Craft = "Oil" },
            { Name = "Coconut Clogs",     Category = "Accessory", Cost = 10000000000,  MinBees = 35, Mats = { Coconut = 150, TropicalDrink = 50, Glue = 100, Oil = 100 }, Craft = "Oil" },
            { Name = "Gummy Boots",       Category = "Accessory", Cost = 100000000000, MinBees = 45, RequiresOwned = "Tide Popper", Mats = { Glue = 500, Glitter = 250, RedExtract = 250, BlueExtract = 250 }, Craft = "Glue" },
        },
        Belt = {
            { Name = "Belt Pocket",    Category = "Accessory", Cost = 14000,       MinBees = 0 },
            { Name = "Belt Bag",       Category = "Accessory", Cost = 440000,      MinBees = 10 },
            { Name = "Mondo Belt Bag", Category = "Accessory", Cost = 12400000,    MinBees = 25 },
            { Name = "Honeycomb Belt", Category = "Accessory", Cost = 75000000,    MinBees = 25, Mats = { Enzymes = 50, Glue = 50, Oil = 25 }, Craft = "Enzymes" },
            { Name = "Petal Belt",     Category = "Accessory", Cost = 15000000000, MinBees = 35, Mats = { SpiritPetal = 1, StarJelly = 25, Glitter = 50, Glue = 100 }, Craft = "Glue" },
        },
        GuardL = {
            { Name = "Brave Guard",      Category = "Accessory", Cost = 300000,    MinBees = 5 },
            { Name = "Blue Guard",       Category = "Accessory", Cost = 1000000,   MinBees = 10 },
            { Name = "Elite Blue Guard", Category = "Accessory", Cost = 5000000,   MinBees = 15 },
            { Name = "Bucko Guard",      Category = "Accessory", Cost = 30000000,  MinBees = 20, Shop = "BlueHQ", Mats = { BlueExtract = 10, Blueberry = 100, Glue = 5, MoonCharm = 75 }, Craft = "Blue Extract" },
            { Name = "Cobalt Guard",     Category = "Accessory", Cost = 200000000, MinBees = 25, Shop = "BlueHQ", Mats = { BlueExtract = 100, Stinger = 100, Enzymes = 50, Glitter = 25 }, Craft = "Blue Extract" },
        },
        GuardR = {
            { Name = "Hasty Guard",     Category = "Accessory", Cost = 300000,    MinBees = 5 },
            { Name = "Red Guard",       Category = "Accessory", Cost = 1000000,   MinBees = 10 },
            { Name = "Elite Red Guard", Category = "Accessory", Cost = 5000000,   MinBees = 15 },
            { Name = "Riley Guard",     Category = "Accessory", Cost = 30000000,  MinBees = 20, Shop = "RedHQ", Mats = { RedExtract = 10, Strawberry = 100, Glue = 5, Stinger = 25 }, Craft = "Red Extract" },
            { Name = "Crimson Guard",   Category = "Accessory", Cost = 200000000, MinBees = 25, Shop = "RedHQ", Mats = { RedExtract = 100, Stinger = 100, Oil = 50, Glitter = 25 }, Craft = "Red Extract" },
        },
        Glider = {
            { Name = "Parachute", Category = "Parachute", Cost = 50000,  MinBees = 5 },
            { Name = "Glider",    Category = "Parachute", Cost = 500000, MinBees = 25 },
        },
        Sprinkler = {
            { Name = "Basic Sprinkler",       Category = "Sprinkler", Cost = 111111,      MinBees = 10, MinBadgeTier = 0, MinBadgeCount = 0 },
            { Name = "Silver Soakers",        Category = "Sprinkler", Cost = 1111111,     MinBees = 10, MinBadgeTier = 3, MinBadgeCount = 10 },
            { Name = "Golden Gushers",        Category = "Sprinkler", Cost = 33333333,    MinBees = 10, MinBadgeTier = 4, MinBadgeCount = 3 },
            { Name = "Diamond Drenchers",     Category = "Sprinkler", Cost = 444444444,   MinBees = 10, MinBadgeTier = 4, MinBadgeCount = 10 },
            { Name = "The Supreme Saturator", Category = "Sprinkler", Cost = 55555555555, MinBees = 10, MinBadgeTier = 5, MinBadgeCount = 10 },
        },
    }

    -- Extra non-catalog items recognized for owned/tier detection
    Prog.ExtraAliases = {
        clippers = { Slot = "Collector", Index = 2 },
        magnet = { Slot = "Collector", Index = 2 },
        superscooper = { Slot = "Collector", Index = 3 },
        electromagnet = { Slot = "Collector", Index = 4 },
        scissors = { Slot = "Collector", Index = 4 },
        sparkstaff = { Slot = "Collector", Index = 7 },
        scythe = { Slot = "Collector", Index = 6 },
        darkscythe = { Slot = "Collector", Index = 10 },
        gummyballer = { Slot = "Collector", Index = 10 },
        redportohive = { Slot = "Backpack", Index = 9 },
        lookerguard = { Slot = "GuardL", Index = 1 },
        bomberguard = { Slot = "GuardR", Index = 1 },
        honeymask = { Slot = "Mask", Index = 4 },
        firemask = { Slot = "Mask", Index = 4 },
        gummymask = { Slot = "Mask", Index = 6 },
        demonmask = { Slot = "Mask", Index = 6 },
        basicparachute = { Slot = "Glider", Index = 1 },
        mountaintopglider = { Slot = "Glider", Index = 2 },
        supremesaturator = { Slot = "Sprinkler", Index = 5 },
    }

    Prog.PlanterCatalog = {
        { Name = "Plastic Planter",      Category = "Planter", Cost = 750000,        MinBees = 10, Shop = "DapperBear", Mats = { MagicBean = 3, SoftWax = 1 }, Craft = "Soft Wax" },
        { Name = "Candy Planter",        Category = "Planter", Cost = 5000000,       MinBees = 10, Shop = "DapperBear", Mats = { Gumdrops = 50, SoftWax = 5, MagicBean = 5 }, Craft = "Soft Wax" },
        { Name = "Blue Clay Planter",    Category = "Planter", Cost = 10000000,      MinBees = 10, Shop = "BlueHQ",     Mats = { BlueExtract = 15, SoftWax = 20, MagicBean = 5 }, Craft = "Blue Extract" },
        { Name = "Red Clay Planter",     Category = "Planter", Cost = 10000000,      MinBees = 10, Shop = "RedHQ",      Mats = { RedExtract = 15, SoftWax = 20, MagicBean = 5 }, Craft = "Red Extract" },
        { Name = "Tacky Planter",        Category = "Planter", Cost = 50000000,      MinBees = 15, Shop = "DapperBear", Mats = { Glue = 15, HardWax = 1, SoftWax = 20, MagicBean = 10 }, Craft = "Glue" },
        { Name = "Pesticide Planter",    Category = "Planter", Cost = 75000000,      MinBees = 20, Shop = "DapperBear", Mats = { Neonberry = 25, Glue = 15, CausticWax = 3, HardWax = 10 }, Craft = "Hard Wax" },
        { Name = "Hydroponic Planter",   Category = "Planter", Cost = 75000000000,   MinBees = 35, Shop = "BlueHQ",     Style = "Blue", Mats = { BlueExtract = 750, MagicBean = 75, SoftWax = 500, CausticWax = 25 }, Craft = "Blue Extract" },
        { Name = "Heat-Treated Planter", Category = "Planter", Cost = 75000000000,   MinBees = 35, Shop = "RedHQ",      Style = "Red",  Mats = { RedExtract = 750, MagicBean = 75, HardWax = 150, SwirledWax = 25 }, Craft = "Red Extract" },
        { Name = "Petal Planter",        Category = "Planter", Cost = 5000000000000, MinBees = 35, Shop = "PetalShop",  Mats = { MagicBean = 100, Glitter = 100, SoftWax = 250, SwirledWax = 50, SuperSmoothie = 25 }, Craft = "Glitter" },
    }

    Prog.BlenderRecipes = {
        ["Blue Extract"]   = { Blueberry = 50, RoyalJelly = 10 },
        ["Red Extract"]    = { Strawberry = 50, RoyalJelly = 10 },
        ["Enzymes"]        = { Pineapple = 50, RoyalJelly = 10 },
        ["Oil"]            = { SunflowerSeed = 50, RoyalJelly = 10 },
        ["Glue"]           = { Gumdrops = 50, RoyalJelly = 10 },
        ["Glitter"]        = { MoonCharm = 25, MagicBean = 1 },
        ["Tropical Drink"] = { Coconut = 10, Enzymes = 2, Oil = 2 },
        ["Soft Wax"]       = { Honeysuckle = 5, Oil = 1, Enzymes = 1, RoyalJelly = 10 },
        ["Hard Wax"]       = { SoftWax = 3, Enzymes = 3, Bitterberry = 33, RoyalJelly = 33 },
        ["Caustic Wax"]    = { HardWax = 5, Enzymes = 5, Neonberry = 25, RoyalJelly = 5252 },
        ["Swirled Wax"]    = { HardWax = 3, SoftWax = 9, PurplePotion = 6, RoyalJelly = 3333 },
    }

    Prog.MatToRecipe = {
        BlueExtract = "Blue Extract", RedExtract = "Red Extract", Enzymes = "Enzymes",
        Oil = "Oil", Glue = "Glue", Glitter = "Glitter",
        TropicalDrink = "Tropical Drink", SoftWax = "Soft Wax", HardWax = "Hard Wax",
        CausticWax = "Caustic Wax", SwirledWax = "Swirled Wax",
    }

    Prog.FieldMinBees = {
        ["Sunflower Field"] = 0, ["Dandelion Field"] = 0, ["Mushroom Field"] = 0, ["Blue Flower Field"] = 0, ["Clover Field"] = 0,
        ["Spider Field"] = 5, ["Strawberry Field"] = 5, ["Bamboo Field"] = 5,
        ["Pineapple Patch"] = 10, ["Stump Field"] = 10,
        ["Cactus Field"] = 15, ["Pumpkin Patch"] = 15, ["Pine Tree Forest"] = 15, ["Rose Field"] = 15,
        ["Mountain Top Field"] = 25,
        ["Coconut Field"] = 35, ["Pepper Patch"] = 35,
    }

    -- Exact BSS Hive Slot Costs (Slots #26 .. #50, Mountain Top Shop, excluding Basic Egg)
    Prog.HiveSlotCosts = {
        [26] = 3000000,       [27] = 7750000,       [28] = 14562500,      [29] = 24057292,      [30] = 37085938,
        [31] = 54774609,      [32] = 78597363,      [33] = 110474899,     [34] = 152902986,     [35] = 209117953,
        [36] = 283309237,     [37] = 380891931,     [38] = 508855908,     [39] = 676212647,     [40] = 894566712,
        [41] = 1327768458,    [42] = 2375844017,    [43] = 4554611273,    [44] = 9296140310,    [45] = 20132877003,
        [46] = 46154052716,   [47] = 111775127496,  [48] = 285456003884,  [49] = 767503162196,  [50] = 2169203229760,
    }

    -- Approximate BSS Basic Egg cost scaling (caps at 10,000,000 Honey)
    function Prog.BasicEggCost(bees)
        local b = math.max(tonumber(bees) or 0, 0)
        if b < 1 then return 1000 end
        local tbl = {
            1000, 1500, 2200, 3400, 5200, 8000, 12500, 20000, 32000, 50000,
            80000, 130000, 210000, 340000, 550000, 900000, 1450000, 2300000, 3600000, 5500000, 8000000,
        }
        return tbl[b] or 10000000
    end

    Prog.NameIndex = {}
    for slotName, list in pairs(Prog.GearCatalog) do
        for idx, item in ipairs(list) do
            Prog.NameIndex[string.gsub(string.lower(item.Name), "[^%w]", "")] = { Slot = slotName, Index = idx }
        end
    end
    for k, v in pairs(Prog.ExtraAliases) do
        if not Prog.NameIndex[k] then Prog.NameIndex[k] = v end
    end

    Prog.MatAliases = {
        BlueExtract   = { "BlueExtract", "Blue Extract", "Blue Extracts", "BlueExtracts" },
        RedExtract    = { "RedExtract", "Red Extract", "Red Extracts", "RedExtracts" },
        Enzymes       = { "Enzymes", "Enzyme" },
        Oil           = { "Oil", "Oils" },
        Glue          = { "Glue", "Glues" },
        Glitter       = { "Glitter", "Glitters" },
        TropicalDrink = { "TropicalDrink", "Tropical Drink", "Tropical Drinks", "TropicalDrinks" },
        Gumdrops      = { "Gumdrops", "Gumdrop" },
        Blueberry     = { "Blueberry", "Blueberries" },
        Strawberry    = { "Strawberry", "Strawberries" },
        Pineapple     = { "Pineapple", "Pineapples" },
        SunflowerSeed = { "SunflowerSeed", "Sunflower Seed", "Sunflower Seeds", "SunflowerSeeds" },
        Coconut       = { "Coconut", "Coconuts" },
        Stinger       = { "Stinger", "Stingers" },
        MoonCharm     = { "MoonCharm", "Moon Charm", "Moon Charms", "MoonCharms" },
        MagicBean     = { "MagicBean", "Magic Bean", "Magic Beans", "MagicBeans" },
        RoyalJelly    = { "RoyalJelly", "Royal Jelly", "Royal Jellies", "RoyalJellies" },
        StarJelly     = { "StarJelly", "Star Jelly", "Star Jellies", "StarJellies" },
        SpiritPetal   = { "SpiritPetal", "Spirit Petal", "Spirit Petals", "SpiritPetals" },
        Diamond       = { "Diamond", "Diamond Egg", "DiamondEgg", "Diamond Eggs", "DiamondEggs" },
        Basic         = { "Basic", "Basic Egg", "BasicEgg", "Basic Eggs" },
        GoldEgg       = { "GoldEgg", "Gold Egg", "Gold Eggs", "GoldEggs" },
        SoftWax       = { "SoftWax", "Soft Wax", "Soft Waxes", "SoftWaxes" },
        HardWax       = { "HardWax", "Hard Wax", "Hard Waxes", "HardWaxes" },
        CausticWax    = { "CausticWax", "Caustic Wax", "Caustic Waxes", "CausticWaxes" },
        SwirledWax    = { "SwirledWax", "Swirled Wax", "Swirled Waxes", "SwirledWaxes" },
        PurplePotion  = { "PurplePotion", "Purple Potion", "Purple Potions", "PurplePotions" },
        SuperSmoothie = { "SuperSmoothie", "Super Smoothie", "Super Smoothies", "SuperSmoothies" },
        Bitterberry   = { "Bitterberry", "Bitterberries" },
        Neonberry     = { "Neonberry", "Neonberries" },
        Honeysuckle   = { "Honeysuckle", "Honeysuckles" },
        Treat         = { "Treat", "Treats" },
        FieldDice     = { "FieldDice", "Field Dice" },
        JellyBeans    = { "JellyBeans", "Jelly Beans", "Jelly Bean", "JellyBean" },
        ["Micro-Converter"]    = { "Micro-Converter", "MicroConverter", "Micro-Converters", "MicroConverters" },
        RoboPass               = { "RoboPass", "Robo Pass", "RoboPasses", "Robo Passes" },
        AntPass                = { "AntPass", "Ant Pass", "AntPasses", "Ant Passes" },
        CloudVial              = { "CloudVial", "Cloud Vial", "CloudVials", "Cloud Vials" },
        ["Plastic Planter"]    = { "Plastic Planter", "PlasticPlanter", "Plastic" },
        ["Candy Planter"]      = { "Candy Planter", "CandyPlanter" },
        ["Red Clay Planter"]   = { "Red Clay Planter", "RedClayPlanter" },
        ["Blue Clay Planter"]  = { "Blue Clay Planter", "BlueClayPlanter" },
        ["Tacky Planter"]      = { "Tacky Planter", "TackyPlanter" },
        ["Pesticide Planter"]  = { "Pesticide Planter", "PesticidePlanter" },
        ["Heat-Treated Planter"] = { "Heat-Treated Planter", "HeatTreatedPlanter" },
        ["Hydroponic Planter"] = { "Hydroponic Planter", "HydroponicPlanter" },
        ["Petal Planter"]      = { "Petal Planter", "PetalPlanter" },
        ["Planter of Plenty"]  = { "Planter of Plenty", "PlanterOfPlenty" },
        ["Paper Planter"]      = { "Paper Planter", "PaperPlanter" },
        ["Ticket Planter"]     = { "Ticket Planter", "TicketPlanter" },
        ["Festive Planter"]    = { "Festive Planter", "FestivePlanter" },
    }

    local function normMatKey(s)
        local n = string.lower(string.gsub(tostring(s or ""), "[^%w]", ""))
        return n
    end

    Prog.AliasToCanon = {}
    for canon, list in pairs(Prog.MatAliases) do
        local cNorm = normMatKey(canon)
        Prog.AliasToCanon[cNorm] = cNorm
        for _, al in ipairs(list) do
            Prog.AliasToCanon[normMatKey(al)] = cNorm
        end
    end

    local function parseMatNumber(val)
        if type(val) == "number" then return math.max(math.floor(val), 0) end
        if type(val) == "table" then
            local n = val.Count or val.Amount or val.Value or val.Quantity or val[1]
            if n ~= nil then return parseMatNumber(n) end
            return nil
        end
        if type(val) ~= "string" or val == "" then return nil end
        local s = string.gsub(val, ",", "")
        s = string.gsub(s, "^%s*[xX]%s*", "")
        local numS, suf = string.match(s, "([%d%.]+)%s*([KkMmBbTt]?)")
        local n = tonumber(numS)
        if not n then return nil end
        local ls = string.lower(suf or "")
        if ls == "k" then n *= 1e3 elseif ls == "m" then n *= 1e6 elseif ls == "b" then n *= 1e9 elseif ls == "t" then n *= 1e12 end
        return math.max(math.floor(n + 0.5), 0)
    end

    local function recordMat(map, rawKey, rawVal)
        local num = parseMatNumber(rawVal)
        if not num then return false end
        local nk = normMatKey(rawKey)
        if nk == "" then return false end
        local ck = Prog.AliasToCanon[nk] or nk
        if num > (map[ck] or -1) then map[ck] = num end
        if nk ~= ck and num > (map[nk] or -1) then map[nk] = num end
        return true
    end

    function Prog.ScanInventoryGui(map)
        local pg = LP:FindFirstChild("PlayerGui")
        local sg = pg and pg:FindFirstChild("ScreenGui")
        local menus = sg and sg:FindFirstChild("Menus")
        local ch = menus and menus:FindFirstChild("Children")
        local eggsMenu = ch and ch:FindFirstChild("Eggs")
        if not eggsMenu then return false end
        local content = eggsMenu:FindFirstChild("Content") or eggsMenu
        local rows = content:FindFirstChild("EggRows") or content:FindFirstChild("Rows") or content
        local foundAny = false
        for _, row in ipairs(rows:GetChildren()) do
            if row:IsA("GuiObject") then
                local nameLbl = row:FindFirstChild("TypeName", true) or row:FindFirstChild("ItemName", true) or row:FindFirstChild("NameLabel", true)
                local cntLbl = row:FindFirstChild("Count", true) or row:FindFirstChild("Amount", true) or row:FindFirstChild("Quantity", true)
                local itemName = (nameLbl and nameLbl:IsA("TextLabel") and nameLbl.Text ~= "") and nameLbl.Text or nil
                local cntText = (cntLbl and cntLbl:IsA("TextLabel") and cntLbl.Text ~= "") and cntLbl.Text or nil
                if not itemName or not cntText then
                    for _, d in ipairs(row:GetDescendants()) do
                        if d:IsA("TextLabel") and d.Text ~= "" then
                            local t = d.Text
                            if string.match(t, "^%s*[xX]?[%d%,%.]+[KkMmBbTt]?%s*$") then
                                cntText = cntText or t
                            elseif not string.find(t, "Use", 1, true) and not string.find(t, "Feed", 1, true) and #t >= 3 then
                                itemName = itemName or t
                            end
                        end
                    end
                end
                if itemName and cntText then
                    if recordMat(map, itemName, cntText) then foundAny = true end
                end
            end
        end
        return foundAny
    end

    function Prog.RebuildMatCounts(statsTable)
        local map, hasAny = {}, false
        local st = statsTable or State.CachedStats
        if type(st) == "table" then
            for _, bucketName in ipairs({ "Eggs", "Inventory", "Items" }) do
                local bucket = st[bucketName]
                if type(bucket) == "table" then
                    for k, v in pairs(bucket) do
                        if type(k) == "string" and recordMat(map, k, v) then hasAny = true end
                    end
                end
            end
        end
        if Prog.ScanInventoryGui(map) then hasAny = true end
        if hasAny then
            State.MatCounts = map
            State.HasMatData = true
        end
        return hasAny
    end

    function Prog.GetMatCount(matKey)
        if not matKey or matKey == "" then return nil end
        local now = os.clock()
        if (not State.HasMatData) or (now - (State._lastInvGuiScan or 0)) >= 4 then
            State._lastInvGuiScan = now
            local liveSt = (State._qCacheMod and type(State._qCacheMod.Get) == "function")
                and (select(2, pcall(function() return State._qCacheMod:Get() end))) or State.CachedStats
            Prog.RebuildMatCounts(type(liveSt) == "table" and liveSt or State.CachedStats)
        end
        if not State.HasMatData then return nil end
        local nk = normMatKey(matKey)
        local ck = Prog.AliasToCanon[nk] or nk
        if State.MatCounts[ck] ~= nil then return State.MatCounts[ck] end
        if State.MatCounts[nk] ~= nil then return State.MatCounts[nk] end
        local aliases = Prog.MatAliases[matKey]
        if aliases then
            for _, al in ipairs(aliases) do
                local v = State.MatCounts[normMatKey(al)]
                if v ~= nil then return v end
            end
        end
        return 0
    end

    function Prog.HoneyMaskPlan()
        local owned = State.OwnedGear["Honey Mask"] == true
        local plan = { Owned = owned, Honey = owned and 0 or 100000000, Missing = {}, RawReserve = {} }
        if owned or not Config.ProgReserveHoneyMask then return plan end

        local function have(key) return Prog.GetMatCount(key) or 0 end
        local needTreats = math.max(0, 9999 - have("Treat"))
        local needOil = math.max(0, 50 - have("Oil"))
        local needEnzymes = math.max(0, 25 - have("Enzymes"))
        local needGold = math.max(0, 5 - have("GoldEgg"))
        local seedNeed = math.max(0, needOil * 50 - have("SunflowerSeed"))
        local pineNeed = math.max(0, needEnzymes * 50 - have("Pineapple"))
        local jellyNeed = math.max(0, (needOil + needEnzymes) * 10 - have("RoyalJelly"))

        -- Reserve only resources already owned. Future shortages are shown in Missing,
        -- but must not be subtracted from the current inventory during spend checks.
        local seedHave, pineappleHave, jellyHave = have("SunflowerSeed"), have("Pineapple"), have("RoyalJelly")
        local treatsHave, oilHave, enzymeHave, goldHave = have("Treat"), have("Oil"), have("Enzymes"), have("GoldEgg")
        plan.RawReserve.treat, plan.RawReserve.Treat = math.min(treatsHave, 9999), math.min(treatsHave, 9999)
        plan.RawReserve.oil, plan.RawReserve.Oil = math.min(oilHave, 50), math.min(oilHave, 50)
        plan.RawReserve.enzymes, plan.RawReserve.Enzymes = math.min(enzymeHave, 25), math.min(enzymeHave, 25)
        plan.RawReserve.goldegg, plan.RawReserve.GoldEgg = math.min(goldHave, 5), math.min(goldHave, 5)
        plan.RawReserve.sunflowerseed, plan.RawReserve.SunflowerSeed = math.min(seedHave, needOil * 50), math.min(seedHave, needOil * 50)
        plan.RawReserve.pineapple, plan.RawReserve.Pineapple = math.min(pineappleHave, needEnzymes * 50), math.min(pineappleHave, needEnzymes * 50)
        plan.RawReserve.royaljelly, plan.RawReserve.RoyalJelly = math.min(jellyHave, (needOil + needEnzymes) * 10), math.min(jellyHave, (needOil + needEnzymes) * 10)
        if needTreats > 0 then table.insert(plan.Missing, string.format("Treats %d/9999", have("Treat"))) end
        if needOil > 0 then table.insert(plan.Missing, string.format("Oil %d/50", have("Oil"))) end
        if needEnzymes > 0 then table.insert(plan.Missing, string.format("Enzymes %d/25", have("Enzymes"))) end
        if needGold > 0 then table.insert(plan.Missing, string.format("Gold Eggs %d/5", have("GoldEgg"))) end
        if seedNeed > 0 then table.insert(plan.Missing, string.format("Sunflower Seeds %d/%d", have("SunflowerSeed"), needOil * 50)) end
        if pineNeed > 0 then table.insert(plan.Missing, string.format("Pineapples %d/%d", have("Pineapple"), needEnzymes * 50)) end
        if jellyNeed > 0 then table.insert(plan.Missing, string.format("Royal Jelly %d/%d", have("RoyalJelly"), (needOil + needEnzymes) * 10)) end
        plan.Ready = #plan.Missing == 0
        return plan
    end

    function Prog.HasMaterials(item)
        if not item or type(item.Mats) ~= "table" then return true, nil, nil end
        if not State.HasMatData then Prog.RebuildMatCounts(State.CachedStats) end
        if not State.HasMatData then
            return false, "Waiting stats", nil
        end
        local missing, craftRec = {}, nil
        for matKey, req in pairs(item.Mats) do
            if req > 0 then
                local have = Prog.GetMatCount(matKey) or 0
                if item.Name ~= "Honey Mask" and Config.ProgReserveHoneyMask and not State.OwnedGear["Honey Mask"] then
                    local reserve = Prog.HoneyMaskPlan().RawReserve
                    local canon = Prog.AliasToCanon[normMatKey(matKey)] or normMatKey(matKey)
                    have = math.max(0, have - (reserve[canon] or 0))
                end
                if have < req then
                    table.insert(missing, string.format("%s %d/%d", matKey, have, req))
                    if not craftRec and Prog.MatToRecipe[matKey] then craftRec = Prog.MatToRecipe[matKey] end
                end
            end
        end
        if #missing == 0 then return true, nil, nil end
        table.sort(missing)
        return false, table.concat(missing, ", ", 1, math.min(#missing, 2)), craftRec or item.Craft
    end

    function Prog.CanBlend(recipeName)
        local rec = Prog.BlenderRecipes[recipeName]
        if not rec then return false end
        if not State.HasMatData then Prog.RebuildMatCounts(State.CachedStats) end
        if not State.HasMatData then return false end
        local maskPlan = Prog.HoneyMaskPlan()
        local maskCraft = Config.ProgReserveHoneyMask and not maskPlan.Owned
        for matKey, req in pairs(rec) do
            local have = Prog.GetMatCount(matKey) or 0
            local canon = Prog.AliasToCanon[normMatKey(matKey)] or normMatKey(matKey)
            local reserve = maskCraft and (maskPlan.RawReserve[canon] or 0) or 0
            if maskCraft and recipeName == "Oil" and canon == "sunflowerseed" then reserve = math.max(0, reserve - req) end
            if maskCraft and recipeName == "Enzymes" and canon == "pineapple" then reserve = math.max(0, reserve - req) end
            if maskCraft and (recipeName == "Oil" or recipeName == "Enzymes") and canon == "royaljelly" then reserve = math.max(0, reserve - req) end
            if have - req < reserve then return false end
            if not maskCraft and canon == "royaljelly" and (have - req) < 25 then return false end
            if have < req then return false end
        end
        if maskCraft and recipeName == "Oil" and (maskPlan.RawReserve.Oil or 0) <= 0 then return false end
        if maskCraft and recipeName == "Enzymes" and (maskPlan.RawReserve.Enzymes or 0) <= 0 then return false end
        return true
    end

    function Prog.PollHoney()
        ensureCoreStats()
        if not Refs.Honey then return end
        local now = os.clock()
        if (now - State.LastHoneyPoll) < 2 then return end
        State.LastHoneyPoll = now

        local v = Refs.Honey.Value
        if State.LastHoneyValue ~= nil and v > State.LastHoneyValue and Webhook and Webhook.RecordDelta then
            Webhook.RecordDelta(v - State.LastHoneyValue)
        end
        State.LastHoneyValue = v
        local samples = State.HoneySamples
        table.insert(samples, { t = now, v = v })

        local cutoffLong = now - 300
        while #samples > 0 and samples[1].t < cutoffLong do table.remove(samples, 1) end
        local n = #samples
        if n < 2 then State.HoneyRate = 0; State.HoneyRateShort = 0; return end

        local oldest, newest = samples[1], samples[n]
        if newest.v < oldest.v then
            State.HoneySamples = { newest }; State.HoneyRate = 0; State.HoneyRateShort = 0; return
        end

        local dtLong = newest.t - oldest.t
        if dtLong > 0 then State.HoneyRate = (newest.v - oldest.v) / dtLong end

        local cutoffShort, shortBase = now - 60, nil
        for i = n, 1, -1 do if samples[i].t <= cutoffShort then shortBase = samples[i]; break end end
        if shortBase and (newest.t - shortBase.t) > 0 and newest.v >= shortBase.v then
            State.HoneyRateShort = (newest.v - shortBase.v) / (newest.t - shortBase.t)
        else
            State.HoneyRateShort = State.HoneyRate
        end
    end

    function Prog.ResetHoneyBaseline()
        ensureCoreStats()
        State.HoneySamples = { { t = os.clock(), v = Refs.Honey and Refs.Honey.Value or 0 } }
        State.HoneyRate = 0; State.HoneyRateShort = 0
    end

    function Prog.EffectiveRate()
        return (State.HoneyRateShort > 0) and State.HoneyRateShort or State.HoneyRate
    end

    local function fmtETA(sec)
        if not sec or sec <= 0 or sec == math.huge then return "?" end
        if sec < 60 then return string.format("%.0fs", sec) end
        if sec < 3600 then return string.format("%.0fm %.0fs", math.floor(sec / 60), sec % 60) end
        if sec < 86400 then return string.format("%.1fh", sec / 3600) end
        return string.format("%.1fd", sec / 86400)
    end

    local AccKeyToSlot = {
        Collector = "Collector", EquippedCollector = "Collector",
        Hat = "Mask", Mask = "Mask", EquippedHat = "Mask", EquippedMask = "Mask",
        Backpack = "Backpack", Container = "Backpack", EquippedContainer = "Backpack", EquippedBackpack = "Backpack",
        Boot = "Boots", Boots = "Boots", EquippedBoot = "Boots", EquippedBoots = "Boots",
        Belt = "Belt", EquippedBelt = "Belt",
        LeftGuard = "GuardL", GuardL = "GuardL", EquippedLeftGuard = "GuardL",
        RightGuard = "GuardR", GuardR = "GuardR", EquippedRightGuard = "GuardR",
        Parachute = "Glider", Glider = "Glider", EquippedParachute = "Glider", EquippedGlider = "Glider",
        Sprinkler = "Sprinkler", EquippedSprinkler = "Sprinkler",
    }

    function Prog.MarkOwnedByName(rawName, fromTrustedInventory)
        if type(rawName) ~= "string" or rawName == "" then return end
        State.OwnedGear[rawName] = true
        local norm = string.gsub(string.lower(rawName), "[^%w]", "")
        local info = Prog.NameIndex[norm]
        if info then
            local list = Prog.GearCatalog[info.Slot]
            if list and list[info.Index] then
                if fromTrustedInventory then
                    State.SlotMaxOwned[info.Slot] = math.max(State.SlotMaxOwned[info.Slot] or 0, info.Index)
                end
                if norm == string.gsub(string.lower(list[info.Index].Name), "[^%w]", "") then
                    State.OwnedGear[list[info.Index].Name] = true
                end
            end
        end
        local low = string.lower(rawName)
        if string.find(low, "supreme star", 1, true) or low == "ssa" then
            State.HasSSA = true; State.DetectedStarRank = 5
            if State.GiftedTypes < 40 then State.GiftedTypes = 40 end
        elseif string.find(low, "diamond star", 1, true) then State.DetectedStarRank = math.max(State.DetectedStarRank, 4)
        elseif string.find(low, "gold star", 1, true) then State.DetectedStarRank = math.max(State.DetectedStarRank, 3)
        elseif string.find(low, "silver star", 1, true) then State.DetectedStarRank = math.max(State.DetectedStarRank, 2)
        elseif string.find(low, "bronze star", 1, true) then State.DetectedStarRank = math.max(State.DetectedStarRank, 1) end
    end

    local function scanOwnedList(tbl, depth, seen)
        if type(tbl) ~= "table" then return end
        depth = depth or 0
        if depth > 4 then return end
        seen = seen or {}
        if seen[tbl] then return end
        seen[tbl] = true
        for k, v in pairs(tbl) do
            local tv = type(v)
            if type(k) == "string" and (v == true or (tv == "number" and v > 0)) then
                Prog.MarkOwnedByName(k, true)
            end
            if tv == "string" and v ~= "" then
                Prog.MarkOwnedByName(v, true)
                local slot = AccKeyToSlot[k]
                if slot then State.EquippedGear[slot] = v end
            elseif tv == "table" then
                scanOwnedList(v, depth + 1, seen)
            end
        end
    end

    function Prog.RefreshStats(force)
        local now = os.clock()
        if not force and (now - State.LastStatsFetch) < 25 then return end
        State.LastStatsFetch = now

        local data = (Quests and Quests.GetStats and Quests.GetStats()) or nil
        if type(data) ~= "table" then
            local retR = Util.Remote("RetrieveStats")
            if retR then
                local ok, res = Util.Call(retR)
                if ok and type(res) == "table" then data = res end
            end
        end

        if type(data) == "table" then
            State.CachedStats = data
            if Items and Items.SyncToyTimesFromStats then Items.SyncToyTimesFromStats(data) end
            Prog.RebuildMatCounts(data)
            State.DiamondEggs = Prog.GetMatCount("Diamond") or 0
            State.MoonCharms = Prog.GetMatCount("MoonCharm") or 0
            for _, gKey in ipairs({ "GiftedTypes", "DiscoveredGifted", "GiftedBees" }) do
                local gifted = data[gKey]
                if type(gifted) == "table" then
                    local cnt = 0
                    for _, v in pairs(gifted) do
                        if v == true or (type(v) == "number" and v > 0) or (type(v) == "string" and v ~= "") then cnt += 1 end
                    end
                    State.GiftedTypes = math.max(State.GiftedTypes, cnt)
                elseif type(gifted) == "number" and gifted > 0 then
                    State.GiftedTypes = math.max(State.GiftedTypes, math.floor(gifted))
                end
            end

            -- Read ALL Equipped* string fields directly (EquippedParachute, EquippedContainer, EquippedCollector, EquippedSprinkler, etc.)
            for k, v in pairs(data) do
                if type(k) == "string" and string.sub(k, 1, 8) == "Equipped" then
                    if type(v) == "string" and v ~= "" then
                        Prog.MarkOwnedByName(v, true)
                        local slot = AccKeyToSlot[k] or AccKeyToSlot[string.sub(k, 9)]
                        if slot then State.EquippedGear[slot] = v end
                    elseif type(v) == "table" then
                        scanOwnedList(v, 0)
                    end
                end
            end

            -- Recursively scan ALL ownership containers in ClientStatCache / RetrievePlayerStats
            for _, key in ipairs({
                "Accessories", "Collectors", "Containers", "Parachutes", "Sprinklers",
                "Hats", "Boots", "Belts", "Guards", "Equipment", "EquippedAccessories",
                "OwnedAccessories", "OwnedCollectors", "OwnedContainers", "OwnedParachutes",
                "OwnedSprinklers", "OwnedEquipment", "OwnedTools",
            }) do
                if type(data[key]) == "table" then
                    scanOwnedList(data[key], 0)
                end
            end

            for _, sa in ipairs({ data.StarAmulet, type(data.Modifiers) == "table" and data.Modifiers.StarAmulet or nil, type(data.Amulets) == "table" and data.Amulets.Star or nil }) do
                if type(sa) == "table" then
                    if type(sa.Name) == "string" then Prog.MarkOwnedByName(sa.Name, true)
                    elseif type(sa.Tier) == "string" then Prog.MarkOwnedByName(sa.Tier .. " Star Amulet", true)
                    elseif type(sa.Type) == "string" then Prog.MarkOwnedByName(sa.Type, true) end
                    -- Detect SSA passive(s) directly from stats so Auto-SSA knows if Pop Star is already active
                    local pFound = {}
                    local function scanPassives(t, d)
                        if type(t) ~= "table" or d > 3 then return end
                        for k, v in pairs(t) do
                            local s = (type(v) == "string" and v) or (type(k) == "string" and v == true and k) or nil
                            if s then
                                local ls = string.lower(s)
                                if string.find(ls, "pop star", 1, true) then pFound["Pop Star"] = true
                                elseif string.find(ls, "star shower", 1, true) then pFound["Star Shower"] = true
                                elseif string.find(ls, "guiding star", 1, true) then pFound["Guiding Star"] = true
                                elseif string.find(ls, "gummy star", 1, true) then pFound["Gummy Star"] = true
                                elseif string.find(ls, "scorching star", 1, true) then pFound["Scorching Star"] = true
                                elseif string.find(ls, "star saw", 1, true) then pFound["Star Saw"] = true end
                            elseif type(v) == "table" then
                                scanPassives(v, d + 1)
                            end
                        end
                    end
                    scanPassives(sa, 0)
                    local pList = {}
                    for pn in pairs(pFound) do table.insert(pList, pn) end
                    table.sort(pList)
                    if #pList > 0 then State.StarAmuletPassive = table.concat(pList, " + ") end
                elseif type(sa) == "string" then
                    Prog.MarkOwnedByName(sa, true)
                end
            end
            -- Read Moon Amulet capacity so Auto-Moon never locks before +250K capacity
            local ma = data.MoonAmulet or (type(data.Amulets) == "table" and data.Amulets.Moon) or nil
            if type(ma) == "table" then
                local cap = tonumber(ma.Capacity or ma.Cap or ma.ContainerSpace)
                if cap and cap > 0 then State.MoonAmuletCap = math.max(State.MoonAmuletCap or 0, math.floor(cap)) end
            end

            -- Count Badges by tier (1=Cadet, 2=Hotshot, 3=Ace, 4=Master, 5=Grandmaster) for Sprinkler upgrades
            local bTbl = data.Badges
            if type(bTbl) == "table" then
                local counts = { [1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 }
                local strRank = { cadet = 1, hotshot = 2, ace = 3, master = 4, grandmaster = 5 }
                local hasAnyB = false
                for _, bv in pairs(bTbl) do
                    local tier = 0
                    if type(bv) == "number" then
                        tier = math.floor(bv)
                    elseif type(bv) == "string" then
                        tier = strRank[string.lower(bv)] or 0
                    elseif type(bv) == "table" then
                        local raw = bv.Tier or bv.Level or bv.Rank or bv[1]
                        if type(raw) == "number" then tier = math.floor(raw)
                        elseif type(raw) == "string" then tier = strRank[string.lower(raw)] or 0 end
                    end
                    if tier > 0 then
                        hasAnyB = true
                        for t = 1, math.min(tier, 5) do counts[t] += 1 end
                    end
                end
                if hasAnyB then State.BadgeCounts = counts end
            end
        end

        local char = LP.Character
        if char then
            local tool = char:FindFirstChildOfClass("Tool")
            if tool then State.EquippedGear.Collector = tool.Name; Prog.MarkOwnedByName(tool.Name, true) end
            for _, acc in ipairs(char:GetChildren()) do
                if acc:IsA("Accessory") or acc:IsA("Model") or acc:IsA("Tool") then
                    Prog.MarkOwnedByName(acc.Name, true)
                    local info = Prog.NameIndex[string.gsub(string.lower(acc.Name), "[^%w]", "")]
                    if info then State.EquippedGear[info.Slot] = acc.Name end
                end
            end
        end
        local bp = LP:FindFirstChild("Backpack")
        if bp then for _, it in ipairs(bp:GetChildren()) do Prog.MarkOwnedByName(it.Name, true) end end
        if not State.HasMatData then Prog.RebuildMatCounts(nil); State.DiamondEggs = Prog.GetMatCount("Diamond") or 0; State.MoonCharms = Prog.GetMatCount("MoonCharm") or 0 end
        Farm.GetAutoSprinklerCount()
        Hive.ScanBees(force)
    end

    function Prog.BestOwnedInSlot(slotName)
        local list = Prog.GearCatalog[slotName]
        if not list then return nil end
        for i = #list, 1, -1 do
            local item = list[i]
            if State.OwnedGear[item.Name] then return item end
        end
        return nil
    end

    function Prog.EquipAllBest()
        local now = os.clock()
        local sum, any = {}, false
        for slotName, _ in pairs(Prog.GearCatalog) do
            local best = Prog.BestOwnedInSlot(slotName)
            if best then
                table.insert(sum, best.Name)
                if slotName == "Mask" then
                    if Config.MainMask ~= best.Name then Config.MainMask = best.Name; Util.SyncUI() end
                    if (State.IsConverting and Config.AutoHoneyMask) or (State.LastBossActive and Config.AutoDemonMask) then continue end
                end
                if State.EquippedGear[slotName] ~= best.Name and not Hive.HasEquipped(best.Name) then
                    if now >= (State._progEquipCooldown[slotName] or 0) then
                        State._progEquipCooldown[slotName] = now + 60
                        if Hive.EquipItem(best.Name, best.Category) then
                            State.EquippedGear[slotName] = best.Name
                            if slotName == "Mask" then State.CurrentMaskOverride = best.Name end
                            Util.PushProgLog("Equip: " .. best.Name); any = true; task.wait(0.1)
                        end
                    end
                end
            end
        end
        if #sum > 0 then State.BestGearSummary = table.concat(sum, ", ") end
        return any
    end

    -- Returns:
    --   affGear     = cheapest upgrade you have BOTH honey & materials for right now
    --   nextGoal    = cheapest honey-ready (materials met) upcoming upgrade to save for
    --   matGoal     = cheapest material-gated upgrade (for Blender + tracker display)
    function Prog.CanAccessShop(shopName, bees, stats)
        if not shopName or shopName == "" then return true, "ok" end
        bees = tonumber(bees) or State.HiveBeeCount or 0
        if shopName == "BlueHQ" then
            local blueTypes = Quests and Quests.GetDiscoveredColorCount and Quests.GetDiscoveredColorCount(stats, "Blue") or nil
            if blueTypes ~= nil and blueTypes < 4 then
                return false, string.format("Blue HQ locked (%d/4 Blue bees)", blueTypes)
            end
            return true, string.format("Blue HQ OPEN (%s/4)", tostring(blueTypes or "?"))
        elseif shopName == "RedHQ" then
            local redTypes = Quests and Quests.GetDiscoveredColorCount and Quests.GetDiscoveredColorCount(stats, "Red") or nil
            if redTypes ~= nil and redTypes < 4 then
                return false, string.format("Red HQ locked (%d/4 Red bees)", redTypes)
            end
            return true, string.format("Red HQ OPEN (%s/4)", tostring(redTypes or "?"))
        elseif shopName == "DapperBear" or shopName == "ProShop" then
            if bees < 10 then return false, string.format("10-Bee Zone (%d/10)", bees) end
            return true, "10-Bee OPEN"
        elseif shopName == "MountainTop" then
            if bees < 25 then return false, string.format("25-Bee Zone (%d/25)", bees) end
            return true, "25-Bee OPEN"
        elseif shopName == "PetalShop" or shopName == "CoconutShop" then
            if bees < 35 then return false, string.format("35-Bee Zone (%d/35)", bees) end
            return true, "35-Bee OPEN"
        elseif shopName == "DiamondShop" then
            if bees < 5 then return false, string.format("5-Bee Zone (%d/5)", bees) end
            return true, "5-Bee OPEN"
        elseif shopName == "GummyLair" then
            if bees < 20 then return false, string.format("20-Bee Zone (%d/20)", bees) end
            return true, "20-Bee OPEN"
        end
        return true, "ok"
    end

    function Prog.FindNextPlanterUpgrade(bees, honey, stats)
        if type(State.CachedStats) ~= "table" and not State.HasMatData then
            State.ProgPlanterTarget = "Waiting inventory stats"
            return nil, nil, nil, nil
        end
        local now = os.clock()
        local activePlanters = Planters and Planters.GetActive and Planters.GetActive() or {}
        local hmPlan = Prog.HoneyMaskPlan()
        local spendable = math.max(0, honey - (hmPlan.Owned and 0 or (hmPlan.Honey or 0)))

        local aff, nextP, matP, matCraft, firstLocked = nil, nil, nil, nil, nil
        local hiveStyle = Config.HiveFarmStyle or "Blue"
        for _, p in ipairs(Prog.PlanterCatalog) do
            if p.Style and p.Style ~= hiveStyle then continue end
            local ownedCnt = Planters and Planters.GetOwnedCount and Planters.GetOwnedCount(p.Name) or 0
            local plantedNow = Planters and Planters.IsAlreadyActive and Planters.IsAlreadyActive(p.Name, activePlanters) or false
            if (ownedCnt or 0) <= 0 and not plantedNow then
                local shopOk, shopReason = Prog.CanAccessShop(p.Shop, bees, stats)
                if bees < (p.MinBees or 0) then
                    if not firstLocked then firstLocked = string.format("%s (need %d bees)", p.Name, p.MinBees) end
                elseif not shopOk then
                    if not firstLocked then firstLocked = string.format("%s (%s)", p.Name, shopReason) end
                else
                    local buyBlocked = (State._progBuyFailUntil[p.Name] or 0) > now
                    local hasMats, missTxt, craftRec = Prog.HasMaterials(p)
                    if hasMats then
                        if spendable >= p.Cost and not buyBlocked then
                            if not aff or p.Cost < aff.Cost then aff = p end
                        else
                            if not nextP or p.Cost < nextP.Cost then nextP = p end
                        end
                    else
                        if not matP or p.Cost < matP.Cost then
                            matP = p
                            matCraft = craftRec or p.Craft
                            matP._missTxt = missTxt
                        end
                    end
                end
            end
        end

        if aff then
            State.ProgPlanterTarget = string.format("BUY READY: %s (%s)", aff.Name, Util.FmtNum(aff.Cost))
        elseif nextP then
            State.ProgPlanterTarget = string.format("Save: %s (%s/%s)", nextP.Name, Util.FmtNum(spendable), Util.FmtNum(nextP.Cost))
        elseif matP then
            State.ProgPlanterTarget = string.format("Craft: %s (%s)", matP.Name, tostring(matP._missTxt or matCraft or "mats"))
        elseif firstLocked then
            State.ProgPlanterTarget = "Locked: " .. firstLocked
        else
            State.ProgPlanterTarget = "All target planters owned"
        end
        return aff, nextP, matP, matCraft
    end

    local BADGE_TIER_NAMES = { [1] = "Cadet", [2] = "Hotshot", [3] = "Ace", [4] = "Master", [5] = "Grandmaster" }

    function Prog.HasRequiredBadges(item)
        if not item or (item.MinBadgeTier or 0) <= 0 or (item.MinBadgeCount or 0) <= 0 then return true, nil end
        if type(State.BadgeCounts) ~= "table" then return true, nil end
        local have = State.BadgeCounts[item.MinBadgeTier] or 0
        if have < item.MinBadgeCount then
            return false, string.format("%d/%d %s Badges", have, item.MinBadgeCount, BADGE_TIER_NAMES[item.MinBadgeTier] or "Tier")
        end
        return true, nil
    end

    function Prog.FindNextUpgrade(bees, honey)
        local now = os.clock()
        local aff, affW = nil, -1
        local nextG, nextW = nil, -1
        local matG, matCraft = nil, nil

        if type(State.CachedStats) ~= "table" and not State.HasMatData then return nil, nil, nil, nil end
        local stats = State.CachedStats
        State.ProgSprinklerTarget = "All Sprinklers Owned"

        for slotName, list in pairs(Prog.GearCatalog) do
            local hi = State.SlotMaxOwned[slotName] or 0
            for i, item in ipairs(list) do if State.OwnedGear[item.Name] and i > hi then hi = i end end

            local cands = {}
            if slotName == "Mask" then
                for i, item in ipairs(list) do
                    if not State.OwnedGear[item.Name] and (i > hi or item.Name == "Honey Mask" or item.Name == "Bubble Mask") then
                        table.insert(cands, item)
                    end
                end
            else
                if list[hi + 1] then table.insert(cands, list[hi + 1]) end
            end

            for _, cand in ipairs(cands) do
                if slotName == "Sprinkler" then
                    local okB, bTxt = Prog.HasRequiredBadges(cand)
                    if bees < cand.MinBees then
                        State.ProgSprinklerTarget = string.format("%s (need %d bees)", cand.Name, cand.MinBees)
                    elseif not okB then
                        State.ProgSprinklerTarget = string.format("%s (%s)", cand.Name, bTxt or "badges")
                    else
                        State.ProgSprinklerTarget = string.format("%s (%s)", cand.Name, Util.FmtNum(cand.Cost))
                    end
                end

                local okBadges = select(1, Prog.HasRequiredBadges(cand))
                if cand and bees >= cand.MinBees and okBadges then
                if cand.Shop then
                    local shopOk = select(1, Prog.CanAccessShop(cand.Shop, bees, stats))
                    if not shopOk then continue end
                end
                if cand.RequiresOwned and not State.OwnedGear[cand.RequiresOwned] then
                    local reqInfo = Prog.NameIndex[string.gsub(string.lower(cand.RequiresOwned), "[^%w]", "")]
                    local reqMet = reqInfo and ((State.SlotMaxOwned[reqInfo.Slot] or 0) >= reqInfo.Index)
                    if not reqMet then continue end
                end
                if cand.Name == "Diamond Mask" and Config.ProgProtectDiamondEggs and State.DiamondEggs < 5 then
                    -- Skip Diamond Mask purchase while protecting 5 Diamond Eggs; still allow crafting its Blue Extracts
                    if not matG then matG = cand; matCraft = "Blue Extract" end
                    continue
                end
                local w = Prog.Weights[slotName] or 5
                local buyBlocked = (State._progBuyFailUntil[cand.Name] or 0) > now
                local hasMats, _, craftRec = Prog.HasMaterials(cand)

                if hasMats then
                    local purchaseHoney = honey
                    if cand.Name ~= "Honey Mask" and Config.ProgReserveHoneyMask and not State.OwnedGear["Honey Mask"] then
                        purchaseHoney = math.max(0, honey - (Prog.HoneyMaskPlan().Honey or 0))
                    end
                    if purchaseHoney >= cand.Cost and not buyBlocked then
                        if not aff or cand.Cost < aff.Cost or (cand.Cost == aff.Cost and w > affW) then
                            aff, affW = cand, w
                        end
                    else
                        if not nextG or cand.Cost < nextG.Cost or (cand.Cost == nextG.Cost and w > nextW) then
                            nextG, nextW = cand, w
                        end
                    end
                else
                    if not matG or cand.Cost < matG.Cost then
                        matG, matCraft = cand, craftRec or cand.Craft
                    end
                end
                if slotName == "Mask" then break end
                end
            end
        end
        return aff, nextG, matG, matCraft
    end

    function Prog.TryHatchEmptyCell(honey, bees)
        local cell = State.HiveEmptyCell
        if not cell then return false end
        local constructR = Util.Remote("ConstructCell")
        if not constructR then return false end

        local basicCount = Prog.GetMatCount("Basic") or 0
        if basicCount <= 0 then
            local eggCost = Prog.BasicEggCost(bees)
            if honey < eggCost or os.clock() < (State._lastEggBuyFail or 0) then return false end
            State.ProgAction = "Buying Basic Egg (" .. Util.FmtNum(eggCost) .. ")"
            local hBefore = Refs.Honey and Refs.Honey.Value or honey
            Hive.BuyItem("Basic", "Eggs")
            task.wait(0.45)
            Prog.RefreshStats(true)
            local hAfter = Refs.Honey and Refs.Honey.Value or hBefore
            basicCount = Prog.GetMatCount("Basic") or 0
            if basicCount <= 0 and hAfter >= hBefore then
                State._lastEggBuyFail = os.clock() + 180
                Util.PushProgLog("Basic Egg buy failed (retry 3m)")
                return false
            end
            Util.PushProgLog("Bought Basic Egg")
            Prog.ResetHoneyBaseline()
        end

        State.ProgAction = string.format("Hatching Bee #%d (%d,%d)", bees + 1, cell[1], cell[2])
        Util.Call(constructR, cell[1], cell[2], "Basic", 1, false)
        task.wait(0.55)
        Hive.ScanBees(true)
        if State.HiveBeeCount > bees then
            Util.PushProgLog("Hatched Bee #" .. tostring(State.HiveBeeCount))
            return true
        end
        State._lastEggBuyFail = os.clock() + 90
        return false
    end

    function Prog.NeedsSSARoll(spendableHoney)
        if (State.GiftedTypes or 0) < 40 then return false end
        if Config.StarAmuletLocked and (Config.StarLockedTierRank or 0) >= 5 then return false end
        if State.HasSSA and State.StarAmuletPassive ~= "" and Amulets.MatchesPassive(State.StarAmuletPassive) then
            -- Already have target SSA passive in stats
            if Config.AmuletKeepPolicy == "Keep & Lock" then
                Config.StarAmuletLocked = true
                Config.StarLockedTierRank = 5
            end
            return false
        end
        return (spendableHoney or 0) >= 10000000000
    end

    function Prog.TryAmulets(bees, honey)
        if not Config.ProgAutoAmulets then return false end
        local now = os.clock()
        if now < (State._progAmuletCooldown or 0) then return false end
        local hmPlan = Prog.HoneyMaskPlan()
        local spendable = math.max(0, honey - (hmPlan.Owned and 0 or (hmPlan.Honey or 0)))

        -- 1) Auto-SSA: once 40+ gifted types unlocked, roll Supreme Star Amulet until target passive (Pop Star) is locked!
        if Prog.NeedsSSARoll(spendable) then
            local ssa = Amulets.GetTierInfo("Supreme")
            State._progAmuletCooldown = now + 35
            State.ProgAction = "Auto-SSA (" .. tostring(Config.TargetStarPassive) .. ")"
            Util.PushProgLog("Auto-SSA Roll (" .. tostring(Config.TargetStarPassive) .. ")")
            local okRoll = Amulets.RollGenerator(ssa.Toy, "Star", ssa.Name, ssa.Pos)
            if okRoll then
                State.HasSSA = true
                State.DetectedStarRank = 5
            else
                State._progAmuletCooldown = now + 180
            end
            return true
        end

        -- 2) Pre-SSA Star Amulet tier upgrades (Bronze -> Silver -> Gold -> Diamond)
        if not (State.HasSSA or (Config.StarAmuletLocked and Config.StarLockedTierRank >= 5)) then
            local best = Amulets.BestTierForGifted(State.GiftedTypes)
            if best and spendable >= (best.Cost * 1.05) and best.Rank > State.DetectedStarRank then
                if (not Config.StarAmuletLocked) or best.Rank > Config.StarLockedTierRank then
                    State._progAmuletCooldown = now + 240
                    Config.StarAmuletLocked = false
                    State.ProgAction = "Rolling " .. best.Name .. " Star"
                    Util.PushProgLog("Auto Amulet: " .. best.Name .. " Star")
                    local okRoll = Amulets.RollGenerator(best.Toy, "Star", best.Name, best.Pos)
                    if okRoll then State.DetectedStarRank = math.max(State.DetectedStarRank, best.Rank) end
                    return true
                end
            end
        end

        -- 3) Moon Amulet
        if not Config.MoonAmuletLocked and bees >= 15 and State.MoonCharms >= 100 then
            State._progAmuletCooldown = now + 300
            State.ProgAction = "Rolling Moon Amulet"; Util.PushProgLog("Auto Amulet: Moon")
            Amulets.RollGenerator("Moon Amulet Generator", "Moon", "Moon", Data.MapCoords.MoonGen)
            return true
        end
        return false
    end

    function Prog.RunFSM()
        Prog.RefreshStats(false)
        local bees = State.HiveBeeCount
        local slots = State.HiveSlotCount
        local blueBees = State.HiveBlueCount
        local honey, hiveSpawn = Refs.Honey and Refs.Honey.Value or 0, Hive.MySpawn()
        local hasSSA = State.HasSSA or (Config.StarAmuletLocked and Config.StarLockedTierRank >= 5)
        local honeyMaskPlan = Prog.HoneyMaskPlan()
        local spendableHoney = math.max(0, honey - (honeyMaskPlan.Owned and 0 or honeyMaskPlan.Honey))

        -- 1. Accurate stage + unlocked field progression (matches real BSS bee gates!)
        local stage, mTxt, dField, ratio = "Early (0-15)", "", "Blue Flower Field", 0
        if not hiveSpawn then
            stage, mTxt, ratio = "Setup", "Claim Hive", 0
        elseif bees < 5 then
            stage, dField, mTxt, ratio = "Starter (0-5)", "Blue Flower Field", string.format("Unlock 5-Bee Gate (%d/5)", bees), bees / 5
        elseif bees < 15 then
            stage, dField, mTxt, ratio = "Early (5-15)", "Bamboo Field", string.format("Unlock Pine Tree (%d/15)", bees), bees / 15
        elseif bees < 25 then
            stage, dField, mTxt, ratio = "Early (15-25)", "Pine Tree Forest", string.format("Mountain Top Gate (%d/25)", bees), bees / 25
        elseif bees < 35 then
            stage, dField, mTxt, ratio = "Mid (25-35)", "Pine Tree Forest", string.format("35-Bee Zone (%d/35)", bees), bees / 35
        elseif (not hasSSA) and State.GiftedTypes < 40 then
            stage, dField, mTxt, ratio = "Pre-SSA", "Pine Tree Forest", string.format("40 Gifted for SSA (%d/40)", State.GiftedTypes), math.clamp(State.GiftedTypes / 40, 0, 1)
        elseif bees < 45 or (not State.OwnedGear["Diamond Mask"]) or (not hasSSA) then
            stage, dField, mTxt, ratio = "Blue Transition", "Pine Tree Forest", "SSA + Diamond Mask + 45 Bees", math.clamp(bees / 45, 0, 1)
        else
            stage, dField, mTxt, ratio = "Blue Endgame", "Pine Tree Forest", string.format("Blue Hive (Buoy %d/19 | Tad %d/9)", State.HiveBuoyant, State.HiveTadpole), math.clamp((State.HiveBuoyant + State.HiveTadpole) / 28, 0, 1)
        end

        -- Update shop access summary for UI
        local _, blueHqTxt = Prog.CanAccessShop("BlueHQ", bees, State.CachedStats)
        local _, dapperTxt = Prog.CanAccessShop("DapperBear", bees, State.CachedStats)
        State.ProgShopStatus = blueHqTxt .. " | Dapper: " .. dapperTxt

        -- 2. Evaluate all real candidates (Empty Cell / Hive Slot / Gear / Planters / Materials)
        local affGear, nextGear, matGear, matCraft = Prog.FindNextUpgrade(bees, honey)
        local affPlanter, nextPlanter, matPlanter, planterCraft = Prog.FindNextPlanterUpgrade(bees, honey, State.CachedStats)
        local nextSlotNum = (not State.HiveEmptyCell and slots >= 25 and slots < 50) and (slots + 1) or nil
        local nextSlotCost = nextSlotNum and Prog.HiveSlotCosts[nextSlotNum] or nil
        local eggCost = Prog.BasicEggCost(bees)
        local needEggCost = ((Prog.GetMatCount("Basic") or 0) > 0) and 0 or eggCost
        local totalSlotNeed = nextSlotCost and (nextSlotCost + needEggCost) or nil
        local rate = Prog.EffectiveRate()

        -- Pick the clearest next milestone for the tracker
        local dispName, dispCost, dispSub = nil, 0, nil
        if hiveSpawn then
            if State.HiveEmptyCell then
                dispName = "Hatch Bee #" .. tostring(bees + 1)
                dispCost = needEggCost
            elseif Prog.NeedsSSARoll(spendableHoney) then
                dispName, dispCost = "Roll SSA (" .. tostring(Config.TargetStarPassive) .. ")", 10000000000
            elseif affPlanter and Config.ProgAutoBuyPlanters and (not affGear or affPlanter.Cost <= affGear.Cost) then
                dispName, dispCost = affPlanter.Name, affPlanter.Cost
            elseif affGear and (not totalSlotNeed or affGear.Cost <= totalSlotNeed) then
                dispName, dispCost = affGear.Name, affGear.Cost
            elseif totalSlotNeed and (not nextGear or totalSlotNeed < nextGear.Cost or bees < 35) then
                dispName, dispCost = "Hive Slot #" .. tostring(nextSlotNum), totalSlotNeed
            elseif nextGear then
                dispName, dispCost = nextGear.Name, nextGear.Cost
            elseif nextPlanter and Config.ProgAutoBuyPlanters then
                dispName, dispCost = nextPlanter.Name, nextPlanter.Cost
            elseif matGear then
                local _, missTxt = Prog.HasMaterials(matGear)
                dispName, dispCost, dispSub = matGear.Name, matGear.Cost, missTxt
            elseif matPlanter and Config.ProgAutoBuyPlanters then
                dispName, dispCost, dispSub = matPlanter.Name, matPlanter.Cost, matPlanter._missTxt
            end

            if dispName then
                local needH = math.max(0, dispCost - honey)
                local etaTxt = (needH == 0) and "READY" or (rate > 0 and ("ETA " .. fmtETA(needH / rate)) or "ETA ?")
                if dispSub then
                    mTxt = string.format("%s (%s | %s)", dispName, dispSub, etaTxt)
                else
                    mTxt = string.format("%s (%s / %s · %s)", dispName, Util.FmtNum(honey), Util.FmtNum(dispCost), etaTxt)
                end
                if dispCost > 0 then ratio = math.clamp(honey / dispCost, 0, 1) else ratio = 1 end
            end
        end

        State.ProgStage, State.ProgMilestone, State.ProgRatio = stage, mTxt, ratio
        if not Config.AutoProgress then State.ProgAction = "Standby (OFF)"; return end

        local now = os.clock()
        if (now - State.LastProgStep) < 12 or State.IsConverting or State.LastBossActive or State.BossLootActive or State.LastPuffActive or State.PuffLootActive or State.LastFireflyActive or State.FireflyLootActive or State.BoostActive or State.DispatchLock or State.FreeFlying then return end
        State.LastProgStep = now

        -- Only switch SelectedField if stage field changed OR current field is locked behind a bee gate
        local questsActive = Config.AutoQuests or (Config.AutoProgress and Config.ProgAutoQuests)
        local curMinBees = Prog.FieldMinBees[Config.SelectedField] or 0
        local needFieldSwitch = (State._progLastStageField ~= dField) or (bees < curMinBees)
        if (not questsActive or not State.QuestTargetField) and needFieldSwitch and table.find(MainFields, dField) then
            State._progLastStageField = dField
            if Config.SelectedField ~= dField then
                Config.SelectedField = dField; Util.PushProgLog("Field -> " .. dField); Util.SyncUI()
            end
        end

        if not hiveSpawn then State.ProgAction = "Waiting for claimed hive"; return end

        -- Equip best owned gear independently (NEVER blocks buying/hatching/slots!)
        if Config.ProgAutoEquipBest then Prog.EquipAllBest() end

        -- Hidden stickers at most once every 60s (never spams)
        if Config.ProgCollectAvailable and (now - (State._lastProgStickerScan or 0)) >= 60 then
            State._lastProgStickerScan = now
            Items.RunStickers(true)
        end

        -- Priority 1: Hatch empty hive cell (fixes 0..25 bees & post-slot hatching!)
        if Config.ProgBuyGearSlots and State.HiveEmptyCell then
            if Prog.TryHatchEmptyCell(honey, bees) then return end
        end

        -- Priority 2: Amulets & Auto-SSA (rolls SSA for Pop Star once 40 gifted + 10B honey, plus lower tiers & Moon)
        local wantSSA = Prog.NeedsSSARoll(spendableHoney) and now >= (State._progAmuletCooldown or 0)
        local wantStar = wantSSA or ((not hasSSA) and now >= (State._progAmuletCooldown or 0) and (function()
            local b = Amulets.BestTierForGifted(State.GiftedTypes)
            return b and spendableHoney >= (b.Cost * 1.05) and b.Rank > State.DetectedStarRank and ((not Config.StarAmuletLocked) or b.Rank > Config.StarLockedTierRank)
        end)())
        local wantMoon = (not Config.MoonAmuletLocked) and now >= (State._progAmuletCooldown or 0) and bees >= 15 and State.MoonCharms >= 100
        if Config.ProgAutoAmulets and (wantStar or wantMoon) then
            Util.WithDispatchLock(function()
                Nav.Stop(); task.wait(0.15)
                Prog.TryAmulets(bees, honey)
            end)
            return
        end

        -- Priority 3: Decide between Hive Slot, Gear, and Shop-Unlocked Planter
        local canBuySlot = Config.ProgBuyGearSlots and (totalSlotNeed ~= nil) and (not State.HiveEmptyCell)
            and (bees >= 25) and (spendableHoney >= totalSlotNeed) and (now >= (State._lastSlotBuyFail or 0))
        local canBuyGear = Config.ProgBuyGearSlots and (affGear ~= nil)
        local canBuyPlanter = Config.ProgAutoBuyPlanters and (affPlanter ~= nil)

        local nearGate = (bees < 30) or (bees < 35) or (bees < 40 and State.GiftedTypes >= 30) or (bees < 45 and hasSSA)
        local preferSlot = canBuySlot and (
            (not canBuyGear and not canBuyPlanter)
            or (canBuyGear and totalSlotNeed < affGear.Cost)
            or (nearGate and (not canBuyGear or totalSlotNeed <= affGear.Cost * 1.5))
        )
        local preferPlanter = canBuyPlanter and (not preferSlot) and ((not canBuyGear) or (affPlanter.Cost <= affGear.Cost))

        if preferSlot then
            State.ProgAction = "Buying Hive Slot #" .. tostring(nextSlotNum)
            local honeyBefore = Refs.Honey and Refs.Honey.Value or honey
            Hive.BuyItem("Hive Slot", "HiveSlot")
            task.wait(0.45)
            local honeyAfter = Refs.Honey and Refs.Honey.Value or honeyBefore
            if honeyAfter >= honeyBefore then
                Hive.BuyItem("Hive Slot", "Hive")
                task.wait(0.45)
                honeyAfter = Refs.Honey and Refs.Honey.Value or honeyBefore
            end
            if honeyAfter >= honeyBefore then
                Hive.BuyItem("Hive Slot", "Accessory")
                task.wait(0.45)
                honeyAfter = Refs.Honey and Refs.Honey.Value or honeyBefore
            end
            if honeyAfter < honeyBefore then
                Util.PushProgLog("Bought Hive Slot #" .. tostring(nextSlotNum))
                Prog.ResetHoneyBaseline(); Hive.ScanBees(true)
                if State.HiveEmptyCell then Prog.TryHatchEmptyCell(honeyAfter, State.HiveBeeCount) end
            else
                State._lastSlotBuyFail = os.clock() + 180
                Util.PushProgLog("Slot #" .. tostring(nextSlotNum) .. " buy failed (retry 3m)")
            end
            return
        elseif preferPlanter then
            Prog.RefreshStats(true)
            local freshHoney = Refs.Honey and Refs.Honey.Value or honey
            local freshAffP = select(1, Prog.FindNextPlanterUpgrade(State.HiveBeeCount, freshHoney, State.CachedStats))
            if not freshAffP or freshAffP.Name ~= affPlanter.Name then
                State.ProgAction = "Rechecking planter requirements"
                return
            end
            State.ProgAction = "Buying Planter: " .. freshAffP.Name
            local preCnt = Planters.GetOwnedCount(freshAffP.Name) or 0
            for _, cat in ipairs({ "Planter", "Accessory", "Eggs" }) do
                pcall(Hive.BuyItem, freshAffP.Name, cat)
                task.wait(0.55)
                Prog.RefreshStats(true)
                if (Planters.GetOwnedCount(freshAffP.Name) or 0) > preCnt then break end
            end
            if (Planters.GetOwnedCount(freshAffP.Name) or 0) > preCnt then
                Util.PushProgLog("Bought Planter: " .. freshAffP.Name)
                Prog.ResetHoneyBaseline()
            else
                State._progBuyFailUntil[freshAffP.Name] = os.clock() + 300
                Util.PushProgLog("Planter buy failed: " .. freshAffP.Name .. " (retry 5m)")
            end
            return
        elseif canBuyGear then
            -- Re-scan immediately before spending: cached ownership/material data can
            -- change while the autopilot is travelling or doing another maintenance task.
            Prog.RefreshStats(true)
            local freshHoney = Refs.Honey and Refs.Honey.Value or honey
            if State.OwnedGear[affGear.Name] then
                if Config.ProgAutoEquipBest then Prog.EquipAllBest() end
                Util.PushProgLog("Already owned: " .. affGear.Name)
                return
            end

            local freshPlan = Prog.HoneyMaskPlan()
            local freshSpendable = math.max(0, freshHoney - (freshPlan.Owned and 0 or freshPlan.Honey))
            local freshAffGear = select(1, Prog.FindNextUpgrade(State.HiveBeeCount, freshHoney))
            local freshRequiredHoney = (freshAffGear and freshAffGear.Name == "Honey Mask") and freshHoney or freshSpendable
            if not freshAffGear or freshAffGear.Name ~= affGear.Name or freshRequiredHoney < freshAffGear.Cost then
                State.ProgAction = "Rechecking gear requirements"
                Util.PushProgLog("Gear skipped: requirements changed")
                return
            end

            State.ProgAction = "Buying " .. freshAffGear.Name
            local honeyBefore = freshHoney
            pcall(Hive.BuyItem, freshAffGear.Name, freshAffGear.Category)
            task.wait(0.55)
            local honeyAfter = Refs.Honey and Refs.Honey.Value or honeyBefore
            Prog.RefreshStats(true)

            if not State.OwnedGear[freshAffGear.Name] and honeyAfter >= honeyBefore
                and freshAffGear.Category ~= "Accessory" then
                pcall(Hive.BuyItem, freshAffGear.Name, "Accessory")
                task.wait(0.55)
                Prog.RefreshStats(true)
            end

            -- Honey decreasing alone is not proof of ownership (another action may
            -- have spent it). Only mark the upgrade complete after the inventory scan.
            if State.OwnedGear[freshAffGear.Name] then
                Prog.MarkOwnedByName(freshAffGear.Name, true)
                Util.PushProgLog("Bought: " .. freshAffGear.Name)
                Prog.ResetHoneyBaseline()
                if Config.ProgAutoEquipBest then
                    task.wait(0.2)
                    Hive.EquipItem(freshAffGear.Name, freshAffGear.Category)
                    local idxInfo = Prog.NameIndex[string.gsub(string.lower(freshAffGear.Name), "[^%w]", "")]
                    if idxInfo then State.EquippedGear[idxInfo.Slot] = freshAffGear.Name end
                end
            else
                State._progBuyFailUntil[freshAffGear.Name] = os.clock() + 300
                Util.PushProgLog("Buy failed: " .. freshAffGear.Name .. " (retry 5m)")
            end
            return
        end

        -- Priority 4: Smart Blender Craft (gear materials OR missing planter materials when shop is open)
        local blendTarget = matCraft or (Config.ProgAutoBuyPlanters and planterCraft) or nil
        if Config.ProgCraftMaterials and blendTarget and Util.Remote("BlenderCommand") and (now - (State._lastBlenderTry or 0)) >= 300 then
            if Prog.CanBlend(blendTarget) then
                State._lastBlenderTry = now
                State.ProgAction = "Blending " .. blendTarget
                Util.PushProgLog("Blender: " .. blendTarget)
                Util.Call(Util.Remote("BlenderCommand"), "PlaceOrder", { Recipe = blendTarget, Count = 1 })
                return
            end
        end

        -- Priority 5: Smart Bee Replacement Roll (uses Hive.ScanBees replacement ranker + Honey Mask RJ reserve!)
        local rjRaw = Prog.GetMatCount("RoyalJelly") or 0
        local rjReserve = (Config.ProgReserveHoneyMask and not honeyMaskPlan.Owned) and (honeyMaskPlan.RawReserve.royaljelly or 0) or 0
        local rjAvail = math.max(0, rjRaw - rjReserve)
        local rollScore = State.HiveRollScore or 0
        local blueHqOpen = select(1, Prog.CanAccessShop("BlueHQ", bees, State.CachedStats))

        local shouldRoll = false
        if Config.ProgRollBlueHive and type(State.HiveRollCell) == "table" and State.HiveRollCell[1] ~= nil and State.HiveRollCell[2] ~= nil then
            if (not blueHqOpen) and rollScore >= 55 and rjAvail >= 15 then
                -- Unlock Blue HQ (4 Blue bee types) by replacing worst ungifted/basic/red bee
                shouldRoll = true
            elseif bees >= 15 and rollScore >= 70 and rjAvail >= 30 then
                -- Replace ungifted Basic Bee or duplicate off-color/weak ungifted bees
                shouldRoll = true
            elseif hasSSA and bees >= 35 and blueBees < math.floor(bees * 0.72) and rollScore >= 35 and rjAvail >= 60 then
                -- Post-SSA Blue Hive optimization
                shouldRoll = true
            end
        end

        if shouldRoll then
            local rc = State.HiveRollCell
            State.ProgAction = "Replacing " .. tostring(State.HiveRollAdvice)
            Util.PushProgLog("RJ -> " .. tostring(State.HiveRollAdvice))
            Util.Call(Util.Remote("ConstructCell"), rc[1], rc[2], "RoyalJelly", 1, false)
            task.wait(0.45)
            Hive.ScanBees(true)
            return
        end

        -- Priority 6: Optional Auto Bee Leveling (feeds excess Treats respecting Honey Mask 9,999 reserve)
        if Config.ProgAutoLevelBees and (now - (State.LastTreatFeed or 0)) >= 20 then
            local treatsHave = Prog.GetMatCount("Treat") or 0
            local hmTreatRes = (Config.ProgReserveHoneyMask and not honeyMaskPlan.Owned) and (honeyMaskPlan.RawReserve.treat or 0) or 0
            local keepMin = math.max(hmTreatRes, tonumber(Config.ProgTreatReserve) or 1000)
            local spare = treatsHave - keepMin
            if spare >= 50 and type(State.HiveSampleCell) == "table" and State.HiveSampleCell[1] ~= nil and State.HiveSampleCell[2] ~= nil then
                local feedAmt = math.min(spare, 500)
                State.LastTreatFeed = now
                State.ProgAction = string.format("Feeding %d Treats", feedAmt)
                Util.PushProgLog("Auto Level: +" .. tostring(feedAmt) .. " Treats")
                Util.Call(Util.Remote("ConstructCell"), State.HiveSampleCell[1], State.HiveSampleCell[2], "Treat", feedAmt, false)
                return
            end
        end

        State.ProgAction = "Farming " .. Config.SelectedField .. (dispName and (" -> " .. dispName) or "")
    end

    Boost = {}

    function Boost.ShortFieldName(fieldName)
        if type(fieldName) ~= "string" then return "" end
        local s = string.gsub(fieldName, "%s+Field$", "")
        s = string.gsub(s, "%s+Patch$", "")
        s = string.gsub(s, "%s+Forest$", "")
        return string.lower(s)
    end

    function Boost.HasTargetFieldBoost(fieldName)
        local sh = Boost.ShortFieldName(fieldName)
        if sh == "" then return false, 0 end
        local bestStack = 0

        if Webhook and Webhook.ScanTileGrid then
            for _, t in ipairs(Webhook.ScanTileGrid()) do
                if string.find(t.blob, "boost", 1, true) and string.find(t.blob, sh, 1, true) then
                    bestStack = math.max(bestStack, tonumber(t.stack) or 1)
                end
            end
        end

        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(false)) or State.CachedStats
        if type(st) == "table" and Webhook and Webhook.ExtractModEntry then
            local nowTs = os.time()
            for _, cont in ipairs({ st.Modifiers, st.Buffs, st.ActiveBuffs }) do
                if type(cont) == "table" then
                    for k, v in pairs(cont) do
                        local lk = string.lower(tostring(k))
                        if string.find(lk, "boost", 1, true) and string.find(lk, sh, 1, true) then
                            local isAct, stk = Webhook.ExtractModEntry(v, nowTs, 0)
                            if isAct then bestStack = math.max(bestStack, tonumber(stk) or 1) end
                        end
                    end
                end
            end
        end
        return bestStack > 0, bestStack
    end

    function Boost.ApplyBuffs(onField)
        if State.Unloaded or State.FreeFlying then return end
        local isRed = (Config.HiveFarmStyle == "Red")
        if Config.BoostUseSuperSmoothie then
            Items.Use("Super Smoothie", 1205)
        end
        if Config.BoostUseExtract then
            Items.Use(isRed and "Red Extract" or "Blue Extract", 605)
        end
        if Config.BoostUseEnzymes then Items.Use("Enzymes", 605) end
        if Config.BoostUseOil then Items.Use("Oil", 605) end
        if Config.BoostUseGlue then Items.Use("Glue", 605) end
        if Config.BoostUseTropical then Items.Use("Tropical Drink", 605) end
        if Config.BoostUseJellyBeans then Items.Use("Jelly Beans", 45, true) end
        if onField then
            if Config.BoostUseCloudVial then Items.Use("Cloud Vial", 185, true) end
            if Config.BoostUseStinger then Items.Use("Stinger", 31) end
        end
    end

    function Boost.UpdateStatusText()
        local microCnt = Items.GetCount("Micro-Converter")
        local microStr = (microCnt ~= nil) and tostring(microCnt) or "?"
        if State.BoostActive then
            local rem = math.max(0, (State.BoostEndTime or 0) - os.clock())
            local fld = State.BoostField or Config.SelectedField
            local _, stk = Boost.HasTargetFieldBoost(fld)
            if State.BoostPhase == "ACTIVE" then
                State.BoostStatusText = string.format("[TEST] ACTIVE %s | %s (x%d)\nDice: %d | Micros: %s | Mode: %s",
                    Util.FmtTime(rem), tostring(fld), stk, State.BoostDiceUsed or 0, microStr, tostring(Config.HiveFarmStyle or "Blue"))
            else
                State.BoostStatusText = string.format("[TEST] %s | %s\nDice: %d | Micros: %s | Mode: %s",
                    tostring(State.BoostPhase), tostring(fld), State.BoostDiceUsed or 0, microStr, tostring(Config.HiveFarmStyle or "Blue"))
            end
        else
            State.BoostStatusText = string.format("[TEST] Idle (%s) | Micros: %s",
                tostring(Config.HiveFarmStyle or "Blue"), microStr)
        end
    end

    function Boost.Stop(keepToggle)
        State.BoostActive = false
        State.BoostPhase = "Idle"
        State.BoostEndTime = 0
        State.BoostField = nil
        if not keepToggle then Config.AutoBoost = false end
        Boost.UpdateStatusText()
    end

    function Boost.Start()
        if State.BoostActive or State.Unloaded or State.FreeFlying then return false end
        local targetField = Config.SelectedField
        if not Farm.FieldPart(targetField) then
            State.BoostStatusText = "[TEST] Invalid field"
            return false
        end

        State.BoostActive = true
        State.BoostField = targetField
        State.BoostPhase = "Starting"
        State.BoostDiceUsed = 0
        State.BoostGlitterDone = false
        State.BoostStartTime = os.clock()
        State.BoostEndTime = State.BoostStartTime + math.clamp(tonumber(Config.BoostDurationMin) or 15, 5, 45) * 60
        Config.AutoFarm = true
        Util.SyncUI()
        Util.PushProgLog("Boost [TEST] -> " .. targetField)
        Boost.UpdateStatusText()

        Util.SafeSpawn(function()
            local waitLockT0 = os.clock()
            while State.DispatchLock and not State.Unloaded and not State.FreeFlying and State.BoostActive and (os.clock() - waitLockT0) < 10 do
                task.wait(0.15)
            end
            if State.Unloaded or State.FreeFlying or not State.BoostActive then
                if State.BoostActive then Boost.Stop(true) end
                return
            end

            local ranLock = Util.WithDispatchLock(function()
                Nav.Stop()
                -- 1. Optional color Field Booster toy
                if Config.BoostUseFieldBooster and not State.Unloaded and not State.FreeFlying and State.BoostActive then
                    local toyName = (Config.HiveFarmStyle == "Red") and "Red Field Booster" or "Blue Field Booster"
                    local toyR = Util.Remote("ToyEvent")
                    if toyR and Items.ToyReady(toyName) then
                        State.BoostPhase = "Field Booster"
                        Boost.UpdateStatusText()
                        local tPos = Items.ToyPos(toyName)
                        if tPos and Nav.MoveWait(tPos, 24, 5.0) then
                            task.wait(0.25)
                            Util.Call(toyR, toyName)
                            task.wait(0.55)
                            local labelSec = Items.ReadToyLabelSec(toyName)
                            State.ToyReadyAt[toyName] = os.time() + ((labelSec and labelSec > 0) and labelSec or 3600)
                            Items.SaveToyCooldowns()
                        end
                    end
                end

                if State.Unloaded or State.FreeFlying or not State.BoostActive then return end

                -- 2. Travel to boost field
                local field = Farm.FieldPart(targetField)
                if field then
                    State.BoostPhase = "To Field"
                    Boost.UpdateStatusText()
                    Nav.MoveWait(Vector3.new(field.Position.X, Farm.FieldGroundY(field), field.Position.Z), 28, 6.0)
                    Nav.Stop()
                    task.wait(0.35)
                end

                if State.Unloaded or State.FreeFlying or not State.BoostActive then return end

                -- 3. Roll Field Dice until target field gets boosted (up to BoostMaxDice)
                if Config.BoostUseDice then
                    State.BoostPhase = "Rolling Dice"
                    Boost.UpdateStatusText()
                    local maxDice = math.clamp(tonumber(Config.BoostMaxDice) or 5, 1, 15)
                    while not State.Unloaded and not State.FreeFlying and State.BoostActive and State.BoostDiceUsed < maxDice do
                        local hasB = select(1, Boost.HasTargetFieldBoost(targetField))
                        if hasB then break end
                        local cnt = Items.GetCount("Field Dice")
                        if cnt ~= nil and cnt <= 0 then break end
                        if Items.Use("Field Dice", 1.2, true) then
                            State.BoostDiceUsed += 1
                            Boost.UpdateStatusText()
                            task.wait(1.85)
                        else
                            task.wait(0.6)
                            break
                        end
                    end
                end

                if State.Unloaded or State.FreeFlying or not State.BoostActive then return end

                -- 4. Drop Glitter on field to add/refresh field boost
                if Config.BoostUseGlitter and not State.BoostGlitterDone then
                    local gCnt = Items.GetCount("Glitter")
                    if gCnt == nil or gCnt > 0 then
                        State.BoostPhase = "Glitter"
                        Boost.UpdateStatusText()
                        if Items.Use("Glitter", 10, true) then
                            State.BoostGlitterDone = true
                            task.wait(0.45)
                        end
                    end
                end

                if State.Unloaded or State.FreeFlying or not State.BoostActive then return end

                -- 5. Start active timer & pop boost buffs
                State.BoostStartTime = os.clock()
                State.BoostEndTime = State.BoostStartTime + math.clamp(tonumber(Config.BoostDurationMin) or 15, 5, 45) * 60
                State.BoostPhase = "ACTIVE"
                Boost.ApplyBuffs(true)
                Boost.UpdateStatusText()
            end)
            if (not ranLock) or (State.BoostActive and State.BoostPhase ~= "ACTIVE") then
                Boost.Stop(true)
                State.BoostNextAutoAt = os.clock() + 5
            end
        end, "autoBoost")
        return true
    end

    function Boost.Tick(onField)
        local now = os.clock()
        if State.BoostActive then
            if not Config.AutoBoost then
                Boost.Stop(true)
                return
            end
            if State.BoostPhase == "ACTIVE" then
                if onField then Boost.ApplyBuffs(true) end
                if now >= (State.BoostEndTime or 0) then
                    Util.PushProgLog("Boost [TEST] finished")
                    if Config.BoostAutoRepeat and Config.AutoBoost then
                        State.BoostActive = false
                        State.BoostPhase = "Cooldown"
                        State.BoostNextAutoAt = now + 60
                    else
                        Boost.Stop(false)
                        Util.SyncUI()
                    end
                end
            end
        elseif Config.AutoBoost and not State.IsConverting and not State.DispatchLock and not State.FreeFlying and not State.BossLootActive then
            if now >= (State.BoostNextAutoAt or 0) then
                Boost.Start()
            end
        end
        if State.ActiveTab == "Boost" then Boost.UpdateStatusText() end
    end
    local CfgIO = {}
    function CfgIO.Save() return saveConfigRaw() end
    function CfgIO.Load()
        local dec = loadConfigRaw()
        local cnt = 0; for _ in pairs(dec) do cnt += 1 end
        if cnt == 0 then return false, "Not found" end
        for k, v in pairs(dec) do if Config[k] ~= nil and type(v) == type(Config[k]) then Config[k] = v end end
        if not table.find(MainFields, Config.SelectedField) then Config.SelectedField = MainFields[1] end
        Config.FlySpeed = math.clamp(Config.FlySpeed, 16, 120)
        Config.WalkSpeed = math.clamp(Config.WalkSpeed, 16, 200)
        Config.JumpPower = math.clamp(Config.JumpPower, 50, 200)
        Config.UIScale = math.clamp(Config.UIScale, 70, 120)
        Config.BalloonFarmRadius = math.clamp(Config.BalloonFarmRadius, 8, 35)
        if Config.HiveFarmStyle ~= "Blue" and Config.HiveFarmStyle ~= "Red" then Config.HiveFarmStyle = "Blue" end
        Config.BoostDurationMin = math.clamp(tonumber(Config.BoostDurationMin) or 15, 5, 45)
        Config.BoostMaxDice = math.clamp(tonumber(Config.BoostMaxDice) or 5, 1, 15)
        Config.BoostMicroAt = math.clamp(tonumber(Config.BoostMicroAt) or 95, 80, 100)
        Config.ReconnectDelay = math.clamp(tonumber(Config.ReconnectDelay) or 5, 1, 30)
        if Config.ReconnectMode == "Personal VIP (Rejoin)" then Config.ReconnectMode = "Personal VIP" end
        Util.SyncUI()
        if Watermark then Watermark.Visible = Config.ShowStatusOverlay end
        if UI and UI.ApplyResponsiveLayout then UI.ApplyResponsiveLayout(false) end
        Opt.Set3D(not Config.Disable3DRender)
        Opt.HideBees(Config.HideBees); Opt.HideBalloons(Config.HideBalloons); Opt.HideTokens(Config.HideTokens)
        Opt.HidePlayers(Config.HidePlayers); Opt.HideDecorations(Config.HideDecorations); Opt.HideParticles(Config.HideParticles)
        Opt.ApplyFPS()
        return true, "Loaded"
    end
    function CfgIO.Reset()
        if StopAll then StopAll(true) end
        for k, v in pairs(DefaultConfig) do Config[k] = v end
        Util.SyncUI()
        if Watermark then Watermark.Visible = Config.ShowStatusOverlay end
        Opt.Set3D(true)
        Opt.HideBees(false); Opt.HideBalloons(false); Opt.HideTokens(false); Opt.HidePlayers(false); Opt.HideDecorations(false); Opt.HideParticles(false)
        Opt.ApplyFPS()
    end

    ResFarm = {}

    ResFarm.Order = {
        "Strawberries", "Pineapples", "Blueberries", "Sunflower Seeds",
        "Coconuts", "Moon Charms", "Gumdrops", "Bitterberries", "Stingers",
        "Blue Extract", "Red Extract", "Enzymes", "Oil", "Glue", "Tropical Drink",
    }

    ResFarm.Catalog = {
        ["Strawberries"]    = { Mat = "Strawberry",    Short = "Strawb", Fields = { "Strawberry Field", "Rose Field", "Pepper Patch", "Mushroom Field" }, Dispenser = "Strawberry Dispenser", Mobs = { "Ladybug", "Scorpion" } },
        ["Pineapples"]      = { Mat = "Pineapple",     Short = "Pineap", Fields = { "Pineapple Patch" }, Mobs = { "Mantis", "Rhino Beetle" } },
        ["Blueberries"]     = { Mat = "Blueberry",     Short = "Blueb",  Fields = { "Pine Tree Forest", "Blue Flower Field", "Bamboo Field", "Stump Field" }, Dispenser = "Blueberry Dispenser", Mobs = { "Rhino Beetle", "Mantis" } },
        ["Sunflower Seeds"] = { Mat = "SunflowerSeed", Short = "Sunfl",  Fields = { "Sunflower Field", "Dandelion Field" }, Mobs = { "Ladybug" } },
        ["Coconuts"]        = { Mat = "Coconut",       Short = "Coco",   Fields = { "Coconut Field" }, Dispenser = "Coconut Dispenser", Coconuts = true },
        ["Moon Charms"]     = { Mat = "MoonCharm",     Short = "Moon",   Fields = { "Pineapple Patch", "Pine Tree Forest", "Sunflower Field" }, Fireflies = true },
        ["Gumdrops"]        = { Mat = "Gumdrops",      Short = "Gumdr",  Fields = { "Pineapple Patch", "Stump Field", "Pine Tree Forest" } },
        ["Bitterberries"]   = { Mat = "Bitterberry",   Short = "Bitter", Fields = { "Pine Tree Forest", "Pineapple Patch", "Pumpkin Patch" }, Mobs = { "Ladybug", "Rhino Beetle", "Mantis", "Scorpion" } },
        ["Stingers"]        = { Mat = "Stinger",       Short = "Sting",  Fields = { "Cactus Field", "Rose Field", "Pepper Patch", "Spider Field", "Clover Field", "Mountain Top Field" }, Vicious = true, Patrol = true },
        ["Blue Extract"]    = { Mat = "BlueExtract",   Short = "B.Extr", Fields = { "Pine Tree Forest", "Blue Flower Field", "Bamboo Field" }, Dispenser = "Blueberry Dispenser", Mobs = { "Rhino Beetle", "Mantis" }, Craft = "Blue Extract" },
        ["Red Extract"]     = { Mat = "RedExtract",    Short = "R.Extr", Fields = { "Strawberry Field", "Rose Field", "Pepper Patch", "Mushroom Field" }, Dispenser = "Strawberry Dispenser", Mobs = { "Ladybug", "Scorpion" }, Craft = "Red Extract" },
        ["Enzymes"]         = { Mat = "Enzymes",       Short = "Enzym",  Fields = { "Pineapple Patch" }, Mobs = { "Mantis", "Rhino Beetle" }, Craft = "Enzymes" },
        ["Oil"]             = { Mat = "Oil",           Short = "Oil",    Fields = { "Sunflower Field", "Dandelion Field" }, Mobs = { "Ladybug" }, Craft = "Oil" },
        ["Glue"]            = { Mat = "Glue",          Short = "Glue",   Fields = { "Pineapple Patch", "Stump Field", "Pine Tree Forest" }, Dispenser = "Glue Dispenser", Craft = "Glue" },
        ["Tropical Drink"]  = { Mat = "TropicalDrink", Short = "Trop",   Fields = { "Coconut Field" }, Dispenser = "Coconut Dispenser", Coconuts = true, Craft = "Tropical Drink" },
    }

    function ResFarm.ParseGoal(raw)
        if type(raw) == "number" then return math.max(math.floor(raw), 0) end
        local s = string.gsub(string.gsub(tostring(raw or "0"), ",", ""), "%s+", "")
        if s == "" or s == "0" or string.lower(s) == "inf" then return 0 end
        local numS, suf = string.match(s, "^([%d%.]+)([KkMmBb]?)$")
        local n = tonumber(numS)
        if not n then return 0 end
        local ls = string.lower(suf or "")
        if ls == "k" then n *= 1e3 elseif ls == "m" then n *= 1e6 elseif ls == "b" then n *= 1e9 end
        return math.max(math.floor(n + 0.5), 0)
    end

    function ResFarm.GetQueueList()
        local list, seen = {}, {}
        local raw = tostring(Config.ResFarmQueue or "")
        if raw ~= "" then
            for part in string.gmatch(raw, "[^,]+") do
                local t = string.match(part, "^%s*(.-)%s*$")
                if t and ResFarm.Catalog[t] and not seen[t] then
                    seen[t] = true
                    table.insert(list, t)
                end
            end
        end
        if #list == 0 then
            local fallback = ResFarm.Catalog[Config.ResFarmTarget] and Config.ResFarmTarget or "Strawberries"
            table.insert(list, fallback)
        end
        return list
    end

    function ResFarm.GetCurrentEntry()
        local q = ResFarm.GetQueueList()
        local idx = math.clamp(State.ResFarmQueueIdx or 1, 1, #q)
        local name = q[idx] or q[1]
        return name, ResFarm.Catalog[name], q, idx
    end

    function ResFarm.GetCount(entry)
        if not entry then return 0 end
        return (Prog and Prog.GetMatCount and Prog.GetMatCount(entry.Mat)) or 0
    end

    function ResFarm.ResetBaseline(resName, entry)
        local now = os.clock()
        State.ResFarmActiveKey = resName
        State.ResFarmStartTime = now
        State.ResFarmStartCount = ResFarm.GetCount(entry)
        State.ResFarmRotateAt = now + math.clamp(tonumber(Config.ResFarmRotateMin) or 15, 2, 120) * 60
        State.FieldWaypoint = nil
        State.SprinklerField = nil
        State.SprinklerPlaced = false
        State.SprinklerTryStart = 0
    end

    function ResFarm.GetTargetField()
        local _, entry = ResFarm.GetCurrentEntry()
        if not entry then return Config.SelectedField end
        local ov = Config.ResFarmField
        if ov and ov ~= "Auto (Best)" and Farm.FieldPart(ov) and Farm.IsFieldUnlocked(ov) then
            return ov
        end
        local unlocked = {}
        for _, fn in ipairs(entry.Fields) do
            if Farm.FieldPart(fn) and Farm.IsFieldUnlocked(fn) then table.insert(unlocked, fn) end
        end
        if #unlocked == 0 then return Config.SelectedField end
        if entry.Patrol and #unlocked > 1 then
            local now = os.clock()
            if now >= (State.ResFarmViciousNextAt or 0) then
                State.ResFarmViciousIdx = ((State.ResFarmViciousIdx or 0) % #unlocked) + 1
                State.ResFarmViciousNextAt = now + 45
                State.FieldWaypoint = nil; State.SprinklerPlaced = false
            end
            return unlocked[math.clamp(State.ResFarmViciousIdx or 1, 1, #unlocked)]
        end
        return unlocked[1]
    end

    function ResFarm.GetPreferredFieldSet()
        local _, entry = ResFarm.GetCurrentEntry()
        local set = {}
        local bestF = ResFarm.GetTargetField()
        if bestF then set[bestF] = true end
        if entry and entry.Fields then
            for _, fn in ipairs(entry.Fields) do set[fn] = true end
        end
        return set
    end

    function ResFarm.GetDispenser()
        local _, entry = ResFarm.GetCurrentEntry()
        return entry and entry.Dispenser or nil
    end

    function ResFarm.WantsFireflies()
        local _, entry = ResFarm.GetCurrentEntry()
        return entry ~= nil and entry.Fireflies == true
    end

    function ResFarm.WantsVicious()
        local _, entry = ResFarm.GetCurrentEntry()
        return entry ~= nil and entry.Vicious == true
    end

    function ResFarm.WantsCoconuts()
        local _, entry = ResFarm.GetCurrentEntry()
        return entry ~= nil and entry.Coconuts == true
    end

    function ResFarm.GetWantedMobs()
        local _, entry = ResFarm.GetCurrentEntry()
        return (entry and entry.Mobs) or nil
    end

    function ResFarm.IsMobWanted(mobName)
        if not mobName then return false end
        local mobs = ResFarm.GetWantedMobs()
        if not mobs then return false end
        local low = string.lower(mobName)
        for _, m in ipairs(mobs) do
            if string.find(low, string.lower(m), 1, true) then return true end
        end
        return false
    end

    function ResFarm.TryPlantBean(field)
        if not (Config.AutoResFarm and Config.ResPlantBean) then return false end
        if not field or not field.Parent then return false end
        local targetF = ResFarm.GetTargetField()
        if field.Name ~= targetF then return false end
        if Farm.HasSproutOnField(field) then return false end
        local now = os.clock()
        if (now - (State.ResFarmLastBeanAt or 0)) < 18 then return false end
        local beans = (Prog and Prog.GetMatCount and Prog.GetMatCount("MagicBean")) or 0
        local keep = math.clamp(tonumber(Config.ResBeanReserve) or 5, 0, 50)
        if beans <= keep then return false end
        if Items.Use("Magic Bean", 18, true) then
            State.ResFarmLastBeanAt = now
            Util.PushProgLog("ResFarm: Planted Magic Bean @ " .. field.Name)
            return true
        end
        return false
    end

    function ResFarm.UpdateStatusText()
        local name, entry, q, idx = ResFarm.GetCurrentEntry()
        if not entry then State.ResFarmStatusText = "Idle"; State.ResFarmRatio = 0; return end
        local cur = ResFarm.GetCount(entry)
        local goal = ResFarm.ParseGoal(Config.ResFarmGoal)
        local fld = ResFarm.GetTargetField()
        local qTag = (#q > 1) and string.format(" [%d/%d]", idx, #q) or ""

        if not Config.AutoResFarm then
            State.ResFarmRatio = (goal > 0) and math.clamp(cur / goal, 0, 1) or 0
            State.ResFarmStatusText = string.format("Standby: %s%s | Field: %s\nHave: %s%s",
                name, qTag, tostring(fld), Util.FmtNum(cur), goal > 0 and (" / " .. Util.FmtNum(goal)) or " (Goal: Inf)")
            return
        end

        if State.ResFarmActiveKey ~= name or State.ResFarmStartCount == nil then
            ResFarm.ResetBaseline(name, entry)
        end
        local gained = math.max(cur - (State.ResFarmStartCount or cur), 0)
        local el = math.max(os.clock() - (State.ResFarmStartTime or os.clock()), 1)
        local rateH = (gained / el) * 3600
        local etaStr = "Inf"
        if goal > 0 then
            State.ResFarmRatio = math.clamp(cur / goal, 0, 1)
            local rem = math.max(goal - cur, 0)
            if rem <= 0 then
                etaStr = "DONE"
            elseif rateH > 1 then
                etaStr = Util.FmtTime((rem / rateH) * 3600)
            else
                etaStr = "..."
            end
        else
            State.ResFarmRatio = 0
            if #q > 1 then
                local rotRem = math.max(0, (State.ResFarmRotateAt or os.clock()) - os.clock())
                etaStr = "Next " .. Util.FmtTime(rotRem)
            end
        end

        State.ResFarmStatusText = string.format(
            "ACTIVE: %s%s @ %s\nHave: %s%s | +%s (%s/h) | %s",
            name, qTag, tostring(fld),
            Util.FmtNum(cur), goal > 0 and (" / " .. Util.FmtNum(goal)) or "",
            Util.FmtNum(gained), Util.FmtNum(rateH), etaStr
        )
    end

    function ResFarm.BuildInventoryText()
        local function g(k) return Util.FmtNum((Prog and Prog.GetMatCount and Prog.GetMatCount(k)) or 0) end
        return table.concat({
            string.format("Strawb: %-6s | Pineap: %-6s | Blueb:  %s", g("Strawberry"), g("Pineapple"), g("Blueberry")),
            string.format("Sunfl:  %-6s | Coco:   %-6s | Moon:   %s", g("SunflowerSeed"), g("Coconut"), g("MoonCharm")),
            string.format("Gumdr:  %-6s | Bitter: %-6s | Sting:  %s", g("Gumdrops"), g("Bitterberry"), g("Stinger")),
            string.format("B.Extr: %-6s | R.Extr: %-6s | Enzym:  %s", g("BlueExtract"), g("RedExtract"), g("Enzymes")),
            string.format("Oil:    %-6s | Glue:   %-6s | Beans:  %s", g("Oil"), g("Glue"), g("MagicBean")),
        }, "\n")
    end

    function ResFarm.Tick()
        if not Config.AutoResFarm then
            State.ResFarmActiveKey = nil
            State.ResFarmStartCount = nil
            ResFarm.UpdateStatusText()
            return
        end

        local name, entry, q, idx = ResFarm.GetCurrentEntry()
        if not entry then return end
        if State.ResFarmActiveKey ~= name or State.ResFarmStartCount == nil then
            ResFarm.ResetBaseline(name, entry)
        end

        local cur = ResFarm.GetCount(entry)
        local goal = ResFarm.ParseGoal(Config.ResFarmGoal)
        local now = os.clock()

        -- Optional Auto-Craft in Blender when farming Extracts / Enzymes / Oil / Glue / Tropical Drink
        if Config.ResAutoCraft and entry.Craft and Util.Remote("BlenderCommand") and (now - (State.ResFarmLastCraftAt or 0)) >= 60 then
            if Prog and Prog.CanBlend and Prog.CanBlend(entry.Craft) then
                State.ResFarmLastCraftAt = now
                Util.Call(Util.Remote("BlenderCommand"), "PlaceOrder", { Recipe = entry.Craft, Count = 1 })
                Util.PushProgLog("ResFarm Blender: " .. entry.Craft)
            end
        end

        -- Goal reached check -> advance queue or finish cleanly
        if goal > 0 and cur >= goal then
            local nextIdx = nil
            for step = 1, #q do
                local candIdx = ((idx + step - 1) % #q) + 1
                local candName = q[candIdx]
                local candEntry = ResFarm.Catalog[candName]
                if candEntry and ResFarm.GetCount(candEntry) < goal then
                    nextIdx = candIdx
                    break
                end
            end
            if nextIdx then
                State.ResFarmQueueIdx = nextIdx
                local nName, nEntry = ResFarm.GetCurrentEntry()
                ResFarm.ResetBaseline(nName, nEntry)
                Util.PushProgLog("ResFarm Goal OK -> Next: " .. tostring(nName))
            elseif Config.ResStopOnGoal then
                Config.AutoResFarm = false
                State.ResFarmActiveKey = nil
                State.ResFarmStartCount = nil
                Util.PushProgLog("ResFarm Goal Reached: " .. name .. " (" .. Util.FmtNum(cur) .. ")")
                Util.SyncUI()
            end
        elseif goal == 0 and #q > 1 and now >= (State.ResFarmRotateAt or 0) then
            State.ResFarmQueueIdx = (idx % #q) + 1
            local nName, nEntry = ResFarm.GetCurrentEntry()
            ResFarm.ResetBaseline(nName, nEntry)
            Util.PushProgLog("ResFarm Rotate -> " .. tostring(nName))
        end

        ResFarm.UpdateStatusText()
    end

    -- ========================================================================
    -- AUTO RBC (ROBO BEAR CHALLENGE — OFFICIAL REMOTES & EXACT PROMPT)
    -- ========================================================================
    RBC = {}
    RBC.MobNames = { "Gold Cogmower", "Golden Cogmower", "Mega Mechsquito", "Cogturret", "Mechsquito", "Cogmower" }
    RBC.CogUpgrades = { "Botnet", "Credit", "RAM", "Subscribe", "beeBay", "Stack Overflow" }
    RBC.BlueBees = { Buoyant = 98, Tadpole = 95, Cobalt = 84, Diamond = 78, Frosty = 76, Bubble = 74, Ninja = 70, Bucko = 68, Bumble = 62, Cool = 60 }
    RBC.RedBees  = { Precise = 98, Spicy = 96, Crimson = 84, Demon = 76, Shy = 74, Fire = 70, Rage = 72, Riley = 68, Rascal = 60, Rad = 60 }
    RBC.CoreBees = { Digital = 99, Vicious = 96, Tabby = 94, Bear = 92, Gummy = 90, Photon = 86, Windy = 85, Fuzzy = 88, Vector = 86, Music = 82, Baby = 76, Commander = 72, Carpenter = 70, Festive = 76, Lion = 68 }

    function RBC.IsGuiObjVisible(obj)
        local cur = obj
        while cur do
            if cur:IsA("ScreenGui") then return cur.Enabled end
            if cur:IsA("GuiObject") and not cur.Visible then return false end
            cur = cur.Parent
        end
        return false
    end

    function RBC.GetPreferredColor()
        local p = Config.RbcPreferColor or "Auto"
        if p == "Blue" or p == "Red" or p == "White" then return p end
        return (Config.HiveFarmStyle == "Red") and "Red" or "Blue"
    end

    function RBC.GetPromptAndHud()
        local pg = LP:FindFirstChild("PlayerGui")
        local sg = pg and pg:FindFirstChild("ScreenGui")
        if not sg then return nil, nil end
        local prompt = sg:FindFirstChild("RoboBearPrompt")
        local ci = sg:FindFirstChild("ChallengeInfo")
        local hud = ci and ci:FindFirstChild("RBChallengeInfo") or nil
        return prompt, hud
    end

    function RBC.ReadStateFromGui()
        local prompt, hud = RBC.GetPromptAndHud()
        local promptVis = prompt and prompt:IsA("GuiObject") and prompt.Visible
        local hudVis = hud and hud:IsA("GuiObject") and hud.Visible and hud.Position.X.Scale < 0.95
        if not promptVis and not hudVis then
            if State.RbcGearApplied then
                State.RbcGearApplied = false
                if Config.MainMask and Config.MainMask ~= "" then Hive.EquipMask(Config.MainMask) end
            end
            State.RbcActive = false
            State.RbcTargetField = nil
            State.RbcTargetMob = nil
            return false, nil, nil
        end

        local roundNum, targetField, targetMob = State.RbcRound or 0, nil, nil
        for _, root in ipairs({ hud, prompt }) do
            if root and root.Visible then
                for _, d in ipairs(root:GetDescendants()) do
                    if d:IsA("TextLabel") and RBC.IsGuiObjVisible(d) and d.Text ~= "" then
                        local txt = d.Text
                        local low = string.lower(txt)
                        local rn = tonumber(string.match(low, "round%s*(%d+)"))
                        if rn and rn >= 1 and rn <= 30 then roundNum = rn end
                        if not Quests.IsTaskLineDone(txt) then
                            if not targetMob then
                                for _, mn in ipairs(RBC.MobNames) do
                                    if string.find(low, string.lower(mn), 1, true) then targetMob = mn; break end
                                end
                            end
                            if not targetField and (string.find(low, "pollen", 1, true) or string.find(low, "collect", 1, true) or string.find(low, "goo", 1, true)) then
                                targetField = Quests.MatchFieldInText(txt)
                            end
                        end
                    end
                end
            end
        end

        State.RbcActive = true
        if roundNum > 0 then State.RbcRound = roundNum end
        State.RbcTargetField = targetField
        State.RbcTargetMob = targetMob
        return true, prompt, hud
    end

    function RBC.ScoreBeeText(txt)
        local low = string.lower(txt or "")
        local prefColor = RBC.GetPreferredColor()
        local sc = 0
        if string.find(txt or "", "★", 1, true) or string.find(low, "gifted", 1, true) then sc += 40 end
        for k, v in pairs(RBC.CoreBees) do if string.find(low, string.lower(k), 1, true) then sc += v end end
        local cmap = (prefColor == "Red") and RBC.RedBees or RBC.BlueBees
        for k, v in pairs(cmap) do if string.find(low, string.lower(k), 1, true) then sc += v end end
        local lvl = tonumber(string.match(low, "lvl%.?%s*(%d+)")) or tonumber(string.match(low, "level%s*(%d+)"))
        if lvl then sc += lvl * 2 end
        return sc
    end

    function RBC.ScoreQuestTasks(tasks, rewardNum)
        local pref = string.lower(RBC.GetPreferredColor())
        local sc = (tonumber(rewardNum) or 0) * 0.4
        for _, t in ipairs(tasks) do
            local low = string.lower(t)
            if string.find(low, "convert", 1, true) then sc -= 80
            elseif string.find(low, pref, 1, true) then sc += 55
            elseif string.find(low, "white", 1, true) then sc += 20
            elseif string.find(low, "pollen", 1, true) or string.find(low, "honey", 1, true) then sc += 30
            elseif string.find(low, "goo", 1, true) then sc += 15 end
            local f = Quests.MatchFieldInText(t)
            if f then
                if Farm.IsFieldUnlocked(f) then sc += 35 else sc -= 250 end
                if Data.FieldColors[f] == RBC.GetPreferredColor() then sc += 45 end
            end
        end
        return sc
    end

    function RBC.HandleOfficialPrompt(prompt)
        if not Config.RbcAutoPick or not prompt or not prompt.Visible then return false end
        local now = os.clock()
        if (now - (State.RbcLastMenuAct or 0)) < 0.45 then return false end
        local mf = prompt:FindFirstChild("MainFrame")
        local box = mf and mf:FindFirstChild("Box")
        if not box then return false end

        local targetRound = math.clamp(tonumber(Config.RbcTargetRound) or 10, 1, 25)
        local endScreen = box:FindFirstChild("EndScreen")
        local startBtn = box:FindFirstChild("StartRoundButton")
        local questScr = box:FindFirstChild("QuestSelectScreen")
        local beeScr = box:FindFirstChild("BeeSelectScreen")
        local upgScr = box:FindFirstChild("UpgradeSelectScreen")

        -- 1. End screen: claim rewards cleanly & close prompt
        if endScreen and endScreen.Visible then
            State.RbcLastMenuAct = now
            State.RbcStatusText = "Claiming RBC Rewards"
            Util.Call(Util.Remote("RoboBearClaimRewards"))
            local rbGui = Util.GetBssMod("Gui.RoboBearGui")
            if type(rbGui) == "table" and type(rbGui.ClosePromptBox) == "function" then
                Util.SecureCall(rbGui.ClosePromptBox)
            end
            return true
        end

        -- 2. Stop after reaching target round
        if (State.RbcRound or 0) > targetRound then
            State.RbcLastMenuAct = now
            State.RbcStatusText = string.format("Target R%d done — ending run", targetRound)
            Util.Call(Util.Remote("RoboBearRoundEnd"), true)
            return true
        end

        -- 3. Quest Select Screen (official RoboBearQuestSelect / RoboBearReroll)
        if questScr and questScr.Visible then
            local bf = questScr:FindFirstChild("ButtonFrame")
            if bf then
                local qBtns = {}
                for _, ch in ipairs(bf:GetChildren()) do
                    if string.find(ch.Name, "Button", 1, true) and ch.Visible then
                        local rewLbl = ch:FindFirstChild("RewardLbl")
                        local rew = rewLbl and tonumber(string.match(rewLbl.Text or "", "(%d+)")) or 0
                        local tasks = {}
                        for _, sub in ipairs(ch:GetChildren()) do
                            if string.find(sub.Name, "TaskLbl", 1, true) and sub.Visible and sub:IsA("TextLabel") then
                                table.insert(tasks, sub.Text)
                            end
                        end
                        if #tasks > 0 then
                            local idx = tonumber(string.match(ch.Name, "(%d+)")) or 1
                            table.insert(qBtns, { idx = idx, score = RBC.ScoreQuestTasks(tasks, rew) })
                        end
                    end
                end
                if #qBtns > 0 then
                    table.sort(qBtns, function(a, b) return a.score > b.score end)
                    local rerollBtn = box:FindFirstChild("RerollButton")
                    if qBtns[1].score < -25 and rerollBtn and rerollBtn.Visible and rerollBtn.BackgroundTransparency == 0 then
                        State.RbcLastMenuAct = now
                        State.RbcStatusText = "Rerolling bad quests"
                        Util.Call(Util.Remote("RoboBearReroll"))
                        return true
                    end
                    State.RbcLastMenuAct = now
                    State.RbcStatusText = string.format("R%d Quest #%d", State.RbcRound or 1, qBtns[1].idx)
                    Util.Call(Util.Remote("RoboBearQuestSelect"), qBtns[1].idx)
                    return true
                end
            end
        end

        -- 4. Bee Select Screen (official RoboBearBeeSelect)
        if beeScr and beeScr.Visible then
            local bf = beeScr:FindFirstChild("ButtonFrame")
            if bf then
                local bestIdx, bestSc = 1, -math.huge
                for _, ch in ipairs(bf:GetChildren()) do
                    if string.find(ch.Name, "Button", 1, true) and ch.Visible then
                        local t1 = ch:FindFirstChild("Text1")
                        local t2 = ch:FindFirstChild("Text2")
                        local sc = RBC.ScoreBeeText((t1 and t1.Text or "") .. " " .. (t2 and t2.Text or ""))
                        if t2 and not string.find(t2.Text or "", "Beequip: None", 1, true) then sc += 12 end
                        if t2 and not string.find(t2.Text or "", "Mutation: None", 1, true) then sc += 10 end
                        local idx = tonumber(string.match(ch.Name, "(%d+)")) or 1
                        if sc > bestSc then bestSc = sc; bestIdx = idx end
                    end
                end
                State.RbcLastMenuAct = now
                State.RbcStatusText = string.format("R%d Pick Bee #%d", State.RbcRound or 1, bestIdx)
                Util.Call(Util.Remote("RoboBearBeeSelect"), bestIdx)
                return true
            end
        end

        -- 5. Upgrade Select Screen (official RoboBearUpgradeSelect — prioritizes Cog & Pollen/Attack upgrades)
        if upgScr and upgScr.Visible then
            local bf = upgScr:FindFirstChild("ButtonFrame")
            if bf then
                local pref = string.lower(RBC.GetPreferredColor())
                for _, ch in ipairs(bf:GetChildren()) do
                    if string.find(ch.Name, "Button", 1, true) and ch.Visible then
                        local tt = ch:FindFirstChild("TextTitle")
                        local fade = ch:FindFirstChild("FadeOut")
                        if tt and tt.Visible and (not fade or not fade.Visible) then
                            local titleTxt = tt.Text or ""
                            local low = string.lower(titleTxt)
                            local want = false
                            for _, cg in ipairs(RBC.CogUpgrades) do
                                if string.find(low, string.lower(cg), 1, true) then want = true; break end
                            end
                            if not want and (string.find(low, pref, 1, true) or string.find(low, "attack", 1, true) or string.find(low, "pollen", 1, true) or string.find(low, "crit", 1, true)) then
                                want = true
                            end
                            if want then
                                local idx = tonumber(string.match(ch.Name, "(%d+)")) or 1
                                State.RbcLastMenuAct = now
                                State.RbcStatusText = "Buy Upgrade: " .. titleTxt
                                Util.Call(Util.Remote("RoboBearUpgradeSelect"), idx)
                                return true
                            end
                        end
                    end
                end
            end
        end

        -- 6. Start Round button (official RoboBearRoundStart)
        if startBtn and startBtn.Visible then
            State.RbcLastMenuAct = now
            State.RbcStatusText = "Starting Round " .. tostring((State.RbcRound or 0) + 1)
            Util.Call(Util.Remote("RoboBearRoundStart"))
            return true
        end
        return false
    end

    function RBC.FindRbcMob(hrpPos, specificMob)
        local best, bestName, bestMod, bestSq = nil, nil, nil, math.huge
        local lowSpec = specificMob and string.lower(specificMob) or nil
        -- Scan workspace directly (where BSS spawns Cogmowers/Mechsquitoes/Cogturrets!) + Monsters folders
        local roots = { workspace }
        for _, f in ipairs(Combat.MobFolders()) do table.insert(roots, f) end
        for _, folder in ipairs(roots) do
            for _, m in ipairs(folder:GetChildren()) do
                if m:IsA("Model") then
                    local lm = string.lower(m.Name)
                    local matched = nil
                    if lowSpec and string.find(lm, lowSpec, 1, true) then
                        matched = specificMob
                    else
                        for _, mn in ipairs(RBC.MobNames) do
                            if string.find(lm, string.lower(mn), 1, true) then matched = mn; break end
                        end
                    end
                    if matched then
                        local r = Combat.MobRoot(m)
                        if r then
                            local d = r.Position - hrpPos
                            local dSq = d.X * d.X + d.Y * d.Y + d.Z * d.Z
                            local bonus = string.find(string.lower(matched), "gold", 1, true) and -40000 or 0
                            if (dSq + bonus) < bestSq then bestSq = dSq + bonus; best = r; bestName = matched; bestMod = m end
                        end
                    end
                end
            end
        end
        return bestName, best, bestMod
    end

    function RBC.CanStart(stats)
        local bees = tonumber(State.HiveBeeCount) or 0
        if bees > 0 and bees < 30 then
            return false, string.format("Need 30 bees (%d/30)", bees)
        end
        if os.clock() < (State.RbcBrokenUntil or 0) then
            return false, "Robo Bear locked/repair needed"
        end
        if Quests and Quests.NpcExistsInWorld and not Quests.NpcExistsInWorld("Robo Bear") then
            return false, "Robo Bear not found"
        end
        local passes = (Prog and Prog.GetMatCount and Prog.GetMatCount("RoboPass")) or 0
        if passes > 0 then return true, "Robo Pass x" .. tostring(passes) end
        if Config.RbcUseFreePass and Items.ToyReady("Free Robo Pass Dispenser") then
            return true, "Free Pass Ready"
        end
        return false, "No Robo Pass"
    end

    function RBC.StartRun()
        local okCan, why = RBC.CanStart(State.CachedStats)
        if not okCan then State.RbcStatusText = "Waiting: " .. tostring(why); return false end
        local passes = (Prog and Prog.GetMatCount and Prog.GetMatCount("RoboPass")) or 0
        if passes <= 0 and Config.RbcUseFreePass and Items.ToyReady("Free Robo Pass Dispenser") then
            local posD = Items.ToyPos("Free Robo Pass Dispenser")
            if posD then Nav.MoveWait(posD, 22, 5.0) end
            Util.Call(Util.Remote("ToyEvent"), "Free Robo Pass Dispenser")
            State.ToyReadyAt["Free Robo Pass Dispenser"] = os.time() + (Data.ToyCooldowns["Free Robo Pass Dispenser"] or 79200)
            Items.SaveToyCooldowns()
            task.wait(0.6)
        end
        State.RbcStatusText = "Starting RBC..."
        local pos = Items.ToyPos("Robo Bear") or Data.ToyCoords["Robo Bear"]
        if pos then
            if not Nav.MoveWait(pos, 25, 6.0) then State.RbcStatusText = "Travel failed"; return false end
            Nav.Stop(); task.wait(0.35)
        end
        local rbcR = Util.Remote("RoboBearChallenge")
        if rbcR then Util.Call(rbcR, "Start"); task.wait(0.45) end
        if not select(1, RBC.ReadStateFromGui()) then
            local _, dlg = Quests.TalkToNpc("Robo Bear", 10)
            if type(dlg) == "string" and (string.find(string.lower(dlg), "drive", 1, true) or string.find(string.lower(dlg), "repair", 1, true) or string.find(string.lower(dlg), "broken", 1, true)) then
                State.RbcBrokenUntil = os.clock() + 1800
                State.RbcStatusText = "Robo Bear needs Repair (Drives)"
                Util.PushProgLog("RBC skipped: Robo Bear not repaired")
                return false
            end
        end
        local active = select(1, RBC.ReadStateFromGui())
        if active then
            State.RbcStatusText = "RBC Active (Round " .. tostring(State.RbcRound or 1) .. ")"
            Util.PushProgLog("Started Robo Bear Challenge")
        end
        return active
    end

    function RBC.StepActive(hrp, hum)
        local active, prompt = RBC.ReadStateFromGui()
        if not active then return false end
        if prompt and prompt.Visible and RBC.HandleOfficialPrompt(prompt) then
            Nav.Stop(); return true
        end

        local curR = State.RbcRound or 1
        if Config.RbcSwitchGear and curR >= (Config.RbcGearRound or 5) and not State.RbcGearApplied then
            local pref = RBC.GetPreferredColor()
            local wantMask = (pref == "Red" and "Demon Mask") or (pref == "White" and "Gummy Mask") or "Diamond Mask"
            local wantTool = (pref == "Red" and "Dark Scythe") or (pref == "White" and "Gummyballer") or "Tide Popper"
            if State.OwnedGear[wantMask] then Hive.EquipMask(wantMask) end
            if State.OwnedGear[wantTool] then Hive.EquipItem(wantTool, "Collector") end
            State.RbcGearApplied = true
        end
        if Config.RbcUseDrives and curR >= (Config.RbcDriveRound or 10) and State.RbcDriveRoundUsed ~= curR then
            State.RbcDriveRoundUsed = curR
            local pref = RBC.GetPreferredColor()
            local order = (pref == "Red") and { "Red Drive", "Glitched Drive" } or ((pref == "White") and { "White Drive", "Glitched Drive" } or { "Blue Drive", "Glitched Drive" })
            for _, dName in ipairs(order) do
                local have = (Prog and Prog.GetMatCount and Prog.GetMatCount(dName)) or 0
                if have > 1 then Items.Use(dName, 30, true) end
            end
        end

        if Config.RbcUseCombatBuffs then
            local _, _, pct = Hive.PollenRatio()
            if pct >= 95 then Items.Use("Micro-Converter", 4, true) end
        end

        local mName, mRoot = RBC.FindRbcMob(hrp.Position, State.RbcTargetMob)
        if mRoot and (State.RbcTargetMob or string.find(string.lower(mName or ""), "gold", 1, true) or Util.FlatDist(hrp.Position, mRoot.Position) <= 65) then
            State.RbcStatusText = string.format("R%d Combat: %s", State.RbcRound or 1, tostring(mName))
            UI.SetStatus("RBC Combat", tostring(mName))
            if Config.RbcUseCombatBuffs then Items.Use("Stinger", 31) end
            if Config.AutoDig then Farm.DoDig() end
            local hover = Combat.FieldMobHover(mRoot.Position, mRoot, hrp.Position)
            Nav.Go(hover, "Fly", false, 0.8)
            return true
        end

        local fName = State.RbcTargetField
        if not fName or not Farm.IsFieldUnlocked(fName) then
            local pref = RBC.GetPreferredColor()
            fName = (pref == "Red" and Config.BestRedField) or (pref == "White" and Config.BestWhiteField) or Config.BestBlueField
        end
        local field = Farm.FieldPart(fName)
        if field then
            State.RbcStatusText = string.format("R%d Farm: %s", State.RbcRound or 1, fName)
            UI.SetStatus("RBC R" .. tostring(State.RbcRound or 1), fName)
            local gy = Farm.FieldGroundY(field)
            if not Farm.InField(hrp.Position, field, 5) then
                Nav.Go(Vector3.new(field.Position.X, gy, field.Position.Z), nil, true, 4.0)
                return true
            end
            if Config.AutoDig then Farm.DoDig() end
            local tok = select(1, Farm.FindTokenInField(field, hrp.Position, {}, nil))
            if tok and tok.Parent then
                Nav.Go(Vector3.new(tok.Position.X, hrp.Position.Y, tok.Position.Z), "Walk", false, 0.7)
            else
                local wp = Farm.NextPatternPoint(field, hrp.Position.Y, hrp.Position)
                Nav.Go(wp, "Walk", false, 1.5)
            end
            return true
        end
        return false
    end

    function RBC.Tick()
        if not Config.AutoRbc then return end
        local active = select(1, RBC.ReadStateFromGui())
        if active then return end
        local now = os.clock()
        if now < (State.RbcNextStartTry or 0) then return end
        State.RbcNextStartTry = now + 25
        local okCan, why = RBC.CanStart(State.CachedStats)
        if not okCan then State.RbcStatusText = tostring(why); return end
        Util.WithDispatchLock(function() Nav.Stop(); RBC.StartRun() end)
    end

    -- ========================================================================
    -- AUTO ANT CHALLENGE
    -- ========================================================================
    Ant = {}
    Ant.MobNames = { "Giant Ant", "Army Ant", "Fire Ant", "Flying Ant", "Ant", "Lawn Mower" }

    function Ant.FieldPart()
        local fz = Util.Folder("FlowerZones")
        local p = fz and fz:FindFirstChild("Ant Field")
        return (p and p:IsA("BasePart")) and p or nil
    end

    function Ant.IsInside()
        local _, _, hrp = Nav.Char()
        local af = Ant.FieldPart()
        if hrp and af and Farm.InField(hrp.Position, af, 16) then
            State.AntActive = true
            return true
        end
        State.AntActive = false
        return false
    end

    function Ant.CanStart()
        local bees = tonumber(State.HiveBeeCount) or 0
        local minB = math.max(20, tonumber(Config.AntMinBees) or 20)
        if bees > 0 and bees < minB then
            return false, string.format("Need %d bees (%d/%d)", minB, bees, minB)
        end
        local passes = (Prog and Prog.GetMatCount and Prog.GetMatCount("AntPass")) or 0
        if passes > 0 then return true, "Ant Pass x" .. tostring(passes) end
        if Config.AntUseFreePass and Items.ToyReady("Ant Pass Dispenser") then
            return true, "Free Pass Ready"
        end
        return false, "No Ant Pass"
    end

    function Ant.StartRun()
        local okCan, why = Ant.CanStart()
        if not okCan then State.AntStatusText = tostring(why); return false end
        local passes = (Prog and Prog.GetMatCount and Prog.GetMatCount("AntPass")) or 0
        if passes <= 0 and Config.AntUseFreePass and Items.ToyReady("Ant Pass Dispenser") then
            local posD = Items.ToyPos("Ant Pass Dispenser")
            if posD then Nav.MoveWait(posD, 22, 4.5) end
            Util.Call(Util.Remote("ToyEvent"), "Ant Pass Dispenser")
            State.ToyReadyAt["Ant Pass Dispenser"] = os.time() + (Data.ToyCooldowns["Ant Pass Dispenser"] or 7200)
            Items.SaveToyCooldowns()
            task.wait(0.55)
        end
        local pos = Items.ToyPos("Ant Challenge") or Data.ToyCoords["Ant Challenge"]
        if pos then
            State.AntStatusText = "Entering Ant Challenge..."
            if not Nav.MoveWait(pos, 25, 5.0) then return false end
            Nav.Stop(); task.wait(0.3)
        end
        Util.Call(Util.Remote("ToyEvent"), "Ant Challenge")
        task.wait(0.6)
        if Ant.IsInside() then
            State.AntStartTime = os.clock()
            State.AntStatusText = "Fighting Ants"
            Util.PushProgLog("Started Ant Challenge")
            return true
        end
        return false
    end

    function Ant.StepActive(hrp, hum)
        if not Ant.IsInside() then return false end
        local af = Ant.FieldPart()
        if not af then return false end
        local gy = Farm.FieldGroundY(af)
        UI.SetStatus("Ant Challenge", "Ant Field")
        State.AntStatusText = "Active (" .. Util.FmtTime(os.clock() - (State.AntStartTime or os.clock())) .. ")"
        if Config.AutoDig then Farm.DoDig() end

        -- Collect ant/mower threat positions inside Ant Field
        local threats = {}
        for _, folder in ipairs(Combat.MobFolders()) do
            for _, m in ipairs(folder:GetChildren()) do
                local r = Combat.MobRoot(m)
                if r and Farm.InField(r.Position, af, 20) then
                    local isMower = string.find(string.lower(m.Name), "mower", 1, true) ~= nil
                    table.insert(threats, { Pos = r.Position, Rad = isMower and 20 or 14 })
                end
            end
        end

        -- Hover safely above ants & lawn mowers while bees clear the field
        local hoverY = gy + 15
        local bestPos, bestClear = Vector3.new(af.Position.X, hoverY, af.Position.Z), -math.huge
        for i = 0, 11 do
            local ang = (i / 12) * math.pi * 2
            local cand = Farm.Clamp(Vector3.new(af.Position.X + math.cos(ang) * 24, hoverY, af.Position.Z + math.sin(ang) * 24), af, 4, hoverY)
            local minC = 100
            for _, th in ipairs(threats) do
                local c = Util.FlatDist(cand, th.Pos) - th.Rad
                if c < minC then minC = c end
            end
            if minC > bestClear then bestClear = minC; bestPos = cand end
        end
        Nav.Go(bestPos, "Fly", false, 2.0)
        return true
    end

    function Ant.Tick()
        if not Config.AutoAnt or Ant.IsInside() then return end
        local now = os.clock()
        if now < (State.AntNextTry or 0) then return end
        State.AntNextTry = now + 25
        local okCan, why = Ant.CanStart()
        if not okCan then State.AntStatusText = tostring(why); return end
        Util.WithDispatchLock(function()
            Nav.Stop()
            Ant.StartRun()
        end)
    end

    -- ========================================================================
    -- AUTO MEMORY MATCH (EXACT PAIR-MEMORY SOLVER FOR ALL 4 BOARDS)
    -- ========================================================================
    MemMatch = {}
    MemMatch.Boards = {
        { Name = "Memory Match",         Cfg = "MemMatchNormal",  MinBees = 10, Cost = 25000,    NightOnly = false },
        { Name = "Mega Memory Match",    Cfg = "MemMatchMega",    MinBees = 15, Cost = 500000,   NightOnly = false },
        { Name = "Winter Memory Match",  Cfg = "AutoWinterMM",    MinBees = 15, Cost = 0,        NightOnly = false, WorkspaceOnly = true },
        { Name = "Night Memory Match",   Cfg = "MemMatchNight",   MinBees = 30, Cost = 5000000,  NightOnly = true  },
        { Name = "Extreme Memory Match", Cfg = "MemMatchExtreme", MinBees = 35, Cost = 25000000, NightOnly = false },
    }
    -- Common junk card icon IDs skipped until the last chance when MemMatchSkipJunk is on
    MemMatch.JunkIds = {
        ["2028574353"] = true, ["1472135114"] = true, -- Honey / common
        ["2028453802"] = true, ["1952740625"] = true, ["1952796032"] = true, -- Treats/Fruits
        ["1952682401"] = true, ["1952711220"] = true, ["1471882621"] = true, -- Seeds/RJ
    }

    function MemMatch.IsNight()
        local ct = S.Lighting and S.Lighting.ClockTime or 12
        return ct >= 18.0 or ct <= 6.2
    end

    function MemMatch.FindGui()
        local pg = LP:FindFirstChild("PlayerGui")
        if not pg then return nil end
        for _, sg in ipairs(pg:GetChildren()) do
            if sg:IsA("ScreenGui") and sg.Enabled and sg ~= ScreenGui then
                for _, d in ipairs(sg:GetDescendants()) do
                    if d:IsA("GuiObject") and d.Visible then
                        local ln = string.lower(d.Name)
                        if string.find(ln, "memorymatch", 1, true) or string.find(ln, "memory_match", 1, true) then
                            return d
                        end
                    end
                end
            end
        end
        return nil
    end

    function MemMatch.ReadTileIcon(btn)
        if not btn or not btn.Parent then return nil end
        for _, d in ipairs(btn:GetDescendants()) do
            if d:IsA("ImageLabel") and d.Visible and d.Image ~= "" then
                local id = string.match(d.Image, "(%d%d%d%d%d+)")
                if id then return id end
            end
        end
        if btn:IsA("ImageButton") and btn.Image ~= "" then
            local id = string.match(btn.Image, "(%d%d%d%d%d+)")
            if id then return id end
        end
        return nil
    end

    function MemMatch.TryApiSolve()
        local getUp = (debug and debug.getupvalue) or getupvalue
        if type(getUp) ~= "function" then return false end
        local mmMgr = Util.GetBssMod("MemoryMatchManager")
        local mmGui = Util.GetBssMod("Gui.MemoryMatch")
        if type(mmMgr) ~= "table" or type(mmMgr.SetActiveGame) ~= "function" or type(mmGui) ~= "table" or type(mmGui.RegisterTileSelected) ~= "function" then
            return false
        end
        local okU, matchGame = pcall(getUp, mmMgr.SetActiveGame, 2)
        if not okU or type(matchGame) ~= "table" or not matchGame.Grid then return false end

        local pg = LP:FindFirstChild("PlayerGui")
        local sg = pg and pg:FindFirstChild("ScreenGui")
        local ml = sg and sg:FindFirstChild("MinigameLayer")
        local gridGui = ml and ml:FindFirstChild("TileGrid", true)
        if not gridGui then return false end

        local tiles = {}
        for _, ch in ipairs(gridGui:GetChildren()) do
            if ch:IsA("GuiObject") and ch.Visible then table.insert(tiles, ch) end
        end
        if #tiles < 4 then return false end

        State.MemMatchActive = true
        local matched, knownByKey, knownIdx = {}, {}, {}
        local function readCard(tile)
            local ok, img, cnt = pcall(function()
                local oc = tile.StageGrow.StagePop.StageFlip.ObjCard.ObjContent.GuiTile.StageGrow.StagePop.StageFlip.ObjCard
                local imgObj = oc.ObjContent.ObjImage
                local id = string.match(imgObj.Image or "", "(%d+)")
                local tc = imgObj:FindFirstChild("TextCount")
                local n = tc and tonumber((string.gsub(tc.Text or "", "x", ""))) or 1
                return id, n
            end)
            if ok and img and img ~= "3690982763" then return img .. ":" .. tostring(cnt) end
            return nil
        end

        local function selectIdx(idx)
            local okT, tileObj = Util.SecureCall(matchGame.Grid.GetTileAtIndex, matchGame.Grid, idx)
            if not okT or not tileObj then return end
            Util.SecureCall(mmGui.RegisterTileSelected, matchGame, tileObj)
            local tw = os.clock()
            while not State.Unloaded and not matchGame.Grid.InputActive and not matchGame.Finished and (os.clock() - tw) < 2.0 do
                task.wait(0.05)
            end
            task.wait(0.16)
        end

        local t0 = os.clock()
        while not State.Unloaded and not State.FreeFlying and not matchGame.Finished and (os.clock() - t0) < 35 do
            -- Scan currently revealed cards
            for i, tile in ipairs(tiles) do
                if not matched[i] and not knownIdx[i] then
                    local key = readCard(tile)
                    if key then
                        knownIdx[i] = key
                        knownByKey[key] = knownByKey[key] or {}
                        table.insert(knownByKey[key], i)
                    end
                end
            end
            local pA, pB = nil, nil
            for key, list in pairs(knownByKey) do
                local alive = {}
                for _, idx in ipairs(list) do if not matched[idx] then table.insert(alive, idx) end end
                knownByKey[key] = alive
                if #alive >= 2 then
                    local imgId = string.match(tostring(key), "^(%d+)")
                    local isJunk = Config.MemMatchSkipJunk and imgId and MemMatch.JunkIds[imgId]
                    if not isJunk then pA, pB = alive[1], alive[2]; break end
                end
            end
            if pA and pB then
                selectIdx(pA); selectIdx(pB)
                matched[pA] = true; matched[pB] = true
            else
                local u1 = nil
                for i = 1, #tiles do if not matched[i] and not knownIdx[i] then u1 = i; break end end
                if not u1 then break end
                selectIdx(u1)
                local k1 = readCard(tiles[u1])
                if k1 then
                    knownIdx[u1] = k1; knownByKey[k1] = knownByKey[k1] or {}; table.insert(knownByKey[k1], u1)
                else
                    knownIdx[u1] = "seen"
                end
                local partner = nil
                if k1 and knownByKey[k1] then
                    for _, idx in ipairs(knownByKey[k1]) do if idx ~= u1 and not matched[idx] then partner = idx; break end end
                end
                if partner then
                    selectIdx(partner); matched[u1] = true; matched[partner] = true
                else
                    local u2 = nil
                    for i = 1, #tiles do if i ~= u1 and not matched[i] and not knownIdx[i] then u2 = i; break end end
                    if not u2 then break end
                    selectIdx(u2)
                    local k2 = readCard(tiles[u2])
                    if k2 then
                        knownIdx[u2] = k2; knownByKey[k2] = knownByKey[k2] or {}; table.insert(knownByKey[k2], u2)
                        if k1 and k2 == k1 then matched[u1] = true; matched[u2] = true end
                    else
                        knownIdx[u2] = "seen"
                    end
                end
            end
        end
        State.MemMatchActive = false
        return true
    end

    function MemMatch.SolveBoard()
        if MemMatch.TryApiSolve() then return true end
        local gui = MemMatch.FindGui()
        if not gui then return false end
        State.MemMatchActive = true
        local knownByIcon, knownTile, matched = {}, {}, {}

        local function collectTiles()
            local list = {}
            for _, d in ipairs(gui:GetDescendants()) do
                if (d:IsA("ImageButton") or d:IsA("TextButton")) and d.Visible and d.AbsoluteSize.X >= 28 and d.AbsoluteSize.Y >= 28 then
                    local ln = string.lower(d.Name)
                    if not string.find(ln, "close", 1, true) and not string.find(ln, "exit", 1, true) then
                        table.insert(list, d)
                    end
                end
            end
            return list
        end

        local t0 = os.clock()
        while not State.Unloaded and not State.FreeFlying and gui.Parent and gui.Visible and (os.clock() - t0) < 35 do
            local tiles = collectTiles()
            if #tiles < 4 then break end

            -- 1. If we already know a complete un-matched pair, click both!
            local pairA, pairB = nil, nil
            for icon, list in pairs(knownByIcon) do
                local alive = {}
                for _, b in ipairs(list) do
                    if b and b.Parent and b.Visible and not matched[b] then table.insert(alive, b) end
                end
                knownByIcon[icon] = alive
                if #alive >= 2 then pairA, pairB = alive[1], alive[2]; break end
            end

            if pairA and pairB then
                Quests.FireGuiBtn(pairA); task.wait(0.32)
                Quests.FireGuiBtn(pairB); task.wait(0.45)
                matched[pairA] = true; matched[pairB] = true
            else
                -- 2. Flip first unknown tile
                local unk1 = nil
                for _, b in ipairs(tiles) do
                    if not knownTile[b] and not matched[b] then unk1 = b; break end
                end
                if not unk1 then break end
                local beforeId = MemMatch.ReadTileIcon(unk1)
                Quests.FireGuiBtn(unk1); task.wait(0.35)
                local id1 = MemMatch.ReadTileIcon(unk1)
                if id1 and id1 ~= beforeId then
                    knownTile[unk1] = id1
                    knownByIcon[id1] = knownByIcon[id1] or {}
                    table.insert(knownByIcon[id1], unk1)
                else
                    knownTile[unk1] = "seen"
                end

                -- If id1 matches an already known tile, click that partner right away!
                local partner = nil
                if id1 and knownByIcon[id1] then
                    for _, b in ipairs(knownByIcon[id1]) do
                        if b ~= unk1 and b.Parent and b.Visible and not matched[b] then partner = b; break end
                    end
                end

                if partner then
                    Quests.FireGuiBtn(partner); task.wait(0.45)
                    matched[unk1] = true; matched[partner] = true
                else
                    local unk2 = nil
                    for _, b in ipairs(tiles) do
                        if b ~= unk1 and not knownTile[b] and not matched[b] then unk2 = b; break end
                    end
                    if not unk2 then break end
                    local before2 = MemMatch.ReadTileIcon(unk2)
                    Quests.FireGuiBtn(unk2); task.wait(0.35)
                    local id2 = MemMatch.ReadTileIcon(unk2)
                    if id2 and id2 ~= before2 then
                        knownTile[unk2] = id2
                        knownByIcon[id2] = knownByIcon[id2] or {}
                        table.insert(knownByIcon[id2], unk2)
                        if id1 and id2 == id1 then matched[unk1] = true; matched[unk2] = true end
                    else
                        knownTile[unk2] = "seen"
                    end
                    task.wait(0.55)
                end
            end
        end
        State.MemMatchActive = false
        return true
    end

    function MemMatch.Tick()
        if not Config.AutoMemMatch then return end
        local now = os.clock()
        if now < (State.MemMatchNextTry or 0) then return end
        State.MemMatchNextTry = now + 20

        local bees = tonumber(State.HiveBeeCount) or 0
        local honey = Refs.Honey and Refs.Honey.Value or 0
        for _, b in ipairs(MemMatch.Boards) do
            local wsOk = (not b.WorkspaceOnly) or (Util.Folder("Toys") and Util.Folder("Toys"):FindFirstChild(b.Name) ~= nil)
            if Config[b.Cfg] and wsOk and (bees == 0 or bees >= b.MinBees) and honey >= b.Cost
                and (not b.NightOnly or MemMatch.IsNight()) and Items.ToyReady(b.Name) then
                Util.WithDispatchLock(function()
                    Nav.Stop()
                    State.MemMatchStatusText = "Playing: " .. b.Name
                    if UI and UI.SetStatus then UI.SetStatus("Memory Match", b.Name) end
                    local pos = Items.ToyPos(b.Name)
                    if pos and not Nav.MoveWait(pos, 25, 5.5) then return end
                    Nav.Stop(); task.wait(0.3)
                    Util.Call(Util.Remote("ToyEvent"), b.Name)
                    local tw = os.clock()
                    while not State.Unloaded and not State.FreeFlying and not MemMatch.FindGui() and (os.clock() - tw) < 3.0 do
                        task.wait(0.15)
                    end
                    if MemMatch.FindGui() then
                        MemMatch.SolveBoard()
                        Util.PushProgLog("Memory Match solved: " .. b.Name)
                    end
                    State.ToyReadyAt[b.Name] = os.time() + (Data.ToyCooldowns[b.Name] or 7200)
                    Items.SaveToyCooldowns()
                    State.MemMatchStatusText = "Done: " .. b.Name
                end)
                return
            end
        end
        State.MemMatchStatusText = "All boards on cooldown / gated"
    end

    -- ========================================================================
    -- AUTO WIND SHRINE
    -- ========================================================================
    Shrine = {}
    Shrine.Items = {
        "Cloud Vial", "Field Dice", "Micro-Converter", "Blueberry", "Strawberry",
        "Pineapple", "SunflowerSeed", "Oil", "Enzymes", "Glitter", "Purple Potion", "GoldEgg",
    }

    function Shrine.Tick()
        if not Config.AutoShrine then return end
        local now = os.clock()
        if now < (State.ShrineNextTry or 0) then return end
        State.ShrineNextTry = now + 30

        local bees = tonumber(State.HiveBeeCount) or 0
        if bees > 0 and bees < 35 then
            State.ShrineStatusText = string.format("Need 35 bees (%d/35)", bees)
            return
        end
        if not Items.ToyReady("Wind Shrine") then
            local rem = Items.GetToyRemainingSec("Wind Shrine")
            State.ShrineStatusText = "Cooldown: " .. Util.FmtTime(rem)
            return
        end

        local item = tostring(Config.ShrineItem or "Cloud Vial")
        local amt = math.clamp(tonumber(Config.ShrineAmount) or 1, 1, 100)
        local minRes = math.max(0, tonumber(Config.ShrineMinReserve) or 2)
        local have = (Prog and Prog.GetMatCount and Prog.GetMatCount(item)) or 0
        -- Respect Honey Mask material reserve so Wind Shrine never drains mask mats
        if Prog and Prog.HoneyMaskPlan and Config.ProgReserveHoneyMask then
            local hm = Prog.HoneyMaskPlan()
            if not hm.Owned and hm.RawReserve then
                local norm = string.lower(string.gsub(item, "[^%w]", ""))
                local hmR = hm.RawReserve[norm] or hm.RawReserve[item] or 0
                minRes = math.max(minRes, hmR)
            end
        end
        if (have - amt) < minRes then
            State.ShrineStatusText = string.format("Keep %s (%d/%d)", item, have, minRes + amt)
            return
        end

        Util.WithDispatchLock(function()
            Nav.Stop()
            State.ShrineStatusText = string.format("Donating %dx %s", amt, item)
            if UI and UI.SetStatus then UI.SetStatus("Wind Shrine", item) end
            local pos = Items.ToyPos("Wind Shrine") or Data.ToyCoords["Wind Shrine"]
            if pos and not Nav.MoveWait(pos, 28, 6.0) then return end
            Nav.Stop(); task.wait(0.3)
            local wsR = Util.Remote("WindShrine")
            local wsTrig = Util.Remote("WindShrineTrigger")
            local eggKey = string.gsub(item, "%s+", "")
            if wsR then
                Util.Call(wsR, eggKey, amt)
                task.wait(0.5)
                if wsTrig then Util.Call(wsTrig) end
            else
                Util.Call(Util.Remote("ToyEvent"), "Wind Shrine")
            end
            task.wait(0.55)
            -- Loot Wind Shrine drop tokens around the shrine
            if pos then
                local lt0 = os.clock()
                while not State.Unloaded and not State.FreeFlying and (os.clock() - lt0) < 16 do
                    local _, _, hrpNow = Nav.Char()
                    if not hrpNow then break end
                    local found = select(1, Farm.FlyCollectLoot(pos, 55, hrpNow, "Shrine Loot", item, os.clock() - lt0))
                    if not found and (os.clock() - lt0) > 4.5 then break end
                    task.wait(0.04)
                end
                Nav.Stop()
            end
            State.ToyReadyAt["Wind Shrine"] = os.time() + (Data.ToyCooldowns["Wind Shrine"] or 3600)
            Items.SaveToyCooldowns()
            State.ShrineStatusText = string.format("Donated %dx %s", amt, item)
            Util.PushProgLog(string.format("Wind Shrine: %dx %s", amt, item))
        end)
    end

    -- ========================================================================
    -- AUTO HONEY STORM
    -- ========================================================================
    HoneyStorm = {}

    function HoneyStorm.IsStormActive()
        local pt = Util.Folder("Particles")
        if pt then
            for _, o in ipairs(pt:GetChildren()) do
                local ln = string.lower(o.Name)
                if string.find(ln, "honeystorm", 1, true) or string.find(ln, "stormcloud", 1, true) then
                    return true
                end
            end
        end
        local col = Util.Folder("Collectibles")
        if col then
            local honeyCnt = 0
            for _, o in ipairs(col:GetChildren()) do
                if o:IsA("BasePart") and o.Transparency < 0.7 and Farm.IsHoneyToken(o) then
                    honeyCnt += 1
                    if honeyCnt >= 18 then return true end
                end
            end
        end
        return false
    end

    function HoneyStorm.Tick()
        if not Config.AutoHoneyStorm and not Config.AutoSummonHoneyStorm then return end
        local now = os.clock()
        if (now - (State.LastHoneyStormCheck or 0)) < 15 then return end
        State.LastHoneyStormCheck = now

        if Config.AutoSummonHoneyStorm and Items.ToyReady("Honey Storm") then
            Util.WithDispatchLock(function()
                Nav.Stop()
                State.HoneyStormStatusText = "Summoning Honey Storm..."
                local pos = Items.ToyPos("Honey Storm") or Data.ToyCoords["Honey Storm"]
                if pos and not Nav.MoveWait(pos, 25, 5.5) then return end
                Nav.Stop(); task.wait(0.25)
                Util.Call(Util.Remote("ToyEvent"), "Honey Storm")
                State.ToyReadyAt["Honey Storm"] = os.time() + (Data.ToyCooldowns["Honey Storm"] or 14400)
                Items.SaveToyCooldowns()
                State.HoneyStormStatusText = "Summoned!"
                Util.PushProgLog("Summoned Honey Storm")
            end)
        end

        State.HoneyStormActive = Config.AutoHoneyStorm and HoneyStorm.IsStormActive() or false
        if State.HoneyStormActive then
            State.HoneyStormStatusText = "Storm Active (Catching)"
        elseif Config.AutoSummonHoneyStorm then
            local rem = Items.GetToyRemainingSec("Honey Storm")
            State.HoneyStormStatusText = rem > 0 and ("Next Summon: " .. Util.FmtTime(rem)) or "Ready to Summon"
        else
            State.HoneyStormStatusText = "Watching for storm"
        end
    end


    -- ========================================================================
    -- AUTO STICK BUG CHALLENGE (TOTEMS + SPINNER DODGE + LOOT)
    -- ========================================================================
    StickBug = {}

    function StickBug.GetHud()
        local pg = LP:FindFirstChild("PlayerGui")
        local sg = pg and pg:FindFirstChild("ScreenGui")
        local ci = sg and sg:FindFirstChild("ChallengeInfo")
        local sb = ci and ci:FindFirstChild("SBChallengeInfo")
        return sb
    end

    function StickBug.IsActive()
        local sb = StickBug.GetHud()
        if sb and sb:IsA("GuiObject") and sb.Visible and sb.Position.X.Scale < 0.9 then
            State.StickBugActive = true
            return true, sb
        end
        State.StickBugActive = false
        return false, nil
    end

    function StickBug.FindTotem()
        local pt = Util.Folder("Particles")
        if not pt then return nil end
        for _, o in ipairs(pt:GetChildren()) do
            if o.Name == "StickBugTotem" then
                local p = o:FindFirstChild("Part") or (o:IsA("BasePart") and o) or o:FindFirstChildWhichIsA("BasePart", true)
                if p and p:IsA("BasePart") and Util.IsFiniteVec(p.Position) then return p end
            end
        end
        return nil
    end

    function StickBug.FindSpinners(field)
        local out = {}
        local pt = Util.Folder("Particles")
        if not pt then return out end
        for _, o in ipairs(pt:GetChildren()) do
            if o.Name == "Spinner" then
                local p = o:FindFirstChild("Part") or o:FindFirstChildWhichIsA("BasePart", true)
                if p and p:IsA("BasePart") and Util.IsFiniteVec(p.Position) then
                    if (not field) or Farm.InField(p.Position, field, 16) then table.insert(out, p.Position) end
                end
            end
        end
        return out
    end

    function StickBug.StepActive(hrp, hum)
        if not Config.AutoStickBug then return false end
        local active, hud = StickBug.IsActive()
        if not active then
            if Config.StickBugLoot and State.StickBugLootPos and os.clock() < (State.StickBugLootUntil or 0) then
                Farm.FlyCollectLoot(State.StickBugLootPos, 65, hrp, "Stick Bug Loot", "Rewards", 0)
                return true
            end
            State.StickBugLootPos = nil
            return false
        end

        -- 1. Destroy Stick Bug Totems first if enabled
        if Config.StickBugTotems then
            local tot = StickBug.FindTotem()
            if tot then
                local fName = Farm.FieldAtPos(tot.Position)
                local f = fName and Farm.FieldPart(fName)
                if f then
                    State.StickBugStatusText = "Totem @ " .. fName
                    UI.SetStatus("Stick Totem", fName)
                    if Config.AutoDig then Farm.DoDig() end
                    local gy = Farm.FieldGroundY(f)
                    if not Farm.InField(hrp.Position, f, 5) then
                        Nav.Go(Vector3.new(f.Position.X, gy, f.Position.Z), nil, true, 4.0)
                    else
                        Nav.Go(Vector3.new(tot.Position.X, hrp.Position.Y, tot.Position.Z), "Walk", false, 2.0)
                    end
                    return true
                end
            end
        end

        -- 2. Locate Stick Bug & dodge spinners
        local sbMod, sbRoot = Combat.FindMob("Stick Bug")
        local fieldName = sbRoot and Farm.FieldAtPos(sbRoot.Position) or nil
        if (not fieldName) and hud then
            local tv = hud:FindFirstChild("TargetValue")
            if tv and tv:IsA("TextLabel") then fieldName = Quests.MatchFieldInText(tv.Text) end
        end
        local field = fieldName and Farm.FieldPart(fieldName) or nil
        if not field then return false end

        State.StickBugStatusText = "Fighting @ " .. fieldName
        State.StickBugLootPos = field.Position
        State.StickBugLootUntil = os.clock() + 10
        UI.SetStatus("Stick Bug", fieldName)
        if Config.AutoDig then Farm.DoDig() end

        local gy = Farm.FieldGroundY(field)
        local spinners = StickBug.FindSpinners(field)
        local anchor = (sbRoot and sbRoot.Position) or field.Position
        local hoverY = gy + 16
        local bestPos, bestScore = Vector3.new(anchor.X, hoverY, anchor.Z), -math.huge
        for k = 0, 11 do
            local ang = (k / 12) * math.pi * 2
            local cand = Farm.Clamp(Vector3.new(anchor.X + math.cos(ang) * 18, hoverY, anchor.Z + math.sin(ang) * 18), field, 4, hoverY)
            local minC = 100
            for _, sp in ipairs(spinners) do minC = math.min(minC, Util.FlatDist(cand, sp) - 20) end
            local sc = (minC < 0 and (-10000 + minC * 100) or math.min(minC, 25) * 10) - Util.FlatDist(cand, hrp.Position) * 0.5
            if sc > bestScore then bestScore = sc; bestPos = cand end
        end
        Nav.Go(bestPos, "Fly", false, 1.5)
        return true
    end

    function StickBug.Tick()
        if not Config.AutoStickBug or not Config.StickBugSpawn or select(1, StickBug.IsActive()) then return end
        local now = os.clock()
        if now < (State.StickBugNextSpawn or 0) then return end
        State.StickBugNextSpawn = now + 60
        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(false)) or State.CachedStats
        if not Config.StickBugTickets and type(st) == "table" and type(st.SystemTimes) == "table" then
            local fe = tonumber(st.SystemTimes.StickBugFreeEntry)
            if fe and (workspace:GetServerTimeNow() - fe) < 129600 then
                State.StickBugStatusText = "Free CD: " .. Util.FmtTime(129600 - (workspace:GetServerTimeNow() - fe))
                return
            end
        end
        local pos, sbNpc = Quests.NpcPos("Stick Bug")
        if not pos or not sbNpc then return end
        Util.WithDispatchLock(function()
            Nav.Stop()
            State.StickBugStatusText = "Starting Stick Bug..."
            if not Nav.MoveWait(pos, 22, 5.5) then State.StickBugStatusText = "Travel failed"; return end
            Nav.Stop(); task.wait(0.35)
            local npcAct = Util.GetBssMod("Activatables.NPCs")
            if type(npcAct) == "table" and type(npcAct.ButtonEffect) == "function" then
                Util.SecureCall(npcAct.ButtonEffect, LP, sbNpc)
            else
                Quests.PressKeyE()
            end
            local pg = LP:FindFirstChild("PlayerGui")
            local sg = pg and pg:FindFirstChild("ScreenGui")
            local npcGui = sg and sg:FindFirstChild("NPC")
            local qBox = sg and sg:FindFirstChild("QuestionBox")
            local t0 = os.clock()
            while not State.Unloaded and npcGui and (not npcGui.Visible) and (os.clock() - t0) < 2.2 do
                task.wait(0.08)
            end
            if npcGui and npcGui.Visible then
                local optFrame = npcGui:FindFirstChild("OptionFrame")
                local opt2 = optFrame and optFrame:FindFirstChild("Option2")
                if optFrame and optFrame.Visible and opt2 and opt2.Visible then
                    Quests.FireGuiBtn(opt2)
                    task.wait(0.45)
                end
                local t1 = os.clock()
                while not State.Unloaded and npcGui.Visible and (os.clock() - t1) < 5.0 do
                    if qBox and qBox.Visible then
                        local box = qBox:FindFirstChild("Box")
                        local btn = box and box:FindFirstChild(Config.StickBugTickets and "YesButton" or "NoButton")
                        if btn then Quests.FireGuiBtn(btn) end
                        if not Config.StickBugTickets then
                            State.StickBugNextSpawn = os.clock() + 900
                            State.StickBugStatusText = "Waiting Free CD (Tickets OFF)"
                        end
                        task.wait(0.35)
                    else
                        local tb = npcGui:FindFirstChild("TextBox")
                        local dTxt = (tb and tb:IsA("TextLabel")) and tostring(tb.Text or "") or ""
                        local h, m = string.match(dTxt, "(%d+)%s*hour"), string.match(dTxt, "(%d+)%s*min")
                        if (h or m) and not Config.StickBugTickets then
                            local cdSec = (tonumber(h) or 0) * 3600 + (tonumber(m) or 0) * 60 + 60
                            State.StickBugNextSpawn = os.clock() + math.max(cdSec, 300)
                            State.StickBugStatusText = "Free CD: " .. Util.FmtTime(cdSec)
                        end
                        local ov = npcGui:FindFirstChild("ButtonOverlay")
                        if ov then Quests.FireGuiBtn(ov) else Quests.PressKeyE() end
                        task.wait(0.3)
                    end
                end
            end
            task.wait(0.6)
            if select(1, StickBug.IsActive()) then
                State.StickBugStatusText = "Challenge Active!"
                Util.PushProgLog("Started Stick Bug Challenge")
            end
        end)
    end

    -- ========================================================================
    -- HIVE TOOLS (AUTO GIFTED BASIC, ROYAL JELLY ROLLER, BEE MUTATIONS)
    -- ========================================================================
    HiveTools = {}
    HiveTools.MythicBees = { Fuzzy = true, Buoyant = true, Tadpole = true, Spicy = true, Precise = true, Vector = true }
    HiveTools.LegendBees = { Baby = true, Carpenter = true, Demon = true, Diamond = true, Lion = true, Music = true, Ninja = true, Shy = true }

    function HiveTools.GetCell()
        local h = Hive.MyModel()
        local cells = h and h:FindFirstChild("Cells")
        local c = math.clamp(tonumber(Config.HiveToolCol) or 1, 1, 5)
        local r = math.clamp(tonumber(Config.HiveToolRow) or 1, 1, 10)
        return cells and cells:FindFirstChild("C" .. c .. "," .. r) or nil, c, r
    end

    function HiveTools.DescribeSelectedCell()
        local cell, c, r = HiveTools.GetCell()
        if not cell then return string.format("Cell (%d,%d): Empty / No Hive", c, r) end
        local ct = cell:FindFirstChild("CellType")
        local bName = (ct and ct:IsA("StringValue") and ct.Value ~= "") and ct.Value or "Empty"
        local isG = cell:FindFirstChild("GiftedCell") ~= nil or cell:FindFirstChild("GiftedOutline") ~= nil
        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(false)) or State.CachedStats
        local hc = type(st) == "table" and type(st.Honeycomb) == "table" and st.Honeycomb["x" .. c] and st.Honeycomb["x" .. c]["y" .. r] or nil
        local mutTxt = "None"
        if type(hc) == "table" and type(hc.Mutas) == "table" then
            local parts = {}
            for k, v in pairs(hc.Mutas) do table.insert(parts, tostring(k) .. "=" .. tostring(v)) end
            if #parts > 0 then mutTxt = table.concat(parts, ", ") end
        end
        local rad = (type(hc) == "table" and hc.Radiation) and "☢️" or ""
        return string.format("Cell (%d,%d): %s%s %s\nMutation: %s", c, r, isG and "★ " or "", bName, rad, mutTxt)
    end

    function HiveTools.EnsureAtHive()
        local sp = Hive.MySpawn()
        local _, _, hrp = Nav.Char()
        if sp and hrp and Util.FlatDist(hrp.Position, sp) > 9 then
            Nav.MoveWait(sp, 25, 4.0)
            Nav.Stop(); task.wait(0.35)
        end
    end

    function HiveTools.ResetRollSettings()
        local psR = Util.Remote("PlayerSettingsEvent")
        if not psR then return end
        for _, flag in ipairs({ "RollToLegendary", "RollToMythic", "RollToMutation", "RollToGifted" }) do
            Util.Call(psR, flag, false)
        end
    end

    function HiveTools.MatchesRjTarget(cell)
        if not cell then return false end
        if Config.RjStopGifted and cell:FindFirstChild("GiftedCell") then return true end
        local ct = cell:FindFirstChild("CellType")
        local raw = (ct and ct:IsA("StringValue")) and ct.Value or ""
        local clean = string.gsub(raw, "Bee$", "")
        local targetBee = tostring(Config.RjTargetBee or "Any")
        if targetBee ~= "Any" and targetBee ~= "" and string.lower(clean) == string.lower(targetBee) then return true end
        local rar = tostring(Config.RjTargetRarity or "None")
        if rar == "Mythic" and HiveTools.MythicBees[clean] then return true end
        if rar == "Legendary" and (HiveTools.LegendBees[clean] or HiveTools.MythicBees[clean]) then return true end
        return false
    end

    function HiveTools.StepGiftedBasic()
        local cell, c, r = HiveTools.GetCell()
        if not cell then Config.AutoGiftedBasic = false; State.HiveToolStatusText = "Cell not found"; return end
        local ct = cell:FindFirstChild("CellType")
        if ct and ct.Value == "BasicBee" and cell:FindFirstChild("GiftedCell") then
            Config.AutoGiftedBasic = false
            State.HiveToolStatusText = "DONE: Gifted Basic Bee!"
            Util.PushProgLog("Rolled Gifted Basic Bee @ (" .. c .. "," .. r .. ")")
            Util.SyncUI(); return
        end
        local basicCnt = (Prog and Prog.GetMatCount and Prog.GetMatCount("Basic")) or 0
        local rjCnt = (Prog and Prog.GetMatCount and Prog.GetMatCount("RoyalJelly")) or 0
        if rjCnt <= 0 then Config.AutoGiftedBasic = false; State.HiveToolStatusText = "Out of Royal Jelly"; Util.SyncUI(); return end
        if basicCnt <= 0 then
            local honey = Refs.Honey and Refs.Honey.Value or 0
            if Config.GiftedBasicBuyEggs and honey >= 10000000 then
                State.HiveToolStatusText = "Buying Basic Eggs..."
                Nav.MoveWait(Vector3.new(-140, 4, 240), 22, 6.0)
                for _ = 1, 5 do
                    if State.Unloaded or not Config.AutoGiftedBasic then break end
                    Util.Call(Util.Remote("ItemPackageEvent"), "Purchase", { Type = "Basic", Category = "Eggs", Amount = 1 })
                    task.wait(0.28)
                end
                if Prog and Prog.RefreshStats then Prog.RefreshStats(true) end
                return
            else
                Config.AutoGiftedBasic = false; State.HiveToolStatusText = "Out of Basic Eggs"; Util.SyncUI(); return
            end
        end

        HiveTools.EnsureAtHive()
        HiveTools.ResetRollSettings()
        local eggType = (ct and ct.Value == "BasicBee") and "RoyalJelly" or "Basic"
        State.HiveToolStatusText = "Gifted Basic: using " .. eggType
        Util.Call(Util.Remote("ConstructCell"), c, r, eggType, 1, false)
        task.wait(0.32)
    end

    function HiveTools.StepRjRoller()
        local cell, c, r = HiveTools.GetCell()
        if not cell then Config.AutoRjRoller = false; State.HiveToolStatusText = "Cell not found"; return end
        if HiveTools.MatchesRjTarget(cell) then
            Config.AutoRjRoller = false
            State.HiveToolStatusText = "DONE: Target Bee Reached!"
            Util.PushProgLog("RJ Roller finished @ (" .. c .. "," .. r .. ")")
            Util.SyncUI(); return
        end
        local rjCnt = (Prog and Prog.GetMatCount and Prog.GetMatCount("RoyalJelly")) or 0
        if rjCnt <= 0 then Config.AutoRjRoller = false; State.HiveToolStatusText = "Out of Royal Jelly"; Util.SyncUI(); return end
        HiveTools.EnsureAtHive()
        State.HiveToolStatusText = "Rolling RJ -> " .. tostring(Config.RjTargetBee) .. "/" .. tostring(Config.RjTargetRarity)
        Util.Call(Util.Remote("ConstructCell"), c, r, "RoyalJelly", 1, false)
        task.wait(0.30)
    end

    function HiveTools.StepMutations()
        local cell, c, r = HiveTools.GetCell()
        if not cell then Config.AutoMutations = false; State.HiveToolStatusText = "Cell not found"; return end
        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(true)) or State.CachedStats
        local hc = type(st) == "table" and type(st.Honeycomb) == "table" and st.Honeycomb["x" .. c] and st.Honeycomb["x" .. c]["y" .. r] or nil
        if type(hc) ~= "table" then State.HiveToolStatusText = "Waiting Honeycomb stats..."; return end

        local target = string.lower(tostring(Config.MutaTarget or "Any"))
        local minPct = tonumber(Config.MutaMinPct) or 1
        if type(hc.Mutas) == "table" then
            for k, val in pairs(hc.Mutas) do
                local lk = string.lower(tostring(k))
                local num = tonumber(val) or 0
                local eff = (num > 0 and num < 1) and (num * 100) or ((num > 1 and num < 2) and ((num - 1) * 100) or num)
                if (target == "any" or string.find(lk, target, 1, true)) and eff >= minPct then
                    Config.AutoMutations = false
                    State.HiveToolStatusText = string.format("DONE: %s (%.1f)", tostring(k), eff)
                    Util.PushProgLog("Mutation rolled: " .. tostring(k))
                    Util.SyncUI(); return
                end
            end
        end

        HiveTools.EnsureAtHive()
        if not hc.Radiation then
            local neon = (Prog and Prog.GetMatCount and Prog.GetMatCount("Neonberry")) or 0
            if Config.MutaAutoNeon and neon > 0 then
                State.HiveToolStatusText = "Feeding Neonberry (Radiation)..."
                Util.Call(Util.Remote("ConstructCell"), c, r, "Neonberry", 1, false)
                task.wait(0.4)
                return
            else
                Config.AutoMutations = false; State.HiveToolStatusText = "Need Radiation / Neonberry"; Util.SyncUI(); return
            end
        end

        local bitter = (Prog and Prog.GetMatCount and Prog.GetMatCount("Bitterberry")) or 0
        local batch = math.min(math.clamp(tonumber(Config.MutaBatchAmt) or 50, 1, 100), bitter)
        if batch <= 0 then Config.AutoMutations = false; State.HiveToolStatusText = "Out of Bitterberries"; Util.SyncUI(); return end
        State.HiveToolStatusText = string.format("Feeding %d Bitterberries...", batch)
        Util.Call(Util.Remote("ConstructCell"), c, r, "Bitterberry", batch, false)
        task.wait(0.45)
        if Prog and Prog.RefreshStats then Prog.RefreshStats(true) end
    end

    function HiveTools.Tick()
        if not (Config.AutoGiftedBasic or Config.AutoRjRoller or Config.AutoMutations) then
            State.HiveToolRunning = false; return
        end
        if State.HiveToolRunning or State.DispatchLock or State.IsConverting or State.FreeFlying then return end
        State.HiveToolRunning = true
        Util.WithDispatchLock(function()
            Nav.Stop()
            if Config.AutoGiftedBasic then HiveTools.StepGiftedBasic()
            elseif Config.AutoRjRoller then HiveTools.StepRjRoller()
            elseif Config.AutoMutations then HiveTools.StepMutations() end
        end)
        State.HiveToolRunning = false
    end


    -- ========================================================================
    -- EXTRAS MODULE (AUTO BEEQUIPS BUY & AUTO DELETE WEAK)
    -- ========================================================================
    Extras = {}

    function Extras.TickBeequips()
        if not Config.AutoBuyBeequips and not Config.AutoDelBeequips then return end
        local now = os.clock()
        if (now - (State.LastBeequipCheck or 0)) < 60 then return end
        State.LastBeequipCheck = now

        -- 1. Auto Buy high-potential Beequips from Dapper Bear Shop
        if Config.AutoBuyBeequips then
            local bees = tonumber(State.HiveBeeCount) or 0
            local minPot = math.clamp(tonumber(Config.BeequipMinPot) or 4, 1, 5)
            local mod = Util.GetBssMod("ShopTools.CyclingShopTools")
            if (bees == 0 or bees >= 10) and type(mod) == "table" and type(mod.GetCache) == "function" then
                local ok, cache = Util.SecureCall(mod.GetCache)
                if ok and type(cache) == "table" then
                    for k, item in pairs(cache) do
                        if type(item) == "table" and type(item.Packs) == "table" and type(item.Packs[1]) == "table" then
                            local pot = (tonumber(item.Packs[1].Quality) or 0) * 5
                            local cost = tonumber(item.Cost) or 0
                            local honey = Refs.Honey and Refs.Honey.Value or 0
                            if pot >= minPot and (cost == 0 or honey >= cost) then
                                Util.WithDispatchLock(function()
                                    Nav.Stop()
                                    State.BeequipStatusText = string.format("Buying %s (%.1f★)", tostring(item.DisplayName or k), pot)
                                    if UI and UI.SetStatus then UI.SetStatus("Dapper Shop", tostring(item.DisplayName or "Beequip")) end
                                    if Nav.MoveWait(Vector3.new(504, 139, -366), 25, 6.0) then
                                        Nav.Stop(); task.wait(0.25)
                                        Util.Call(Util.Remote("ItemPackageEvent"), "Purchase", { Type = k, Category = "Bundle", Amount = 1 })
                                        Util.PushProgLog(string.format("Bought Beequip: %s (%.1f★)", tostring(item.DisplayName or k), pot))
                                        task.wait(0.4)
                                    end
                                end)
                                break
                            end
                        end
                    end
                end
            end
        end

        -- 2. Auto Delete weak unequipped Beequips below threshold
        if Config.AutoDelBeequips then
            local bqR = Util.Remote("BeequipEvent")
            local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(false)) or State.CachedStats
            local bqs = type(st) == "table" and type(st.Beequips) == "table" and st.Beequips or nil
            local delBelow = math.clamp(tonumber(Config.BeequipDelBelow) or 2, 1, 5)
            if bqR and bqs then
                local delCnt = 0
                for _, bucket in ipairs({ "Storage", "Inbox" }) do
                    if type(bqs[bucket]) == "table" then
                        for _, bq in ipairs(bqs[bucket]) do
                            if type(bq) == "table" and bq.IDs and tonumber(bq.Q) then
                                local pot = tonumber(bq.Q) * 5
                                if math.floor(pot) < delBelow then
                                    Util.Call(bqR, "Discard", { BeequipIDs = bq.IDs })
                                    delCnt += 1
                                    task.wait(0.25)
                                    if delCnt >= 3 then break end
                                end
                            end
                        end
                    end
                    if delCnt >= 3 then break end
                end
                if delCnt > 0 then
                    State.BeequipStatusText = "Discarded " .. tostring(delCnt) .. " weak BQs"
                    Util.PushProgLog("Beequips discarded: " .. tostring(delCnt))
                else
                    State.BeequipStatusText = "Storage clean (<" .. tostring(delBelow) .. "★)"
                end
            end
        end
    end


    -- ========================================================================
    -- REAL POLLEN BUFF MAINTAINER (STACK SAVER + GLITTER EXTENDER + SAFE GUARD)
    -- ========================================================================
    BuffKeep = {}

    BuffKeep.FieldBuffDefs = {
        { pat = "blue boost",   compact = "blueboost",   dur = 15, saveAt = 4.5, tokens = { ["Blue Boost"] = 2400, BlueCore = 520 }, label = "Blue Boost" },
        { pat = "red boost",    compact = "redboost",    dur = 15, saveAt = 4.5, tokens = { ["Red Boost"] = 2400, RedCore = 520 },   label = "Red Boost" },
        { pat = "white boost",  compact = "whiteboost",  dur = 15, saveAt = 4.5, tokens = { ["White Boost"] = 2400, CoreBuff = 420 }, label = "White Boost" },
        { pat = "focus",        compact = "focus",       dur = 20, saveAt = 5.0, tokens = { ["Focus"] = 2200 },                      label = "Focus" },
        { pat = "haste",        compact = "haste",       dur = 20, saveAt = 4.5, tokens = { ["Haste"] = 1900 },                      label = "Haste" },
        { pat = "bomb combo",   compact = "bombcombo",   dur = 10, saveAt = 3.5, tokens = { ["Blue Bomb"] = 1750, ["Red Bomb"] = 1750, ["Buzz Bomb"] = 1650 }, label = "Bomb Combo" },
        { pat = "balloon aura", compact = "balloonaura", dur = 30, saveAt = 6.0, tokens = { ["Inflate Balloon"] = 1650, ["Surprise Party"] = 1650 }, label = "Balloon Aura" },
    }

    function BuffKeep.ScanFieldBoostTimer(fieldName)
        if type(fieldName) ~= "string" or fieldName == "" then return 0, nil end
        local sh = Boost and Boost.ShortFieldName and Boost.ShortFieldName(fieldName) or ""
        if sh == "" then return 0, nil end
        local bestStack, bestRem = 0, nil

        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(false)) or State.CachedStats
        if type(st) == "table" and Webhook and Webhook.ExtractModEntry then
            local nowTs = os.time()
            for _, cont in ipairs({ st.Modifiers, st.Buffs, st.ActiveBuffs, st.BuffTimers }) do
                if type(cont) == "table" then
                    for k, v in pairs(cont) do
                        local lk = string.lower(tostring(k))
                        if string.find(lk, "boost", 1, true) and string.find(lk, sh, 1, true) then
                            local isAct, stk, rem = Webhook.ExtractModEntry(v, nowTs, 0)
                            if isAct then
                                bestStack = math.max(bestStack, tonumber(stk) or 1)
                                if rem and rem > 0 and rem <= 960 then
                                    bestRem = (bestRem and math.max(bestRem, rem)) or rem
                                end
                            end
                        end
                    end
                end
            end
        end

        if Webhook and Webhook.ScanTileGrid then
            for _, t in ipairs(Webhook.ScanTileGrid()) do
                if not t.isChargeCounter and string.find(t.blob, "boost", 1, true) and string.find(t.blob, sh, 1, true) then
                    bestStack = math.max(bestStack, tonumber(t.stack) or 1)
                    local rem = t.durSec
                    if (not rem) and t.barRatio and t.barRatio > 0 then
                        rem = t.barRatio * 900
                    end
                    if rem and rem > 0 and rem <= 960 then
                        bestRem = (bestRem and math.max(bestRem, rem)) or rem
                    end
                end
            end
        end
        return bestStack, bestRem
    end

    function BuffKeep.ScanExpiringStacks(force)
        local now = os.clock()
        if (not force) and (now - (State.LastBuffKeepScan or 0)) < 0.45 then
            return State.BuffUrgentMap
        end
        State.LastBuffKeepScan = now

        local urgent, names, seenName = {}, {}, {}
        local remByCompact = {}

        local st = (Webhook and Webhook.GetLiveStats and Webhook.GetLiveStats(false)) or State.CachedStats
        if type(st) == "table" and Webhook and Webhook.ExtractModEntry then
            local nowTs = os.time()
            for _, cont in ipairs({ st.Modifiers, st.Buffs, st.ActiveBuffs, st.BuffTimers }) do
                if type(cont) == "table" then
                    for k, v in pairs(cont) do
                        local ck = string.gsub(string.lower(tostring(k)), "[%s_%-]", "")
                        for _, def in ipairs(BuffKeep.FieldBuffDefs) do
                            if string.find(ck, def.compact, 1, true) then
                                local isAct, _, rem = Webhook.ExtractModEntry(v, nowTs, 0)
                                if isAct and rem and rem > 0 and rem <= (def.dur + 5) then
                                    remByCompact[def.compact] = math.min(remByCompact[def.compact] or rem, rem)
                                end
                            end
                        end
                    end
                end
            end
        end

        if Webhook and Webhook.ScanTileGrid then
            for _, t in ipairs(Webhook.ScanTileGrid()) do
                if not t.isChargeCounter then
                    local cb = string.gsub(t.blob or "", "[%s_%-]", "")
                    for _, def in ipairs(BuffKeep.FieldBuffDefs) do
                        if string.find(t.blob or "", def.pat, 1, true) or string.find(cb, def.compact, 1, true) then
                            local rem = t.durSec
                            if (not rem) and t.barRatio and t.barRatio > 0.01 then
                                rem = t.barRatio * def.dur
                            end
                            if rem and rem > 0 and rem <= (def.dur + 5) then
                                remByCompact[def.compact] = math.min(remByCompact[def.compact] or rem, rem)
                            end
                        end
                    end
                end
            end
        end

        local anyUrgent = false
        for _, def in ipairs(BuffKeep.FieldBuffDefs) do
            local rem = remByCompact[def.compact]
            if rem and rem <= def.saveAt then
                anyUrgent = true
                if not seenName[def.label] then
                    seenName[def.label] = true
                    table.insert(names, string.format("%s(%.0fs)", def.label, rem))
                end
                for tk, w in pairs(def.tokens) do
                    urgent[tk] = math.max(urgent[tk] or 0, w)
                end
            end
        end
        -- Token Link sweeps the whole field at once — top saver whenever any stack is expiring!
        if anyUrgent then
            urgent["Link"] = math.max(urgent["Link"] or 0, 2100)
            urgent["Token Link"] = math.max(urgent["Token Link"] or 0, 2100)
        end

        State.BuffUrgentMap = urgent
        State.BuffUrgentText = (#names > 0) and ("Saving: " .. table.concat(names, ", ")) or "Stacks healthy"
        return urgent
    end

    function BuffKeep.CanSpendMaterial(itemName, minReserve)
        if not itemName or itemName == "" then return false end
        local have = (Prog and Prog.GetMatCount and Prog.GetMatCount(itemName)) or nil
        if have == nil then return false end -- never spend blindly before inventory stats load
        local effRes = math.max(0, tonumber(minReserve) or 0)
        if Prog and Prog.HoneyMaskPlan and Config.ProgReserveHoneyMask then
            local hm = Prog.HoneyMaskPlan()
            if not hm.Owned and type(hm.RawReserve) == "table" then
                local norm = string.lower(string.gsub(itemName, "[^%w]", ""))
                local hmR = hm.RawReserve[norm] or hm.RawReserve[itemName] or 0
                effRes = math.max(effRes, hmR)
            end
        end
        return (have - 1) >= effRes
    end

    function BuffKeep.Tick(onField)
        if not Config.BuffMaintainer then
            State.BuffUrgentMap = {}
            State.BuffUrgentText = "OFF"
            State.BuffKeepStatusText = "OFF | Guard: " .. (Config.SafeAntiReset and "SAFE" or "RAW")
            return
        end

        local now = os.clock()
        if Config.BuffSaveStacks then
            BuffKeep.ScanExpiringStacks(false)
        else
            State.BuffUrgentMap = {}
            State.BuffUrgentText = "Disabled"
        end

        local curField = Farm.ResolveTargetField()
        local fStack, fRem = BuffKeep.ScanFieldBoostTimer(curField)
        State.BuffFieldStack = fStack or 0
        State.BuffFieldRemSec = fRem

        -- 1. Field Boost Glitter Extender (extends x2..x4 Field Boost right before expiry without dropping stack)
        if Config.BuffExtendGlitter and onField and curField then
            local minStk = math.clamp(tonumber(Config.BuffGlitterMinStack) or 2, 1, 4)
            local atSec = math.clamp(tonumber(Config.BuffGlitterAtSec) or 25, 10, 90)
            if fStack >= minStk and fRem and fRem > 2 and fRem <= atSec and (now - (State.LastGlitterExtendAt or 0)) >= 120 then
                local _, _, hrp = Nav.Char()
                local fPart = Farm.FieldPart(curField)
                if hrp and fPart and Farm.InField(hrp.Position, fPart, 4)
                    and BuffKeep.CanSpendMaterial("Glitter", Config.BuffGlitterReserve or 5) then
                    if Items.Use("Glitter", 120, true) then
                        State.LastGlitterExtendAt = now
                        Util.PushProgLog(string.format("Glitter extend: %s x%d (%.0fs left)", curField, fStack, fRem))
                    end
                end
            end
        end

        -- 2. Staggered real pollen buff consumables while actively farming on field (never spams remotes!)
        if Config.BuffAutoPollenItems and onField and (now - (State.LastBuffItemStagger or 0)) >= 2.2 then
            local isRed = (Config.HiveFarmStyle == "Red")
            local minRes = math.max(0, tonumber(Config.BuffItemMinReserve) or 10)
            local list = { isRed and "Red Extract" or "Blue Extract", "Oil", "Enzymes", "Glue", "Tropical Drink" }
            for _, itemName in ipairs(list) do
                if (not Items.HasActiveBuff(itemName)) and BuffKeep.CanSpendMaterial(itemName, minRes) then
                    if Items.Use(itemName, 605) then
                        State.LastBuffItemStagger = now
                        Util.PushProgLog("BuffKeep used: " .. itemName)
                        break
                    end
                end
            end
        end

        -- 3. Global Wealth Clock x5 & Sticker Stack refresher (runs only when scheduler is free)
        if (not onField) and (not State.DispatchLock) and (not State.IsConverting) and (not State.FreeFlying) then
            if Config.BuffKeepWealthClock and Items.CanUseToy("Wealth Clock", State.CachedStats) and Items.ToyReady("Wealth Clock") then
                Util.WithDispatchLock(function()
                    Nav.Stop()
                    local pos = Items.ToyPos("Wealth Clock")
                    if pos and Nav.MoveWait(pos, 22, 4.5) then
                        task.wait(0.25)
                        Util.Call(Util.Remote("ToyEvent"), "Wealth Clock")
                        task.wait(0.35)
                        local ls = Items.ReadToyLabelSec("Wealth Clock")
                        State.ToyReadyAt["Wealth Clock"] = os.time() + ((ls and ls > 0) and ls or 3600)
                        Items.SaveToyCooldowns()
                        Util.PushProgLog("Wealth Clock x5 refreshed")
                    end
                end)
            elseif Config.BuffKeepStickerStack and Items.CanUseToy("Sticker Stack", State.CachedStats)
                and (now - (State.LastStickerStackTry or 0)) >= 180 and not Items.HasActiveBuff("Sticker Stack") then
                State.LastStickerStackTry = now
                Util.WithDispatchLock(function()
                    Nav.Stop()
                    local pos = Items.ToyPos("Sticker Stack")
                    if pos and Nav.MoveWait(pos, 25, 4.5) then
                        task.wait(0.35)
                        local ssR, toyR = Util.Remote("StickerStack"), Util.Remote("ToyEvent")
                        if ssR then Util.Call(ssR) end
                        if toyR then Util.Call(toyR, "Sticker Stack") end
                        Util.PushProgLog("Sticker Stack refreshed")
                    end
                end)
            end
        end

        local fbStr = (fStack > 0) and string.format("%s x%d (%s)", tostring(curField), fStack, fRem and Util.FmtTime(fRem) or "?") or "No Field Boost"
        local clkRem = Items.GetToyRemainingSec("Wealth Clock")
        local clkStr = (clkRem > 0) and Util.FmtTime(clkRem) or "READY"
        State.BuffKeepStatusText = string.format("Field: %s\n%s | Clock: %s | Guard: %s",
            fbStr, tostring(State.BuffUrgentText or "OK"), clkStr, Config.SafeAntiReset and "SAFE" or "RAW")
    end


    local ThemePresets = {
        ["Aero Blue"]  = { Accent = Color3.fromRGB(79, 163, 255),  AccentSoft = Color3.fromRGB(48, 108, 184) },
        ["Indigo"]     = { Accent = Color3.fromRGB(122, 138, 255), AccentSoft = Color3.fromRGB(76, 89, 186) },
        ["Emerald"]    = { Accent = Color3.fromRGB(52, 211, 153),  AccentSoft = Color3.fromRGB(30, 136, 98) },
        ["Rose"]       = { Accent = Color3.fromRGB(244, 114, 182), AccentSoft = Color3.fromRGB(162, 66, 118) },
        ["Amber"]      = { Accent = Color3.fromRGB(251, 191, 36),  AccentSoft = Color3.fromRGB(172, 126, 20) },
    }
    local initPreset = ThemePresets[Config.UITheme] or ThemePresets["Aero Blue"]
    local Theme = {
        BgMain = Color3.fromRGB(11, 13, 18),
        BgSidebar = Color3.fromRGB(14, 16, 23),
        BgHeader = Color3.fromRGB(15, 18, 26),
        BgCard = Color3.fromRGB(18, 21, 30),
        BgControl = Color3.fromRGB(25, 29, 41),
        BgHover = Color3.fromRGB(34, 40, 56),
        Border = Color3.fromRGB(36, 42, 58),
        Accent = initPreset.Accent,
        AccentSoft = initPreset.AccentSoft,
        Danger = Color3.fromRGB(239, 83, 80),
        Success = Color3.fromRGB(52, 211, 153),
        TextPrimary = Color3.fromRGB(238, 242, 248),
        TextMuted = Color3.fromRGB(139, 149, 172),
    }

    UI = {}
    local IsMobile = S.UIS.TouchEnabled and not S.UIS.KeyboardEnabled
    local function getViewport()
        local cam = workspace.CurrentCamera
        return (cam and cam.ViewportSize) or Vector2.new(1280, 720)
    end

    function UI.Tween(obj, props, dur, style, dir)
        if not obj or not obj.Parent then return nil end
        if not S.Tween then
            for k, v in pairs(props) do pcall(function() obj[k] = v end) end
            return nil
        end
        local ti = TweenInfo.new(dur or 0.16, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out)
        local ok, tw = pcall(function() local t = S.Tween:Create(obj, ti, props); t:Play(); return t end)
        if not ok then
            for k, v in pairs(props) do pcall(function() obj[k] = v end) end
            return nil
        end
        return tw
    end

    local AccentBindings = {}
    function UI.BindAccent(obj, prop, soft)
        if obj then table.insert(AccentBindings, { Obj = obj, Prop = prop, Soft = soft == true }) end
        return obj
    end
    function UI.ApplyTheme(presetName)
        local p = ThemePresets[presetName] or ThemePresets["Aero Blue"]
        Theme.Accent = p.Accent; Theme.AccentSoft = p.AccentSoft
        for _, b in ipairs(AccentBindings) do
            if b.Obj and b.Obj.Parent then
                UI.Tween(b.Obj, { [b.Prop] = b.Soft and Theme.AccentSoft or Theme.Accent }, 0.20)
            end
        end
        Util.SyncUI()
        if UI.SelectTab then UI.SelectTab(State.ActiveTab or "Home") end
    end

    function UI.Parent()
        if gethui then local ok, r = pcall(gethui); if ok and r then return r end end
        local ok = pcall(function() return S.CoreGui.Name end)
        return ok and S.CoreGui or LP:WaitForChild("PlayerGui", 10)
    end
    function UI.New(cls, props, parent) local inst = Instance.new(cls); for k, v in pairs(props) do inst[k] = v end; if parent then inst.Parent = parent end; return inst end
    function UI.Round(p, r) return UI.New("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
    function UI.Stroke(p, c, th) return UI.New("UIStroke", { Color = c, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p) end

    ScreenGui = UI.New("ScreenGui", { Name = "AERO_UI", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, UI.Parent())
    local function earlyCleanupMain()
        State.Unloaded = true
        for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
        if ScreenGui then pcall(function() ScreenGui:Destroy() end) end
    end
    if getgenv then getgenv().AERO_BSS_Cleanup = earlyCleanupMain; getgenv().AERO_ActiveCleanup = earlyCleanupMain end
    _G.AERO_BSS_Cleanup = earlyCleanupMain; _G.AERO_ActiveCleanup = earlyCleanupMain
    if type(shared) == "table" then shared.AERO_BSS_Cleanup = earlyCleanupMain; shared.AERO_ActiveCleanup = earlyCleanupMain end

    -- Sleek Minimalist Status Pill (Watermark)
    Watermark = UI.New("Frame", { Size = UDim2.fromOffset(238, 42), Position = UDim2.fromOffset(14, 46), BackgroundColor3 = Theme.BgHeader, BackgroundTransparency = 0.06, BorderSizePixel = 0, Visible = Config.ShowStatusOverlay }, ScreenGui)
    UI.Round(Watermark, 10); UI.Stroke(Watermark, Theme.Border)
    local wmDot = UI.New("Frame", { Size = UDim2.fromOffset(7, 7), Position = UDim2.fromOffset(11, 10), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, Watermark)
    UI.Round(wmDot, 4); UI.BindAccent(wmDot, "BackgroundColor3")
    Labels.WmTop = UI.New("TextLabel", { Size = UDim2.new(1, -28, 0, 16), Position = UDim2.fromOffset(24, 5), BackgroundTransparency = 1, Text = "AERO  ·  60 FPS · 0 ms", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, Watermark)
    Labels.WmBot = UI.New("TextLabel", { Size = UDim2.new(1, -28, 0, 14), Position = UDim2.fromOffset(24, 22), BackgroundTransparency = 1, Text = "Idle | Target: None", Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, Watermark)

    local FloatBtn = UI.New("TextButton", { Size = UDim2.fromOffset(60, 28), Position = UDim2.fromOffset(14, 96), BackgroundColor3 = Theme.BgHeader, BackgroundTransparency = 0.05, BorderSizePixel = 0, Text = "AERO", Font = Enum.Font.GothamBlack, TextSize = 11, TextColor3 = Theme.Accent, AutoButtonColor = false }, ScreenGui)
    UI.Round(FloatBtn, 14); local floatStroke = UI.Stroke(FloatBtn, Theme.AccentSoft)
    UI.BindAccent(FloatBtn, "TextColor3"); UI.BindAccent(floatStroke, "Color", true)
    Util.Track(FloatBtn.MouseEnter:Connect(function() UI.Tween(FloatBtn, { BackgroundColor3 = Theme.BgHover }, 0.14) end))
    Util.Track(FloatBtn.MouseLeave:Connect(function() UI.Tween(FloatBtn, { BackgroundColor3 = Theme.BgHeader }, 0.14) end))

    FlyBtns = UI.New("Frame", { Size = UDim2.fromOffset(44, 96), Position = UDim2.new(1, -56, 0.5, -48), BackgroundTransparency = 1, Visible = false }, ScreenGui)
    local FlyUpBtn = UI.New("TextButton", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = Theme.BgHeader, BorderSizePixel = 0, Text = "▲", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Theme.Accent, AutoButtonColor = false }, FlyBtns)
    UI.Round(FlyUpBtn, 10); UI.Stroke(FlyUpBtn, Theme.Border); UI.BindAccent(FlyUpBtn, "TextColor3")
    local FlyDnBtn = UI.New("TextButton", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(0, 52), BackgroundColor3 = Theme.BgHeader, BorderSizePixel = 0, Text = "▼", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Theme.Accent, AutoButtonColor = false }, FlyBtns)
    UI.Round(FlyDnBtn, 10); UI.Stroke(FlyDnBtn, Theme.Border); UI.BindAccent(FlyDnBtn, "TextColor3")
    Util.Track(FlyUpBtn.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then State.FlyVert = 1 end end))
    Util.Track(FlyUpBtn.InputEnded:Connect(function() if State.FlyVert == 1 then State.FlyVert = 0 end end))
    Util.Track(FlyUpBtn.MouseLeave:Connect(function() if State.FlyVert == 1 then State.FlyVert = 0 end end))
    Util.Track(FlyDnBtn.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then State.FlyVert = -1 end end))
    Util.Track(FlyDnBtn.InputEnded:Connect(function() if State.FlyVert == -1 then State.FlyVert = 0 end end))
    Util.Track(FlyDnBtn.MouseLeave:Connect(function() if State.FlyVert == -1 then State.FlyVert = 0 end end))

    -- Main Window: Clean Obsidian Frame with Left Sidebar Navigation
    local Main = UI.New("Frame", { Size = UDim2.fromOffset(820, 520), Position = UDim2.fromOffset(40, 40), BackgroundColor3 = Theme.BgMain, BorderSizePixel = 0, ClipsDescendants = true }, ScreenGui)
    UI.Round(Main, 12); UI.Stroke(Main, Theme.Border)
    local MainScale = UI.New("UIScale", { Scale = 1 }, Main)

    local TitleH = IsMobile and 40 or 38
    local SidebarW = IsMobile and 104 or 124
    local Header = UI.New("Frame", { Size = UDim2.new(1, 0, 0, TitleH), BackgroundColor3 = Theme.BgHeader, BorderSizePixel = 0 }, Main)
    UI.New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = Theme.Border, BorderSizePixel = 0 }, Header)

    local brandDot = UI.New("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(14, math.floor((TitleH - 8) * 0.5)), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, Header)
    UI.Round(brandDot, 4); UI.BindAccent(brandDot, "BackgroundColor3")
    UI.New("TextLabel", { Size = UDim2.fromOffset(78, 22), Position = UDim2.fromOffset(28, math.floor((TitleH - 22) * 0.5)), BackgroundTransparency = 1, Text = "AERO", Font = Enum.Font.GothamBlack, TextSize = 14, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left }, Header)
    local verPill = UI.New("TextLabel", { Size = UDim2.fromOffset(44, 18), Position = UDim2.fromOffset(78, math.floor((TitleH - 18) * 0.5)), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = "BSS", Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = Theme.Accent }, Header)
    UI.Round(verPill, 5); UI.BindAccent(verPill, "TextColor3")

    Labels.HeaderStatus = UI.New("TextLabel", { Size = UDim2.new(1, -240, 1, 0), Position = UDim2.fromOffset(132, 0), BackgroundTransparency = 1, Text = "Idle", Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, Header)

    local function bindClick(btn, fn)
        if not btn or type(fn) ~= "function" then return end
        local lastFire = 0
        local function fire()
            local nowC = os.clock()
            if (nowC - lastFire) < 0.08 then return end
            lastFire = nowC
            local okC, errC = pcall(fn)
            if not okC then warn("[AERO/UI] " .. tostring(errC)) end
        end
        Util.Track(btn.MouseButton1Click:Connect(fire))
        Util.Track(btn.Activated:Connect(fire))
    end

    local MinBtn = UI.New("TextButton", { Size = UDim2.fromOffset(26, 24), Position = UDim2.new(1, -96, 0, math.floor((TitleH - 24) * 0.5)), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = "—", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Theme.TextMuted, AutoButtonColor = false, Active = true, ZIndex = 10 }, Header)
    UI.Round(MinBtn, 7); UI.Stroke(MinBtn, Theme.Border)
    Util.Track(MinBtn.MouseEnter:Connect(function() UI.Tween(MinBtn, { BackgroundColor3 = Theme.BgHover, TextColor3 = Theme.TextPrimary }, 0.14) end))
    Util.Track(MinBtn.MouseLeave:Connect(function() UI.Tween(MinBtn, { BackgroundColor3 = Theme.BgControl, TextColor3 = Theme.TextMuted }, 0.14) end))

    local UnloadBtn = UI.New("TextButton", { Size = UDim2.fromOffset(58, 24), Position = UDim2.new(1, -64, 0, math.floor((TitleH - 24) * 0.5)), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = "UNLOAD", Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = Theme.TextMuted, AutoButtonColor = false, Active = true, ZIndex = 10 }, Header)
    UI.Round(UnloadBtn, 7); local ulStroke = UI.Stroke(UnloadBtn, Theme.Border)
    Util.Track(UnloadBtn.MouseEnter:Connect(function() UI.Tween(UnloadBtn, { BackgroundColor3 = Color3.fromRGB(58, 24, 28), TextColor3 = Theme.Danger }, 0.14); UI.Tween(ulStroke, { Color = Theme.Danger }, 0.14) end))
    Util.Track(UnloadBtn.MouseLeave:Connect(function() UI.Tween(UnloadBtn, { BackgroundColor3 = Theme.BgControl, TextColor3 = Theme.TextMuted }, 0.14); UI.Tween(ulStroke, { Color = Theme.Border }, 0.14) end))
    bindClick(UnloadBtn, function()
        if Cleanup then Cleanup() else earlyCleanupMain() end
    end)

    -- Left Sidebar (clean vertical navigation for all tabs)
    local Sidebar = UI.New("Frame", { Size = UDim2.new(0, SidebarW, 1, -TitleH), Position = UDim2.fromOffset(0, TitleH), BackgroundColor3 = Theme.BgSidebar, BorderSizePixel = 0 }, Main)
    UI.New("Frame", { Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), BackgroundColor3 = Theme.Border, BorderSizePixel = 0 }, Sidebar)

    local SideSearch = UI.New("TextBox", { Size = UDim2.new(1, -14, 0, 23), Position = UDim2.fromOffset(7, 8), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, PlaceholderText = "Search...", PlaceholderColor3 = Theme.TextMuted, Text = "", Font = Enum.Font.GothamMedium, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false }, Sidebar)
    UI.Round(SideSearch, 6); local sideSrchSt = UI.Stroke(SideSearch, Theme.Border)
    UI.New("UIPadding", { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 6) }, SideSearch)
    Util.Track(SideSearch.Focused:Connect(function() UI.Tween(sideSrchSt, { Color = Theme.Accent }, 0.14) end))
    Util.Track(SideSearch.FocusLost:Connect(function() UI.Tween(sideSrchSt, { Color = Theme.Border }, 0.14) end))

    local TabBar = UI.New("ScrollingFrame", { Size = UDim2.new(1, -10, 1, -74), Position = UDim2.fromOffset(5, 36), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = Theme.AccentSoft, CanvasSize = UDim2.fromOffset(0, 0) }, Sidebar)
    local TabLayout = UI.New("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, Padding = UDim.new(0, 4), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, TabBar)
    Util.Track(TabLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        TabBar.CanvasSize = UDim2.fromOffset(0, TabLayout.AbsoluteContentSize.Y + 8)
    end))

    local QuickStopBtn = UI.New("TextButton", { Size = UDim2.new(1, -14, 0, 26), Position = UDim2.new(0, 7, 1, -33), BackgroundColor3 = Color3.fromRGB(46, 22, 26), BorderSizePixel = 0, Text = "STOP ALL", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.Danger, AutoButtonColor = false }, Sidebar)
    UI.Round(QuickStopBtn, 7); UI.Stroke(QuickStopBtn, Color3.fromRGB(92, 38, 44))
    Util.Track(QuickStopBtn.MouseEnter:Connect(function() UI.Tween(QuickStopBtn, { BackgroundColor3 = Color3.fromRGB(68, 28, 34) }, 0.14) end))
    Util.Track(QuickStopBtn.MouseLeave:Connect(function() UI.Tween(QuickStopBtn, { BackgroundColor3 = Color3.fromRGB(46, 22, 26) }, 0.14) end))
    QuickStopBtn.Active = true; QuickStopBtn.ZIndex = 10
    bindClick(QuickStopBtn, function() if StopAll then StopAll(false) end end)

    local ContentArea = UI.New("Frame", { Size = UDim2.new(1, -SidebarW, 1, -TitleH), Position = UDim2.fromOffset(SidebarW, TitleH), BackgroundTransparency = 1 }, Main)

    local function getTopInset()
        local ok, tl = pcall(function() return S.Gui:GetGuiInset() end)
        return (ok and tl) and tl.Y or 36
    end

    local function clampFrameToViewport(frame)
        local vp = getViewport()
        local sz = frame.AbsoluteSize
        local topMin = getTopInset() + 4
        local maxX = math.max(8, vp.X - sz.X - 8)
        local maxY = math.max(topMin, vp.Y - sz.Y - 8)
        local curX = frame.Position.X.Offset
        local curY = frame.Position.Y.Offset
        frame.Position = UDim2.fromOffset(math.clamp(curX, 8, maxX), math.clamp(curY, topMin, maxY))
    end

    local MainWinW, MainWinH = 820, 520
    local TabBtns, TabPages, TabOrderList = {}, {}, {}

    function UI.LayoutTabs()
        local txtSz = (MainWinW < 620) and 10 or 11
        for idx, nm in ipairs(TabOrderList) do
            local b = TabBtns[nm]
            if b and b.Parent then
                b.LayoutOrder = idx
                b.Size = UDim2.new(1, -4, 0, 28)
                b.TextSize = txtSz
            end
        end
    end

    local TabSearchBlob = {}
    local function getTabBlob(nm, pg)
        if TabSearchBlob[nm] then return TabSearchBlob[nm] end
        local buf = { string.lower(nm) }
        if pg then
            for _, d in ipairs(pg:GetDescendants()) do
                if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" then
                    table.insert(buf, string.lower(d.Text))
                end
            end
        end
        local joined = table.concat(buf, " ")
        TabSearchBlob[nm] = joined
        return joined
    end

    Util.Track(SideSearch:GetPropertyChangedSignal("Text"):Connect(function()
        local q = string.lower(string.match(SideSearch.Text or "", "^%s*(.-)%s*$"))
        local firstMatch = nil
        for _, nm in ipairs(TabOrderList) do
            local b = TabBtns[nm]
            local pg = TabPages[nm]
            if b and b.Parent then
                if q == "" then
                    b.Visible = true
                else
                    local hit = string.find(getTabBlob(nm, pg), q, 1, true) ~= nil
                    b.Visible = hit
                    if hit and not firstMatch then firstMatch = nm end
                end
            end
        end
        if q ~= "" and firstMatch and TabBtns[State.ActiveTab] and not TabBtns[State.ActiveTab].Visible then
            UI.SelectTab(firstMatch)
        end
    end))

    function UI.SetMenuOpen(open)
        State.MenuOpen = open == true
        if State.MenuOpen then
            Main.Visible = true
            MainScale.Scale = 0.96
            UI.Tween(MainScale, { Scale = 1 }, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            UI.ApplyResponsiveLayout(false)
        else
            local tw = UI.Tween(MainScale, { Scale = 0.96 }, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            task.delay(0.12, function() if not State.MenuOpen and Main and Main.Parent then Main.Visible = false; MainScale.Scale = 1 end end)
            local _ = tw
        end
    end

    function UI.ApplyResponsiveLayout(recenter)
        local vp = getViewport()
        local sc = IsMobile and (math.clamp(tonumber(Config.UIScale) or 100, 70, 120) / 100) or 1
        local maxW = math.max(320, math.floor(vp.X - 24))
        local maxH = math.max(220, math.floor(vp.Y - getTopInset() - 24))
        MainWinW = math.min(math.floor(820 * sc), maxW)
        MainWinH = math.min(math.floor(520 * sc), maxH)
        Sidebar.Visible = not State.Minimized
        ContentArea.Visible = not State.Minimized
        Main.Size = State.Minimized and UDim2.fromOffset(MainWinW, TitleH) or UDim2.fromOffset(MainWinW, MainWinH)
        UI.LayoutTabs()
        if recenter then
            local topMin = getTopInset() + 8
            Main.Position = UDim2.fromOffset(
                math.max(8, math.floor((vp.X - MainWinW) * 0.5)),
                math.max(topMin, math.floor((vp.Y - MainWinH) * 0.5))
            )
        else
            clampFrameToViewport(Main)
        end
        clampFrameToViewport(Watermark)
        clampFrameToViewport(FloatBtn)
    end

    local function makeDraggable(handle, frame, onTap)
        local dragInput, dragStart, frameStart, moved = nil, Vector2.zero, Vector2.zero, false
        Util.Track(handle.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragInput = i
                dragStart = Vector2.new(i.Position.X, i.Position.Y)
                frameStart = Vector2.new(frame.Position.X.Offset, frame.Position.Y.Offset)
                moved = false
            end
        end))
        Util.Track(S.UIS.InputChanged:Connect(function(i)
            if not dragInput or State.Unloaded or not frame.Visible then return end
            local okType = (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement)
                or (dragInput.UserInputType == Enum.UserInputType.Touch and i == dragInput)
            if okType then
                local delta = Vector2.new(i.Position.X - dragStart.X, i.Position.Y - dragStart.Y)
                if not moved and delta.Magnitude <= 6 then return end
                moved = true
                local vp = getViewport()
                local sz = frame.AbsoluteSize
                local topMin = getTopInset() + 4
                local nx = math.clamp(frameStart.X + delta.X, 4, math.max(4, vp.X - sz.X - 4))
                local ny = math.clamp(frameStart.Y + delta.Y, topMin, math.max(topMin, vp.Y - sz.Y - 4))
                frame.Position = UDim2.fromOffset(nx, ny)
            end
        end))
        Util.Track(S.UIS.InputEnded:Connect(function(i)
            if i == dragInput then
                local wasTap = not moved
                dragInput = nil
                if wasTap and onTap then onTap() end
            end
        end))
    end
    makeDraggable(Header, Main)
    makeDraggable(Watermark, Watermark)
    makeDraggable(FloatBtn, FloatBtn, function()
        UI.SetMenuOpen(not State.MenuOpen)
    end)

    bindClick(MinBtn, function()
        State.Minimized = not State.Minimized
        MinBtn.Text = State.Minimized and "+" or "—"
        if State.Minimized then
            Sidebar.Visible = false
            ContentArea.Visible = false
            UI.Tween(Main, { Size = UDim2.fromOffset(MainWinW, TitleH) }, 0.18)
        else
            UI.Tween(Main, { Size = UDim2.fromOffset(MainWinW, MainWinH) }, 0.20)
            task.delay(0.06, function()
                if not State.Minimized and Main and Main.Parent then
                    Sidebar.Visible = true
                    ContentArea.Visible = true
                end
            end)
        end
    end)

    do
        local cam = workspace.CurrentCamera
        if cam then Util.Track(cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() UI.ApplyResponsiveLayout(true) end)) end
    end
    UI.ApplyResponsiveLayout(true)

    function UI.SetStatus(txt, tgt)
        State.LastStatus = txt
        if tgt ~= nil then State.LastTarget = tgt end
        if Labels.HeaderStatus and Labels.HeaderStatus.Parent then
            Labels.HeaderStatus.Text = tostring(State.LastStatus) .. " · " .. tostring(State.LastTarget)
        end
    end

    function UI.RefreshActiveTabUI()
        local tab = State.ActiveTab
        if tab == "Home" and Labels.HomeStats then
            local p, c, pct = Hive.PollenRatio()
            local el = math.max(os.clock() - State.SessionStart, 1)
            local gn = Webhook and Webhook.GetSessionGained() or math.max((Refs.Honey and Refs.Honey.Value or State.StartHoney) - State.StartHoney, 0)
            local bMin = select(1, Hive.GetBalloonBlessingMin())
            local hSp = Hive.MySpawn()
            local hasHBal = hSp and select(1, Hive.MyBalloonInfo(hSp)) or false
            local bStr = (bMin and string.format("%.1fm%s", bMin, State._blessingStack and (" (x" .. tostring(State._blessingStack) .. ")") or "") or "None") .. (hasHBal and " [Hive]" or "")
            local _, hum = Nav.Char()
            local curField = Farm.ResolveTargetField()
            Labels.HomeStats.Text = table.concat({
                "Clock:      " .. Util.SafeDate("%H:%M:%S") .. " | Up: " .. Util.FmtTime(el),
                "Honey:      +" .. Util.FmtNum(gn) .. " (" .. Util.FmtNum((gn / el) * 3600) .. "/h)",
                string.format("Backpack:   %s / %s (%.1f%%)", Util.FmtNum(p), Util.FmtNum(c), pct),
                "Balloon:    " .. bStr .. " | Speed: " .. tostring(math.floor(Nav.GetSpeed(hum))),
                "Field:      " .. tostring(curField) .. " [" .. tostring(Config.HiveFarmStyle or "Blue") .. "] | Tok: " .. Util.FmtNum(State.TokensCollectedSession or 0),
                "State:      " .. State.LastStatus .. " (" .. State.LastTarget .. ")",
            }, "\n")
            UI.Tween(Labels.BagFill, { Size = UDim2.new(math.clamp(pct / 100, 0, 1), 0, 1, 0) }, 0.25)
            Labels.HomeProg.Text = table.concat({
                "Stage:  " .. State.ProgStage, "Target: " .. State.ProgMilestone,
                "Action: " .. State.ProgAction, string.format("Bees: %d | Blue: %d | SSA: %s", State.HiveBeeCount, State.HiveBlueCount, State.HasSSA and "YES" or "NO"),
            }, "\n")
            UI.Tween(Labels.GoalFill, { Size = UDim2.new(math.clamp(State.ProgRatio, 0, 1), 0, 1, 0) }, 0.25)
        elseif tab == "Farm" and Labels.PuffStat then
            local act, stk = Farm.GetPuffBlessingInfo(false)
            local need = Farm.NeedsPuffBlessing()
            if act then
                Labels.PuffStat.Text = string.format("Blessing: x%d · %s", stk or 0, (Config.PuffMaintain100x and not need) and "OK (Farming)" or "Hunting")
                Labels.PuffStat.TextColor3 = (Config.PuffMaintain100x and not need) and Theme.Accent or Theme.TextPrimary
            else
                Labels.PuffStat.Text = "Blessing: None · " .. (Config.PuffMaintain100x and "Hunting 100x" or "Active")
                Labels.PuffStat.TextColor3 = Theme.TextMuted
            end
        elseif tab == "Challenges" and Labels.RbcStat then
            local rbcPass = (Prog and Prog.GetMatCount and Prog.GetMatCount("RoboPass")) or 0
            local antPass = (Prog and Prog.GetMatCount and Prog.GetMatCount("AntPass")) or 0
            Labels.RbcStat.Text = string.format("RBC: %s | Round: %d/%d | Robo Pass: %d", tostring(State.RbcStatusText or "Idle"), State.RbcRound or 0, Config.RbcTargetRound or 10, rbcPass)
            Labels.AntStat.Text = string.format("Ant: %s | Ant Pass: %d", tostring(State.AntStatusText or "Idle"), antPass)
            if Labels.MemStat then Labels.MemStat.Text = "Memory Match: " .. tostring(State.MemMatchStatusText or "Idle") end
            if Labels.ShrineStat then Labels.ShrineStat.Text = "Wind Shrine: " .. tostring(State.ShrineStatusText or "Idle") .. "\nHoney Storm: " .. tostring(State.HoneyStormStatusText or "Idle") end
            if Labels.StickBugStat then Labels.StickBugStat.Text = "Stick Bug: " .. tostring(State.StickBugStatusText or "Idle") end
        elseif tab == "Hive" and Labels.HiveCellInfo then
            Labels.HiveCellInfo.Text = HiveTools and HiveTools.DescribeSelectedCell() or "Scanning..."
            if Labels.HiveToolStat then Labels.HiveToolStat.Text = "Status: " .. tostring(State.HiveToolStatusText or "Idle") end
        elseif tab == "Resources" and Labels.ResStat then
            if ResFarm and ResFarm.UpdateStatusText then ResFarm.UpdateStatusText() end
            Labels.ResStat.Text = State.ResFarmStatusText
            Labels.ResStat.TextColor3 = Config.AutoResFarm and Theme.Accent or Theme.TextPrimary
            if Labels.ResFill then UI.Tween(Labels.ResFill, { Size = UDim2.new(math.clamp(State.ResFarmRatio or 0, 0, 1), 0, 1, 0) }, 0.25) end
            if Labels.ResInv and ResFarm and ResFarm.BuildInventoryText then Labels.ResInv.Text = ResFarm.BuildInventoryText() end
        elseif tab == "Boost" and Labels.BoostStat then
            if Boost and Boost.UpdateStatusText then Boost.UpdateStatusText() end
            Labels.BoostStat.Text = State.BoostStatusText
            Labels.BoostStat.TextColor3 = State.BoostActive and Theme.Accent or Theme.TextMuted
            if Labels.BuffKeepStat then
                Labels.BuffKeepStat.Text = tostring(State.BuffKeepStatusText or "Standby")
                Labels.BuffKeepStat.TextColor3 = Config.BuffMaintainer and Theme.Accent or Theme.TextMuted
            end
        elseif tab == "Items" and Labels.ToyTimers then
            local lines = {}
            for _, pair in ipairs({
                { "Wealth Clock", "AutoWealthClock" }, { "Honey Dispenser", "AutoHoneyDisp" },
                { "Blueberry Dispenser", "AutoBlueberryDisp" }, { "Strawberry Dispenser", "AutoStrawberryDisp" },
                { "Coconut Dispenser", "AutoCocoDisp" }, { "Glue Dispenser", "AutoGlueDisp" },
                { "Treat Dispenser", "AutoTreatDisp" }, { "Free Royal Jelly Dispenser", "AutoRJDisp" },
                { "Ant Pass Dispenser", "AutoAntPassDisp" }, { "Free Robo Pass Dispenser", "AutoRoboPassDisp" },
                { "Blue Field Booster", "AutoBlueBooster" }, { "Red Field Booster", "AutoRedBooster" },
                { "Field Booster", "AutoWhiteBooster" },
            }) do
                if Config[pair[2]] then
                    local rem = Items.GetToyRemainingSec(pair[1])
                    table.insert(lines, string.format("%s: %s", pair[1], rem > 0 and Util.FmtTime(rem) or "READY"))
                end
            end
            Labels.ToyTimers.Text = (#lines > 0) and table.concat(lines, "\n") or "No dispensers enabled"
            if Labels.BeequipStat then Labels.BeequipStat.Text = tostring(State.BeequipStatusText or "Idle") end
        elseif tab == "Webhook" and Labels.WhStat then
            local now = os.clock()
            local iv = math.clamp(tonumber(Config.WebhookIntervalMin) or 15, 1, 180) * 60
            local nextUpd = math.max(0, iv - (now - (State.LastWebhookTime or now)))
            local nextHr = math.max(0, 3600 - (now - (State.WhLastHourlySent or now)))
            Labels.WhStat.Text = table.concat({
                "Status:         " .. (Config.WebhookEnabled and "ENABLED" or "OFF"),
                "Next Honey Upd: " .. Util.FmtTime(nextUpd),
                "Next Hourly:    " .. (Config.WebhookHourlyReport and Util.FmtTime(nextHr) or "OFF"),
                "Graph Samples:  " .. tostring(#State.WhHoneyLog) .. "/60 min | Buffs: " .. tostring(State.WhBuffSamples or 0),
            }, "\n")
        elseif tab == "Progress" and Labels.ProgDetail then
            local hm = Prog and Prog.HoneyMaskPlan and Prog.HoneyMaskPlan() or { Owned = false, Honey = 100000000, Missing = {} }
            local hmText = hm.Owned and "Honey Mask: OWNED" or ("Honey Mask reserve: " .. Util.FmtNum(hm.Honey or 0) .. " honey\nMask materials: " .. (#(hm.Missing or {}) == 0 and "READY" or table.concat(hm.Missing, ", ")))
            Labels.ProgDetail.Text = table.concat({ "Stage: " .. State.ProgStage, "Target: " .. State.ProgMilestone, "Action: " .. State.ProgAction, "Shops: " .. tostring(State.ProgShopStatus or "?"), "Planter: " .. tostring(State.ProgPlanterTarget or "None"), hmText, "Sprinkler: " .. tostring(State.DetectedSprinkler) .. " | Next: " .. tostring(State.ProgSprinklerTarget or "None"), "Auto Dig: " .. tostring(State._digStatus or "Waiting"), "Quests: " .. tostring(State.QuestStatusText or "Scanning"), State.HiveStatsText }, "\n")
            Labels.ProgLog.Text = (#State.ProgLog > 0) and table.concat(State.ProgLog, "\n") or "No actions yet."
        elseif tab == "Planters" and Labels.PlanterStat then
            local nowP = os.clock()
            if (nowP - (State._lastPlanterUiScan or 0)) >= 2.0 then
                State._lastPlanterUiScan = nowP
                pcall(function() Planters.UpdateSummary(Planters.GetActive()) end)
            end
            Labels.PlanterStat.Text = State.PlanterStatusText; Labels.PlanterList.Text = State.PlanterListText
        elseif tab == "Amulets" and Labels.AmuletStat then
            Labels.AmuletStat.Text = State.AmuletStatusText .. "\nLast: " .. State.LastAmuletScoreText
            Labels.AmuletLock.Text = table.concat({
                "Star: " .. (Config.StarAmuletLocked and ("LOCKED (Rank " .. Config.StarLockedTierRank .. ")") or "UNLOCKED"),
                "Moon: " .. (Config.MoonAmuletLocked and "LOCKED" or "UNLOCKED") .. ((State.MoonAmuletCap or 0) > 0 and (" (+" .. Util.FmtNum(State.MoonAmuletCap) .. "/250K)") or ""),
                "Gifted: " .. tostring(State.GiftedTypes) .. "/40 | SSA: " .. (State.HasSSA and "YES" or "NO") .. " | Moons: " .. tostring(State.MoonCharms),
            }, "\n")
        elseif tab == "Quests" and Labels.QuestStat then
            Labels.QuestStat.Text = State.QuestStatusText .. " | Done: " .. tostring(State.QuestCompletedCount)
            Labels.QuestList.Text = State.QuestActiveSummary
        end
    end

    function UI.SelectTab(name)
        State.ActiveTab = name
        for _, dd in ipairs(OpenDropdowns) do dd.Visible = false end
        for k, pg in pairs(TabPages) do
            if k == name then
                pg.Visible = true
                pg.Position = UDim2.fromOffset(14, 15)
                UI.Tween(pg, { Position = UDim2.fromOffset(14, 10) }, 0.16)
            else
                pg.Visible = false
            end
        end
        for k, b in pairs(TabBtns) do
            local on = (k == name)
            UI.Tween(b, { BackgroundColor3 = on and Theme.BgControl or Theme.BgSidebar, TextColor3 = on and Theme.TextPrimary or Theme.TextMuted }, 0.15)
            local ln = b:FindFirstChild("Line")
            if ln then
                ln.Visible = on
                if on then ln.BackgroundColor3 = Theme.Accent end
            end
            local st = b:FindFirstChildOfClass("UIStroke")
            if st then UI.Tween(st, { Color = on and Theme.Border or Theme.BgSidebar }, 0.15) end
        end
        UI.RefreshActiveTabUI()
    end

    function UI.BindScroll(col, lay)
        local function u() col.CanvasSize = UDim2.fromOffset(0, lay.AbsoluteContentSize.Y + 18) end
        Util.Track(lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(u)); task.defer(u)
    end

    function UI.Tab(name)
        local b = UI.New("TextButton", { Size = UDim2.new(1, -4, 0, 28), BackgroundColor3 = Theme.BgSidebar, BorderSizePixel = 0, Text = "   " .. name, Font = Enum.Font.GothamSemibold, TextSize = 11, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false }, TabBar)
        UI.Round(b, 7); UI.Stroke(b, Theme.BgSidebar)
        local line = UI.New("Frame", { Name = "Line", Size = UDim2.fromOffset(3, 14), Position = UDim2.new(0, 3, 0.5, -7), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, Visible = false }, b)
        UI.Round(line, 2); UI.BindAccent(line, "BackgroundColor3")
        Util.Track(b.MouseEnter:Connect(function()
            if State.ActiveTab ~= name then UI.Tween(b, { BackgroundColor3 = Theme.BgCard, TextColor3 = Theme.TextPrimary }, 0.12) end
        end))
        Util.Track(b.MouseLeave:Connect(function()
            if State.ActiveTab ~= name then UI.Tween(b, { BackgroundColor3 = Theme.BgSidebar, TextColor3 = Theme.TextMuted }, 0.12) end
        end))

        local pg = UI.New("Frame", { Size = UDim2.new(1, -28, 1, -20), Position = UDim2.fromOffset(14, 10), BackgroundTransparency = 1, Visible = false }, ContentArea)
        local l = UI.New("ScrollingFrame", { Size = UDim2.new(0.5, -6, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = Theme.AccentSoft, CanvasSize = UDim2.fromOffset(0, 0) }, pg)
        UI.New("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 12) }, l)
        local lL = UI.New("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, l); UI.BindScroll(l, lL)
        local r = UI.New("ScrollingFrame", { Size = UDim2.new(0.5, -6, 1, 0), Position = UDim2.new(0.5, 6, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = Theme.AccentSoft, CanvasSize = UDim2.fromOffset(0, 0) }, pg)
        UI.New("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 12) }, r)
        local rL = UI.New("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, r); UI.BindScroll(r, rL)
        TabBtns[name] = b; TabPages[name] = pg; table.insert(TabOrderList, name)
        UI.LayoutTabs()
        bindClick(b, function() UI.SelectTab(name) end)
        return l, r
    end

    function UI.Section(parent, title)
        local card = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Theme.BgCard, BorderSizePixel = 0 }, parent)
        UI.Round(card, 10); UI.Stroke(card, Theme.Border)
        UI.New("UIPadding", { PaddingTop = UDim.new(0, 11), PaddingBottom = UDim.new(0, 11), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, card)
        UI.New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, card)
        local hdr = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1 }, card)
        local bar = UI.New("Frame", { Size = UDim2.fromOffset(3, 12), Position = UDim2.new(0, 0, 0.5, -6), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, hdr)
        UI.Round(bar, 2); UI.BindAccent(bar, "BackgroundColor3")
        UI.New("TextLabel", { Size = UDim2.new(1, -10, 1, 0), Position = UDim2.fromOffset(9, 0), BackgroundTransparency = 1, Text = title, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left }, hdr)
        UI.New("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Theme.Border, BackgroundTransparency = 0.35, BorderSizePixel = 0 }, card)
        return card
    end

    local VisRules = {}
    function UI.BindVis(obj, pred)
        if not obj or type(pred) ~= "function" then return obj end
        table.insert(VisRules, { Obj = obj, Pred = pred })
        return obj
    end
    function UI.RefreshVisibility()
        for _, r in ipairs(VisRules) do
            if r.Obj and r.Obj.Parent then
                local okP, resP = pcall(r.Pred)
                local show = okP and (resP == true)
                if r.Obj.Visible ~= show then
                    r.Obj.Visible = show
                    if not show then
                        for _, dd in ipairs(OpenDropdowns) do
                            if dd and dd.Parent and dd:IsDescendantOf(r.Obj) then dd.Visible = false end
                        end
                    end
                end
            end
        end
    end

    function UI.Toggle(parent, label, key, cb)
        local row = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Theme.BgCard, BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, parent)
        UI.Round(row, 6)
        local lbl = UI.New("TextLabel", { Size = UDim2.new(1, -42, 1, 0), Position = UDim2.fromOffset(4, 0), BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, row)
        local track = UI.New("Frame", { Size = UDim2.fromOffset(32, 17), Position = UDim2.new(1, -34, 0.5, -8), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0 }, row)
        UI.Round(track, 9); local st = UI.Stroke(track, Theme.Border)
        local knob = UI.New("Frame", { Size = UDim2.fromOffset(13, 13), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = Theme.TextMuted, BorderSizePixel = 0 }, track)
        UI.Round(knob, 7)
        local function ref(instant)
            local v = Config[key] == true
            local d = instant and 0 or 0.16
            if d == 0 then
                track.BackgroundColor3 = v and Theme.Accent or Theme.BgControl
                st.Color = v and Theme.Accent or Theme.Border
                knob.Position = v and UDim2.fromOffset(17, 2) or UDim2.fromOffset(2, 2)
                knob.BackgroundColor3 = v and Color3.fromRGB(255, 255, 255) or Theme.TextMuted
                lbl.TextColor3 = v and Theme.TextPrimary or Theme.TextMuted
            else
                UI.Tween(track, { BackgroundColor3 = v and Theme.Accent or Theme.BgControl }, d)
                UI.Tween(st, { Color = v and Theme.Accent or Theme.Border }, d)
                UI.Tween(knob, { Position = v and UDim2.fromOffset(17, 2) or UDim2.fromOffset(2, 2), BackgroundColor3 = v and Color3.fromRGB(255, 255, 255) or Theme.TextMuted }, d)
                UI.Tween(lbl, { TextColor3 = v and Theme.TextPrimary or Theme.TextMuted }, d)
            end
        end
        ref(true); table.insert(UISync, function() ref(false) end)
        Util.Track(row.MouseEnter:Connect(function() UI.Tween(row, { BackgroundTransparency = 0.65, BackgroundColor3 = Theme.BgHover }, 0.12) end))
        Util.Track(row.MouseLeave:Connect(function() UI.Tween(row, { BackgroundTransparency = 1 }, 0.12) end))
        bindClick(row, function() Config[key] = not Config[key]; ref(false); UI.RefreshVisibility(); scheduleSave(); if cb then cb(Config[key]) end end)
        return row
    end

    function UI.Slider(parent, label, minV, maxV, key, cb)
        local box = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1 }, parent)
        UI.New("TextLabel", { Size = UDim2.new(0.72, 0, 0, 16), BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left }, box)
        local vb = UI.New("TextBox", { Size = UDim2.new(0.24, 0, 0, 17), Position = UDim2.new(0.76, 0, 0, 0), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = tostring(Config[key]), Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.Accent, ClearTextOnFocus = false }, box)
        UI.Round(vb, 5); UI.Stroke(vb, Theme.Border); UI.BindAccent(vb, "TextColor3")
        local hit = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 19), BackgroundTransparency = 1 }, box)
        local trk = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 5), Position = UDim2.new(0, 0, 0.5, -2), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0 }, hit)
        UI.Round(trk, 3)
        local fill = UI.New("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, trk)
        UI.Round(fill, 3); UI.BindAccent(fill, "BackgroundColor3")
        local thumb = UI.New("Frame", { Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = Color3.fromRGB(246, 248, 255), BorderSizePixel = 0 }, trk)
        UI.Round(thumb, 6); local thSt = UI.Stroke(thumb, Theme.Accent); UI.BindAccent(thSt, "Color")
        local function ref()
            local v = math.clamp(tonumber(Config[key]) or minV, minV, maxV); Config[key] = v
            local pct = (v - minV) / math.max(maxV - minV, 1)
            fill.Size = UDim2.new(pct, 0, 1, 0)
            thumb.Position = UDim2.new(pct, 0, 0.5, 0)
            vb.Text = tostring(v)
        end
        ref(); table.insert(UISync, ref)
        Util.Track(vb.FocusLost:Connect(function() local n = tonumber(vb.Text); if n then Config[key] = math.floor(math.clamp(n, minV, maxV) + 0.5) end; ref(); UI.RefreshVisibility(); scheduleSave(); if cb then cb(Config[key]) end end))
        local slInput = nil
        local function upd(x) local rel = math.clamp((x - trk.AbsolutePosition.X) / math.max(trk.AbsoluteSize.X, 1), 0, 1); Config[key] = math.floor(minV + (maxV - minV) * rel + 0.5); ref(); UI.RefreshVisibility(); scheduleSave(); if cb then cb(Config[key]) end end
        Util.Track(hit.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then slInput = i; UI.Tween(thumb, { Size = UDim2.fromOffset(14, 14) }, 0.10); upd(i.Position.X) end
        end))
        Util.Track(S.UIS.InputEnded:Connect(function(i) if i == slInput then slInput = nil; UI.Tween(thumb, { Size = UDim2.fromOffset(12, 12) }, 0.12) end end))
        Util.Track(S.UIS.InputChanged:Connect(function(i)
            if not slInput then return end
            if (slInput.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement)
                or (slInput.UserInputType == Enum.UserInputType.Touch and i == slInput) then upd(i.Position.X) end
        end))
        return box
    end

    function UI.Dropdown(parent, label, options, key, cb)
        local wrap = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, parent)
        UI.New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, wrap)
        UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, wrap)
        local hdr = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = "  " .. tostring(Config[key]), Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false }, wrap)
        UI.Round(hdr, 7); local hdrSt = UI.Stroke(hdr, Theme.Border)
        local chev = UI.New("TextLabel", { Size = UDim2.fromOffset(18, 26), Position = UDim2.new(1, -20, 0, 0), BackgroundTransparency = 1, Text = "▾", Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = Theme.TextMuted }, hdr)
        local targetH = math.min(#options * 22, 112)
        local list = UI.New("ScrollingFrame", { Size = UDim2.new(1, 0, 0, targetH), BackgroundColor3 = Theme.BgMain, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = Theme.Accent, CanvasSize = UDim2.fromOffset(0, #options * 22), Visible = false }, wrap)
        UI.Round(list, 7); local lstSt = UI.Stroke(list, Theme.AccentSoft); UI.BindAccent(lstSt, "Color", true)
        UI.New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
        table.insert(OpenDropdowns, list)
        local function ref() hdr.Text = "  " .. tostring(Config[key]); chev.Text = list.Visible and "▴" or "▾"; UI.Tween(hdrSt, { Color = list.Visible and Theme.AccentSoft or Theme.Border }, 0.14) end
        table.insert(UISync, ref)
        local function pop(opts)
            for _, ch in ipairs(list:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
            targetH = math.min(#opts * 22, 112)
            list.Size = UDim2.new(1, 0, 0, targetH); list.CanvasSize = UDim2.fromOffset(0, #opts * 22)
            for _, opt in ipairs(opts) do
                local it = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "  " .. opt, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = (Config[key] == opt) and Theme.Accent or Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false }, list)
                Util.Track(it.MouseEnter:Connect(function() UI.Tween(it, { TextColor3 = Theme.TextPrimary }, 0.10) end))
                Util.Track(it.MouseLeave:Connect(function() UI.Tween(it, { TextColor3 = (Config[key] == opt) and Theme.Accent or Theme.TextMuted }, 0.10) end))
                bindClick(it, function() Config[key] = opt; list.Visible = false; ref(); UI.RefreshVisibility(); scheduleSave(); syncParentCanvas(); if cb then cb(opt) end end)
            end
        end
        pop(options)
        Util.Track(hdr.MouseEnter:Connect(function() UI.Tween(hdr, { BackgroundColor3 = Theme.BgHover }, 0.12) end))
        Util.Track(hdr.MouseLeave:Connect(function() UI.Tween(hdr, { BackgroundColor3 = Theme.BgControl }, 0.12) end))
        local function syncParentCanvas()
            task.delay(0.18, function()
                local sf = wrap:FindFirstAncestorWhichIsA("ScrollingFrame")
                local lay = sf and sf:FindFirstChildOfClass("UIListLayout")
                if sf and lay then sf.CanvasSize = UDim2.fromOffset(0, lay.AbsoluteContentSize.Y + 24) end
            end)
        end
        bindClick(hdr, function()
            local wasOpen = list.Visible
            for _, dd in ipairs(OpenDropdowns) do dd.Visible = false end
            if not wasOpen then
                list.Size = UDim2.new(1, 0, 0, 0)
                list.Visible = true
                UI.Tween(list, { Size = UDim2.new(1, 0, 0, targetH) }, 0.16)
            else
                list.Visible = false
            end
            ref()
            syncParentCanvas()
        end)
        return pop, wrap
    end

    function UI.MultiDropdown(parent, label, options, key, cb)
        local wrap = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, parent)
        UI.New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, wrap)
        UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, wrap)
        local hdr = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = "  None", Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = false }, wrap)
        UI.Round(hdr, 7); UI.Stroke(hdr, Theme.Border)
        local targetH = math.min((#options + 1) * 22, 126)
        local list = UI.New("ScrollingFrame", { Size = UDim2.new(1, 0, 0, targetH), BackgroundColor3 = Theme.BgMain, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = Theme.Accent, CanvasSize = UDim2.fromOffset(0, (#options + 1) * 22), Visible = false }, wrap)
        UI.Round(list, 7); UI.Stroke(list, Theme.AccentSoft)
        UI.New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
        table.insert(OpenDropdowns, list)

        local itemBtns = {}
        local function parseSet()
            local set = {}
            local raw = tostring(Config[key] or "")
            for part in string.gmatch(raw, "[^,]+") do
                local t = string.match(part, "^%s*(.-)%s*$")
                if t ~= "" then set[t] = true end
            end
            return set
        end
        local function writeSet(set)
            local ordered = {}
            for _, opt in ipairs(options) do
                if set[opt] then table.insert(ordered, opt) end
            end
            Config[key] = table.concat(ordered, ",")
        end
        local function ref()
            local set = parseSet()
            local sel = {}
            for _, opt in ipairs(options) do
                if set[opt] then table.insert(sel, opt) end
                local btn = itemBtns[opt]
                if btn and btn.Parent then
                    btn.Text = (set[opt] and "  ● " or "  ○ ") .. opt
                    btn.TextColor3 = set[opt] and Theme.Accent or Theme.TextMuted
                end
            end
            if #sel == 0 then hdr.Text = "  None"
            elseif #sel == 1 then hdr.Text = "  " .. sel[1]
            else hdr.Text = string.format("  %d selected: %s", #sel, table.concat(sel, ", ")) end
        end

        local clrBtn = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "  ✕ Clear All", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, list)
        bindClick(clrBtn, function()
            Config[key] = ""; ref(); UI.RefreshVisibility(); scheduleSave(); if cb then cb(Config[key]) end
        end)

        for _, opt in ipairs(options) do
            local it = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "  ○ " .. opt, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, list)
            itemBtns[opt] = it
            bindClick(it, function()
                local set = parseSet()
                set[opt] = not set[opt]
                writeSet(set); ref(); UI.RefreshVisibility(); scheduleSave(); if cb then cb(Config[key]) end
            end)
        end

        ref(); table.insert(UISync, ref)
        local function syncMultiCanvas()
            task.delay(0.18, function()
                local sf = wrap:FindFirstAncestorWhichIsA("ScrollingFrame")
                local lay = sf and sf:FindFirstChildOfClass("UIListLayout")
                if sf and lay then sf.CanvasSize = UDim2.fromOffset(0, lay.AbsoluteContentSize.Y + 24) end
            end)
        end
        bindClick(hdr, function()
            local wasOpen = list.Visible
            for _, dd in ipairs(OpenDropdowns) do dd.Visible = false end
            if not wasOpen then
                list.Size = UDim2.new(1, 0, 0, 0); list.Visible = true
                UI.Tween(list, { Size = UDim2.new(1, 0, 0, targetH) }, 0.16)
            else
                list.Visible = false
            end
            syncMultiCanvas()
        end)
        return wrap
    end

    function UI.TextBox(parent, label, key, cb)
        local wrap = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1 }, parent)
        UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, wrap)
        local tb = UI.New("TextBox", { Size = UDim2.new(1, 0, 0, 25), Position = UDim2.fromOffset(0, 16), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = tostring(Config[key]), Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false }, wrap)
        UI.New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, tb)
        UI.Round(tb, 7); local tbSt = UI.Stroke(tb, Theme.Border)
        table.insert(UISync, function() tb.Text = tostring(Config[key]) end)
        Util.Track(tb.Focused:Connect(function() UI.Tween(tbSt, { Color = Theme.Accent }, 0.14) end))
        Util.Track(tb.FocusLost:Connect(function() UI.Tween(tbSt, { Color = Theme.Border }, 0.14); Config[key] = tb.Text; UI.RefreshVisibility(); scheduleSave(); if cb then cb(tb.Text) end end))
        return tb, wrap
    end

    function UI.Keybind(parent, label, key)
        local row = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1 }, parent)
        UI.New("TextLabel", { Size = UDim2.new(1, -112, 1, 0), BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left }, row)
        local btn = UI.New("TextButton", { Size = UDim2.fromOffset(80, 23), Position = UDim2.new(1, -106, 0.5, -11), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = tostring(Config[key]), Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.Accent, AutoButtonColor = false }, row)
        UI.Round(btn, 6); UI.Stroke(btn, Theme.Border); UI.BindAccent(btn, "TextColor3")
        local clr = UI.New("TextButton", { Size = UDim2.fromOffset(23, 23), Position = UDim2.new(1, -23, 0.5, -11), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = "×", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Theme.TextMuted, AutoButtonColor = false }, row)
        UI.Round(clr, 6); UI.Stroke(clr, Theme.Border)
        local function ref() btn.Text = (State.ListeningKey == key) and "..." or tostring(Config[key]) end
        ref(); table.insert(UISync, ref)
        bindClick(btn, function() State.ListeningKey = key; ref() end)
        bindClick(clr, function() Config[key] = "None"; if State.ListeningKey == key then State.ListeningKey = nil end; ref(); scheduleSave() end)
        return row
    end

    function UI.Button(parent, text, cb)
        local b = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 27), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = text, Font = Enum.Font.GothamSemibold, TextSize = 11, TextColor3 = Theme.TextPrimary, AutoButtonColor = false }, parent)
        UI.Round(b, 7); local st = UI.Stroke(b, Theme.Border)
        Util.Track(b.MouseEnter:Connect(function() UI.Tween(b, { BackgroundColor3 = Theme.BgHover }, 0.13); UI.Tween(st, { Color = Theme.AccentSoft }, 0.13) end))
        Util.Track(b.MouseLeave:Connect(function() UI.Tween(b, { BackgroundColor3 = Theme.BgControl }, 0.13); UI.Tween(st, { Color = Theme.Border }, 0.13) end))
        if type(cb) == "function" then
            bindClick(b, function() cb() end)
        end
        return b
    end

    StopAll = function(silent)
        if not silent then
            for _, k in ipairs({
                "AutoFarm", "AutoMondo", "AutoTunnelBear", "AutoCocoCrab",
                "AutoKingBeetle", "AutoStumpSnail", "AutoCommando", "AutoVicious", "AutoWindy",
                "AutoFieldMobs", "AutoQuests", "AutoProgress", "FarmPuffshrooms", "FarmSprouts",
                "FarmBlooms", "FarmMythicMeteors", "FarmFireflies", "AutoPlanters", "AutoAmulets", "AutoBoost", "AutoResFarm",
                "AutoRbc", "AutoAnt", "AutoMemMatch", "AutoShrine", "AutoHoneyStorm", "AutoSummonHoneyStorm", "BuffMaintainer", "AutoStickBug", "AutoGiftedBasic", "AutoRjRoller", "AutoMutations",
            }) do Config[k] = false end
        end
        State.IsConverting = false; State.BagFullSince = nil; State.DispatchLock = false; State.BossLootActive = false; State.FreeFlying = false; State.FlyVert = 0
        if Boost and Boost.Stop then Boost.Stop(silent) end
        State.LastBossActive = false; State.BossLootCenter = nil; State._combatMobModel = nil; State._combatMissSince = nil; State._curTokenObj = nil; State.SprinklerField = nil; State.SprinklerPlaced = false; State.SprinklerTryStart = 0; State.SprinklerTryField = nil; State.SprinklerFailCount = 0; State.SprinklerNextTry = 0
        State.LastFireflyActive = false; State.FireflyLootActive = false; State.LastFireflyPos = nil
        if FlyBtns then FlyBtns.Visible = false end
        State.LastPuffActive = false; State.PuffLootActive = false; State.LastPuffPos = nil; State._curPuffObj = nil
        if (not silent) and (State.CurrentMaskOverride == "Honey Mask" or State.CurrentMaskOverride == "Demon Mask") then
            task.spawn(function() Hive.EquipMask(Config.MainMask) end)
        end
        Nav.Stop(); UI.SetStatus("Stopped", "None")
        if not silent then Util.SyncUI() end
    end

    do
        local HomeL, HomeR = UI.Tab("Home")
        local sHS = UI.Section(HomeL, "Session")
        Labels.HomeStats = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 128), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, sHS)
        local bagT = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 7), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0 }, sHS); UI.Round(bagT, 3)
        Labels.BagFill = UI.New("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, bagT); UI.Round(Labels.BagFill, 3)

        local sHC = UI.Section(HomeR, "Controls")
        UI.Toggle(sHC, "Status Overlay", "ShowStatusOverlay", function(v) Watermark.Visible = v end)
        UI.Button(sHC, "Toggle Free Fly", function()
            State.FreeFlying = not State.FreeFlying; State.FlyVert = 0
            FlyBtns.Visible = State.FreeFlying and IsMobile
            if not State.FreeFlying then Nav.SetNoclip(false); local _, _, hrp = Nav.Char(); if hrp then hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end end
        end)
        UI.Button(sHC, "STOP ALL", function() StopAll(false) end)
        UI.Button(sHC, "Reset Session", function()
            ensureCoreStats()
            State.SessionStart = os.clock(); State.SessionHoneyEarned = 0
            State.WhTimeGather = 0; State.WhTimeConvert = 0; State.WhTimeOther = 0
            State.WhHourStart = os.clock(); State.WhHourStartEarned = 0
            State.WhHourGather = 0; State.WhHourConvert = 0; State.WhHourOther = 0
            State.WhHoneyLog = {}; State.WhBuffSamples = 0; State.WhBuffActive = {}; State.TokensCollectedSession = 0; State.TokensCollectedHour = 0
            if Refs.Honey then State.StartHoney = Refs.Honey.Value; State.LastHoneyValue = Refs.Honey.Value end
            Prog.ResetHoneyBaseline(); Webhook.Sample(true); UI.RefreshActiveTabUI()
        end)

        local sHG = UI.Section(HomeR, "Progression")
        Labels.HomeProg = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 66), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sHG)
        local gT = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0 }, sHG); UI.Round(gT, 3)
        Labels.GoalFill = UI.New("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, gT); UI.Round(Labels.GoalFill, 3)
    end

    do
        local FarmL, FarmR = UI.Tab("Farm")
        local function isBlueHive() return Config.HiveFarmStyle ~= "Red" end
        local function isRedHive() return Config.HiveFarmStyle == "Red" end

        local sMode = UI.Section(FarmL, "Hive Farm Mode")
        local modeRow = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = Theme.BgMain, BorderSizePixel = 0 }, sMode)
        UI.Round(modeRow, 6); UI.Stroke(modeRow, Theme.Border)
        local btnBlue = UI.New("TextButton", { Size = UDim2.new(0.5, -3, 1, -4), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = Theme.BgMain, BorderSizePixel = 0, Text = "Blue Hive", Font = Enum.Font.GothamSemibold, TextSize = 11, TextColor3 = Theme.TextMuted, AutoButtonColor = false }, modeRow)
        UI.Round(btnBlue, 5); local stBlue = UI.New("UIStroke", { Color = Theme.BgMain, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, btnBlue)
        local lnBlue = UI.New("Frame", { Size = UDim2.new(1, -14, 0, 2), Position = UDim2.new(0, 7, 1, -2), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, Visible = false }, btnBlue)
        local btnRed = UI.New("TextButton", { Size = UDim2.new(0.5, -3, 1, -4), Position = UDim2.new(0.5, 1, 0, 2), BackgroundColor3 = Theme.BgMain, BorderSizePixel = 0, Text = "Red Hive", Font = Enum.Font.GothamSemibold, TextSize = 11, TextColor3 = Theme.TextMuted, AutoButtonColor = false }, modeRow)
        UI.Round(btnRed, 5); local stRed = UI.New("UIStroke", { Color = Theme.BgMain, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, btnRed)
        local lnRed = UI.New("Frame", { Size = UDim2.new(1, -14, 0, 2), Position = UDim2.new(0, 7, 1, -2), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, Visible = false }, btnRed)
        local modeHint = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, sMode)

        local function syncModeBtns()
            local bOn = isBlueHive()
            btnBlue.BackgroundColor3 = bOn and Theme.BgControl or Theme.BgMain
            btnBlue.TextColor3 = bOn and Theme.TextPrimary or Theme.TextMuted
            stBlue.Color = bOn and Theme.AccentSoft or Theme.BgMain
            lnBlue.Visible = bOn
            btnRed.BackgroundColor3 = (not bOn) and Theme.BgControl or Theme.BgMain
            btnRed.TextColor3 = (not bOn) and Theme.TextPrimary or Theme.TextMuted
            stRed.Color = (not bOn) and Theme.AccentSoft or Theme.BgMain
            lnRed.Visible = not bOn
            modeHint.Text = bOn and "Blue: Balloons, Bubbles, Blue Pollen" or "Red: Flames, Crosshairs, Red Pollen"
        end
        local function applyHiveFarmStyle(newStyle)
            if Config.HiveFarmStyle == newStyle then syncModeBtns(); UI.RefreshVisibility(); return end
            if Config.HiveFarmStyle == "Red" then Config.RedSelectedField = Config.SelectedField else Config.BlueSelectedField = Config.SelectedField end
            Config.HiveFarmStyle = newStyle
            if newStyle == "Red" then
                if Config.RedSelectedField and table.find(MainFields, Config.RedSelectedField) then Config.SelectedField = Config.RedSelectedField end
                if Config.TokenPriority == "Blue Hive" then Config.TokenPriority = "Red Hive" end
                if Config.BoostedFieldColor == "Blue" then Config.BoostedFieldColor = "Red" end
                if Config.AutoFaceMode == "Balloons" or Config.AutoFaceMode == "Golden Balloons" or Config.AutoFaceMode == "Bubbles" then Config.AutoFaceMode = "Flames" end
            else
                if Config.BlueSelectedField and table.find(MainFields, Config.BlueSelectedField) then Config.SelectedField = Config.BlueSelectedField end
                if Config.TokenPriority == "Red Hive" then Config.TokenPriority = "Blue Hive" end
                if Config.BoostedFieldColor == "Red" then Config.BoostedFieldColor = "Blue" end
                if Config.AutoFaceMode == "Flames" then Config.AutoFaceMode = "Balloons" end
            end
            State.FieldWaypoint = nil; State.SprinklerField = nil; State.SprinklerPlaced = false; State.SprinklerTryStart = 0
            syncModeBtns(); Util.SyncUI()
        end
        syncModeBtns(); table.insert(UISync, syncModeBtns)
        Util.Track(btnBlue.MouseButton1Click:Connect(function() applyHiveFarmStyle("Blue") end))
        Util.Track(btnRed.MouseButton1Click:Connect(function() applyHiveFarmStyle("Red") end))

        local sFF = UI.Section(FarmL, "Auto Farm (Master)")
        UI.Toggle(sFF, "Auto Farm", "AutoFarm", function(v)
            if not v then
                State.BagFullSince = nil; State.FieldWaypoint = nil; State._curTokenObj = nil
                State.PuffLootActive = false; State.FireflyLootActive = false; State.FaceTarget = nil
                Nav.Stop(); UI.SetStatus("Idle", "None")
            end
        end)
        UI.Dropdown(sFF, "Field", MainFields, "SelectedField", function(v)
            if Config.HiveFarmStyle == "Red" then Config.RedSelectedField = v else Config.BlueSelectedField = v end
            State.FieldWaypoint = nil; State.SprinklerField = nil; State.SprinklerPlaced = false; State.SprinklerTryStart = 0
        end)

        local function buildQuickFields(parent, list)
            local row = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 23), BackgroundTransparency = 1 }, parent)
            local cnt = #list
            for i, item in ipairs(list) do
                local w = 1 / cnt
                local b = UI.New("TextButton", {
                    Size = UDim2.new(w, -3, 1, 0),
                    Position = UDim2.new(w * (i - 1), (i > 1) and 2 or 0, 0, 0),
                    BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0,
                    Text = item[1], Font = Enum.Font.GothamMedium, TextSize = 10,
                    TextColor3 = Theme.TextMuted, AutoButtonColor = false,
                }, row)
                UI.Round(b, 5); local st = UI.New("UIStroke", { Color = Theme.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
                local function refBtn()
                    local sel = (Config.SelectedField == item[2])
                    st.Color = sel and Theme.AccentSoft or Theme.Border
                    b.TextColor3 = sel and Theme.Accent or Theme.TextMuted
                end
                refBtn(); table.insert(UISync, refBtn)
                Util.Track(b.MouseEnter:Connect(function() b.BackgroundColor3 = Theme.BgHover end))
                Util.Track(b.MouseLeave:Connect(function() b.BackgroundColor3 = Theme.BgControl end))
                Util.Track(b.MouseButton1Click:Connect(function()
                    if table.find(MainFields, item[2]) then
                        Config.SelectedField = item[2]
                        if Config.HiveFarmStyle == "Red" then Config.RedSelectedField = item[2] else Config.BlueSelectedField = item[2] end
                        State.FieldWaypoint = nil; State.SprinklerField = nil; State.SprinklerPlaced = false; State.SprinklerTryStart = 0
                        Util.SyncUI()
                    end
                end))
            end
            return row
        end
        UI.BindVis(buildQuickFields(sFF, { { "Pine", "Pine Tree Forest" }, { "Bamboo", "Bamboo Field" }, { "Blue Flw", "Blue Flower Field" }, { "Stump", "Stump Field" } }), isBlueHive)
        UI.BindVis(buildQuickFields(sFF, { { "Pepper", "Pepper Patch" }, { "Rose", "Rose Field" }, { "Strawb", "Strawberry Field" }, { "Mush", "Mushroom Field" } }), isRedHive)

        UI.Dropdown(sFF, "Collect Mode", { "Tokens", "Pattern" }, "FieldFarmMode", function() State.FieldWaypoint = nil end)
        local _, wTokPrio = UI.Dropdown(sFF, "Pollen / Token Priority", { "Blue Hive", "Red Hive", "Ability & Rare", "Link & Sticker", "Closest" }, "TokenPriority")
        UI.BindVis(wTokPrio, function() return Config.FieldFarmMode == "Tokens" end)
        UI.BindVis(UI.Toggle(sFF, "Prioritize Bee Ability Tokens", "PrioritizeAbilityTokens"), function() return Config.FieldFarmMode == "Tokens" end)
        local _, wPat = UI.Dropdown(sFF, "Pattern", Data.Patterns, "FarmPattern", function() State.FieldWaypoint = nil; State.PatternStepIdx = 0 end)
        UI.BindVis(wPat, function() return Config.FieldFarmMode == "Pattern" end)
        UI.BindVis(UI.Slider(sFF, "Pattern Size", 8, 36, "PatternRadius"), function() return Config.FieldFarmMode == "Pattern" end)
        UI.Toggle(sFF, "Auto Dig", "AutoDig")
        UI.Toggle(sFF, "Auto Sprinkler", "AutoSprinkler", function() State.SprinklerField = nil; State.SprinklerPlaced = false; State.SprinklerTryStart = 0; State.SprinklerFailCount = 0; State.SprinklerNextTry = 0 end)
        local _, wSprSpot = UI.Dropdown(sFF, "Sprinkler Spot", { "Center", "Left", "Right" }, "SprinklerPosition", function() State.SprinklerField = nil; State.SprinklerPlaced = false; State.SprinklerTryStart = 0; State.SprinklerFailCount = 0; State.SprinklerNextTry = 0 end)
        UI.BindVis(wSprSpot, function() return Config.AutoSprinkler end)
        UI.Toggle(sFF, "Avoid Mobs", "AvoidMobs")
        UI.Dropdown(sFF, "Auto Face", { "Off", "Field Center", "Balloons", "Golden Balloons", "Bubbles", "Flames" }, "AutoFaceMode", function(v)
            if v == "Off" then State.FaceTarget = nil; Nav.RestoreRotate() end
        end)

        local sFP = UI.Section(FarmL, "Puffshrooms (With Auto Farm)")
        UI.Toggle(sFP, "Farm Puffshrooms", "FarmPuffshrooms")
        local function isPuff() return Config.FarmPuffshrooms end
        Labels.PuffStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, Text = "Blessing: Scanning...", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, sFP)
        UI.BindVis(Labels.PuffStat, isPuff)
        UI.BindVis(UI.Toggle(sFP, "Maintain 100x Blessing", "PuffMaintain100x", function() State._lastPuffBlessScan = 0; UI.RefreshActiveTabUI() end), isPuff)
        UI.BindVis(UI.Slider(sFP, "Min Level", 1, 20, "PuffMinLevel", function(v) if v > Config.PuffMaxLevel then Config.PuffMaxLevel = v; Util.SyncUI() end end), isPuff)
        UI.BindVis(UI.Slider(sFP, "Max Level", 1, 25, "PuffMaxLevel", function(v) if v < Config.PuffMinLevel then Config.PuffMinLevel = v; Util.SyncUI() end end), isPuff)
        local _, wPuffLv = UI.Dropdown(sFP, "Level Priority", { "High to Low", "Low to High" }, "PuffLevelPriority")
        UI.BindVis(wPuffLv, isPuff)
        local _, wPuffRa = UI.Dropdown(sFP, "Rarity Priority", { "High to Low", "Low to High" }, "PuffRarityPriority")
        UI.BindVis(wPuffRa, isPuff)
        UI.BindVis(UI.MultiDropdown(sFP, "Priority Fields", MainFields, "PuffPriorityFields"), isPuff)

        local sFC = UI.Section(FarmL, "Custom Pattern")
        UI.BindVis(sFC, function() return Config.FieldFarmMode == "Pattern" and Config.FarmPattern == "Custom" end)
        Labels.CustomPrev = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left }, sFC)
        local function updCP() Labels.CustomPrev.Text = "Points: " .. tostring(#Farm.ParseCustomPattern(Config.CustomPattern)) end
        UI.TextBox(sFC, "Waypoints (X,Z; ...)", "CustomPattern", function() State.PatternStepIdx = 0; updCP() end)
        UI.Slider(sFC, "Point X", -10, 10, "CustomAddX")
        UI.Slider(sFC, "Point Z", -10, 10, "CustomAddZ")
        UI.Button(sFC, "Add Point", function()
            local pts = Farm.ParseCustomPattern(Config.CustomPattern); table.insert(pts, { Config.CustomAddX, Config.CustomAddZ })
            Config.CustomPattern = Farm.FormatPatternPoints(pts); Config.FarmPattern = "Custom"; Util.SyncUI(); updCP()
        end)
        UI.Button(sFC, "Record Position", function()
            local _, _, hrp = Nav.Char(); local f = Farm.FieldPart(Config.SelectedField); if not hrp or not f then return end
            local r = math.max(math.min(Config.PatternRadius, math.min(f.Size.X, f.Size.Z) * 0.44), 4)
            local rx = math.clamp(math.floor(((hrp.Position.X - f.Position.X) / r) * 10 + 0.5), -10, 10)
            local rz = math.clamp(math.floor(((hrp.Position.Z - f.Position.Z) / r) * 10 + 0.5), -10, 10)
            local pts = Farm.ParseCustomPattern(Config.CustomPattern); table.insert(pts, { rx, rz })
            Config.CustomPattern = Farm.FormatPatternPoints(pts); Config.FarmPattern = "Custom"; Util.SyncUI(); updCP()
        end)
        UI.Button(sFC, "Copy Preset", function()
            local b = Data.PatternWaypoints[Config.FarmPattern]
            if b then Config.CustomPattern = Farm.FormatPatternPoints(b); Config.FarmPattern = "Custom"; Util.SyncUI(); updCP() end
        end)
        UI.Button(sFC, "Undo Point", function()
            local pts = Farm.ParseCustomPattern(Config.CustomPattern); if #pts > 1 then table.remove(pts) end
            Config.CustomPattern = Farm.FormatPatternPoints(pts); Util.SyncUI(); updCP()
        end)
        updCP()

        local MaskList = { "Diamond Mask", "Bubble Mask", "Gummy Mask", "Demon Mask", "Honey Mask", "Beekeeper's Mask" }
        local sFH = UI.Section(FarmR, "Hive & Convert")
        UI.Toggle(sFH, "Auto Convert", "AutoConvert")
        UI.BindVis(UI.Slider(sFH, "Backpack (%)", 50, 100, "ConvertPercent"), function() return Config.AutoConvert end)
        UI.BindVis(UI.Toggle(sFH, "Convert Balloon", "ConvertHiveBalloon"), isBlueHive)
        UI.BindVis(UI.Slider(sFH, "Balloon Time (min)", 1, 60, "ConvertBalloonAtMin"), function() return isBlueHive() and Config.ConvertHiveBalloon end)
        UI.BindVis(UI.Toggle(sFH, "Convert at 6x Bubble Bloat", "Convert6xBubbleBloat"), isBlueHive)
        UI.Toggle(sFH, "Stand in Precise Mark", "StandInPrecise")
        UI.BindVis(UI.Slider(sFH, "Precise Burn At (%)", 50, 95, "StandInPreciseAt"), function() return Config.StandInPrecise end)
        UI.Slider(sFH, "Wait Before Convert (s)", 0, 30, "ConvertWaitSec")
        UI.Toggle(sFH, "Reset to Hive on Full", "ResetWhenConverting")
        UI.Toggle(sFH, "Honey Mask on Convert", "AutoHoneyMask")
        UI.Dropdown(sFH, "Main Mask", MaskList, "MainMask")
        UI.Button(sFH, "Equip Main Mask", function() task.spawn(function() Hive.EquipMask(Config.MainMask) end) end)

        local sFT = UI.Section(FarmR, "Tokens & Field (Auto Farm)")
        UI.BindVis(UI.Toggle(sFT, "Ignore Honey", "IgnoreHoneyTokens"), function() return Config.FieldFarmMode == "Tokens" end)
        UI.BindVis(UI.Toggle(sFT, "Bubbles", "FarmBubbles"), isBlueHive)
        local _, wBubM = UI.Dropdown(sFT, "Bubble Mode", { "Always", "SSA Active" }, "BubbleMode")
        UI.BindVis(wBubM, function() return isBlueHive() and Config.FarmBubbles end)
        UI.BindVis(UI.Toggle(sFT, "Under Balloons (Cluster)", "FarmUnderBalloons"), isBlueHive)
        UI.BindVis(UI.Slider(sFT, "Balloon Radius", 8, 35, "BalloonFarmRadius"), function() return isBlueHive() and Config.FarmUnderBalloons end)
        UI.BindVis(UI.Toggle(sFT, "Flames (Red)", "FarmFlames"), isRedHive)
        UI.Toggle(sFT, "Fuzzy Bombs", "FarmFuzzyBombs")
        UI.Toggle(sFT, "Puppy Ball", "FarmPuppyBall")
        UI.Toggle(sFT, "Under Clouds", "FarmUnderClouds")
        UI.BindVis(UI.Toggle(sFT, "Duped Tokens", "FarmDupedTokens"), function() return Config.FieldFarmMode == "Tokens" end)
        UI.Toggle(sFT, "Leaves", "FarmLeaves")

        local sFE = UI.Section(FarmR, "Field Events (Auto Farm)")
        UI.Toggle(sFE, "Blooms", "FarmBlooms")
        local _, wBlCol = UI.Dropdown(sFE, "Bloom Color", Data.BloomColors, "BloomTargetColor")
        UI.BindVis(wBlCol, function() return Config.FarmBlooms end)
        UI.Toggle(sFE, "Sprouts", "FarmSprouts")
        UI.Toggle(sFE, "Fireflies", "FarmFireflies")
        UI.Toggle(sFE, "Boosted Fields", "FarmBoostedFields")
        local _, wBoCol = UI.Dropdown(sFE, "Boosted Color", { "Blue", "Red", "White", "All" }, "BoostedFieldColor")
        UI.BindVis(wBoCol, function() return Config.FarmBoostedFields end)
        UI.Toggle(sFE, "Star Showers", "FarmShowers")
        UI.Toggle(sFE, "Coconuts", "FarmCoconuts")
        UI.BindVis(UI.Toggle(sFE, "Precise Crosshairs", "SmartCrosshair"), isRedHive)
        UI.BindVis(UI.Toggle(sFE, "Triangulate", "AutoTriangulate"), isRedHive)
        UI.Toggle(sFE, "Mythic Meteors", "FarmMythicMeteors")
        UI.Toggle(sFE, "Auto Guiding Star Field", "AutoGuidingStar")
        UI.Toggle(sFE, "Auto Scorching Star Flames", "AutoScorchingStar")
        UI.Toggle(sFE, "Auto Gummy Star Gumdrops", "AutoGummyStar")
        UI.Toggle(sFE, "Auto Badge Farm (Lowest)", "AutoBadgeFarm")
        UI.Toggle(sFE, "Auto Follow Player (Alt)", "AutoFollowPlayer")
        local _, wFlwPlr = UI.TextBox(sFE, "Player Name to Follow", "FollowPlayerName")
        UI.BindVis(wFlwPlr, function() return Config.AutoFollowPlayer end)
        UI.BindVis(UI.Button(sFE, "Pick Nearest Player", function()
            local _, _, myHrp = Nav.Char()
            if not myHrp then return end
            local bestPlr, bestD = nil, math.huge
            for _, plr in ipairs(S.Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local hrp2 = plr.Character:FindFirstChild("HumanoidRootPart")
                    if hrp2 then
                        local d = Util.FlatDist(myHrp.Position, hrp2.Position)
                        if d < bestD then bestD = d; bestPlr = plr end
                    end
                end
            end
            if bestPlr then Config.FollowPlayerName = bestPlr.Name; Util.SyncUI() end
        end), function() return Config.AutoFollowPlayer end)
    end

    do
        local ResL, ResR = UI.Tab("Resources")
        local sRM = UI.Section(ResL, "Resource Farm")
        Labels.ResStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "Idle", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sRM)
        local rBar = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0 }, sRM); UI.Round(rBar, 3)
        Labels.ResFill = UI.New("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, rBar); UI.Round(Labels.ResFill, 3)

        UI.Toggle(sRM, "Auto Resource Farm", "AutoResFarm", function(v)
            if v then
                local name, entry = ResFarm.GetCurrentEntry()
                ResFarm.ResetBaseline(name, entry)
            else
                State.ResFarmActiveKey = nil; State.ResFarmStartCount = nil
                if not (Config.AutoFarm or Config.AutoProgress or Config.AutoQuests or Config.AutoBoost) then
                    Nav.Stop(); UI.SetStatus("Idle", "None")
                end
            end
            ResFarm.UpdateStatusText(); UI.RefreshActiveTabUI()
        end)

        local function buildQuickResRow(parent, items)
            local row = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1 }, parent)
            UI.New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, row)
            local w = 1 / #items
            for _, item in ipairs(items) do
                local btn = UI.New("TextButton", { Size = UDim2.new(w, -3, 1, 0), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = item[1], Font = Enum.Font.GothamSemibold, TextSize = 10, TextColor3 = Theme.TextMuted, AutoButtonColor = false }, row)
                UI.Round(btn, 5)
                local st = UI.New("UIStroke", { Color = Theme.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, btn)
                local function ref()
                    local on = (Config.ResFarmTarget == item[2] and Config.ResFarmQueue == "")
                    btn.BackgroundColor3 = on and Theme.BgHover or Theme.BgControl
                    btn.TextColor3 = on and Theme.TextPrimary or Theme.TextMuted
                    st.Color = on and Theme.Accent or Theme.Border
                end
                ref(); table.insert(UISync, ref)
                Util.Track(btn.MouseButton1Click:Connect(function()
                    Config.ResFarmTarget = item[2]
                    Config.ResFarmQueue = ""
                    State.ResFarmQueueIdx = 1
                    local name, entry = ResFarm.GetCurrentEntry()
                    ResFarm.ResetBaseline(name, entry)
                    ResFarm.UpdateStatusText(); Util.SyncUI(); UI.RefreshActiveTabUI()
                end))
            end
        end
        buildQuickResRow(sRM, { { "Strawb", "Strawberries" }, { "Pineap", "Pineapples" }, { "Blueb", "Blueberries" }, { "Sunfl", "Sunflower Seeds" } })
        buildQuickResRow(sRM, { { "Coco", "Coconuts" }, { "Moon", "Moon Charms" }, { "Gumdr", "Gumdrops" }, { "Sting", "Stingers" } })

        UI.Dropdown(sRM, "Target Resource", ResFarm.Order, "ResFarmTarget", function()
            State.ResFarmQueueIdx = 1
            local name, entry = ResFarm.GetCurrentEntry()
            ResFarm.ResetBaseline(name, entry)
            ResFarm.UpdateStatusText(); UI.RefreshActiveTabUI()
        end)
        UI.MultiDropdown(sRM, "Multi Queue (Optional)", ResFarm.Order, "ResFarmQueue", function()
            State.ResFarmQueueIdx = 1
            local name, entry = ResFarm.GetCurrentEntry()
            ResFarm.ResetBaseline(name, entry)
            ResFarm.UpdateStatusText(); UI.RefreshActiveTabUI()
        end)

        local resFieldOpts = { "Auto (Best)" }
        for _, fn in ipairs(MainFields) do table.insert(resFieldOpts, fn) end
        UI.Dropdown(sRM, "Field Override", resFieldOpts, "ResFarmField", function()
            State.FieldWaypoint = nil; State.SprinklerField = nil; State.SprinklerPlaced = false
            ResFarm.UpdateStatusText(); UI.RefreshActiveTabUI()
        end)

        local sRG = UI.Section(ResL, "Goal & Rotation")
        UI.TextBox(sRG, "Goal Amount (0 = Infinite, e.g. 5k)", "ResFarmGoal", function()
            ResFarm.UpdateStatusText(); UI.RefreshActiveTabUI()
        end)
        do
            local gRow = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1 }, sRG)
            UI.New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, gRow)
            local presets = { { "Inf", "0" }, { "500", "500" }, { "1K", "1000" }, { "5K", "5000" }, { "10K", "10000" }, { "25K", "25000" } }
            local pw = 1 / #presets
            for _, pr in ipairs(presets) do
                local b = UI.New("TextButton", { Size = UDim2.new(pw, -3, 1, 0), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = pr[1], Font = Enum.Font.GothamSemibold, TextSize = 10, TextColor3 = Theme.TextMuted, AutoButtonColor = false }, gRow)
                UI.Round(b, 5)
                local st = UI.New("UIStroke", { Color = Theme.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
                local function ref()
                    local on = (ResFarm.ParseGoal(Config.ResFarmGoal) == ResFarm.ParseGoal(pr[2]))
                    b.BackgroundColor3 = on and Theme.BgHover or Theme.BgControl
                    b.TextColor3 = on and Theme.TextPrimary or Theme.TextMuted
                    st.Color = on and Theme.Accent or Theme.Border
                end
                ref(); table.insert(UISync, ref)
                Util.Track(b.MouseButton1Click:Connect(function()
                    Config.ResFarmGoal = pr[2]
                    ResFarm.UpdateStatusText(); Util.SyncUI(); UI.RefreshActiveTabUI()
                end))
            end
        end
        UI.Toggle(sRG, "Stop When Goal Reached", "ResStopOnGoal")
        UI.BindVis(UI.Slider(sRG, "Queue Rotate (min)", 2, 60, "ResFarmRotateMin", function()
            State.ResFarmRotateAt = os.clock() + math.clamp(tonumber(Config.ResFarmRotateMin) or 15, 2, 120) * 60
        end), function() return #ResFarm.GetQueueList() > 1 and ResFarm.ParseGoal(Config.ResFarmGoal) == 0 end)

        local sRB = UI.Section(ResR, "Resource Boosters")
        UI.Toggle(sRB, "Collect Leaves on Field", "ResFarmLeaves")
        UI.Toggle(sRB, "Catch Matching Sprouts", "ResFarmSprouts")
        UI.Toggle(sRB, "Auto Plant Magic Bean", "ResPlantBean")
        UI.BindVis(UI.Slider(sRB, "Keep Min Magic Beans", 0, 50, "ResBeanReserve"), function() return Config.ResPlantBean end)
        UI.Toggle(sRB, "Auto Matching Dispenser", "ResAutoDispenser")
        UI.Toggle(sRB, "Farm Drop Mobs / Events", "ResAutoMobs")
        UI.Toggle(sRB, "Auto Craft in Blender", "ResAutoCraft")
        UI.Button(sRB, "Reset Resource Stats", function()
            local name, entry = ResFarm.GetCurrentEntry()
            ResFarm.ResetBaseline(name, entry)
            ResFarm.UpdateStatusText(); UI.RefreshActiveTabUI()
        end)

        local sRI = UI.Section(ResR, "Inventory Overview")
        Labels.ResInv = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 74), BackgroundTransparency = 1, Text = "Scanning...", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, sRI)
    end

    do
        local BoostL, BoostR = UI.Tab("Boost")
        local sBC = UI.Section(BoostL, "Auto Boost [TEST]")
        Labels.BoostStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "[TEST] Idle", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sBC)
        UI.Toggle(sBC, "Enable Auto Boost [TEST]", "AutoBoost", function(v)
            if v then Boost.Start() else Boost.Stop(true) end
            UI.RefreshActiveTabUI()
        end)
        UI.Button(sBC, "Start / Stop Boost Now", function()
            if State.BoostActive then
                Boost.Stop(false)
            else
                Config.AutoBoost = true
                Boost.Start()
            end
            Util.SyncUI(); UI.RefreshActiveTabUI()
        end)
        UI.Slider(sBC, "Boost Duration (min)", 5, 45, "BoostDurationMin")
        UI.Toggle(sBC, "Auto Repeat Boost", "BoostAutoRepeat")

        local sBP = UI.Section(BoostL, "Field Preparation")
        UI.Toggle(sBP, "Use Field Booster", "BoostUseFieldBooster")
        UI.Toggle(sBP, "Roll Field Dice", "BoostUseDice")
        UI.BindVis(UI.Slider(sBP, "Max Field Dice", 1, 15, "BoostMaxDice"), function() return Config.BoostUseDice end)
        UI.Toggle(sBP, "Use Glitter on Field", "BoostUseGlitter")

        local sBB = UI.Section(BoostR, "Boost Buffs")
        UI.Toggle(sBB, "Color Extract (Blue / Red)", "BoostUseExtract")
        UI.Toggle(sBB, "Enzymes", "BoostUseEnzymes")
        UI.Toggle(sBB, "Oil", "BoostUseOil")
        UI.Toggle(sBB, "Glue", "BoostUseGlue")
        UI.Toggle(sBB, "Tropical Drink", "BoostUseTropical")
        UI.Toggle(sBB, "Super Smoothie", "BoostUseSuperSmoothie")
        UI.Toggle(sBB, "Jelly Beans", "BoostUseJellyBeans")
        UI.Toggle(sBB, "Cloud Vial", "BoostUseCloudVial")
        UI.Toggle(sBB, "Stinger (Boost)", "BoostUseStinger")

        local sBM = UI.Section(BoostR, "Boost Convert")
        UI.Toggle(sBM, "Auto Micro-Converter", "BoostUseMicro")
        UI.BindVis(UI.Slider(sBM, "Micro-Convert At (%)", 80, 100, "BoostMicroAt"), function() return Config.BoostUseMicro end)

        local sBK = UI.Section(BoostL, "Buff Maintainer (Real +Pollen)")
        Labels.BuffKeepStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Text = "Standby", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sBK)
        UI.BindAccent(Labels.BuffKeepStat, "TextColor3")
        UI.Toggle(sBK, "Enable Buff Maintainer", "BuffMaintainer")
        UI.BindVis(UI.Toggle(sBK, "Save Expiring 10x Stacks", "BuffSaveStacks"), function() return Config.BuffMaintainer end)
        UI.BindVis(UI.Toggle(sBK, "Extend Field Boost (Glitter)", "BuffExtendGlitter"), function() return Config.BuffMaintainer end)
        UI.BindVis(UI.Slider(sBK, "Glitter Min Boost Stack", 1, 4, "BuffGlitterMinStack"), function() return Config.BuffMaintainer and Config.BuffExtendGlitter end)
        UI.BindVis(UI.Slider(sBK, "Extend At (sec left)", 10, 60, "BuffGlitterAtSec"), function() return Config.BuffMaintainer and Config.BuffExtendGlitter end)
        UI.BindVis(UI.Slider(sBK, "Keep Min Glitter", 0, 50, "BuffGlitterReserve"), function() return Config.BuffMaintainer and Config.BuffExtendGlitter end)
        UI.BindVis(UI.Toggle(sBK, "Keep Wealth Clock x5", "BuffKeepWealthClock"), function() return Config.BuffMaintainer end)
        UI.BindVis(UI.Toggle(sBK, "Keep Sticker Stack", "BuffKeepStickerStack"), function() return Config.BuffMaintainer end)
        UI.BindVis(UI.Toggle(sBK, "Auto Pollen Consumables", "BuffAutoPollenItems"), function() return Config.BuffMaintainer end)
        UI.BindVis(UI.Slider(sBK, "Keep Min Consumables", 0, 100, "BuffItemMinReserve"), function() return Config.BuffMaintainer and Config.BuffAutoPollenItems end)
        UI.Toggle(sBK, "Safe Guard (Anti-Reset)", "SafeAntiReset")
    end

    do
        local PlanL, PlanR = UI.Tab("Planters")
        local sPM = UI.Section(PlanL, "Manager")
        Labels.PlanterStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 15), BackgroundTransparency = 1, Text = "Idle (0/3)", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left }, sPM)
        UI.Toggle(sPM, "Auto Planters", "AutoPlanters")
        UI.Dropdown(sPM, "Preset", { "Custom", "Nectar Priority", "Blue (4 Nectars)", "Red", "White" }, "PlanterNectarPreset")
        UI.Toggle(sPM, "Guaranteed Swirled/Caustic Wax", "PlanterAutoWax")
        UI.Slider(sPM, "Max Active", 1, 3, "MaxActivePlanters")
        UI.Slider(sPM, "Harvest (%)", 50, 100, "PlanterHarvestPct")
        UI.Toggle(sPM, "Loot Drops", "PlanterLootTokens")
        UI.Button(sPM, "Harvest All Now", function() task.spawn(function() Planters.Step(true); UI.RefreshActiveTabUI() end) end)
        UI.Button(sPM, "Disable All", function()
            Config.AutoPlanters = false; Config.Planter1Enabled = false; Config.Planter2Enabled = false; Config.Planter3Enabled = false; Util.SyncUI()
        end)

        local sPL = UI.Section(PlanL, "Active")
        Labels.PlanterList = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Text = "No active planters", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sPL)

        local function isCustPlanter() return Config.PlanterNectarPreset == "Custom" end
        local function buildPlanterSlot(parent, title, enKey, slotKey, fPrefix)
            local sec = UI.Section(parent, title)
            UI.BindVis(sec, isCustPlanter)
            UI.Toggle(sec, "Enable", enKey)
            local function isEn() return Config[enKey] end
            local _, wP = UI.Dropdown(sec, "Planter", Data.PlanterTypes, slotKey); UI.BindVis(wP, isEn)
            for fi = 1, 4 do
                local _, wF = UI.Dropdown(sec, "Field " .. fi, PlanterFieldOpts, fPrefix .. fi)
                UI.BindVis(wF, isEn)
            end
        end
        buildPlanterSlot(PlanL, "Slot 1", "Planter1Enabled", "PlanterSlot1", "Planter1Field")
        buildPlanterSlot(PlanR, "Slot 2", "Planter2Enabled", "PlanterSlot2", "Planter2Field")
        buildPlanterSlot(PlanR, "Slot 3", "Planter3Enabled", "PlanterSlot3", "Planter3Field")
    end

    do
        local CombatL, CombatR = UI.Tab("Combat")
        local sCB = UI.Section(CombatL, "Bosses")
        UI.Toggle(sCB, "Demon Mask", "AutoDemonMask")
        UI.Toggle(sCB, "Loot Drops", "LootBossTokens")
        UI.Toggle(sCB, "Mondo Chick", "AutoMondo")
        UI.Toggle(sCB, "Vicious Bee", "AutoVicious"); UI.Toggle(sCB, "Windy Bee", "AutoWindy")
        UI.Toggle(sCB, "Coconut Crab", "AutoCocoCrab"); UI.Toggle(sCB, "Tunnel Bear", "AutoTunnelBear")
        UI.Toggle(sCB, "King Beetle", "AutoKingBeetle"); UI.Toggle(sCB, "Commando Chick", "AutoCommando")
        UI.Toggle(sCB, "Stump Snail", "AutoStumpSnail")
        UI.Toggle(sCB, "Auto Kill Aphids", "AutoAphid")
        UI.Toggle(sCB, "Snowbear (Beesmas)", "AutoSnowbear")
        UI.Toggle(sCB, "Robo Party Mobs (Beesmas)", "AutoRoboParty")

        local sCM = UI.Section(CombatR, "Mondo Chick")
        UI.BindVis(sCM, function() return Config.AutoMondo end)
        UI.Dropdown(sCM, "Mode", { "Kill + Loot", "Kill (No Loot)", "Blessing Only" }, "MondoMode")
        UI.Slider(sCM, "Spawn Delay (s)", 0, 180, "MondoWaitSec")
        UI.Slider(sCM, "Max HP (%)", 10, 100, "MondoMaxHpPct")

        local sCF = UI.Section(CombatR, "Field Mobs")
        UI.Toggle(sCF, "Auto Field Mobs", "AutoFieldMobs")
        local function isFM() return Config.AutoFieldMobs end
        UI.BindVis(UI.Toggle(sCF, "Ladybug", "MobLadybug"), isFM)
        UI.BindVis(UI.Toggle(sCF, "Rhino Beetle", "MobRhino"), isFM)
        UI.BindVis(UI.Toggle(sCF, "Mantis", "MobMantis"), isFM)
        UI.BindVis(UI.Toggle(sCF, "Scorpion", "MobScorpion"), isFM)
        UI.BindVis(UI.Toggle(sCF, "Spider", "MobSpider"), isFM)
        UI.BindVis(UI.Toggle(sCF, "Werewolf", "MobWerewolf"), isFM)
    end

    do
        local ChL, ChR = UI.Tab("Challenges")

        local sRBC = UI.Section(ChL, "Auto RBC (Robo Bear)")
        Labels.RbcStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Text = "RBC: Idle", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sRBC)
        UI.BindAccent(Labels.RbcStat, "TextColor3")
        UI.Toggle(sRBC, "Enable Auto RBC", "AutoRbc")
        UI.BindVis(UI.Slider(sRBC, "Stop After Round", 1, 25, "RbcTargetRound"), function() return Config.AutoRbc end)
        local _, wRbcCol = UI.Dropdown(sRBC, "Quest / Bee Focus", { "Auto", "Blue", "Red", "White" }, "RbcPreferColor")
        UI.BindVis(wRbcCol, function() return Config.AutoRbc end)
        UI.BindVis(UI.Toggle(sRBC, "Auto Pick Bees / Quests / Upgrades", "RbcAutoPick"), function() return Config.AutoRbc end)
        UI.BindVis(UI.Toggle(sRBC, "Claim Free Robo Pass", "RbcUseFreePass"), function() return Config.AutoRbc end)
        UI.BindVis(UI.Toggle(sRBC, "Use Stingers / Micros in RBC", "RbcUseCombatBuffs"), function() return Config.AutoRbc end)
        UI.BindVis(UI.Toggle(sRBC, "Auto Switch Mask & Collector", "RbcSwitchGear"), function() return Config.AutoRbc end)
        UI.BindVis(UI.Slider(sRBC, "Switch Gear at Round", 1, 20, "RbcGearRound"), function() return Config.AutoRbc and Config.RbcSwitchGear end)
        UI.BindVis(UI.Toggle(sRBC, "Auto Use Drives in RBC", "RbcUseDrives"), function() return Config.AutoRbc end)
        UI.BindVis(UI.Slider(sRBC, "Use Drives at Round", 5, 25, "RbcDriveRound"), function() return Config.AutoRbc and Config.RbcUseDrives end)
        UI.Button(sRBC, "Start RBC Now", function()
            State.RbcStatusText = "Starting RBC..."; UI.RefreshActiveTabUI()
            task.spawn(function()
                local ran = Util.WithDispatchLock(function() Nav.Stop(); RBC.StartRun() end)
                if not ran then State.RbcStatusText = "Busy (DispatchLock) — retry" end
                UI.RefreshActiveTabUI()
            end)
        end)

        local sAnt = UI.Section(ChL, "Auto Ant Challenge")
        Labels.AntStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "Ant: Idle", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left }, sAnt)
        UI.Toggle(sAnt, "Enable Auto Ant Challenge", "AutoAnt")
        UI.BindVis(UI.Toggle(sAnt, "Claim Free Ant Pass", "AntUseFreePass"), function() return Config.AutoAnt end)
        UI.Button(sAnt, "Start Ant Challenge Now", function()
            State.AntStatusText = "Starting Ant..."; UI.RefreshActiveTabUI()
            task.spawn(function()
                local ran = Util.WithDispatchLock(function() Nav.Stop(); Ant.StartRun() end)
                if not ran then State.AntStatusText = "Busy (DispatchLock) — retry" end
                UI.RefreshActiveTabUI()
            end)
        end)

        local sMM = UI.Section(ChR, "Auto Memory Match")
        Labels.MemStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "Memory Match: Idle", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left }, sMM)
        UI.BindAccent(Labels.MemStat, "TextColor3")
        UI.Toggle(sMM, "Enable Auto Memory Match", "AutoMemMatch")
        UI.BindVis(UI.Toggle(sMM, "Normal (10 Bees · 25K)", "MemMatchNormal"), function() return Config.AutoMemMatch end)
        UI.BindVis(UI.Toggle(sMM, "Mega (15 Bees · 500K)", "MemMatchMega"), function() return Config.AutoMemMatch end)
        UI.BindVis(UI.Toggle(sMM, "Night (30 Bees · 5M)", "MemMatchNight"), function() return Config.AutoMemMatch end)
        UI.BindVis(UI.Toggle(sMM, "Extreme (35 Bees · 25M)", "MemMatchExtreme"), function() return Config.AutoMemMatch end)
        UI.BindVis(UI.Toggle(sMM, "Winter MM (Beesmas · 15)", "AutoWinterMM"), function() return Config.AutoMemMatch end)
        UI.BindVis(UI.Toggle(sMM, "Skip Common Junk Pairs", "MemMatchSkipJunk"), function() return Config.AutoMemMatch end)

        local sWS = UI.Section(ChR, "Wind Shrine & Honey Storm")
        Labels.ShrineStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Text = "Wind Shrine: Idle", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sWS)
        UI.Toggle(sWS, "Auto Wind Shrine (35 Bees)", "AutoShrine")
        local _, wShItem = UI.Dropdown(sWS, "Donate Item", Shrine.Items, "ShrineItem")
        UI.BindVis(wShItem, function() return Config.AutoShrine end)
        UI.BindVis(UI.Slider(sWS, "Donate Amount", 1, 50, "ShrineAmount"), function() return Config.AutoShrine end)
        UI.BindVis(UI.Slider(sWS, "Keep Min Reserve", 0, 100, "ShrineMinReserve"), function() return Config.AutoShrine end)
        UI.Toggle(sWS, "Catch Honey Storm Tokens", "AutoHoneyStorm")
        UI.Toggle(sWS, "Auto Summon Honey Storm", "AutoSummonHoneyStorm")

        local sSB = UI.Section(ChL, "Auto Stick Bug Challenge")
        Labels.StickBugStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "Stick Bug: Idle", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left }, sSB)
        UI.BindAccent(Labels.StickBugStat, "TextColor3")
        UI.Toggle(sSB, "Enable Auto Stick Bug", "AutoStickBug")
        UI.BindVis(UI.Toggle(sSB, "Auto Spawn (Free / Tickets)", "StickBugSpawn"), function() return Config.AutoStickBug end)
        UI.BindVis(UI.Toggle(sSB, "Allow Using Tickets", "StickBugTickets"), function() return Config.AutoStickBug and Config.StickBugSpawn end)
        UI.BindVis(UI.Toggle(sSB, "Destroy Totems First", "StickBugTotems"), function() return Config.AutoStickBug end)
        UI.BindVis(UI.Toggle(sSB, "Loot Stick Bug Drops", "StickBugLoot"), function() return Config.AutoStickBug end)
    end

    do
        local HiveL, HiveR = UI.Tab("Hive")

        local sHS = UI.Section(HiveL, "Selected Hive Cell")
        Labels.HiveCellInfo = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "Cell (1,1): Scanning...", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sHS)
        UI.BindAccent(Labels.HiveCellInfo, "TextColor3")
        UI.Slider(sHS, "Column (X)", 1, 5, "HiveToolCol", function() UI.RefreshActiveTabUI() end)
        UI.Slider(sHS, "Row (Y)", 1, 10, "HiveToolRow", function() UI.RefreshActiveTabUI() end)
        Labels.HiveToolStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "Status: Idle", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, sHS)

        local sGB = UI.Section(HiveL, "Auto Gifted Basic Bee")
        UI.Toggle(sGB, "Roll Gifted Basic on Cell", "AutoGiftedBasic")
        UI.BindVis(UI.Toggle(sGB, "Auto Buy Basic Eggs (10M+)", "GiftedBasicBuyEggs"), function() return Config.AutoGiftedBasic end)

        local sRJ = UI.Section(HiveR, "Auto Royal Jelly Roller")
        UI.Toggle(sRJ, "Enable RJ Roller on Cell", "AutoRjRoller")
        local _, wRjBee = UI.Dropdown(sRJ, "Target Bee", { "Any", "Buoyant", "Tadpole", "Fuzzy", "Precise", "Spicy", "Vector", "Music", "Baby", "Carpenter", "Diamond", "Ninja", "Shy", "Demon", "Lion" }, "RjTargetBee")
        UI.BindVis(wRjBee, function() return Config.AutoRjRoller end)
        local _, wRjRar = UI.Dropdown(sRJ, "Target Rarity", { "None", "Mythic", "Legendary" }, "RjTargetRarity")
        UI.BindVis(wRjRar, function() return Config.AutoRjRoller end)
        UI.BindVis(UI.Toggle(sRJ, "Stop on Any Gifted", "RjStopGifted"), function() return Config.AutoRjRoller end)

        local sMT = UI.Section(HiveR, "Auto Bee Mutations")
        UI.Toggle(sMT, "Roll Mutation on Cell", "AutoMutations")
        local _, wMtTgt = UI.Dropdown(sMT, "Target Mutation", { "Any", "Attack", "Convert", "Gather", "AbilityRate", "Energy", "Movespeed", "CritChance", "CritPower", "InstantConv" }, "MutaTarget")
        UI.BindVis(wMtTgt, function() return Config.AutoMutations end)
        UI.BindVis(UI.Slider(sMT, "Min Mutation Value", 1, 25, "MutaMinPct"), function() return Config.AutoMutations end)
        UI.BindVis(UI.Slider(sMT, "Bitterberry Batch", 1, 100, "MutaBatchAmt"), function() return Config.AutoMutations end)
        UI.BindVis(UI.Toggle(sMT, "Auto Feed Neonberry", "MutaAutoNeon"), function() return Config.AutoMutations end)
    end

    do
        local QuestL, QuestR = UI.Tab("Quests")
        local NpcList = { "Bucko Bee", "Polar Bear", "Black Bear", "Brown Bear", "Science Bear", "Riley Bee", "Panda Bear", "Spirit Bear", "Mother Bear", "Onett", "Dapper Bear", "Bee Bear" }
        local sQM = UI.Section(QuestL, "Automation")
        UI.Toggle(sQM, "Auto Quests", "AutoQuests", function(v)
            if v then task.spawn(function() Quests.ScanActiveTasks(true); UI.RefreshActiveTabUI() end) end
        end)
        UI.Toggle(sQM, "Auto Turn-In Any Completed", "QuestTurnInAll")
        UI.Toggle(sQM, "Travel to NPCs", "QuestTravelToNpc")
        UI.Toggle(sQM, "Skip Beesmas", "IgnoreBeesmasQuests")
        UI.Dropdown(sQM, "Priority NPC", NpcList, "QuestPriorityNpc")

        local sQN = UI.Section(QuestL, "NPCs")
        UI.Toggle(sQN, "Bucko Bee", "QuestBucko"); UI.Toggle(sQN, "Riley Bee", "QuestRiley"); UI.Toggle(sQN, "Polar Bear", "QuestPolar")
        UI.Toggle(sQN, "Black Bear", "QuestBlack"); UI.Toggle(sQN, "Brown Bear", "QuestBrown"); UI.Toggle(sQN, "Science Bear", "QuestScience")
        UI.Toggle(sQN, "Panda Bear", "QuestPanda"); UI.Toggle(sQN, "Spirit Bear", "QuestSpirit"); UI.Toggle(sQN, "Mother Bear", "QuestMother")
        UI.Toggle(sQN, "Onett", "QuestOnett"); UI.Toggle(sQN, "Dapper Bear", "QuestDapper")
        UI.BindVis(UI.Toggle(sQN, "Bee Bear", "QuestBeeBear"), function() return not Config.IgnoreBeesmasQuests end)

        local sQLive = UI.Section(QuestR, "Active Quests")
        Labels.QuestStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "Idle | Done: 0", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, sQLive)
        Labels.QuestList = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 74), BackgroundTransparency = 1, Text = "No active quests", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sQLive)
        UI.Button(sQLive, "Scan & Turn In", function()
            task.spawn(function() Quests.Step(true); UI.RefreshActiveTabUI() end)
        end)

        local sQT = UI.Section(QuestR, "Tasks & Fields")
        UI.Toggle(sQT, "Pollen", "QuestCollectPollen"); UI.Toggle(sQT, "Mobs", "QuestDefeatMobs")
        UI.Toggle(sQT, "Feed Bees", "QuestFeedBees"); UI.Toggle(sQT, "Dispensers", "QuestUseToys")
        UI.Toggle(sQT, "Items", "QuestUseItems"); UI.Toggle(sQT, "Goo", "QuestCollectGoo")
        local _, wGooM = UI.Dropdown(sQT, "Goo Method", { "Passive", "Use Gumdrops" }, "QuestGooMethod")
        UI.BindVis(wGooM, function() return Config.QuestCollectGoo end)
        local function wantQFields() return Config.QuestCollectPollen or Config.QuestCollectGoo end
        local _, wQB = UI.Dropdown(sQT, "Blue Field", MainFields, "BestBlueField"); UI.BindVis(wQB, wantQFields)
        local _, wQR = UI.Dropdown(sQT, "Red Field", MainFields, "BestRedField"); UI.BindVis(wQR, wantQFields)
        local _, wQW = UI.Dropdown(sQT, "White Field", MainFields, "BestWhiteField"); UI.BindVis(wQW, wantQFields)
    end

    do
        local ItemsL, ItemsR = UI.Tab("Items")
        local sII = UI.Section(ItemsL, "Buff Items")
        UI.Toggle(sII, "Only While Farming", "ItemsOnlyFarming")
        UI.Toggle(sII, "Blue Extract", "ItemBlueExtract"); UI.Toggle(sII, "Red Extract", "ItemRedExtract")
        UI.Toggle(sII, "Enzymes", "ItemEnzymes"); UI.Toggle(sII, "Oil", "ItemOil"); UI.Toggle(sII, "Glue", "ItemGlue")
        UI.Toggle(sII, "Tropical Drink", "ItemTropicalDrink"); UI.Toggle(sII, "Glitter", "ItemGlitter")
        UI.Toggle(sII, "Gumdrops", "ItemGumdrops"); UI.Toggle(sII, "Field Dice", "ItemFieldDice")
        UI.Toggle(sII, "Jelly Beans", "ItemJellyBeans"); UI.Toggle(sII, "Stinger (Combat)", "ItemStingerCombat")
        UI.Toggle(sII, "Micro-Converter", "ItemMicroConverter")
        UI.BindVis(UI.Slider(sII, "Micro At (%)", 80, 100, "MicroConvertAt"), function() return Config.ItemMicroConverter end)

        local sIT = UI.Section(ItemsR, "Dispensers & Boosters")
        Labels.ToyTimers = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 52), BackgroundTransparency = 1, Text = "No dispensers enabled", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sIT)
        UI.Toggle(sIT, "Wealth Clock", "AutoWealthClock"); UI.Toggle(sIT, "Honey Dispenser", "AutoHoneyDisp")
        UI.Toggle(sIT, "Blueberry Dispenser", "AutoBlueberryDisp"); UI.Toggle(sIT, "Strawberry Dispenser", "AutoStrawberryDisp")
        UI.Toggle(sIT, "Coconut Dispenser", "AutoCocoDisp"); UI.Toggle(sIT, "Glue Dispenser", "AutoGlueDisp")
        UI.Toggle(sIT, "Treat Dispenser", "AutoTreatDisp"); UI.Toggle(sIT, "Royal Jelly Dispenser", "AutoRJDisp")
        UI.Toggle(sIT, "Blue Booster", "AutoBlueBooster"); UI.Toggle(sIT, "Red Booster", "AutoRedBooster")
        UI.Toggle(sIT, "White Booster", "AutoWhiteBooster")
        UI.Toggle(sIT, "Ant Pass Dispenser (20)", "AutoAntPassDisp")
        UI.Toggle(sIT, "Free Robo Pass (30)", "AutoRoboPassDisp")
        UI.Toggle(sIT, "Sprout Summoner (Free 16h)", "AutoSproutSummoner")
        UI.Toggle(sIT, "Mythic Meteor Shower", "AutoMeteorSummoner")
        UI.Toggle(sIT, "Beesmas Toys & Snow Machine", "AutoBeesmasToys")
        UI.Toggle(sIT, "Gummy Beacon Boost (Beesmas)", "AutoGummyBeacon")
        UI.Toggle(sIT, "Auto Use Snowflakes", "AutoSnowflakes")
        UI.Button(sIT, "Reset Cooldowns", function() State.ToyReadyAt = {}; Items.SaveToyCooldowns(); UI.RefreshActiveTabUI() end)
        UI.Button(sIT, "Disable All", function()
            for _, k in ipairs({ "AutoWealthClock", "AutoHoneyDisp", "AutoBlueberryDisp", "AutoStrawberryDisp", "AutoCocoDisp", "AutoGlueDisp", "AutoTreatDisp", "AutoRJDisp", "AutoBlueBooster", "AutoRedBooster", "AutoWhiteBooster" }) do
                Config[k] = false
            end
            Util.SyncUI()
        end)

        local sIS = UI.Section(ItemsR, "Stickers & Utilities")
        UI.Toggle(sIS, "Auto Claim Badges", "AutoClaimBadges")
        UI.Toggle(sIS, "Hidden Stickers", "AutoHiddenStickers")
        UI.Toggle(sIS, "Sticker Tokens", "AutoStickerTokens")
        UI.Toggle(sIS, "Sticker Stack", "AutoStickerStack")
        UI.BindVis(UI.Toggle(sIS, "Stack Using 25 Tickets", "StickerStackUseTickets"), function() return Config.AutoStickerStack end)
        UI.Toggle(sIS, "Auto Sticker Printer", "AutoStickerPrinter")
        local _, wSpEgg = UI.Dropdown(sIS, "Printer Egg", { "Basic Egg", "Silver Egg", "Gold Egg", "Diamond Egg", "Mythic Egg", "Star Egg" }, "StickerPrinterEgg")
        UI.BindVis(wSpEgg, function() return Config.AutoStickerPrinter end)
        UI.Toggle(sIS, "Auto Nectar Condenser", "AutoNectarCondenser")
        local _, wNcNec = UI.Dropdown(sIS, "Condense Nectar", { "Comforting", "Motivating", "Satisfying", "Refreshing", "Invigorating" }, "CondenserNectar")
        UI.BindVis(wNcNec, function() return Config.AutoNectarCondenser end)
        UI.Toggle(sIS, "Auto Redeem Promo Codes", "AutoPromoCodes")
        UI.Button(sIS, "Redeem Codes Now", function() State.BeequipStatusText = "Redeeming promo codes..."; UI.RefreshActiveTabUI(); task.spawn(function() Items.RedeemPromoCodes(true); State.BeequipStatusText = "Promo codes checked!"; UI.RefreshActiveTabUI() end) end)

        local sBQ = UI.Section(ItemsL, "Auto Beequips (Dapper Shop)")
        Labels.BeequipStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "Idle", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left }, sBQ)
        UI.BindAccent(Labels.BeequipStat, "TextColor3")
        UI.Toggle(sBQ, "Auto Buy High-Pot Beequips", "AutoBuyBeequips")
        UI.BindVis(UI.Slider(sBQ, "Min Potential to Buy (★)", 1, 5, "BeequipMinPot"), function() return Config.AutoBuyBeequips end)
        UI.Toggle(sBQ, "Auto Delete Weak Beequips", "AutoDelBeequips")
        UI.BindVis(UI.Slider(sBQ, "Delete Below Potential (★)", 1, 5, "BeequipDelBelow"), function() return Config.AutoDelBeequips end)
    end

    do
        local AmuL, AmuR = UI.Tab("Amulets")
        local sAM = UI.Section(AmuL, "Roller")
        Labels.AmuletStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Text = "Idle", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sAM)
        UI.Toggle(sAM, "Auto Amulets", "AutoAmulets")
        UI.Toggle(sAM, "Star Amulet", "AutoStarAmulet")
        local _, wSTier = UI.Dropdown(sAM, "Star Tier", { "Auto (Best)", "Supreme", "Diamond", "Gold", "Silver", "Bronze" }, "StarAmuletTier")
        UI.BindVis(wSTier, function() return Config.AutoStarAmulet end)
        local _, wSPass = UI.Dropdown(sAM, "Passive", { "Pop Star", "Pop + Shower", "Pop + Guiding", "Any" }, "TargetStarPassive")
        UI.BindVis(wSPass, function() return Config.AutoStarAmulet and (Config.StarAmuletTier == "Supreme" or Config.StarAmuletTier == "Auto (Best)") end)
        UI.BindVis(UI.Slider(sAM, "Min Star Score", 1, 7, "StarMinScore"), function() return Config.AutoStarAmulet and Config.AmuletKeepPolicy == "Keep & Lock" end)
        UI.Toggle(sAM, "Moon Amulet", "AutoMoonAmulet")
        UI.BindVis(UI.Slider(sAM, "Min Moon Score", 1, 6, "MoonMinScore"), function() return Config.AutoMoonAmulet and Config.AmuletKeepPolicy == "Keep & Lock" end)

        local sAP = UI.Section(AmuR, "Rules & Actions")
        UI.Dropdown(sAP, "Policy", { "Keep & Lock", "Always Replace", "Keep Old" }, "AmuletKeepPolicy")
        Labels.AmuletLock = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sAP)
        UI.Button(sAP, "Roll Star", function()
            State.AmuletStatusText = "Starting Star Roll..."
            UI.RefreshActiveTabUI()
            task.spawn(function()
                local ran = Util.WithDispatchLock(function()
                    local i = Amulets.GetTierInfo(Config.StarAmuletTier); Nav.Stop()
                    Amulets.RollGenerator(i.Toy, "Star", i.Name, i.Pos)
                end)
                if not ran then State.AmuletStatusText = "Busy (another task active) — retry" end
                UI.RefreshActiveTabUI()
            end)
        end)
        UI.Button(sAP, "Roll Moon", function()
            State.AmuletStatusText = "Starting Moon Roll..."
            UI.RefreshActiveTabUI()
            task.spawn(function()
                local ran = Util.WithDispatchLock(function()
                    Nav.Stop(); Amulets.RollGenerator("Moon Amulet Generator", "Moon", "Moon", Data.MapCoords.MoonGen)
                end)
                if not ran then State.AmuletStatusText = "Busy (another task active) — retry" end
                UI.RefreshActiveTabUI()
            end)
        end)
        UI.Button(sAP, "Unlock Star", function()
            Config.StarAmuletLocked = false; Config.StarLockedTierRank = 0; State.HasSSA = false
            State.AmuletStatusText = "Star Unlocked"; Util.SyncUI(); UI.RefreshActiveTabUI()
        end)
        UI.Button(sAP, "Unlock Moon", function()
            Config.MoonAmuletLocked = false; State.AmuletStatusText = "Moon Unlocked"
            Util.SyncUI(); UI.RefreshActiveTabUI()
        end)
    end

    do
        local ProgL, ProgR = UI.Tab("Progress")
        local sPM = UI.Section(ProgL, "Blue Hive Autopilot")
        UI.Toggle(sPM, "Auto Progression", "AutoProgress", function() task.spawn(function() Prog.RefreshStats(true); Prog.RunFSM(); UI.RefreshActiveTabUI() end) end)
        UI.Toggle(sPM, "Equip Best Gear", "ProgAutoEquipBest")
        UI.Toggle(sPM, "Buy Gear & Slots", "ProgBuyGearSlots")
        UI.Toggle(sPM, "Roll Amulets", "ProgAutoAmulets")
        UI.Toggle(sPM, "Hidden Stickers", "ProgCollectAvailable")
        UI.Toggle(sPM, "Blend Materials", "ProgCraftMaterials")
        UI.Toggle(sPM, "Roll Blue Bees", "ProgRollBlueHive")
        UI.Toggle(sPM, "Auto Level Bees (Treats)", "ProgAutoLevelBees")
        UI.Toggle(sPM, "Auto Quests", "ProgAutoQuests")
        UI.Toggle(sPM, "Auto Planters", "ProgAutoPlanters")
        UI.Toggle(sPM, "Buy/Craft Planters", "ProgAutoBuyPlanters")
        UI.Toggle(sPM, "Auto Place Sprinkler", "ProgAutoSprinkler")
        UI.Toggle(sPM, "Reserve Honey Mask Materials", "ProgReserveHoneyMask")
        UI.Toggle(sPM, "Protect 5 Diamond Eggs", "ProgProtectDiamondEggs")
        UI.Button(sPM, "Equip Best Now", function() task.spawn(function() Prog.RefreshStats(true); Prog.EquipAllBest(); UI.RefreshActiveTabUI() end) end)
        UI.Button(sPM, "Rescan Hive", function() task.spawn(function() Prog.RefreshStats(true); Prog.RunFSM(); UI.RefreshActiveTabUI() end) end)

        local sPL = UI.Section(ProgR, "Live Tracker")
        Labels.ProgDetail = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 232), BackgroundTransparency = 1, Text = "", Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sPL)
        local sPLog = UI.Section(ProgR, "Log")
        Labels.ProgLog = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 108), BackgroundTransparency = 1, Text = "Waiting...", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, sPLog)
    end

    do
        local WhL, WhR = UI.Tab("Webhook")
        local sWC = UI.Section(WhL, "Honey Update")
        UI.Toggle(sWC, "Enable Webhook", "WebhookEnabled")
        UI.TextBox(sWC, "Webhook URL", "WebhookUrl")
        UI.BindVis(UI.Slider(sWC, "Interval (min)", 1, 120, "WebhookIntervalMin"), function() return Config.WebhookEnabled end)
        UI.Button(sWC, "Send Update Now", function() task.spawn(function() Webhook.SendHoneyUpdate(true) end) end)

        local sWR = UI.Section(WhL, "Reconnect Alert (Separate Msg)")
        UI.Toggle(sWR, "Notify on Kick / Reconnect", "WebhookReconnectNotify")
        local _, wWrStyle = UI.Dropdown(sWR, "Message Style", { "Detailed Alert", "Compact Alert", "Ping (@everyone)", "Custom Text" }, "WebhookReconnectStyle")
        UI.BindVis(wWrStyle, function() return Config.WebhookReconnectNotify end)
        local _, wWrCust = UI.TextBox(sWR, "Custom Message ({reason},{mode})", "WebhookReconnectCustom")
        UI.BindVis(wWrCust, function() return Config.WebhookReconnectNotify and Config.WebhookReconnectStyle == "Custom Text" end)
        UI.BindVis(UI.Button(sWR, "Test Reconnect Alert", function()
            task.spawn(function() Webhook.SendReconnectAlert("Error 277 (Test Kick)", Config.ReconnectMode, "Test notification", true) end)
        end), function() return Config.WebhookReconnectNotify end)

        local sWH = UI.Section(WhR, "Hourly Report (1h)")
        Labels.WhStat = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Text = "Status: OFF", Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, sWH)
        UI.Toggle(sWH, "Hourly Graph Report", "WebhookHourlyReport")
        UI.BindVis(UI.Toggle(sWH, "Buff Uptime Graph", "WebhookHourlyBuffGraph"), function() return Config.WebhookHourlyReport end)
        UI.Button(sWH, "Send Hourly Now", function() task.spawn(function() Webhook.SendHourlyReport(true, false) end) end)

        local sWF = UI.Section(WhR, "Extra Fields & Instant Alerts")
        UI.Toggle(sWF, "Custom BSS Discord Emojis", "WebhookCustomEmojis")
        UI.Toggle(sWF, "Include Hive Balloon", "WebhookIncludeBalloon")
        UI.Toggle(sWF, "Include Session Item Changes", "WebhookIncludeItems")
        UI.Toggle(sWF, "Include Robo Drives", "WebhookIncludeDrives")
        UI.Toggle(sWF, "Include Dapper Bear Shop", "WebhookIncludeDapper")
        UI.Toggle(sWF, "Alert on Sticker Collected", "WebhookStickerAlerts")
        UI.Toggle(sWF, "Alert on Quest Completed", "WebhookQuestDone")
    end

    do
        local SetL, SetR = UI.Tab("Settings")
        local sSM = UI.Section(SetL, "Movement")
        UI.Dropdown(sSM, "Fly Physics Mode", { "Smooth (Align)", "CFrame" }, "FlyPhysicsMode")
        UI.Toggle(sSM, "Cave Obstacle Bypass", "CaveBypass")
        UI.Slider(sSM, "Fly Speed", 16, 120, "FlySpeed")
        UI.Toggle(sSM, "Custom WalkSpeed", "WalkSpeedEnabled", function(v)
            if not v then local _, hum = Nav.Char(); if hum then hum.WalkSpeed = 28 end end
        end)
        UI.BindVis(UI.Slider(sSM, "WalkSpeed", 16, 200, "WalkSpeed"), function() return Config.WalkSpeedEnabled end)
        UI.Toggle(sSM, "Custom JumpPower", "JumpPowerEnabled", function(v)
            if not v then local _, hum = Nav.Char(); if hum then if hum.UseJumpPower then hum.JumpPower = 50 else hum.JumpHeight = 7.2 end end end
        end)
        UI.BindVis(UI.Slider(sSM, "JumpPower", 50, 200, "JumpPower"), function() return Config.JumpPowerEnabled end)
        UI.Toggle(sSM, "Anti-Glide", "AntiGlide")
        UI.Toggle(sSM, "Auto Jump", "AutoJump")
        UI.Slider(sSM, "Token Radius", 20, 120, "TokenRadius")
        UI.Toggle(sSM, "Auto Claim Hive", "AutoClaimHive")

        local sSK = UI.Section(SetL, "Keybinds")
        UI.Keybind(sSK, "Menu Key", "MenuKey")
        UI.Keybind(sSK, "Free Fly Key", "FreeFlyKey")

        local sSR = UI.Section(SetL, "Auto Reconnect (On Kick)")
        UI.Toggle(sSR, "Auto Reconnect", "AutoReconnect")
        local function isRec() return Config.AutoReconnect end
        local _, wRecMode = UI.Dropdown(sSR, "VIP Mode", { "VIP Link", "Personal VIP" }, "ReconnectMode")
        UI.BindVis(wRecMode, isRec)
        local _, wRecLink = UI.TextBox(sSR, "VIP Server Link", "ReconnectVipLink")
        UI.BindVis(wRecLink, function() return Config.AutoReconnect and Config.ReconnectMode == "VIP Link" end)
        UI.BindVis(UI.Slider(sSR, "Reconnect Delay (s)", 1, 30, "ReconnectDelay"), isRec)
        UI.BindVis(UI.Toggle(sSR, "Separate Webhook Alert", "WebhookReconnectNotify"), isRec)
        local _, wRecStyle = UI.Dropdown(sSR, "Alert Message", { "Detailed Alert", "Compact Alert", "Ping (@everyone)", "Custom Text" }, "WebhookReconnectStyle")
        UI.BindVis(wRecStyle, function() return Config.AutoReconnect and Config.WebhookReconnectNotify end)
        local _, wRecCust = UI.TextBox(sSR, "Custom Alert Text", "WebhookReconnectCustom")
        UI.BindVis(wRecCust, function() return Config.AutoReconnect and Config.WebhookReconnectNotify and Config.WebhookReconnectStyle == "Custom Text" end)

        local sSO = UI.Section(SetR, "Performance")
        UI.Toggle(sSO, "Hide Bees", "HideBees", Opt.HideBees)
        UI.Toggle(sSO, "Hide Balloons", "HideBalloons", Opt.HideBalloons)
        UI.Toggle(sSO, "Hide Tokens", "HideTokens", Opt.HideTokens)
        UI.Toggle(sSO, "Hide Players", "HidePlayers", Opt.HidePlayers)
        UI.Toggle(sSO, "Hide Decorations", "HideDecorations", Opt.HideDecorations)
        UI.Toggle(sSO, "Hide Particles", "HideParticles", Opt.HideParticles)
        UI.Toggle(sSO, "Disable 3D Render", "Disable3DRender", function(v) Opt.Set3D(not v) end)
        UI.Toggle(sSO, "FPS Cap", "FPSCapEnabled", Opt.ApplyFPS)
        UI.BindVis(UI.Slider(sSO, "FPS Limit", 10, 144, "FPSCap", function() if Config.FPSCapEnabled then Opt.ApplyFPS() end end), function() return Config.FPSCapEnabled end)
        UI.Toggle(sSO, "Anti-AFK", "AntiAFK")
        UI.Button(sSO, "Potato Mode", Opt.PotatoMode)

        local sSC = UI.Section(SetR, "Config")
        Labels.Cfg = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = CFG_FILE, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, sSC)
        UI.Button(sSC, "Save Config", function() local _, msg = CfgIO.Save(); Labels.Cfg.Text = msg end)
        UI.Button(sSC, "Load Config", function() local _, msg = CfgIO.Load(); Labels.Cfg.Text = msg end)
        if IsMobile then
            UI.Slider(sSC, "UI Scale (%)", 70, 120, "UIScale", function() UI.ApplyResponsiveLayout(false) end)
        end
        UI.Dropdown(sSC, "Accent Theme", { "Aero Blue", "Indigo", "Emerald", "Rose", "Amber" }, "UITheme", function(v) UI.ApplyTheme(v) end)
        UI.Button(sSC, "Center Window", function() UI.ApplyResponsiveLayout(true) end)
        UI.Button(sSC, "Reset Defaults", function() CfgIO.Reset(); UI.ApplyResponsiveLayout(true); Labels.Cfg.Text = "Defaults restored" end)
        UI.Button(sSC, "Switch to Retro Mode", function() task.spawn(function() SwitchMode("Retro") end) end)
    end

    Items.LoadToyCooldowns()
    Planters.LoadWaxTimers()
    Webhook.LoadDaily()
    Prog.RefreshStats(true)
    Webhook.BuildIconMap()
    Webhook.Sample(true)
    Webhook.BindAlertWatcher()
    pcall(Webhook.BuildItemsDelta)
    Prog.RunFSM()
    UI.RefreshVisibility()
    UI.SelectTab("Home")
    if Config.HideBees then Opt.HideBees(true) end
    if Config.HideBalloons then Opt.HideBalloons(true) end
    if Config.HideTokens then Opt.HideTokens(true) end
    if Config.HidePlayers then Opt.HidePlayers(true) end
    if Config.HideDecorations then Opt.HideDecorations(true) end
    if Config.HideParticles then Opt.HideParticles(true) end
    if Config.Disable3DRender then Opt.Set3D(false) end
    if Config.FPSCapEnabled then Opt.ApplyFPS() end

    Util.Track(S.UIS.InputBegan:Connect(function(i, gp)
        if State.ListeningKey and i.UserInputType == Enum.UserInputType.Keyboard then
            if i.KeyCode ~= Enum.KeyCode.Escape and i.KeyCode ~= Enum.KeyCode.Unknown then
                Config[State.ListeningKey] = i.KeyCode.Name
            end
            State.ListeningKey = nil; Util.SyncUI(); return
        end
        if gp or i.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local kn = i.KeyCode.Name
        if Config.MenuKey ~= "None" and kn == Config.MenuKey then
            UI.SetMenuOpen(not State.MenuOpen)
        end
        if Config.FreeFlyKey ~= "None" and kn == Config.FreeFlyKey then
            State.FreeFlying = not State.FreeFlying; State.FlyVert = 0; FlyBtns.Visible = State.FreeFlying and IsMobile
            if not State.FreeFlying then
                Nav.SetNoclip(false)
                local _, _, hrp = Nav.Char()
                if hrp then hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end
            end
        end
    end))

    Util.Track(LP.Idled:Connect(function()
        if Config.AntiAFK and not State.Unloaded then
            pcall(function()
                local cam = workspace.CurrentCamera
                local cf = cam and cam.CFrame or CFrame.new()
                S.VUser:CaptureController()
                S.VUser:Button2Down(Vector2.zero, cf)
                task.wait(0.1)
                S.VUser:Button2Up(Vector2.zero, cf)
            end)
        end
    end))

    Util.Track(S.Run.Stepped:Connect(function()
        if not isRunAlive() then return end
        if State.FreeFlying or (State.NavActive and State.NavMode == "Fly") then
            local c, hum, hrp = Nav.Char()
            if c then
                local parts = Nav.RefreshCharParts(c)
                for i = 1, #parts do
                    local p = parts[i]
                    if p and p.Parent and p.CanCollide then p.CanCollide = false end
                end
                if hum and hrp then Nav.SetFlyPhysics(hum, hrp, true) end
                State.NoclipApplied = true
            end
        end
    end))

    do
        local fCount, fTime = 0, os.clock()
        Util.Track(S.Run.Heartbeat:Connect(function(dt)
            if not isRunAlive() then return end
            fCount += 1
            local now = os.clock()
            if (now - fTime) >= 0.5 then State.FPS = math.floor(fCount / (now - fTime) + 0.5); fCount = 0; fTime = now end

            local _, hum, hrp = Nav.Char()
            if not hum or not hrp then return end

            if State.FreeFlying then
                Nav.SetFlyPhysics(hum, hrp, true)
                local cam = workspace.CurrentCamera
                if cam then
                    local move = Vector3.zero
                    local typing = S.UIS:GetFocusedTextBox() ~= nil
                    if not typing then
                        if S.UIS:IsKeyDown(Enum.KeyCode.W) then move += cam.CFrame.LookVector end
                        if S.UIS:IsKeyDown(Enum.KeyCode.S) then move -= cam.CFrame.LookVector end
                        if S.UIS:IsKeyDown(Enum.KeyCode.D) then move += cam.CFrame.RightVector end
                        if S.UIS:IsKeyDown(Enum.KeyCode.A) then move -= cam.CFrame.RightVector end
                        if S.UIS:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
                        if S.UIS:IsKeyDown(Enum.KeyCode.LeftControl) then move -= Vector3.new(0, 1, 0) end
                    end
                    if move.Magnitude < 0.01 and hum.MoveDirection.Magnitude > 0.05 then move += hum.MoveDirection end
                    if State.FlyVert ~= 0 then move += Vector3.new(0, State.FlyVert, 0) end
                    if move.Magnitude > 0.01 then
                        local mult = (not typing and S.UIS:IsKeyDown(Enum.KeyCode.LeftShift)) and 1.6 or 1.0
                        local np = hrp.Position + move.Unit * (math.clamp(Config.FlySpeed, 16, 120) * mult * math.min(dt, 0.1))
                        if Util.IsFiniteVec(np) then hrp.CFrame = Nav.UprightCFrame(np, hrp.CFrame) end
                    end
                end
                return
            end

            if State.NavActive and State.NavTarget and State.NavMode == "Fly" then
                Nav.SetFlyPhysics(hum, hrp, true)
                local tgt = State.NavTarget
                local spd = State.NavFastTween and math.max(Config.FlySpeed, 95) or math.clamp(Config.FlySpeed, 16, 120)
                if Config.SafeAntiReset then
                    spd = math.min(spd, State.NavFastTween and 80 or 74)
                end
                local ap = hrp:FindFirstChild("AERO_FlyAP")
                if Config.FlyPhysicsMode == "Smooth (Align)" and ap and ap:IsA("AlignPosition") then
                    local remDist = (tgt - hrp.Position).Magnitude
                    local effSpd = (remDist < 18) and math.clamp(remDist * 3.8, 12, spd) or spd
                    ap.MaxVelocity = effSpd
                    ap.Responsiveness = (remDist < 12) and 45 or (State.NavFastTween and 28 or 22)
                    ap.Position = tgt
                    local fao = hrp:FindFirstChild("AERO_FlyAO")
                    if fao and fao:IsA("AlignOrientation") then
                        fao.CFrame = Nav.UprightCFrame(hrp.Position, hrp.CFrame)
                    end
                else
                    local step = spd * math.min(dt, 0.08)
                    local np = Nav.ComputeSafeFlyPos(hrp.Position, tgt, step, State.NavIsTravel)
                    if Util.IsFiniteVec(np) then hrp.CFrame = Nav.UprightCFrame(np, hrp.CFrame) end
                end
                return
            end

            if State.NoclipApplied or State.FlyPhysicsApplied then Nav.SetNoclip(false) end

            if Config.AntiGlide and (not State.NavActive) and (not hum.Sit) and (not hrp.Anchored) and hum.FloorMaterial ~= Enum.Material.Air then
                local md, vy = hum.MoveDirection, hrp.AssemblyLinearVelocity.Y
                local fu = Util.SafeFlatUnit(md)
                if fu.Magnitude < 0.05 then hrp.AssemblyLinearVelocity = Vector3.new(0, vy, 0)
                else local fl = fu * hum.WalkSpeed; hrp.AssemblyLinearVelocity = Vector3.new(fl.X, vy, fl.Z) end
            end

            if State.FaceTarget and (Config.AutoFarm or Config.AutoProgress or Config.AutoQuests or Config.AutoBoost or Config.AutoResFarm) and not State.IsConverting then
                local flat = Vector3.new(State.FaceTarget.X - hrp.Position.X, 0, State.FaceTarget.Z - hrp.Position.Z)
                if flat.Magnitude > 1.5 then
                    if hum.AutoRotate then hum.AutoRotate = false; State.AutoRotateOff = true end
                    local ao = Nav.EnsureFaceAlign(hrp)
                    ao.CFrame = CFrame.lookAt(Vector3.zero, flat.Unit)
                    ao.Enabled = true
                end
            elseif State.AutoRotateOff then
                Nav.RestoreRotate()
            end
        end))
    end

    task.spawn(function()
        while isRunAlive() do
            if not State.FreeFlying and State.NavActive and State.NavTarget and State.NavMode == "Walk" then
                pcall(Nav.StepWalk, State.NavTarget)
            end
            task.wait(0.06)
        end
    end)
    task.spawn(function()
        while isRunAlive() do
            if Config.ShowStatusOverlay and Labels.WmTop and Labels.WmTop.Parent and Labels.WmBot and Labels.WmBot.Parent then
                local ping = 0
                pcall(function() local it = S.Stats.Network.ServerStatsItem["Data Ping"]; if it then ping = math.floor(it:GetValue()) end end)
                Labels.WmTop.Text = string.format("AERO.bss      %d FPS | %d ms", State.FPS, ping)
                Labels.WmBot.Text = string.format("%s | %s", State.FreeFlying and "Free Fly" or State.LastStatus, State.LastTarget)
            end
            if Config.AutoReconnect and not State.Reconnecting and Reconnect.GetErrorPrompt() then Reconnect.Execute(nil) end
            if State.MenuOpen and not State.Minimized then pcall(UI.RefreshActiveTabUI) end
            task.wait(1)
        end
    end)

    task.spawn(function()
        while isRunAlive() do
            local _, hum, hrp = Nav.Char()
            if hum then
                if Config.WalkSpeedEnabled then local ws = Config.SafeAntiReset and math.min(Config.WalkSpeed, 54) or Config.WalkSpeed; if hum.WalkSpeed ~= ws then hum.WalkSpeed = ws end end
                if Config.JumpPowerEnabled then
                    if hum.UseJumpPower then hum.JumpPower = Config.JumpPower else hum.JumpHeight = Config.JumpPower * 0.14 end
                end
            end
            if Config.AutoDig and hrp and not State.FreeFlying and not State.IsConverting and not State.DispatchLock and not State.NavIsTravel then
                local autoActive = Config.AutoFarm or Config.AutoProgress or Config.AutoQuests or Config.AutoBoost or Config.AutoResFarm
                if autoActive then
                    pcall(Farm.DoDig)
                end
            end
            task.wait(0.11)
        end
    end)

    function Farm.TrackTokenStuck(tok, hrpPos)
        if not tok or not tok.Parent then State._curTokenObj = nil; return true end
        local now = os.clock()
        if State._curTokenObj ~= tok then
            State._curTokenObj = tok
            State._curTokenSince = now
            State._curTokenNearSince = nil
            return false
        end
        local d = Util.FlatDist(hrpPos, tok.Position)
        local dy = math.abs(hrpPos.Y - tok.Position.Y)
        local _, _, hrp = Nav.Char()
        if hrp then Farm.TryTouchToken(tok, hrp) end
        if d <= 4.8 and dy <= 7.5 then
            if not State._curTokenNearSince then State._curTokenNearSince = now end
            if (now - State._curTokenNearSince) >= 2.2 then
                State._tokenSkip[tok] = now + 3.0
                State._curTokenObj = nil
                return true
            end
        else
            State._curTokenNearSince = nil
        end
        local maxSec = (dy > 8.0) and 7.0 or 6.0
        if (now - State._curTokenSince) >= maxSec then
            State._tokenSkip[tok] = now + 4.5
            State._curTokenObj = nil
            return true
        end
        return false
    end

    local function DoPatternStep(field, hrp, hum)
        local now, spd = os.clock(), Nav.GetSpeed(hum)
        local reachTol = math.clamp(spd * 0.14, 3.8, 8.5)
        local timeout = math.clamp(36 / math.max(spd, 20), 0.7, 2.2)
        local gy = Farm.FieldGroundY(field)
        local need = (not State.FieldWaypoint) or (not Farm.InField(State.FieldWaypoint, field, 3))
            or (Util.FlatDist(hrp.Position, State.FieldWaypoint) <= reachTol) or ((now - State.FieldWaypointTime) > timeout)
        if need then State.FieldWaypoint = Farm.NextPatternPoint(field, gy, hrp.Position); State.FieldWaypointTime = now end
        Nav.Go(State.FieldWaypoint, "Walk", false, 1.0)
    end

    local function DoFieldStep(fieldName, hrp, hum)
        local field = Farm.FieldPart(fieldName)
        if not field then Nav.Stop(); UI.SetStatus("Field missing", fieldName); return end

        local gy = Farm.FieldGroundY(field)
        local needTravel = (State.NavIsTravel and State.NavMode == "Fly"
                and ((not Farm.InField(hrp.Position, field, -3.0)) or math.abs(hrp.Position.Y - gy) > 4.0))
            or (not Farm.InField(hrp.Position, field, 2.0))
            or hrp.Position.Y < (gy - 6.0) or hrp.Position.Y > (gy + 16)
        if needTravel then
            State.FaceTarget = nil; Nav.RestoreRotate()
            local dest = Vector3.new(field.Position.X, gy, field.Position.Z)
            UI.SetStatus("Travel", fieldName)
            Nav.Go(dest, nil, true, 4)
            return
        end
        if State.NavIsTravel or State.NavMode == "Fly" then
            Nav.Stop()
            local _, hLand, rLand = Nav.Char()
            if rLand then rLand.AssemblyLinearVelocity = Vector3.zero; rLand.AssemblyAngularVelocity = Vector3.zero end
            if hLand then pcall(function() hLand:MoveTo(rLand and rLand.Position or hrp.Position) end) end
        end

        -- Priority 1 (On-Field): Survival — Walk away from mobs on the field
        local mobs, mobThreats = Farm.GetFieldMobs(field)
        local evade = Farm.MobEvadePos(field, hrp, hum, mobThreats)
        if evade then
            State._isEvadingMobs = true
            UI.SetStatus("Avoiding Mobs", fieldName)
            Nav.Go(Vector3.new(evade.X, hrp.Position.Y, evade.Z), "Walk", false, 1.5)
            return
        end
        State._isEvadingMobs = false

        -- Priority 2 (On-Field): Place Sprinkler once on field
        if Farm.EnsureSprinkler(field, hrp) then UI.SetStatus("Sprinkler", Config.SprinklerPosition); return end

        Farm.UpdateAutoFace(field)
        Items.RunAuto(false, true)
        if State.BoostActive and Boost and Boost.Tick then Boost.Tick(true) end
        if Config.BuffMaintainer and BuffKeep and BuffKeep.Tick then BuffKeep.Tick(true) end
        if Config.AutoResFarm and Config.ResPlantBean and ResFarm and ResFarm.TryPlantBean then ResFarm.TryPlantBean(field) end
        if Config.FarmBlooms then Items.Use("Bloom Shaker", 300, true) end

        local function moveToToken(tok, lbl)
            if not tok or not tok.Parent then return end
            local tPos = tok.Position
            if Util.FlatDist(hrp.Position, tPos) <= 8.0 then
                Farm.TryTouchToken(tok, hrp)
            end
            UI.SetStatus(lbl, fieldName)
            local goal = Farm.Clamp(Vector3.new(tPos.X, hrp.Position.Y, tPos.Z), field, 1.5, hrp.Position.Y)
            Nav.Go(goal, "Walk", false, 0.7)
        end

        -- Priority 3 (On-Field): Ultra-Rare Tokens (Sticker / Duped) ALWAYS beat Blooms, Bubbles & Events!
        local rareTok, rareLbl = Farm.FindRareTokenInField(field, hrp.Position, mobs)
        if rareTok and rareTok.Parent and not Farm.TrackTokenStuck(rareTok, hrp.Position) then
            moveToToken(rareTok, rareLbl or "Rare Token"); return
        end

        local now = os.clock()
        local isRed = (Config.HiveFarmStyle == "Red")
        local isBlue = not isRed
        local balPos, balCnt = nil, 0
        if isBlue and Config.FarmUnderBalloons then
            balPos, balCnt = Farm.BalloonInField(field, false, hrp.Position)
        end
        local balRad = Config.BalloonFarmRadius or 18
        if balPos then
            if (not State._lastBalloonAnchor) or Util.FlatDist(State._lastBalloonAnchor, balPos) > 8 then
                State._lastBalloonAnchor = balPos
                State.FieldWaypoint = nil
            end
            if Util.FlatDist(hrp.Position, balPos) <= (balRad + 4) then
                State.LastUnderBalloonTime = now
            end
        else
            State._lastBalloonAnchor = nil
            State.LastUnderBalloonTime = now
        end

        local ssaActive = isBlue and (Config.BubbleMode == "SSA Active") and Farm.IsSSAActive(field) or false
        local allowBubbles = isBlue and Config.FarmBubbles and (Config.BubbleMode ~= "SSA Active" or ssaActive)
        local evP, evK = Farm.FindFieldEvent(field, hrp.Position, mobs, allowBubbles, ssaActive, balPos)

        -- Gummy Star auto-Gumdrops & Beesmas Snowflakes while actively on field
        if Config.AutoGummyStar and (now - (State.LastGummyGumdrop or 0)) >= 3.0 and Farm.IsPassiveAuraActive("5101329457", "gummy star") then
            State.LastGummyGumdrop = now
            Items.Use("Gumdrops", 2.8, true)
        end
        if Config.AutoSnowflakes and (now - (State.LastSnowflakeUse or 0)) >= 6.0 then
            local _, _, curPct = Hive.PollenRatio()
            if curPct >= 85 or (now - (State.LastSnowflakeUse or 0)) >= 12.0 then
                if Items.Use("Snowflake", 5.5, true) then State.LastSnowflakeUse = now end
            end
        end

        -- Priority 3.8 (On-Field): Stand in Precise Mark to convert bag on-field!
        if Config.StandInPrecise then
            local _, _, curPct = Hive.PollenRatio()
            if curPct >= (Config.StandInPreciseAt or 75) then
                local pm = Farm.FindPreciseMark(field, hrp.Position)
                if pm and pm.Parent then
                    State.PreciseBurnActive = true
                    UI.SetStatus("Precise Burn", fieldName)
                    Nav.Go(Vector3.new(pm.Position.X, hrp.Position.Y, pm.Position.Z), "Walk", false, 1.0)
                    return
                end
            end
        end
        State.PreciseBurnActive = false

        -- Priority 4 (On-Field): Time-Critical Field Events (expire in 2-4s)
        if evP and evP.Parent and (evK == "Crosshair" or evK == "Shower" or evK == "Coconut" or evK == "Combo Coconut" or evK == "Triangulate" or evK == "Meteor") then
            UI.SetStatus(evK, fieldName); Nav.Go(Vector3.new(evP.Position.X, hrp.Position.Y, evP.Position.Z), "Walk", false, 1.0); return
        end

        -- Priority 4.5 (On-Field): Bloom Petals & Active Blooms (NEVER starved by normal tokens / Under Balloons / Bubbles!)
        local petal = Farm.FindBloomPetal(field, hrp.Position)
        if petal and petal.Parent then
            if Util.FlatDist(hrp.Position, petal.Position) <= 8.0 and math.abs(hrp.Position.Y - petal.Position.Y) <= 8.0 and firetouchinterest then
                pcall(firetouchinterest, hrp, petal, 0); pcall(firetouchinterest, hrp, petal, 1)
            end
            UI.SetStatus("Bloom Petal", fieldName)
            Nav.Go(Farm.PassThroughPos(hrp.Position, petal.Position, field, 3.2), "Walk", false, 0.3); return
        end

        local bloom = Farm.FindBloomInField(field, hrp.Position)
        if bloom and bloom.Parent then
            local bTok = Farm.FindAnyTokenAround(bloom.Position, 9.0, hrp.Position)
            if bTok and bTok.Parent and Util.FlatDist(hrp.Position, bloom.Position) <= 13 and not Farm.TrackTokenStuck(bTok, hrp.Position) then
                moveToToken(bTok, "Bloom Token"); return
            end
            State._curTokenObj = nil
            UI.SetStatus("Bloom", fieldName)
            local o = Vector3.new(math.cos(now * 2.4) * 3.5, 0, math.sin(now * 2.4) * 3.5)
            Nav.Go(Farm.Clamp(Vector3.new(bloom.Position.X + o.X, hrp.Position.Y, bloom.Position.Z + o.Z), field, 1.5, hrp.Position.Y), "Walk", false, 0.8)
            return
        end

        -- Priority 5 (On-Field): Active SSA Pop Star Bubbles (still allow ultra-high Token Link / Baby Love / Melody within 20 studs!)
        if Config.FieldFarmMode == "Tokens" then
            local tok, tokTier, tokTag = Farm.FindTokenInField(field, hrp.Position, mobs, balPos)
            if tok and tok.Parent and Farm.TrackTokenStuck(tok, hrp.Position) then
                tok, tokTier, tokTag = Farm.FindTokenInField(field, hrp.Position, mobs, balPos)
            end
            local tokHigh = (tokTier >= 3)
            local tokPrio = (tokTier >= 2)

            if ssaActive and evP and evP.Parent and evK == "Bubble" then
                if not (tok and tok.Parent and tokHigh and Util.FlatDist(hrp.Position, tok.Position) <= 22) then
                    State._curTokenObj = nil
                    UI.SetStatus("SSA Bubble", fieldName)
                    Nav.Go(Farm.PassThroughPos(hrp.Position, evP.Position, field, 4.5), "Walk", false, 0.6); return
                end
            end

            -- Collect priority tokens first; pop regular Bubbles when very close (<=11 studs) or when no priority/close token is waiting
            if allowBubbles and (not ssaActive) and evP and evP.Parent and evK == "Bubble" then
                local bubDistPlr = Util.FlatDist(hrp.Position, evP.Position)
                local bubNearBal = (not balPos) or (Util.FlatDist(evP.Position, balPos) <= balRad + 18)
                local tokDistPlr = (tok and tok.Parent) and Util.FlatDist(hrp.Position, tok.Position) or math.huge
                local preferBub = bubNearBal and (
                    (not tok)
                    or ((not tokPrio) and bubDistPlr <= 11 and (bubDistPlr + 2.5 < tokDistPlr))
                )
                if preferBub then
                    State._curTokenObj = nil
                    UI.SetStatus(balPos and "Balloon Bubble" or "Bubble", fieldName)
                    Nav.Go(Farm.PassThroughPos(hrp.Position, evP.Position, field, 4.5), "Walk", false, 0.6); return
                end
            end

            if isRed and Config.FarmFlames and evP and evP.Parent and evK == "Flame" then
                local flDist = Util.FlatDist(hrp.Position, evP.Position)
                if (not tok) or ((not tokPrio) and flDist <= 12) then
                    State._curTokenObj = nil
                    UI.SetStatus("Flame", fieldName)
                    Nav.Go(Farm.PassThroughPos(hrp.Position, evP.Position, field, 3.0), "Walk", false, 0.6); return
                end
            end

            -- Gently pull back toward balloon cluster only when far outside AND no priority / nearby / toward-balloon token exists
            if balPos then
                local pBalDist = Util.FlatDist(hrp.Position, balPos)
                local awayTooLong = (pBalDist > balRad + 14) and ((now - (State.LastUnderBalloonTime or 0)) >= 4.0)
                local tokCloseOrToward = tok and tok.Parent and (
                    tokPrio
                    or Util.FlatDist(hrp.Position, tok.Position) <= 16
                    or Util.FlatDist(tok.Position, balPos) < (pBalDist - 2)
                    or Util.FlatDist(tok.Position, balPos) <= (balRad + 10)
                )
                if awayTooLong and not tokCloseOrToward then
                    State._curTokenObj = nil
                    UI.SetStatus((balCnt >= 2) and ("Balloons x" .. tostring(balCnt)) or "Under Balloon", fieldName)
                    Nav.Go(balPos, "Walk", false, 2.0); return
                end
            end

            if tok and tok.Parent then
                local lbl = "Token"
                if tokTier >= 2 and type(tokTag) == "string" and tokTag ~= "" then
                    lbl = "Prio: " .. tokTag
                elseif State.QuestTargetField == fieldName then
                    lbl = "Quest Token"
                elseif balPos and Util.FlatDist(tok.Position, balPos) <= (balRad + 6) then
                    lbl = (balCnt >= 2) and ("Balloon x" .. tostring(balCnt) .. " Tok") or "Balloon Token"
                elseif isRed then
                    lbl = "Red Token"
                end
                moveToToken(tok, lbl); return
            end
            State._curTokenObj = nil
            if evP and evP.Parent then
                UI.SetStatus(evK, fieldName)
                local dest = (evK == "Bubble") and Farm.PassThroughPos(hrp.Position, evP.Position, field, 4.5) or Vector3.new(evP.Position.X, hrp.Position.Y, evP.Position.Z)
                Nav.Go(dest, "Walk", false, 0.8); return
            end
            local idleLbl = (State.QuestTargetField == fieldName) and "Quest Farm"
                or (balPos and ((balCnt >= 2) and ("Balloons x" .. tostring(balCnt)) or "Under Balloon") or (isRed and "Red Farm" or "Tokens"))
            UI.SetStatus(idleLbl, fieldName); DoPatternStep(field, hrp, hum); return
        end

        -- Pattern mode: SSA Bubbles -> nearby/priority tokens -> Field events -> Pattern waypoints
        if ssaActive and evP and evP.Parent and evK == "Bubble" then
            UI.SetStatus("SSA Bubble", fieldName)
            Nav.Go(Farm.PassThroughPos(hrp.Position, evP.Position, field, 4.5), "Walk", false, 0.6); return
        end

        local nearTok, nearTier, nearTag = Farm.FindTokenInField(field, hrp.Position, mobs, balPos)
        if nearTok and nearTok.Parent and (nearTier >= 3 or Util.FlatDist(hrp.Position, nearTok.Position) <= 16) and not Farm.TrackTokenStuck(nearTok, hrp.Position) then
            moveToToken(nearTok, (nearTier >= 2 and nearTag) and ("Prio: " .. nearTag) or "Pattern Token"); return
        end

        if evP and evP.Parent and (evK == "Bubble" or evK == "Fuzzy Bomb" or evK == "Flame" or evK == "Puppy Ball" or evK == "Leaf") then
            UI.SetStatus(evK, fieldName)
            local dest = (evK == "Bubble") and Farm.PassThroughPos(hrp.Position, evP.Position, field, 4.5) or Vector3.new(evP.Position.X, hrp.Position.Y, evP.Position.Z)
            Nav.Go(dest, "Walk", false, 0.8); return
        end
        UI.SetStatus((State.QuestTargetField == fieldName) and "Quest Pattern" or (balPos and ((balCnt >= 2) and ("Balloons x" .. tostring(balCnt)) or "Under Balloon") or "Pattern"), Config.FarmPattern)
        DoPatternStep(field, hrp, hum)
    end

    local function RunConversion(reason, convertBalloon)
        local wantBalloon = (convertBalloon == true)
        local hadBalInConv, clearedBalInConv = false, false
        State.IsConverting = true; State.FaceTarget = nil; State.SprinklerField = nil; State.SprinklerPlaced = false; State.SprinklerTryStart = 0; State.SprinklerTryField = nil; State.SprinklerFailCount = 0; State.SprinklerNextTry = 0; Nav.RestoreRotate()
        local hivePos = Hive.MySpawn()
        if hivePos then
            local waitPre = math.clamp(tonumber(Config.ConvertWaitSec) or 0, 0, 30)
            if waitPre > 0 and not wantBalloon then
                UI.SetStatus(string.format("Wait %ds", waitPre), reason)
                local wt0 = os.clock()
                while not State.Unloaded and not State.FreeFlying and (os.clock() - wt0) < waitPre do
                    task.wait(0.2)
                end
            end

            if Config.ResetWhenConverting and not wantBalloon then
                UI.SetStatus("Reset -> Hive", reason)
                local _, humR = Nav.Char()
                if humR then humR.Health = 0 end
                local r0 = os.clock()
                while not State.Unloaded and (os.clock() - r0) < 7 do
                    local _, h2, r2 = Nav.Char()
                    if h2 and r2 and Util.FlatDist(r2.Position, hivePos) <= 24 then break end
                    task.wait(0.15)
                end
                task.wait(0.5)
            end

            UI.SetStatus("To Hive", reason)
            local arrived = Nav.MoveWait(hivePos, 40, 2.5)
            Nav.Stop()
            if not arrived then State.IsConverting = false; return end

            local _, hum0, hrp0 = Nav.Char()
            if hrp0 and hum0 then
                hrp0.AssemblyLinearVelocity = Vector3.zero
                local tG = os.clock()
                while not State.Unloaded and not State.FreeFlying and hum0.FloorMaterial == Enum.Material.Air and (os.clock() - tG) < 1.2 do
                    task.wait(0.08)
                end
            end
            task.wait(0.22)

            if Config.AutoHoneyMask and (type(State.CachedStats) ~= "table" or State.OwnedGear["Honey Mask"]) then
                UI.SetStatus("Mask", "Honey Mask")
                Hive.EquipMask("Honey Mask")
                task.wait(0.40)
            end

            Util.Call(Util.Remote("PlayerHiveCommand"), "ToggleHoneyMaking")
            UI.SetStatus("Converting", reason)

            local convT0 = os.clock()
            local lastProgress, lastRetry, zeroSince = convT0, convT0, nil
            local prevP = select(1, Hive.PollenRatio())
            local prevH = (Refs.Honey and Refs.Honey.Value) or 0
            local leftEarlyForBalloon = false

            while (Config.AutoFarm or Config.AutoProgress or Config.AutoQuests or Config.AutoBoost or Config.AutoResFarm) and not State.Unloaded and not State.FreeFlying do
                local now = os.clock()
                local curP = select(1, Hive.PollenRatio())
                local curH = (Refs.Honey and Refs.Honey.Value) or prevH
                local hasBal, balModel = false, nil
                if wantBalloon then
                    hasBal, balModel = Hive.MyBalloonInfo(hivePos)
                    if hasBal then hadBalInConv = true
                    elseif hadBalInConv then clearedBalInConv = true end
                end
                local balTxt = hasBal and Hive.GetBalloonText(balModel) or nil
                local _, _, hrp = Nav.Char()

                if curP < prevP or curH > prevH then
                    lastProgress = now; prevP = curP; prevH = curH
                end

                if not wantBalloon and curP <= 1 then
                    local hiveHasBal = select(1, Hive.MyBalloonInfo(hivePos))
                    if hiveHasBal then
                        Util.Call(Util.Remote("PlayerHiveCommand"), "ToggleHoneyMaking")
                        leftEarlyForBalloon = true
                        break
                    end
                    if not zeroSince then zeroSince = now; UI.SetStatus("Finishing", "Hive")
                    elseif (now - zeroSince) >= 1.2 then break end
                elseif wantBalloon and curP <= 1 and not hasBal then
                    if not zeroSince then zeroSince = now; UI.SetStatus("Finishing", "Hive")
                    elseif (now - zeroSince) >= 2.5 then break end
                else
                    zeroSince = nil
                    if hrp and Util.FlatDist(hrp.Position, hivePos) > 6 then
                        Nav.MoveWait(hivePos, 15, 2.8)
                        Util.Call(Util.Remote("PlayerHiveCommand"), "ToggleHoneyMaking")
                        lastRetry = now
                    elseif (now - lastProgress) > 8 and (now - lastRetry) > 8 and (curP > 1 or (wantBalloon and hasBal)) then
                        lastRetry = now
                        Util.Call(Util.Remote("PlayerHiveCommand"), "ToggleHoneyMaking")
                    end
                    if wantBalloon and hasBal and balTxt then UI.SetStatus("Balloon (" .. balTxt .. ")", reason)
                    else UI.SetStatus((wantBalloon and hasBal) and "Converting Balloon" or "Converting", reason) end
                end

                if (now - convT0) > 1200 or ((now - lastProgress) > 45 and (now - convT0) > 45) then break end
                task.wait(wantBalloon and 0.35 or 0.12)
            end

            if Config.AutoHoneyMask then
                local restoreMask = Config.MainMask
                if type(State.CachedStats) == "table" and not State.OwnedGear[restoreMask] and Prog and Prog.BestOwnedInSlot then
                    local bestM = Prog.BestOwnedInSlot("Mask")
                    if bestM then restoreMask = bestM.Name end
                end
                if restoreMask and restoreMask ~= "" then
                    UI.SetStatus("Mask", restoreMask)
                    Hive.EquipMask(restoreMask)
                    if not leftEarlyForBalloon then task.wait(0.25) end
                end
            end
        else
            if Config.AutoClaimHive and Hive.TryClaimHive(false) then
                local claimedPos = Hive.MySpawn()
                if claimedPos then Nav.MoveWait(claimedPos, 20, 2.5); Nav.Stop() end
            else
                Nav.Stop(); UI.SetStatus("No Hive", "Claim hive"); task.wait(1.5)
            end
        end
        if wantBalloon then
            local nowEnd = os.clock()
            State.LastBalloonConvertAt = nowEnd
            State.BalloonFirstSeen = nil
            State._blessingLowSince = nil
            State._lastBlessingScan = 0
            State._barTrackStartFrac = nil
            State._barTrackLastFrac = nil
            if clearedBalInConv or hadBalInConv then
                State._calibrateBarAfterConvert = nowEnd
            end
        end
        State.IsConverting = false
    end

    local function IsBusyHighPriority()
        return State.FreeFlying or State.DispatchLock or State.IsConverting
            or State.LastBossActive or State.BossLootActive
            or State.LastPuffActive or State.PuffLootActive
            or State.LastFireflyActive or State.FireflyLootActive
            or State.BoostActive or State.RbcActive or State.AntActive or State.MemMatchActive or State.StickBugActive or State.HiveToolRunning
    end

    -- Background Scheduler Thread (strict priority order, NEVER hijacks combat, loot, puffshrooms, fireflies, or active boost)
    task.spawn(function()
        while isRunAlive() do
            pcall(Prog.PollHoney)
            pcall(Webhook.Tick)
            if not State.FreeFlying and not State.DispatchLock then
                -- 1) Claim Hive FIRST if unclaimed (before toys, quests, planters, or progression)
                if Config.AutoClaimHive and not State.IsConverting and not State.LastBossActive and not State.BossLootActive and not Hive.MyModel() then
                    Util.WithDispatchLock(function() Hive.TryClaimHive(false) end)
                end

                -- 2) Tick Boost & Resource Farm timers
                if State.BoostActive or not IsBusyHighPriority() then
                    pcall(Boost.Tick, false)
                end
                if Config.BuffMaintainer and not IsBusyHighPriority() then
                    pcall(BuffKeep.Tick, false)
                end
                if Config.AutoResFarm then
                    pcall(ResFarm.Tick)
                end

                -- 3) Maintenance tasks ONLY run when not busy with high-priority combat/loot/events/boost
                if not IsBusyHighPriority() then
                    pcall(Planters.Step, false)
                    if not IsBusyHighPriority() then pcall(Items.RunQuests) end
                    if not IsBusyHighPriority() then pcall(Items.RunToys, false) end
                    if not IsBusyHighPriority() then pcall(Amulets.Step) end
                    if not IsBusyHighPriority() then pcall(Items.RunStickers, false) end
                    if not IsBusyHighPriority() and not Config.ItemsOnlyFarming then pcall(Items.RunAuto, false, false) end
                    if not IsBusyHighPriority() then pcall(RBC.Tick) end
                    if not IsBusyHighPriority() then pcall(Ant.Tick) end
                    if not IsBusyHighPriority() then pcall(MemMatch.Tick) end
                    if not IsBusyHighPriority() then pcall(Shrine.Tick) end
                    if not IsBusyHighPriority() then pcall(HoneyStorm.Tick) end
                    if not IsBusyHighPriority() then pcall(StickBug.Tick) end
                    if not IsBusyHighPriority() then pcall(Items.ClaimBadges) end
                    if not IsBusyHighPriority() then pcall(Items.RunStickerPrinter) end
                    if not IsBusyHighPriority() then pcall(Items.RunNectarCondenser) end
                    if not IsBusyHighPriority() then pcall(Items.RedeemPromoCodes, false) end
                    if not IsBusyHighPriority() then pcall(HiveTools.Tick) end
                    if not IsBusyHighPriority() then pcall(Extras.TickBeequips) end
                    if not IsBusyHighPriority() then pcall(Prog.RunFSM) end
                end
            end
            task.wait(0.5)
        end
    end)

    -- Fast Main Farm / Combat Loop (30ms tick, unified global priority hierarchy)
    -- Global Priority:
    --   1. Active Loot Sweeps (Boss Loot -> Puff Loot -> Firefly Loot) — never abandon despawning drops!
    --   2. Urgent Balloon Blessing Conversion (Hive Balloon expiring soon) — never lose x50+ blessing to field mobs / snail!
    --   3. High-Priority World Bosses (Vicious > Windy > Mondo > Tunnel > Crab > King > Commando)
    --   4. Full Bag Conversion (after Micro-Converter check)
    --   5. Timed Field Events (Puffshrooms > Mythic Meteors > Fireflies)
    --   6. Low-Priority Combat (Quest Mobs > Field Mobs > Stump Snail)
    --   7. Field Farming (Boost Field > Sprout > Quest Field > Boosted Field > Selected Field)
    task.spawn(function()
        local function stepCombatHit(hrp, bName, hoverPos, rawPos, mobMod)
            State._combatMissSince = nil
            local isPatrol = (rawPos == nil)
            if not isPatrol then
                State.LastBossActive = true; State.LastBossName = bName; State.BossLootCenter = rawPos
                if mobMod then State._combatMobModel = mobMod end
                if Config.AutoDemonMask then
                    local cMask = (State.OwnedGear["Demon Mask"] or type(State.CachedStats) ~= "table") and "Demon Mask"
                        or (State.OwnedGear["Fire Mask"] and "Fire Mask") or nil
                    if cMask then Hive.EnsureMask(cMask) end
                end
                local isBlessingOnly = (bName == "Mondo Chick" and Config.MondoMode == "Blessing Only")
                if (not isBlessingOnly) and Util.FlatDist(hrp.Position, rawPos) <= 45 then Items.RunAuto(true, false) end
            end
            State.CombatStatusText = bName
            State.FaceTarget = nil; Nav.RestoreRotate()
            UI.SetStatus(isPatrol and "Quest Mob" or "Combat", bName)
            local navGoal = hoverPos
            local flyKind = isPatrol and nil or "Fly"
            if not isPatrol and rawPos then
                local isDangerousBoss = (bName == "Tunnel Bear" or bName == "Coconut Crab" or bName == "Mondo Chick" or bName == "Vicious Bee" or bName == "Windy Bee")
                local flatToBoss = Util.FlatDist(hrp.Position, rawPos)
                if (bName == "Mondo Chick" or bName == "Coconut Crab") and flatToBoss < 65 and hrp.Position.Y < (hoverPos.Y - 4) then
                    navGoal = Vector3.new(hrp.Position.X, hoverPos.Y, hrp.Position.Z)
                    flyKind = "FastTween"
                elseif isDangerousBoss and flatToBoss < 55 then
                    flyKind = (bName == "Vicious Bee") and "Fly" or "FastTween"
                end
            end
            Nav.Go(navGoal, flyKind, isPatrol, isPatrol and 5 or 0.6)
        end

        local function triggerMobDeathLoot()
            State._combatMobModel = nil
            State._combatMissSince = nil
            State.CombatKillCount += 1
            State.CombatStatusText = "Defeated " .. tostring(State.LastBossName or "Mob")
            local mustLoot = Config.LootBossTokens
            if State.LastBossName == "Coconut Crab" or State.LastBossName == "Tunnel Bear" then mustLoot = true
            elseif State.LastBossName == "Mondo Chick" then mustLoot = (Config.MondoMode == "Kill + Loot") end
            local nearDanger = State.BossLootCenter and select(1, Combat.FindAnyNear(State.BossLootCenter, 24)) or nil
            if mustLoot and State.BossLootCenter and not nearDanger then
                State.LastBossActive = false
                if Config.AutoDemonMask and (State.CurrentMaskOverride == "Demon Mask" or State.CurrentMaskOverride == "Fire Mask") then Hive.EquipMask((type(State.CachedStats) == "table" and not State.OwnedGear[Config.MainMask] and Prog and Prog.BestOwnedInSlot and Prog.BestOwnedInSlot("Mask") and Prog.BestOwnedInSlot("Mask").Name) or Config.MainMask) end
                State.BossLootActive = true; State.BossLootStart = os.clock(); State.BossLootEmptySince = nil
                return true
            end
            State.LastBossActive = false
            if Config.AutoDemonMask and (State.CurrentMaskOverride == "Demon Mask" or State.CurrentMaskOverride == "Fire Mask") then Hive.EquipMask((type(State.CachedStats) == "table" and not State.OwnedGear[Config.MainMask] and Prog and Prog.BestOwnedInSlot and Prog.BestOwnedInSlot("Mask") and Prog.BestOwnedInSlot("Mask").Name) or Config.MainMask) end
            return false
        end

        local lastMainErrAt = 0
        local function mainLoopTick()
            Util.TickPatternReset()
            if State.FreeFlying or State.DispatchLock then return 0.08 end

            local questsOn = Config.AutoQuests or (Config.AutoProgress and Config.ProgAutoQuests)
            local resMobsOn = Config.AutoResFarm and Config.ResAutoMobs
            local resViciousOn = resMobsOn and ResFarm and ResFarm.WantsVicious and ResFarm.WantsVicious()
            local resFieldMobsOn = resMobsOn and ResFarm and ResFarm.GetWantedMobs and (ResFarm.GetWantedMobs() ~= nil)
            local anyBossCombat = Config.AutoMondo or Config.AutoTunnelBear or Config.AutoCocoCrab or Config.AutoKingBeetle
                or Config.AutoCommando or Config.AutoVicious or Config.AutoWindy or Config.AutoAphid or Config.AutoSnowbear or Config.AutoRoboParty or resViciousOn
            local anyLowCombat = Config.AutoStumpSnail or Config.AutoFieldMobs or (questsOn and Config.QuestDefeatMobs) or resFieldMobsOn
            local anyCombat = anyBossCombat or anyLowCombat
            local farmActive = Config.AutoFarm or Config.AutoProgress or Config.AutoQuests or Config.AutoBoost or Config.AutoResFarm or (Config.AutoHoneyStorm and State.HoneyStormActive)

            local _, hum, hrp = Nav.Char()
            if not hrp or not hum then
                if farmActive or anyCombat then Nav.Stop(); UI.SetStatus("Waiting", "Character") end
                return 0.25
            end

            -- Check if locked mob just died BEFORE anything else so drops are looted immediately
            if State.LastBossActive and State._combatMobModel then
                if (not State._combatMobModel.Parent) or (Combat.MobRoot(State._combatMobModel) == nil) then
                    triggerMobDeathLoot()
                end
            end

            -- Check if locked puffshroom just popped BEFORE converting or switching targets
            if State._curPuffObj and not State._curPuffObj.Parent then
                State._curPuffObj = nil
                State._lastPuffBlessScan = 0
                if State.LastPuffActive and State.LastPuffPos then
                    State.LastPuffActive = false
                    State.PuffLootActive = true
                    State.PuffLootStart = os.clock()
                    State.PuffLootEmptySince = nil
                end
            end

            -- ====================================================
            -- PRIORITY 0: Active Timed Challenges (RBC / Ant Challenge)
            if Config.AutoRbc and RBC and RBC.StepActive(hrp, hum) then return 0.04 end
            if Config.AutoAnt and Ant and Ant.StepActive(hrp, hum) then return 0.04 end
            if Config.AutoStickBug and StickBug and StickBug.StepActive(hrp, hum) then return 0.04 end

            -- PRIORITY 1: Active Loot Sweeps (Boss -> Puff -> Firefly)
            -- ====================================================
            if State.BossLootActive and State.BossLootCenter then
                local now = os.clock()
                local lootRad = (State.LastBossName == "Coconut Crab" or State.LastBossName == "Mondo Chick" or State.LastBossName == "Tunnel Bear") and 85 or 65
                if (now - State.BossLootStart) >= 28 then
                    State.BossLootActive = false; State.BossLootCenter = nil; State.BossLootEmptySince = nil; State._curTokenObj = nil
                    Nav.Stop()
                else
                    local emptyEl = State.BossLootEmptySince and (now - State.BossLootEmptySince) or 0
                    local foundTok = select(1, Farm.FlyCollectLoot(State.BossLootCenter, lootRad, hrp, "Loot Fly", tostring(State.LastBossName or "Drops"), emptyEl))
                    if foundTok then
                        State.BossLootEmptySince = nil
                        return 0.03
                    else
                        if not State.BossLootEmptySince then State.BossLootEmptySince = now end
                        if (now - State.BossLootEmptySince) >= 3.2 then
                            State.BossLootActive = false; State.BossLootCenter = nil; State.BossLootEmptySince = nil; State._curTokenObj = nil
                            Nav.Stop()
                        else
                            return 0.03
                        end
                    end
                end
            end

            if farmActive and State.PuffLootActive and State.LastPuffPos then
                local now = os.clock()
                local emptyEl = State.PuffLootEmptySince and (now - State.PuffLootEmptySince) or 0
                if (now - State.PuffLootStart) < 12 then
                    local foundTok = select(1, Farm.FlyCollectLoot(State.LastPuffPos, 65, hrp, "Puff Loot", "Drops", emptyEl))
                    if foundTok then
                        State.PuffLootEmptySince = nil
                        return 0.03
                    else
                        if not State.PuffLootEmptySince then State.PuffLootEmptySince = now end
                        if (now - State.PuffLootEmptySince) >= 2.4 then
                            State.PuffLootActive = false; State.LastPuffPos = nil; State.PuffLootEmptySince = nil
                            Nav.Stop()
                        else
                            return 0.03
                        end
                    end
                else
                    State.PuffLootActive = false; State.LastPuffPos = nil; State.PuffLootEmptySince = nil
                    Nav.Stop()
                end
            end

            if farmActive and State.FireflyLootActive and State.LastFireflyPos then
                if Farm.StepFireflies(hrp, hum) then
                    return 0.03
                end
            end

            local puff, pLvl = nil, nil
            if farmActive and Config.FarmPuffshrooms then
                puff, pLvl = Farm.FindPuffshroom(hrp.Position)
            end
            local eventActive = farmActive and (
                (Farm.FirefliesWanted() and Farm.HasFireflies())
                or (Config.FarmMythicMeteors and Farm.FindMeteorTarget() ~= nil)
                or (puff ~= nil)
            )

            if not (farmActive or anyCombat or eventActive) then
                if State.LastBossActive then
                    State.LastBossActive = false; State._combatMobModel = nil; State._combatMissSince = nil
                    if Config.AutoDemonMask and (State.CurrentMaskOverride == "Demon Mask" or State.CurrentMaskOverride == "Fire Mask") then Hive.EquipMask((type(State.CachedStats) == "table" and not State.OwnedGear[Config.MainMask] and Prog and Prog.BestOwnedInSlot and Prog.BestOwnedInSlot("Mask") and Prog.BestOwnedInSlot("Mask").Name) or Config.MainMask) end
                end
                if State.NavActive then Nav.Stop() end
                return 0.12
            end

            -- ====================================================
            -- PRIORITY 2: Urgent Balloon Blessing Conversion
            -- (Never lose x50+ Balloon Blessing to Stump Snail, Field Mobs, or Events!)
            -- ====================================================
            local activeWorldBoss = State.LastBossActive and Combat.IsBossTier(State.LastBossName)
            local needBal = farmActive and (not activeWorldBoss) and Hive.ShouldConvertBalloon()
            if needBal then
                if State.LastBossActive then
                    State.LastBossActive = false; State._combatMobModel = nil; State._combatMissSince = nil
                    if Config.AutoDemonMask and (State.CurrentMaskOverride == "Demon Mask" or State.CurrentMaskOverride == "Fire Mask") then Hive.EquipMask((type(State.CachedStats) == "table" and not State.OwnedGear[Config.MainMask] and Prog and Prog.BestOwnedInSlot and Prog.BestOwnedInSlot("Mask") and Prog.BestOwnedInSlot("Mask").Name) or Config.MainMask) end
                end
                State.BagFullSince = nil
                local okC, errC = pcall(RunConversion, "Balloon Blessing", true)
                if not okC then State.IsConverting = false; warn("[AERO/Convert] " .. tostring(errC)) end
                return 0.03
            end

            -- ====================================================
            -- PRIORITY 3: High-Priority World Bosses
            -- (Vicious > Windy > Mondo > Tunnel > Crab > King > Commando)
            -- ====================================================
            if anyBossCombat and not State.IsConverting then
                local bName, hoverPos, rawPos, mobMod = Combat.GetTarget(hrp.Position, "Boss")
                if bName and hoverPos then
                    stepCombatHit(hrp, bName, hoverPos, rawPos, mobMod)
                    return 0.03
                elseif State.LastBossActive and Combat.IsBossTier(State.LastBossName) then
                    local now = os.clock()
                    if not State._combatMissSince then
                        State._combatMissSince = now; return 0.05
                    elseif (now - State._combatMissSince) < 0.55 then
                        return 0.05
                    end
                    triggerMobDeathLoot()
                    return 0.03
                end
            end

            -- ====================================================
            -- PRIORITY 4: Micro-Converter + Full Bag Conversion
            -- ====================================================
            local _, cap, pct = Hive.PollenRatio()
            local useBoostMicro = State.BoostActive and Config.BoostUseMicro and cap > 0 and pct >= (Config.BoostMicroAt or 95)
            local useNormalMicro = farmActive and Config.ItemMicroConverter and cap > 0 and pct >= Config.MicroConvertAt
            if useBoostMicro or useNormalMicro then
                if Items.Use("Micro-Converter", useBoostMicro and 3.5 or 6, true) then
                    task.wait(0.25)
                    _, cap, pct = Hive.PollenRatio()
                end
            end

            local bagIsFull = farmActive and Config.AutoConvert and cap > 0 and pct >= Config.ConvertPercent
            local needBag = false
            if bagIsFull then
                local nowBag = os.clock()
                if not State.BagFullSince then
                    State.BagFullSince = nowBag
                elseif (nowBag - State.BagFullSince) >= 5.0 then
                    local _, cap2, pct2 = Hive.PollenRatio()
                    if cap2 > 0 and pct2 >= Config.ConvertPercent then
                        needBag = true
                    end
                    State.BagFullSince = nil
                end
            else
                State.BagFullSince = nil
            end

            if needBag then
                if State.LastBossActive then
                    State.LastBossActive = false; State._combatMobModel = nil; State._combatMissSince = nil
                    if Config.AutoDemonMask and (State.CurrentMaskOverride == "Demon Mask" or State.CurrentMaskOverride == "Fire Mask") then Hive.EquipMask((type(State.CachedStats) == "table" and not State.OwnedGear[Config.MainMask] and Prog and Prog.BestOwnedInSlot and Prog.BestOwnedInSlot("Mask") and Prog.BestOwnedInSlot("Mask").Name) or Config.MainMask) end
                end
                local okC, errC = pcall(RunConversion, "Full Bag", false)
                if not okC then State.IsConverting = false; warn("[AERO/Convert] " .. tostring(errC)) end
                return 0.03
            end

            -- ====================================================
            -- PRIORITY 5: Timed Field Events (Puffshrooms > Meteors > Fireflies)
            -- ====================================================
            if farmActive then
                if puff and puff.Parent then
                    if Config.AutoDemonMask and (State.CurrentMaskOverride == "Demon Mask" or State.CurrentMaskOverride == "Fire Mask") then Hive.EquipMask((type(State.CachedStats) == "table" and not State.OwnedGear[Config.MainMask] and Prog and Prog.BestOwnedInSlot and Prog.BestOwnedInSlot("Mask") and Prog.BestOwnedInSlot("Mask").Name) or Config.MainMask) end
                    State._curPuffObj = puff
                    State.LastPuffActive = true
                    State.LastPuffPos = puff.Position
                    local pf = Farm.FieldAtPos(puff.Position)
                    local pField = pf and Farm.FieldPart(pf) or nil
                    UI.SetStatus("Puffshroom", "Lv." .. tostring(pLvl) .. (pf and (" · " .. pf) or ""))

                    local pGy = pField and Farm.FieldGroundY(pField) or (puff.Position.Y + 2.5)
                    local near = Util.FlatDist(hrp.Position, puff.Position) <= 28 and math.abs(hrp.Position.Y - pGy) <= 12
                    if near and pField then
                        if State.NavIsTravel or State.NavMode == "Fly" then
                            if State.NavMode == "Fly" then Nav.Stop() else Nav.ClearWalkState(); State.NavIsTravel = false end
                        end
                        if Farm.EnsureSprinkler(pField, hrp, puff.Position) then
                            UI.SetStatus("Puff Sprinkler", pf)
                        else
                            local pTok = Farm.FindAnyTokenAround(puff.Position, 26, hrp.Position)
                            if pTok and pTok.Parent and not Farm.TrackTokenStuck(pTok, hrp.Position) then
                                if Util.FlatDist(hrp.Position, pTok.Position) <= 8.5 and math.abs(hrp.Position.Y - pTok.Position.Y) <= 8 and firetouchinterest then
                                    pcall(firetouchinterest, hrp, pTok, 0); pcall(firetouchinterest, hrp, pTok, 1)
                                end
                                Nav.Go(Farm.PassThroughPos(hrp.Position, pTok.Position, pField, 2.5), "Walk", false, 0.5)
                            else
                                local o = Vector3.new(math.cos(os.clock() * 2.8) * 5.0, 0, math.sin(os.clock() * 2.8) * 5.0)
                                Nav.Go(Farm.Clamp(Vector3.new(puff.Position.X + o.X, hrp.Position.Y, puff.Position.Z + o.Z), pField, 2, hrp.Position.Y), "Walk", false, 0.8)
                            end
                        end
                    else
                        Nav.Go(Vector3.new(puff.Position.X, pGy, puff.Position.Z), nil, true, 4)
                    end
                    return 0.03
                elseif State.LastPuffActive and State.LastPuffPos then
                    local popped = (not State._curPuffObj) or (not State._curPuffObj.Parent)
                    State._curPuffObj = nil
                    State._lastPuffBlessScan = 0
                    State.LastPuffActive = false
                    if popped then
                        State.PuffLootActive = true
                        State.PuffLootStart = os.clock()
                        State.PuffLootEmptySince = nil
                    else
                        State.LastPuffPos = nil
                    end
                    return 0.03
                end

                local met = Farm.FindMeteorTarget()
                if met and met.Parent then
                    if Config.AutoDemonMask and (State.CurrentMaskOverride == "Demon Mask" or State.CurrentMaskOverride == "Fire Mask") then Hive.EquipMask((type(State.CachedStats) == "table" and not State.OwnedGear[Config.MainMask] and Prog and Prog.BestOwnedInSlot and Prog.BestOwnedInSlot("Mask") and Prog.BestOwnedInSlot("Mask").Name) or Config.MainMask) end
                    UI.SetStatus("Meteor", "Shower")
                    Nav.Go(met.Position + Vector3.new(0, 3, 0), nil, true, 4)
                    return 0.03
                end

                if Farm.StepFireflies(hrp, hum) then
                    if Config.AutoDemonMask and (State.CurrentMaskOverride == "Demon Mask" or State.CurrentMaskOverride == "Fire Mask") then Hive.EquipMask((type(State.CachedStats) == "table" and not State.OwnedGear[Config.MainMask] and Prog and Prog.BestOwnedInSlot and Prog.BestOwnedInSlot("Mask") and Prog.BestOwnedInSlot("Mask").Name) or Config.MainMask) end
                    return 0.03
                end
            end

            -- ====================================================
            -- PRIORITY 6: Low-Priority Combat (Quest Mobs > Field Mobs > Stump Snail)
            -- ====================================================
            if anyLowCombat and not State.IsConverting and not State.BoostActive then
                local bName, hoverPos, rawPos, mobMod = Combat.GetTarget(hrp.Position, "Low")
                if bName and hoverPos then
                    stepCombatHit(hrp, bName, hoverPos, rawPos, mobMod)
                    return 0.03
                elseif State.LastBossActive and not Combat.IsBossTier(State.LastBossName) then
                    local now = os.clock()
                    if not State._combatMissSince then
                        State._combatMissSince = now; return 0.05
                    elseif (now - State._combatMissSince) < 0.55 then
                        return 0.05
                    end
                    triggerMobDeathLoot()
                    return 0.03
                end
            elseif State.LastBossActive and not anyCombat then
                State.LastBossActive = false; State._combatMobModel = nil; State._combatMissSince = nil
            end

            if Config.AutoDemonMask and State.CurrentMaskOverride == "Demon Mask" and not State.IsConverting then Hive.EquipMask(Config.MainMask) end
            State.CombatStatusText = "Idle (Farming)"

            -- ====================================================
            -- PRIORITY 7: Field Farming (Boost > Sprout > Quest > Boosted > Selected)
            -- ====================================================
            if farmActive then
                local okF, errF = pcall(DoFieldStep, Farm.ResolveTargetField(), hrp, hum)
                if not okF then warn("[AERO/Farm] " .. tostring(errF)) end
                if State.BagFullSince then
                    local remS = math.max(1, math.ceil(5.0 - (os.clock() - State.BagFullSince)))
                    UI.SetStatus("Full Check (" .. tostring(remS) .. "s)", State.LastTarget)
                end
            else
                Nav.Stop()
            end
            return 0.06
        end

        while isRunAlive() do
            local okTick, waitSec = pcall(mainLoopTick)
            if not okTick then
                local nowE = os.clock()
                if (nowE - lastMainErrAt) >= 3 then lastMainErrAt = nowE; warn("[AERO/MainLoop] " .. tostring(waitSec)) end
                task.wait(0.10)
            else
                task.wait(tonumber(waitSec) or 0.03)
            end
        end
    end)

    Cleanup = function()
        if State.Unloaded then return end
        State.Unloaded = true
        if ScreenGui then pcall(function() ScreenGui:Destroy() end) end
        for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
        table.clear(Conns); table.clear(UISync); table.clear(OpenDropdowns); table.clear(VisRules); table.clear(Labels)
        pcall(StopAll, true)
        pcall(saveConfigRaw)
        pcall(function() if Webhook and Webhook.SaveDaily then Webhook.SaveDaily() end end)
        pcall(function() if Items and Items.SaveToyCooldowns then Items.SaveToyCooldowns() end end)
        Opt._gen.potato = (Opt._gen.potato or 0) + 1
        Opt._gen.hideParticles = (Opt._gen.hideParticles or 0) + 1
        if Config.HideBees then pcall(Opt.HideBees, false, true) end
        if Config.HideBalloons then pcall(Opt.HideBalloons, false, true) end
        if Config.HideTokens then pcall(Opt.HideTokens, false, true) end
        if Config.HidePlayers then pcall(Opt.HidePlayers, false, true) end
        if Config.HideDecorations then pcall(Opt.HideDecorations, false, true) end
        if Config.Disable3DRender then pcall(Opt.Set3D, true) end
        if State.SavedLighting then
            pcall(function()
                S.Lighting.GlobalShadows = State.SavedLighting.GlobalShadows
                S.Lighting.FogEnd = State.SavedLighting.FogEnd
                S.Lighting.Brightness = State.SavedLighting.Brightness
                for fxObj, wasOn in pairs(State.SavedLighting.Effects) do
                    if fxObj and fxObj.Parent then fxObj.Enabled = wasOn end
                end
            end)
            State.SavedLighting = nil
        end
        if Config.FPSCapEnabled then Config.FPSCapEnabled = false; pcall(Opt.ApplyFPS) end
        local _, humC, hrpC = Nav.Char()
        if hrpC then
            for _, fn in ipairs({ "AERO_FaceAlign", "AERO_FaceAtt", "AERO_FlyBV", "AERO_FlyAP", "AERO_FlyAO" }) do
                local inst = hrpC:FindFirstChild(fn)
                if inst then pcall(function() inst:Destroy() end) end
            end
        end
        if humC then
            pcall(function() humC.PlatformStand = false end)
            if Config.WalkSpeedEnabled then pcall(function() humC.WalkSpeed = 28 end) end
            if Config.JumpPowerEnabled then pcall(function() if humC.UseJumpPower then humC.JumpPower = 50 else humC.JumpHeight = 7.2 end end) end
        end
        if getgenv then
            if getgenv().AERO_BSS_Cleanup == Cleanup then getgenv().AERO_BSS_Cleanup = nil end
            if getgenv().AERO_ActiveCleanup == Cleanup then getgenv().AERO_ActiveCleanup = nil end
        end
        if _G.AERO_BSS_Cleanup == Cleanup then _G.AERO_BSS_Cleanup = nil end
        if _G.AERO_ActiveCleanup == Cleanup then _G.AERO_ActiveCleanup = nil end
        if type(shared) == "table" then
            if shared.AERO_BSS_Cleanup == Cleanup then shared.AERO_BSS_Cleanup = nil end
            if shared.AERO_ActiveCleanup == Cleanup then shared.AERO_ActiveCleanup = nil end
        end
    end

    if getgenv then getgenv().AERO_BSS_Cleanup = Cleanup; getgenv().AERO_ActiveCleanup = Cleanup end
    _G.AERO_BSS_Cleanup = Cleanup; _G.AERO_ActiveCleanup = Cleanup
    if type(shared) == "table" then shared.AERO_BSS_Cleanup = Cleanup; shared.AERO_ActiveCleanup = Cleanup end
end

RunRetro = function()
    local S = {
        Players = game:GetService("Players"),
        Run = game:GetService("RunService"),
        UIS = game:GetService("UserInputService"),
        RS = game:GetService("ReplicatedStorage"),
        Http = game:GetService("HttpService"),
        Lighting = game:GetService("Lighting"),
        CoreGui = game:GetService("CoreGui"),
        VUser = game:GetService("VirtualUser"),
        Teleport = game:GetService("TeleportService"),
        Gui = game:GetService("GuiService"),
        Stats = game:GetService("Stats"),
        VIM = (function() local ok, s = pcall(function() return game:GetService("VirtualInputManager") end); return ok and s or nil end)(),
    }

    local LP = S.Players.LocalPlayer
    while not LP do task.wait(0.1); LP = S.Players.LocalPlayer end
    local CFG_FILE = "AERO_Retro_Config.json"
    local FlyBtns, Nav, UI, ScreenGui, Watermark, StopAll, Cleanup
    local State
    local function isRunAlive()
        if State and State.Unloaded then return false end
        if GetActiveRunId() ~= SCRIPT_RUN_ID then
            if Cleanup then pcall(Cleanup) elseif State then State.Unloaded = true end
            return false
        end
        return true
    end

    local MainFieldSet = {
        ["Sunflower Field"] = true, ["Dandelion Field"] = true, ["Mushroom Field"] = true,
        ["Blue Flower Field"] = true, ["Clover Field"] = true, ["Strawberry Field"] = true,
        ["Spider Field"] = true, ["Bamboo Field"] = true, ["Pineapple Patch"] = true,
        ["Stump Field"] = true, ["Cactus Field"] = true, ["Pumpkin Patch"] = true,
        ["Pine Tree Forest"] = true, ["Rose Field"] = true, ["Mountain Top Field"] = true,
        ["Pepper Patch"] = true, ["Coconut Field"] = true,
        ["Ant Field"] = true, ["Hub Field"] = true,
    }

    local Patterns = { "e_lol", "CornersXSnake", "Squares", "Lines", "Circle", "Snake", "Cross", "Random" }
    local PatternWaypoints = {
        e_lol = { {0,0}, {0,-7}, {7,-7}, {7,0}, {0,0}, {-7,0}, {-7,7}, {0,7}, {7,7}, {7,-7}, {-7,-7}, {-7,0} },
        CornersXSnake = { {-9,-9}, {9,-9}, {9,-4}, {-9,-4}, {-9,0}, {9,0}, {9,4}, {-9,4}, {-9,9}, {9,9}, {0,0} },
        Squares = { {-4,-4}, {4,-4}, {4,4}, {-4,4}, {-8,-8}, {8,-8}, {8,8}, {-8,8} },
        Lines = { {-9,-6}, {9,-6}, {9,0}, {-9,0}, {-9,6}, {9,6} },
        Snake = { {-8,-8}, {8,-8}, {8,0}, {-8,0}, {-8,8}, {8,8} },
        Cross = { {0,-8}, {0,8}, {-8,0}, {8,0} },
    }

    local DefaultConfig = {
        ShowStatusOverlay = true, UIScale = 100,
        RetroAutoFarm = false, RetroField = "", FieldFarmMode = "Tokens",
        TokenPriority = "Ability & Rare", FarmPattern = "e_lol", PatternRadius = 20,
        AutoDig = true, AutoSprinkler = false, AvoidMobs = true, IgnoreHoneyTokens = false,
        FarmBubbles = true, FarmFlames = true, FarmFuzzyBombs = true,
        RetroAutoMobs = false, MobSearchRadius = 200, MobHoverHeight = 16, LootMobDrops = true,
        AutoDemonMask = false, MainMask = "Diamond Mask", ItemStingerCombat = false,
        ItemMicroConverter = false, MicroConvertAt = 92,
        AutoConvert = false, ConvertPercent = 95,
        FlySpeed = 80, WalkSpeedEnabled = false, WalkSpeed = 36, AntiGlide = true,
        JumpPowerEnabled = false, JumpPower = 70, AutoJump = true, TokenRadius = 65,
        MenuKey = "RightShift", FreeFlyKey = "N",
        AutoReconnect = false, ReconnectMode = "VIP Link", ReconnectVipLink = "", ReconnectDelay = 5,
        HideBees = false, HideBalloons = false, HideTokens = false, HidePlayers = false,
        HideDecorations = false, HideParticles = false, Disable3DRender = false, FPSCapEnabled = false, FPSCap = 30, AntiAFK = true,
    }

    local function mergeConfig(base, override)
        local out = {}
        for k, v in pairs(base) do out[k] = v end
        if type(override) ~= "table" then return out end
        for k, v in pairs(override) do
            if base[k] ~= nil and type(base[k]) == type(v) then out[k] = v end
        end
        return out
    end

    local function loadConfigRaw()
        local rf, isf = (getgenv and getgenv().readfile) or readfile, (getgenv and getgenv().isfile) or isfile
        if type(rf) ~= "function" then return {} end
        if type(isf) == "function" and not isf(CFG_FILE) then return {} end
        local ok, raw = pcall(rf, CFG_FILE)
        if not ok or type(raw) ~= "string" then return {} end
        local dok, dec = pcall(function() return S.Http:JSONDecode(raw) end)
        return (dok and type(dec) == "table") and dec or {}
    end

    local Config = mergeConfig(DefaultConfig, loadConfigRaw())
    if Config.ReconnectMode == "Personal VIP (Rejoin)" then Config.ReconnectMode = "Personal VIP" end

    local savePending = false
    State = {
        Unloaded = false, MenuOpen = true, Minimized = false, ActiveTab = "Home",
        IsConverting = false, BagFullSince = nil, FreeFlying = false, ListeningKey = nil,
        LastStatus = "Idle", LastTarget = "None",
        SessionStart = os.clock(), StartHoney = 0, FPS = 60, FlyVert = 0,
        CurrentMaskOverride = nil, SprinklerField = nil, SprinklerPlaced = false,
        NavTarget = nil, NavMode = "Walk", NavFastTween = false, NavActive = false, NavArrivalTol = 1.2,
        NoclipApplied = false, FlyPhysicsApplied = false, _charCached = nil, _charParts = {},
        PatternStepIdx = 0, FieldWaypoint = nil, FieldWaypointTime = 0,
        LastMoveToPos = nil, LastMoveToTime = 0, LastJumpTime = 0, LastPosCheck = nil, LastPosCheckTime = 0, StuckCount = 0,
        LastMobActive = false, LastMobName = nil, MobLootCenter = nil, MobLootActive = false, MobLootStart = 0, MobLootEmptySince = nil, _combatMobModel = nil, _combatMissSince = nil, _tokenSkip = setmetatable({}, { __mode = "k" }), _curTokenObj = nil, _curTokenSince = 0, _curTokenNearSince = nil,
        MobKillCount = 0, LastItemUse = {}, SavedLighting = nil,
        _digChar = nil, _digTool = nil, _digClickEv = nil,
        Reconnecting = false,
    }

    local function saveConfigRaw()
        local wf = (getgenv and getgenv().writefile) or writefile
        if type(wf) ~= "function" then return false, "No writefile" end
        local ok, enc = pcall(function() return S.Http:JSONEncode(Config) end)
        if not ok then return false, "Encode error" end
        local wok, err = pcall(wf, CFG_FILE, enc)
        return wok, wok and "Saved" or tostring(err)
    end
    local function scheduleSave()
        if savePending or State.Unloaded then return end
        savePending = true
        task.delay(2, function() savePending = false; if not State.Unloaded then saveConfigRaw() end end)
    end

    local Conns, UISync, Labels, OpenDropdowns = {}, {}, {}, {}
    local SavedVis = setmetatable({}, { __mode = "k" })

    local Util = {}
    function Util.Track(c) if c then table.insert(Conns, c) end; return c end
    function Util.SyncUI() for _, f in ipairs(UISync) do pcall(f) end; if UI and UI.RefreshVisibility then pcall(UI.RefreshVisibility) end; scheduleSave() end
    function Util.FlatDist(a, b) local dx, dz = a.X - b.X, a.Z - b.Z; return math.sqrt(dx * dx + dz * dz) end
    function Util.SafeFlatUnit(v) local f = Vector3.new(v.X, 0, v.Z); local m = f.Magnitude; return (m > 1e-4) and (f / m) or Vector3.zero end
    function Util.IsFiniteVec(v) return v ~= nil and v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6 end
    function Util.SafeDate(fmt) local ok, res = pcall(os.date, fmt or "%H:%M:%S"); return ok and tostring(res) or "00:00:00" end
    function Util.SafeSpawn(fn, tag)
        return task.spawn(function()
            local ok, err = pcall(fn)
            if not ok and not State.Unloaded then warn("[AERO-Retro/" .. (tag or "thread") .. "] " .. tostring(err)) end
        end)
    end
    function Util.GetRemote(name)
        local folder = S.RS:FindFirstChild("Events")
        if not folder then return nil end
        local r = folder:FindFirstChild(name)
        return (r and (r:IsA("RemoteEvent") or r:IsA("RemoteFunction"))) and r or nil
    end
    function Util.Call(remote, ...)
        if not remote then return false, nil end
        local args = { ... }
        if remote:IsA("RemoteEvent") then return pcall(function() remote:FireServer(table.unpack(args)) end), nil
        elseif remote:IsA("RemoteFunction") then return pcall(function() return remote:InvokeServer(table.unpack(args)) end) end
        return false, nil
    end
    function Util.FmtNum(n)
        n = tonumber(n) or 0
        if n ~= n then return "0" end
        local sign = n < 0 and "-" or ""; local a = math.abs(n)
        if a >= 1e12 then return sign .. string.format("%.2fT", a / 1e12) end
        if a >= 1e9 then return sign .. string.format("%.2fB", a / 1e9) end
        if a >= 1e6 then return sign .. string.format("%.2fM", a / 1e6) end
        if a >= 1e3 then return sign .. string.format("%.1fK", a / 1e3) end
        return sign .. tostring(math.floor(a))
    end
    function Util.FmtTime(sec)
        sec = math.max(tonumber(sec) or 0, 0)
        if sec ~= sec then sec = 0 end
        return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor((sec % 3600) / 60), math.floor(sec % 60))
    end

    local Refs = { Pollen = nil, Capacity = nil, Honey = nil }
    function Util.Folder(key)
        local cur = Refs[key]
        if cur and cur.Parent then return cur end
        cur = workspace:FindFirstChild(key)
        Refs[key] = cur
        return cur
    end
    function Util.Remote(name)
        local cur = Refs["R_" .. name]
        if cur and cur.Parent then return cur end
        cur = Util.GetRemote(name)
        Refs["R_" .. name] = cur
        return cur
    end

    local function ensureCoreStats()
        if Refs.Pollen and Refs.Pollen.Parent and Refs.Capacity and Refs.Capacity.Parent and Refs.Honey and Refs.Honey.Parent then return true end
        local st = LP:FindFirstChild("CoreStats")
        if not st then return false end
        if not (Refs.Pollen and Refs.Pollen.Parent) then local p = st:FindFirstChild("Pollen"); if p and (p:IsA("NumberValue") or p:IsA("IntValue")) then Refs.Pollen = p end end
        if not (Refs.Capacity and Refs.Capacity.Parent) then local c = st:FindFirstChild("Capacity"); if c and (c:IsA("NumberValue") or c:IsA("IntValue")) then Refs.Capacity = c end end
        if not (Refs.Honey and Refs.Honey.Parent) then local h = st:FindFirstChild("Honey"); if h and (h:IsA("NumberValue") or h:IsA("IntValue")) then Refs.Honey = h; if State.StartHoney == 0 then State.StartHoney = h.Value end end end
        return Refs.Pollen ~= nil and Refs.Capacity ~= nil
    end
    ensureCoreStats()

    local RetroFields = {}
    local function RefreshRetroFields()
        local fz = Util.Folder("FlowerZones")
        local list = {}
        if fz then
            for _, ch in ipairs(fz:GetChildren()) do
                if ch:IsA("BasePart") and not MainFieldSet[ch.Name] then
                    table.insert(list, ch.Name)
                end
            end
            table.sort(list)
        end
        if #list == 0 and fz then
            -- Fallback: if inside Retro place where FlowerZones has custom names, include all BaseParts
            for _, ch in ipairs(fz:GetChildren()) do
                if ch:IsA("BasePart") and ch.Name ~= "Ant Field" and ch.Name ~= "Hub Field" then
                    table.insert(list, ch.Name)
                end
            end
            table.sort(list)
        end
        if #list == 0 then list = { "No Retro Fields" } end
        RetroFields = list
        if not table.find(RetroFields, Config.RetroField) then Config.RetroField = RetroFields[1] end
        return list
    end
    RefreshRetroFields()

    -- Optimization
    local Opt = { _gen = {} }
    function Opt.SetHidden(obj, hidden)
        if not obj or not obj.Parent then return end
        if obj:IsA("BasePart") then
            if obj:IsA("Terrain") then return end
            obj.LocalTransparencyModifier = hidden and 1 or 0
        elseif obj:IsA("Decal") or obj:IsA("Texture") then
            if hidden then if SavedVis[obj] == nil then SavedVis[obj] = obj.Transparency end; obj.Transparency = 1
            elseif SavedVis[obj] ~= nil then obj.Transparency = SavedVis[obj]; SavedVis[obj] = nil end
        elseif obj:IsA("BillboardGui") or obj:IsA("SurfaceGui") or obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
            if hidden then if SavedVis[obj] == nil then SavedVis[obj] = obj.Enabled end; obj.Enabled = false
            elseif SavedVis[obj] ~= nil then obj.Enabled = SavedVis[obj]; SavedVis[obj] = nil end
        end
    end
    function Opt.HideTree(root, hidden, tag, gen, sync)
        if not root or not root.Parent then return end
        Opt.SetHidden(root, hidden)
        local d = root:GetDescendants()
        for i = 1, #d do
            if tag and gen and Opt._gen[tag] ~= gen then return end
            local it = d[i]; if it and it.Parent then Opt.SetHidden(it, hidden) end
            if not sync and i % 300 == 0 then task.wait() end
        end
    end
    local function runOptTask(tag, fn, sync)
        local g = (Opt._gen[tag] or 0) + 1; Opt._gen[tag] = g
        if sync then pcall(fn, g, true) else Util.SafeSpawn(function() fn(g, false) end, tag) end
    end
    function Opt.HideBees(h, sync) runOptTask("bees", function(g, s) for _, k in ipairs({ "Bees", "NPCBees" }) do local f = Util.Folder(k); if f then Opt.HideTree(f, h, "bees", g, s) end end end, sync) end
    function Opt.HideBalloons(h, sync) runOptTask("bal", function(g, s) local f = Util.Folder("Balloons"); if f then Opt.HideTree(f, h, "bal", g, s) end end, sync) end
    function Opt.HideTokens(h, sync) runOptTask("tok", function(g, s) local f = Util.Folder("Collectibles"); if f then Opt.HideTree(f, h, "tok", g, s) end end, sync) end
    function Opt.HidePlayers(h, sync)
        runOptTask("plr", function(g, s)
            for _, p in ipairs(S.Players:GetPlayers()) do
                if Opt._gen.plr ~= g then return end
                if p ~= LP and p.Character then Opt.HideTree(p.Character, h, "plr", g, s) end
            end
        end, sync)
    end
    function Opt.HideParticles(h, sync)
        runOptTask("pt", function(g, s)
            local d = workspace:GetDescendants()
            for i = 1, #d do
                if Opt._gen.pt ~= g then return end
                local o = d[i]
                if o and o.Parent and (o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Fire") or o:IsA("Smoke") or o:IsA("Sparkles")) then Opt.SetHidden(o, h) end
                if not s and i % 350 == 0 then task.wait() end
            end
        end, sync)
    end
    function Opt.HideDecorations(h, sync)
        runOptTask("dec", function(g, s)
            for _, n in ipairs({ "FieldDecos", "Decorations", "HiveDeco", "Leaderboards" }) do
                local f = workspace:FindFirstChild(n); if f then Opt.HideTree(f, h, "dec", g, s) end
            end
        end, sync)
    end
    function Opt.Set3D(on) pcall(function() S.Run:Set3dRenderingEnabled(on) end) end
    function Opt.ApplyFPS()
        local fn = (getgenv and getgenv().setfpscap) or setfpscap
        if type(fn) == "function" then pcall(fn, Config.FPSCapEnabled and math.clamp(tonumber(Config.FPSCap) or 30, 10, 240) or 0) end
    end
    function Opt.PotatoMode()
        runOptTask("potato", function(g)
            pcall(function()
                if not State.SavedLighting then
                    local fx = {}
                    for _, v in ipairs(S.Lighting:GetChildren()) do if v:IsA("PostEffect") or v:IsA("Atmosphere") or v:IsA("Sky") then fx[v] = v.Enabled end end
                    State.SavedLighting = { GlobalShadows = S.Lighting.GlobalShadows, FogEnd = S.Lighting.FogEnd, Brightness = S.Lighting.Brightness, Effects = fx }
                end
                S.Lighting.GlobalShadows = false; S.Lighting.FogEnd = 9e9; S.Lighting.Brightness = 1
                for _, v in ipairs(S.Lighting:GetChildren()) do if v:IsA("PostEffect") or v:IsA("Atmosphere") or v:IsA("Sky") then v.Enabled = false end end
            end)
            local d = workspace:GetDescendants()
            for i = 1, #d do
                if State.Unloaded or Opt._gen.potato ~= g then return end
                local o = d[i]
                if o and o.Parent then
                    if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") then o.Enabled = false
                    elseif o:IsA("BasePart") and not o:IsA("Terrain") then pcall(function() o.CastShadow = false; o.Material = Enum.Material.SmoothPlastic end) end
                end
                if i % 250 == 0 then task.wait() end
            end
        end, false)
    end

    Util.Track(LP.CharacterAdded:Connect(function()
        State.NoclipApplied = false; State.FlyPhysicsApplied = false; State.CurrentMaskOverride = nil
        State._charCached = nil; State._charParts = {}
        State.SprinklerField = nil; State.SprinklerPlaced = false
    end))

    local RayH = { Params = RaycastParams.new(), LastChar = nil }
    RayH.Params.FilterType = Enum.RaycastFilterType.Exclude
    function RayH.GetParams(char)
        if RayH.LastChar ~= char then
            RayH.LastChar = char
            local ign = {}
            if char then table.insert(ign, char) end
            for _, fn in ipairs({ "FlowerZones", "Collectibles", "Particles", "Bees", "NPCBees", "Balloons", "Monsters", "FEMonsters" }) do
                local f = workspace:FindFirstChild(fn); if f then table.insert(ign, f) end
            end
            RayH.Params.FilterDescendantsInstances = ign
        end
        return RayH.Params
    end

    local Hive = {}
    function Hive.PollenRatio()
        ensureCoreStats()
        if not Refs.Pollen or not Refs.Capacity then return 0, 0, 0 end
        local p, c = Refs.Pollen.Value, Refs.Capacity.Value
        return p, c, (c > 0 and (p / c) * 100 or 0)
    end
    function Hive.EquipMask(name)
        if not name or name == "" then return false end
        local c = LP.Character
        if c and c:FindFirstChild(name) then State.CurrentMaskOverride = name; return true end
        local r = Util.Remote("ItemPackageEvent")
        if not r then return false end
        State.CurrentMaskOverride = name
        return Util.Call(r, "Equip", { Mute = true, Type = name, Category = "Accessory" })
    end
    function Hive.MySpawn()
        local hc = LP:FindFirstChild("Honeycomb")
        local h = (hc and hc:IsA("ObjectValue") and hc.Value and hc.Value.Parent) and hc.Value or nil
        if not h then
            local folder = Util.Folder("Honeycombs")
            if folder then
                for _, item in ipairs(folder:GetChildren()) do
                    local o = item:FindFirstChild("Owner")
                    if o and ((o:IsA("ObjectValue") and o.Value == LP) or (o:IsA("StringValue") and o.Value == LP.Name)) then h = item; break end
                end
            end
        end
        if not h then return nil end
        local sp = h:FindFirstChild("SpawnPos")
        if sp and sp:IsA("CFrameValue") then return sp.Value.Position + Vector3.new(0, 3, 0)
        elseif sp and sp:IsA("BasePart") then return sp.Position + Vector3.new(0, 3, 0) end
        local b = h:FindFirstChild("Base") or h:FindFirstChildWhichIsA("BasePart")
        return (b and b:IsA("BasePart")) and (b.Position + Vector3.new(0, 4, 0)) or nil
    end

    local function useItem(name, cd)
        local r = Util.Remote("PlayerActivesCommand")
        if not r then return false end
        local now = os.clock()
        if State.LastItemUse[name] and (now - State.LastItemUse[name]) < (cd or 5) then return false end
        if Util.Call(r, { Name = name }) then State.LastItemUse[name] = now; return true end
        return false
    end

    -- Navigation (Clean straight-line Fly + cached Noclip + fast field Walk)
    Nav = {}
    function Nav.Char()
        local c = LP.Character
        if not c then return nil, nil, nil end
        local h, r = c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
        if not h or not r or h.Health <= 0 then return nil, nil, nil end
        return c, h, r
    end
    function Nav.GetSpeed(hum) return (hum and hum.WalkSpeed > 0) and math.clamp(hum.WalkSpeed, 14, 200) or 28 end
    function Nav.UprightCFrame(pos, refCf)
        local lv = refCf and refCf.LookVector or Vector3.new(0, 0, -1)
        local flat = Vector3.new(lv.X, 0, lv.Z)
        if flat.Magnitude < 1e-4 then return CFrame.new(pos) end
        return CFrame.lookAt(pos, pos + flat.Unit)
    end
    function Nav.RefreshCharParts(char)
        if not char then State._charCached = nil; State._charParts = {}; return State._charParts end
        if State._charCached == char and #State._charParts > 0 then return State._charParts end
        State._charCached = char
        local list = {}
        for _, p in ipairs(char:GetDescendants()) do if p:IsA("BasePart") then table.insert(list, p) end end
        State._charParts = list
        Util.Track(char.DescendantAdded:Connect(function(d)
            if State._charCached == char and d:IsA("BasePart") then
                table.insert(State._charParts, d)
                if State.NoclipApplied or State.FlyPhysicsApplied then d.CanCollide = false end
            end
        end))
        return list
    end
    function Nav.SetFlyPhysics(hum, hrp, active)
        if not hum or not hrp or not hrp.Parent then
            if not active then State.FlyPhysicsApplied = false end
            return
        end
        if active then
            if hum.Sit then hum.Sit = false end
            if not hum.PlatformStand then hum.PlatformStand = true end
            if not State.FlyPhysicsApplied then
                for _, st in ipairs({
                    Enum.HumanoidStateType.FallingDown,
                    Enum.HumanoidStateType.Ragdoll,
                    Enum.HumanoidStateType.Climbing,
                    Enum.HumanoidStateType.Seated,
                    Enum.HumanoidStateType.Swimming,
                    Enum.HumanoidStateType.GettingUp,
                }) do pcall(function() hum:SetStateEnabled(st, false) end) end
            end
            local bv = hrp:FindFirstChild("AERO_FlyBV")
            if not (bv and bv:IsA("BodyVelocity")) then
                bv = Instance.new("BodyVelocity")
                bv.Name = "AERO_FlyBV"
                bv.MaxForce = Vector3.new(1e7, 1e7, 1e7)
                bv.P = 1e5
                bv.Velocity = Vector3.zero
                bv.Parent = hrp
            else
                if bv.Velocity ~= Vector3.zero then bv.Velocity = Vector3.zero end
                if bv.MaxForce.X < 1e6 then bv.MaxForce = Vector3.new(1e7, 1e7, 1e7) end
            end
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            State.FlyPhysicsApplied = true
        else
            local bv = hrp:FindFirstChild("AERO_FlyBV")
            if bv then pcall(function() bv:Destroy() end) end
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
            for _, st in ipairs({
                Enum.HumanoidStateType.FallingDown,
                Enum.HumanoidStateType.Ragdoll,
                Enum.HumanoidStateType.Climbing,
                Enum.HumanoidStateType.Seated,
                Enum.HumanoidStateType.Swimming,
                Enum.HumanoidStateType.GettingUp,
            }) do pcall(function() hum:SetStateEnabled(st, true) end) end
            if hum.PlatformStand then hum.PlatformStand = false end
            local curSt = hum:GetState()
            if curSt == Enum.HumanoidStateType.PlatformStanding or curSt == Enum.HumanoidStateType.FallingDown or curSt == Enum.HumanoidStateType.Ragdoll then
                pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
            end
            State.FlyPhysicsApplied = false
        end
    end
    function Nav.SetNoclip(en)
        local c = LP.Character
        if not c then State.NoclipApplied = false; State.FlyPhysicsApplied = false; return end
        local hum = c:FindFirstChildOfClass("Humanoid")
        local hrp = c:FindFirstChild("HumanoidRootPart")
        local parts = Nav.RefreshCharParts(c)
        if en then
            for i = 1, #parts do local p = parts[i]; if p and p.Parent and p.CanCollide then p.CanCollide = false end end
            Nav.SetFlyPhysics(hum, hrp, true)
            State.NoclipApplied = true
            return
        end
        if hrp and Util.IsFiniteVec(hrp.Position) then
            local hit = workspace:Raycast(hrp.Position + Vector3.new(0, 5.0, 0), Vector3.new(0, -8.5, 0), RayH.GetParams(c))
            if hit and hit.Position.Y > (hrp.Position.Y - 2.6) then
                hrp.CFrame = Nav.UprightCFrame(Vector3.new(hrp.Position.X, hit.Position.Y + 3.1, hrp.Position.Z), hrp.CFrame)
            else
                hrp.CFrame = Nav.UprightCFrame(hrp.Position, hrp.CFrame)
            end
        end
        Nav.SetFlyPhysics(hum, hrp, false)
        for i = 1, #parts do
            local p = parts[i]
            if p and p.Parent and (p.Name == "HumanoidRootPart" or p.Name == "Torso" or p.Name == "UpperTorso" or p.Name == "LowerTorso" or p.Name == "Head") then
                p.CanCollide = true
            end
        end
        State.NoclipApplied = false
    end
    function Nav.Stop()
        State.NavActive = false; State.NavTarget = nil; State.NavMode = "Walk"; State.NavFastTween = false
        State.FieldWaypoint = nil; State.LastPosCheck = nil; State.StuckCount = 0; State.LastMoveToPos = nil
        if (State.NoclipApplied or State.FlyPhysicsApplied) and not State.FreeFlying then Nav.SetNoclip(false) end
        local _, _, hrp = Nav.Char()
        if hrp then hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end
    end
    function Nav.Go(pos, modeOverride, arrivalTol)
        State.NavTarget = pos
        State.NavArrivalTol = arrivalTol or 1.2
        if modeOverride == "FastTween" then State.NavMode = "Fly"; State.NavFastTween = true
        elseif modeOverride == "Walk" then State.NavMode = "Walk"; State.NavFastTween = false
        else State.NavMode = "Fly"; State.NavFastTween = false end
        State.NavActive = true
        if State.NavMode == "Fly" then
            if not State.NoclipApplied then Nav.SetNoclip(true) end
        elseif (State.NoclipApplied or State.FlyPhysicsApplied) and not State.FreeFlying then
            Nav.SetNoclip(false)
        end
    end
    function Nav.MoveWait(targetPos, maxSec, arriveDist)
        local limit, tol = maxSec or 25, arriveDist or 5
        Nav.Go(targetPos, "Fly", tol)
        local flatTol = math.min(tol, 2.5)
        local t0 = os.clock()
        while (os.clock() - t0) < limit do
            if State.Unloaded or State.FreeFlying then Nav.Stop(); return false end
            local _, _, hrp = Nav.Char()
            if not hrp then Nav.Stop(); return false end
            if Util.FlatDist(hrp.Position, targetPos) <= flatTol and math.abs(hrp.Position.Y - targetPos.Y) <= 3.0 then Nav.Stop(); return true end
            task.wait(0.03)
        end
        Nav.Stop(); return false
    end
    function Nav.StepWalk(targetPos)
        local char, hum, hrp = Nav.Char()
        if not char or not hum or not hrp then return end
        local spd = Nav.GetSpeed(hum)
        local flat = Util.FlatDist(hrp.Position, targetPos)
        local reqTol = State.NavArrivalTol or 0.9; local tol = (reqTol <= 1.0) and reqTol or math.min(reqTol, 1.8)
        if flat <= tol then State.LastPosCheck = nil; State.StuckCount = 0; return end

        local now = os.clock()
        if not State.LastPosCheck then State.LastPosCheck = hrp.Position; State.LastPosCheckTime = now
        elseif (now - State.LastPosCheckTime) >= 0.55 then
            local moved = Util.FlatDist(hrp.Position, State.LastPosCheck)
            State.LastPosCheck = hrp.Position; State.LastPosCheckTime = now
            if moved < 1.0 then
                State.StuckCount += 1
                local dir = Util.SafeFlatUnit(targetPos - hrp.Position)
                local side = Vector3.new(-dir.Z, 0, dir.X) * ((State.StuckCount % 2 == 0) and -1 or 1)
                if Config.AutoJump and hum.FloorMaterial ~= Enum.Material.Air then hum.Jump = true; State.LastJumpTime = now end
                State.LastMoveToPos = nil
                hum:MoveTo(hrp.Position + side * 8 + dir * 2)
                if State.StuckCount >= 2 then State.StuckCount = 0; State.FieldWaypoint = nil end
                return
            else State.StuckCount = 0 end
        end

        if hum.Sit then hum.Sit = false end
        if hum.MoveDirection.Magnitude >= 0.05 and State.LastMoveToPos and Util.FlatDist(State.LastMoveToPos, targetPos) < 0.8 and (now - State.LastMoveToTime) < 0.06 then return end
        State.LastMoveToPos = targetPos; State.LastMoveToTime = now
        hum:MoveTo(Vector3.new(targetPos.X, hrp.Position.Y, targetPos.Z))
    end

    -- Retro Farm & Combat
    local Farm = {}
    function Farm.FieldPart(name)
        local fz = Util.Folder("FlowerZones")
        if not fz or not name or name == "" then return nil end
        local p = fz:FindFirstChild(name)
        return (p and p:IsA("BasePart")) and p or nil
    end
    function Farm.FieldGroundY(field) return field.Position.Y + (field.Size.Y * 0.5) + 2.5 end
    function Farm.InField(pos, field, margin)
        local rel, h = field.CFrame:PointToObjectSpace(pos), field.Size * 0.5
        if math.abs(rel.X) > (h.X + margin) or math.abs(rel.Z) > (h.Z + margin) then return false end
        local gy = Farm.FieldGroundY(field)
        return pos.Y >= (gy - 7.5) and pos.Y <= (gy + 36)
    end
    function Farm.Clamp(pos, field, inset, gy)
        local rel, h = field.CFrame:PointToObjectSpace(pos), field.Size * 0.5
        local w = field.CFrame:PointToWorldSpace(Vector3.new(math.clamp(rel.X, -(h.X - inset), h.X - inset), 0, math.clamp(rel.Z, -(h.Z - inset), h.Z - inset)))
        return Vector3.new(w.X, gy, w.Z)
    end
    function Farm.ResolveRetroField(hrpPos)
        if Config.RetroField and Config.RetroField ~= "" and Config.RetroField ~= "No Retro Fields" and Farm.FieldPart(Config.RetroField) then
            return Config.RetroField
        end
        local list = RefreshRetroFields()
        if #list == 0 or list[1] == "No Retro Fields" then return nil end
        if hrpPos then
            local bestN, bestD = list[1], math.huge
            for _, fn in ipairs(list) do
                local fp = Farm.FieldPart(fn)
                if fp then local d = Util.FlatDist(hrpPos, fp.Position); if d < bestD then bestD = d; bestN = fn end end
            end
            return bestN
        end
        return list[1]
    end
    function Farm.DoDig()
        local c = LP.Character
        if c then
            if State._digChar ~= c or not (State._digTool and State._digTool.Parent == c) then
                State._digChar = c; State._digTool = nil; State._digClickEv = nil
                for _, ch in ipairs(c:GetChildren()) do
                    if ch:IsA("Tool") or ch:IsA("Model") then
                        local ce = ch:FindFirstChild("ClickEvent", true)
                        if ce and ce:IsA("RemoteEvent") then State._digTool = ch; State._digClickEv = ce; break end
                    end
                end
                if not State._digTool then State._digTool = c:FindFirstChildOfClass("Tool") end
            end
            if State._digClickEv and State._digClickEv.Parent then Util.Call(State._digClickEv) end
            if State._digTool and State._digTool:IsA("Tool") then pcall(function() State._digTool:Activate() end) end
        end
        Util.Call(Util.Remote("ToolCollect"))
    end
    function Farm.FindMobNear(hrpPos, rad)
        if State._combatMobModel and State._combatMobModel.Parent then
            local h = State._combatMobModel:FindFirstChildOfClass("Humanoid")
            if not (h and h.Health <= 0) then
                local lr = State._combatMobModel:FindFirstChild("HumanoidRootPart") or (State._combatMobModel:IsA("Model") and State._combatMobModel.PrimaryPart) or State._combatMobModel:FindFirstChildWhichIsA("BasePart")
                if lr and lr:IsA("BasePart") and Util.IsFiniteVec(lr.Position) then return lr, State._combatMobModel.Name, State._combatMobModel end
            end
        end
        local best, bestName, bestMod, bestSq = nil, nil, nil, rad * rad
        for _, folder in ipairs({ Util.Folder("Monsters"), workspace:FindFirstChild("FEMonsters") }) do
            if folder then
                for _, m in ipairs(folder:GetChildren()) do
                    local h = m:FindFirstChildOfClass("Humanoid")
                    if not (h and h.Health <= 0) then
                        local r = m:FindFirstChild("HumanoidRootPart") or (m:IsA("Model") and m.PrimaryPart) or m:FindFirstChildWhichIsA("BasePart")
                        if r and r:IsA("BasePart") and r.Parent and Util.IsFiniteVec(r.Position) then
                            local d = r.Position - hrpPos; local dSq = d.X * d.X + d.Y * d.Y + d.Z * d.Z
                            if dSq < bestSq then bestSq = dSq; best = r; bestName = m.Name; bestMod = m end
                        end
                    end
                end
            end
        end
        return best, bestName, bestMod
    end
    function Farm.GetFieldMobs(field)
        local list = {}
        if not Config.AvoidMobs then return list end
        for _, folder in ipairs({ Util.Folder("Monsters"), workspace:FindFirstChild("FEMonsters") }) do
            if folder then
                for _, m in ipairs(folder:GetChildren()) do
                    local h = m:FindFirstChildOfClass("Humanoid")
                    if not (h and h.Health <= 0) then
                        local r = m:FindFirstChild("HumanoidRootPart") or (m:IsA("Model") and m.PrimaryPart) or m:FindFirstChildWhichIsA("BasePart")
                        if r and r:IsA("BasePart") and r.Parent and Util.IsFiniteVec(r.Position) and Farm.InField(r.Position, field, 16) then table.insert(list, r.Position) end
                    end
                end
            end
        end
        return list
    end
    function Farm.TrackTokenStuck(tok, hrpPos)
        if not tok or not tok.Parent then State._curTokenObj = nil; return true end
        local now = os.clock()
        if State._curTokenObj ~= tok then State._curTokenObj = tok; State._curTokenSince = now; State._curTokenNearSince = nil; return false end
        local d = Util.FlatDist(hrpPos, tok.Position)
        local dy = math.abs(hrpPos.Y - tok.Position.Y)
        if d <= 4.2 and dy <= 5.5 then
            if not State._curTokenNearSince then State._curTokenNearSince = now end
            if (now - State._curTokenNearSince) >= 1.1 then State._tokenSkip[tok] = now + 4.5; State._curTokenObj = nil; return true end
        else State._curTokenNearSince = nil end
        local maxSec = (dy > 6.0) and 5.0 or 3.2
        if (now - State._curTokenSince) >= maxSec then State._tokenSkip[tok] = now + 4.5; State._curTokenObj = nil; return true end
        return false
    end
    function Farm.NearMob(pos, mobs, rad)
        for _, mp in ipairs(mobs) do if Util.FlatDist(pos, mp) < rad then return true end end
        return false
    end
    function Farm.MobEvadePos(field, hrp, hum, mobs)
        if not field or not hrp or type(mobs) ~= "table" or #mobs == 0 then return nil end
        local closest, nearestDiff = math.huge, Vector3.zero
        for _, mp in ipairs(mobs) do
            local diff = Vector3.new(hrp.Position.X - mp.X, 0, hrp.Position.Z - mp.Z)
            local dist = diff.Magnitude
            if dist < closest then closest, nearestDiff = dist, diff end
        end
        if closest >= 26 then return nil end

        local bestPos, bestScore = nil, -math.huge
        local baseAngle = nearestDiff.Magnitude > 0.05 and math.atan2(nearestDiff.Z, nearestDiff.X) or 0
        for i = 0, 15 do
            local angle = baseAngle + (i / 16) * math.pi * 2
            local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
            local candidate = Farm.Clamp(hrp.Position + dir * 30, field, 3, hrp.Position.Y)
            if candidate then
                local minDist = math.huge
                for _, mp in ipairs(mobs) do
                    local d = Util.FlatDist(candidate, mp)
                    if d < minDist then minDist = d end
                end
                local score = minDist - Util.FlatDist(hrp.Position, candidate) * 0.18
                if minDist >= 24 and score > bestScore then bestScore, bestPos = score, candidate end
            end
        end

        if bestPos then return bestPos end
        if closest < 12 and hum and hum.FloorMaterial ~= Enum.Material.Air
            and (os.clock() - State.LastJumpTime) >= 0.35 then
            hum.Jump = true
            State.LastJumpTime = os.clock()
        end
        local rep = Vector3.zero
        for _, mp in ipairs(mobs) do
            local diff = Vector3.new(hrp.Position.X - mp.X, 0, hrp.Position.Z - mp.Z)
            local dist = diff.Magnitude
            if dist < 30 and dist > 0.05 then rep += diff.Unit * (31 - dist) end
        end
        if rep.Magnitude < 0.1 then return nil end
        return Farm.Clamp(hrp.Position + rep.Unit * 28, field, 3, hrp.Position.Y)
    end
    function Farm.FindToken(field, hrpPos, mobs)
        local col = Util.Folder("Collectibles")
        if not col then return nil end
        local best, bestSc, now = nil, -math.huge, os.clock()
        local maxSq, cf, hx, hz = Config.TokenRadius * Config.TokenRadius, field.CFrame, field.Size.X * 0.5 + 5, field.Size.Z * 0.5 + 5
        for _, o in ipairs(col:GetChildren()) do
            if o and o.Parent and o:IsA("BasePart") and o.Transparency < 0.7 and (State._tokenSkip[o] or 0) <= now and (math.abs(o.Position.Y - Farm.FieldGroundY(field)) <= 14 or math.abs(o.Position.Y - hrpPos.Y) <= 12) then
                local pos = o.Position
                local rel = cf:PointToObjectSpace(pos)
                if math.abs(rel.X) <= hx and math.abs(rel.Z) <= hz then
                    local c = o.Color
                    if Config.IgnoreHoneyTokens and (c.R > 0.85 and c.G > 0.65 and c.B < 0.25) then continue end
                    if mobs and #mobs > 0 and Farm.NearMob(pos, mobs, 9) then continue end
                    local dx, dz = pos.X - hrpPos.X, pos.Z - hrpPos.Z
                    local dSq = dx * dx + dz * dz
                    if dSq <= maxSq then
                        local base = 100
                        if Config.TokenPriority ~= "Closest" then
                            if c.R > 0.85 and c.G > 0.85 and c.B > 0.85 then base = 2400
                            elseif c.G > 0.65 and c.B > 0.65 and c.R < 0.55 then base = 1800
                            elseif c.B > 0.6 and c.R < 0.5 then base = 1500 end
                        end
                        local sc = base - math.sqrt(dSq)
                        if sc > bestSc then bestSc = sc; best = o end
                    end
                end
            end
        end
        return best
    end
    function Farm.FindAnyTokenAround(centerPos, rad, refPos)
        local col = Util.Folder("Collectibles")
        if not col or not centerPos then return nil end
        local best, bestSq, radSq, now = nil, math.huge, rad * rad, os.clock()
        local origin = refPos or centerPos
        for _, o in ipairs(col:GetChildren()) do
            if o and o.Parent and o:IsA("BasePart") and o.Transparency < 0.7 and (State._tokenSkip[o] or 0) <= now and math.abs(o.Position.Y - centerPos.Y) <= 28 then
                local cx, cz = o.Position.X - centerPos.X, o.Position.Z - centerPos.Z
                if (cx * cx + cz * cz) <= radSq then
                    local rx, rz = o.Position.X - origin.X, o.Position.Z - origin.Z
                    local dSq = rx * rx + rz * rz
                    if dSq < bestSq then bestSq = dSq; best = o end
                end
            end
        end
        return best
    end
    function Farm.FindFieldEvent(field, hrpPos, mobs)
        local pt = Util.Folder("Particles")
        local cf, hx, hz, maxSq = field.CFrame, field.Size.X * 0.5 + 5, field.Size.Z * 0.5 + 5, Config.TokenRadius * Config.TokenRadius
        local bestP, bestK, bestSq = nil, nil, maxSq
        local function check(part, k)
            if not part or not part.Parent or not part:IsA("BasePart") then return end
            if mobs and #mobs > 0 and Farm.NearMob(part.Position, mobs, 9) then return end
            local rel = cf:PointToObjectSpace(part.Position)
            if math.abs(rel.X) <= hx and math.abs(rel.Z) <= hz then
                local dx, dz = part.Position.X - hrpPos.X, part.Position.Z - hrpPos.Z
                local dSq = dx * dx + dz * dz
                if dSq < bestSq then bestSq = dSq; bestP = part; bestK = k end
            end
        end
        if pt then
            for _, p in ipairs(pt:GetChildren()) do
                if Config.FarmBubbles and p.Name == "Bubble" then check(p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart"), "Bubble")
                elseif Config.FarmFuzzyBombs and (p.Name == "DustBunnyInstance" or string.find(p.Name, "Fuzz", 1, true)) then check(p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart"), "Fuzzy")
                elseif Config.FarmFlames and p.Name == "Flame" then check(p:IsA("BasePart") and p or p:FindFirstChildWhichIsA("BasePart"), "Flame") end
            end
        end
        if Config.FarmFlames then
            local pf = workspace:FindFirstChild("PlayerFlames")
            if pf then for _, fl in ipairs(pf:GetChildren()) do check(fl:IsA("BasePart") and fl or fl:FindFirstChildWhichIsA("BasePart"), "Flame") end end
        end
        return bestP, bestK
    end
    function Farm.NextPatternPoint(field, gy)
        local center = Vector3.new(field.Position.X, gy, field.Position.Z)
        local r = math.min(Config.PatternRadius, math.min(field.Size.X, field.Size.Z) * 0.44)
        local mode = Config.FarmPattern
        if PatternWaypoints[mode] then
            local pts = PatternWaypoints[mode]
            State.PatternStepIdx = (State.PatternStepIdx % #pts) + 1
            local o = pts[State.PatternStepIdx]
            return Farm.Clamp(Vector3.new(center.X + (o[1] / 10) * r, gy, center.Z + (o[2] / 10) * r), field, 3, gy)
        elseif mode == "Circle" then
            State.PatternStepIdx = (State.PatternStepIdx % 8) + 1
            local ang = (State.PatternStepIdx / 8) * math.pi * 2
            return Farm.Clamp(Vector3.new(center.X + math.cos(ang) * r, gy, center.Z + math.sin(ang) * r), field, 3, gy)
        else
            local h = field.Size * 0.5
            local w = field.CFrame:PointToWorldSpace(Vector3.new((math.random() * 2 - 1) * math.max(h.X - 3, 2), 0, (math.random() * 2 - 1) * math.max(h.Z - 3, 2)))
            return Vector3.new(w.X, gy, w.Z)
        end
    end

    -- UI (Fixed non-jumping drag + UIScale ONLY on Mobile)
    local Theme = {
        BgMain = Color3.fromRGB(13, 14, 19), BgHeader = Color3.fromRGB(18, 20, 28), BgCard = Color3.fromRGB(20, 22, 31),
        BgControl = Color3.fromRGB(28, 31, 43), BgHover = Color3.fromRGB(37, 41, 57), Border = Color3.fromRGB(45, 50, 69),
        Accent = Color3.fromRGB(114, 134, 245), AccentSoft = Color3.fromRGB(78, 94, 182),
        TextPrimary = Color3.fromRGB(236, 238, 246), TextMuted = Color3.fromRGB(142, 148, 170),
    }

    UI = {}
    local IsMobile = S.UIS.TouchEnabled and not S.UIS.KeyboardEnabled
    local function getViewport() local cam = workspace.CurrentCamera; return (cam and cam.ViewportSize) or Vector2.new(1280, 720) end
    local function getTopInset() local ok, tl = pcall(function() return S.Gui:GetGuiInset() end); return (ok and tl) and tl.Y or 36 end
    function UI.Parent()
        if gethui then local ok, r = pcall(gethui); if ok and r then return r end end
        local ok = pcall(function() return S.CoreGui.Name end)
        return ok and S.CoreGui or LP:WaitForChild("PlayerGui", 10)
    end
    function UI.New(cls, props, parent) local inst = Instance.new(cls); for k, v in pairs(props) do inst[k] = v end; if parent then inst.Parent = parent end; return inst end
    function UI.Round(p, r) UI.New("UICorner", { CornerRadius = UDim.new(0, r) }, p) end
    function UI.Stroke(p, c) UI.New("UIStroke", { Color = c, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p) end
    function UI.SetStatus(txt, tgt) State.LastStatus = txt; if tgt ~= nil then State.LastTarget = tgt end end

    ScreenGui = UI.New("ScreenGui", { Name = "AERO_RETRO_UI", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, UI.Parent())
    local function earlyCleanupRetro()
        State.Unloaded = true
        for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
        if ScreenGui then pcall(function() ScreenGui:Destroy() end) end
    end
    if getgenv then getgenv().AERO_RETRO_Cleanup = earlyCleanupRetro; getgenv().AERO_ActiveCleanup = earlyCleanupRetro end
    _G.AERO_RETRO_Cleanup = earlyCleanupRetro; _G.AERO_ActiveCleanup = earlyCleanupRetro
    if type(shared) == "table" then shared.AERO_RETRO_Cleanup = earlyCleanupRetro; shared.AERO_ActiveCleanup = earlyCleanupRetro end

    Watermark = UI.New("Frame", { Size = UDim2.fromOffset(220, 38), Position = UDim2.fromOffset(12, 52), BackgroundColor3 = Theme.BgMain, BorderSizePixel = 0, Visible = Config.ShowStatusOverlay }, ScreenGui)
    UI.Round(Watermark, 6); UI.Stroke(Watermark, Theme.Border)
    Labels.WmTop = UI.New("TextLabel", { Size = UDim2.new(1, -12, 0, 16), Position = UDim2.fromOffset(6, 3), BackgroundTransparency = 1, Text = "AERO Retro  60 FPS | 0 ms", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, Watermark)
    Labels.WmBot = UI.New("TextLabel", { Size = UDim2.new(1, -12, 0, 15), Position = UDim2.fromOffset(6, 19), BackgroundTransparency = 1, Text = "Idle | None", Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, Watermark)

    local FloatBtn = UI.New("TextButton", { Size = UDim2.fromOffset(58, 30), Position = UDim2.fromOffset(12, 98), BackgroundColor3 = Theme.BgHeader, BorderSizePixel = 0, Text = "RETRO", Font = Enum.Font.GothamBlack, TextSize = 11, TextColor3 = Theme.Accent, AutoButtonColor = false }, ScreenGui)
    UI.Round(FloatBtn, 7); UI.Stroke(FloatBtn, Theme.Accent)

    FlyBtns = UI.New("Frame", { Size = UDim2.fromOffset(44, 96), Position = UDim2.new(1, -56, 0.5, -48), BackgroundTransparency = 1, Visible = false }, ScreenGui)
    local FlyUpBtn = UI.New("TextButton", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(0, 0), BackgroundColor3 = Theme.BgHeader, BorderSizePixel = 0, Text = "▲", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Theme.Accent, AutoButtonColor = false }, FlyBtns)
    UI.Round(FlyUpBtn, 8); UI.Stroke(FlyUpBtn, Theme.Border)
    local FlyDnBtn = UI.New("TextButton", { Size = UDim2.fromOffset(44, 44), Position = UDim2.fromOffset(0, 52), BackgroundColor3 = Theme.BgHeader, BorderSizePixel = 0, Text = "▼", Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Theme.Accent, AutoButtonColor = false }, FlyBtns)
    UI.Round(FlyDnBtn, 8); UI.Stroke(FlyDnBtn, Theme.Border)
    Util.Track(FlyUpBtn.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then State.FlyVert = 1 end end))
    Util.Track(FlyUpBtn.InputEnded:Connect(function() if State.FlyVert == 1 then State.FlyVert = 0 end end))
    Util.Track(FlyUpBtn.MouseLeave:Connect(function() if State.FlyVert == 1 then State.FlyVert = 0 end end))
    Util.Track(FlyDnBtn.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then State.FlyVert = -1 end end))
    Util.Track(FlyDnBtn.InputEnded:Connect(function() if State.FlyVert == -1 then State.FlyVert = 0 end end))
    Util.Track(FlyDnBtn.MouseLeave:Connect(function() if State.FlyVert == -1 then State.FlyVert = 0 end end))

    local Main = UI.New("Frame", { Size = UDim2.fromOffset(660, 440), Position = UDim2.fromOffset(60, 60), BackgroundColor3 = Theme.BgMain, BorderSizePixel = 0, ClipsDescendants = true }, ScreenGui)
    UI.Round(Main, 8); UI.Stroke(Main, Theme.Border)

    local HeaderH = IsMobile and 40 or 38
    local Header = UI.New("Frame", { Size = UDim2.new(1, 0, 0, HeaderH), BackgroundColor3 = Theme.BgHeader, BorderSizePixel = 0 }, Main)
    UI.New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = Theme.Border, BorderSizePixel = 0 }, Header)
    UI.New("TextLabel", { Size = UDim2.fromOffset(92, HeaderH), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1, Text = "AERO RETRO", Font = Enum.Font.GothamBlack, TextSize = 13, TextColor3 = Theme.Accent, TextXAlignment = Enum.TextXAlignment.Left }, Header)

    local TabBar = UI.New("Frame", { Size = UDim2.new(1, -206, 1, 0), Position = UDim2.fromOffset(102, 0), BackgroundTransparency = 1, BorderSizePixel = 0 }, Header)
    UI.New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 5), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder }, TabBar)

    local MinBtn = UI.New("TextButton", { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -98, 0.5, -13), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = "—", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Theme.TextPrimary, AutoButtonColor = false }, Header)
    UI.Round(MinBtn, 5); UI.Stroke(MinBtn, Theme.Border)
    local function bindClick(btn, fn)
        if not btn or type(fn) ~= "function" then return end
        local lastFire = 0
        local function fire()
            local nowC = os.clock()
            if (nowC - lastFire) < 0.08 then return end
            lastFire = nowC
            local okC, errC = pcall(fn)
            if not okC then warn("[AERO-Retro/UI] " .. tostring(errC)) end
        end
        Util.Track(btn.MouseButton1Click:Connect(fire))
        Util.Track(btn.Activated:Connect(fire))
    end

    local UnloadBtn = UI.New("TextButton", { Size = UDim2.fromOffset(62, 26), Position = UDim2.new(1, -68, 0.5, -13), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = "UNLOAD", Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.TextMuted, AutoButtonColor = false, Active = true, ZIndex = 10 }, Header)
    UI.Round(UnloadBtn, 5); UI.Stroke(UnloadBtn, Theme.Border)
    Util.Track(UnloadBtn.MouseEnter:Connect(function() UnloadBtn.BackgroundColor3 = Theme.BgHover; UnloadBtn.TextColor3 = Theme.TextPrimary end))
    Util.Track(UnloadBtn.MouseLeave:Connect(function() UnloadBtn.BackgroundColor3 = Theme.BgControl; UnloadBtn.TextColor3 = Theme.TextMuted end))
    bindClick(UnloadBtn, function()
        if Cleanup then Cleanup() else earlyCleanupRetro() end
    end)

    local function clampFrameToViewport(frame)
        local vp = getViewport(); local sz = frame.AbsoluteSize; local topMin = getTopInset() + 4
        frame.Position = UDim2.fromOffset(
            math.clamp(frame.Position.X.Offset, 8, math.max(8, vp.X - sz.X - 8)),
            math.clamp(frame.Position.Y.Offset, topMin, math.max(topMin, vp.Y - sz.Y - 8))
        )
    end
    local MainWinW, MainWinH = 660, 440
    function UI.ApplyResponsiveLayout(recenter)
        local vp = getViewport()
        local sc = IsMobile and (math.clamp(tonumber(Config.UIScale) or 100, 70, 120) / 100) or 1
        MainWinW = math.min(math.floor(660 * sc), math.max(300, math.floor(vp.X - 24)))
        MainWinH = math.min(math.floor(440 * sc), math.max(220, math.floor(vp.Y - getTopInset() - 24)))
        Main.Size = State.Minimized and UDim2.fromOffset(MainWinW, HeaderH) or UDim2.fromOffset(MainWinW, MainWinH)
        if recenter then
            local topMin = getTopInset() + 8
            Main.Position = UDim2.fromOffset(math.max(8, math.floor((vp.X - MainWinW) * 0.5)), math.max(topMin, math.floor((vp.Y - MainWinH) * 0.5)))
        else clampFrameToViewport(Main) end
        clampFrameToViewport(Watermark); clampFrameToViewport(FloatBtn)
    end
    local function makeDraggable(handle, frame, onTap)
        local dragInput, dragStart, frameStart, moved = nil, Vector2.zero, Vector2.zero, false
        Util.Track(handle.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragInput = i; dragStart = Vector2.new(i.Position.X, i.Position.Y)
                frameStart = Vector2.new(frame.Position.X.Offset, frame.Position.Y.Offset); moved = false
            end
        end))
        Util.Track(S.UIS.InputChanged:Connect(function(i)
            if not dragInput or State.Unloaded or not frame.Visible then return end
            local okType = (dragInput.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement)
                or (dragInput.UserInputType == Enum.UserInputType.Touch and i == dragInput)
            if okType then
                local delta = Vector2.new(i.Position.X - dragStart.X, i.Position.Y - dragStart.Y)
                if not moved and delta.Magnitude <= 6 then return end
                moved = true
                local vp = getViewport(); local sz = frame.AbsoluteSize; local topMin = getTopInset() + 4
                frame.Position = UDim2.fromOffset(
                    math.clamp(frameStart.X + delta.X, 4, math.max(4, vp.X - sz.X - 4)),
                    math.clamp(frameStart.Y + delta.Y, topMin, math.max(topMin, vp.Y - sz.Y - 4))
                )
            end
        end))
        Util.Track(S.UIS.InputEnded:Connect(function(i)
            if i == dragInput then local wasTap = not moved; dragInput = nil; if wasTap and onTap then onTap() end end
        end))
    end
    makeDraggable(Header, Main); makeDraggable(Watermark, Watermark)
    makeDraggable(FloatBtn, FloatBtn, function() State.MenuOpen = not State.MenuOpen; Main.Visible = State.MenuOpen; if State.MenuOpen then UI.ApplyResponsiveLayout(false) end end)

    local ContentArea = UI.New("Frame", { Size = UDim2.new(1, 0, 1, -HeaderH), Position = UDim2.fromOffset(0, HeaderH), BackgroundTransparency = 1 }, Main)
    local TabBtns, TabPages = {}, {}
    Util.Track(MinBtn.MouseButton1Click:Connect(function()
        State.Minimized = not State.Minimized; ContentArea.Visible = not State.Minimized
        Main.Size = State.Minimized and UDim2.fromOffset(MainWinW, HeaderH) or UDim2.fromOffset(MainWinW, MainWinH)
        MinBtn.Text = State.Minimized and "+" or "—"
    end))
    UI.ApplyResponsiveLayout(true)
    do
        local cam = workspace.CurrentCamera
        if cam then Util.Track(cam:GetPropertyChangedSignal("ViewportSize"):Connect(function() if not State.Unloaded then UI.ApplyResponsiveLayout(false) end end)) end
    end

    function UI.RefreshActiveTabUI()
        if State.ActiveTab == "Home" and Labels.HomeStats then
            local p, c, pct = Hive.PollenRatio()
            local el = math.max(os.clock() - State.SessionStart, 1)
            local gn = math.max((Refs.Honey and Refs.Honey.Value or State.StartHoney) - State.StartHoney, 0)
            Labels.HomeStats.Text = table.concat({
                "Clock:      " .. Util.SafeDate("%H:%M:%S") .. " | Up: " .. Util.FmtTime(el),
                "Honey:      +" .. Util.FmtNum(gn) .. " (" .. Util.FmtNum((gn / el) * 3600) .. "/h)",
                string.format("Backpack:   %s / %s (%.1f%%)", Util.FmtNum(p), Util.FmtNum(c), pct),
                "Retro Field:" .. " " .. tostring(Config.RetroField),
                "Mobs Killed:" .. " " .. tostring(State.MobKillCount),
                "State:      " .. State.LastStatus .. " (" .. State.LastTarget .. ")",
            }, "\n")
            Labels.BagFill.Size = UDim2.new(math.clamp(pct / 100, 0, 1), 0, 1, 0)
        end
    end
    function UI.SelectTab(name)
        State.ActiveTab = name
        for _, dd in ipairs(OpenDropdowns) do dd.Visible = false end
        for k, pg in pairs(TabPages) do pg.Visible = (k == name) end
        for k, b in pairs(TabBtns) do
            local on = (k == name)
            b.BackgroundColor3 = on and Theme.BgControl or Theme.BgHeader
            b.TextColor3 = on and Theme.TextPrimary or Theme.TextMuted
            local ln = b:FindFirstChild("Line"); if ln then ln.Visible = on end
        end
        UI.RefreshActiveTabUI()
    end
    function UI.BindScroll(col, lay)
        local function u() col.CanvasSize = UDim2.fromOffset(0, lay.AbsoluteContentSize.Y + 16) end
        Util.Track(lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(u)); task.defer(u)
    end
    function UI.Tab(name)
        local b = UI.New("TextButton", { Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = Theme.BgHeader, BorderSizePixel = 0, Text = name, Font = Enum.Font.GothamSemibold, TextSize = 11, TextColor3 = Theme.TextMuted, AutoButtonColor = false }, TabBar)
        UI.New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, b); UI.Round(b, 5)
        UI.New("Frame", { Name = "Line", Size = UDim2.new(1, -8, 0, 2), Position = UDim2.new(0, 4, 1, -2), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, Visible = false }, b)
        local pg = UI.New("Frame", { Size = UDim2.new(1, -20, 1, -16), Position = UDim2.fromOffset(10, 8), BackgroundTransparency = 1, Visible = false }, ContentArea)
        local l = UI.New("ScrollingFrame", { Size = UDim2.new(0.5, -5, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent, CanvasSize = UDim2.fromOffset(0, 0) }, pg)
        UI.New("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, l)
        local lL = UI.New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, l); UI.BindScroll(l, lL)
        local r = UI.New("ScrollingFrame", { Size = UDim2.new(0.5, -5, 1, 0), Position = UDim2.new(0.5, 5, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent, CanvasSize = UDim2.fromOffset(0, 0) }, pg)
        UI.New("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, r)
        local rL = UI.New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, r); UI.BindScroll(r, rL)
        TabBtns[name] = b; TabPages[name] = pg
        Util.Track(b.MouseButton1Click:Connect(function() UI.SelectTab(name) end))
        return l, r
    end
    function UI.Section(parent, title)
        local card = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Theme.BgCard, BorderSizePixel = 0 }, parent)
        UI.Round(card, 8); UI.Stroke(card, Theme.Border)
        UI.New("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11) }, card)
        UI.New("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, card)
        local hdr = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1 }, card)
        local bar = UI.New("Frame", { Size = UDim2.fromOffset(3, 13), Position = UDim2.new(0, 0, 0.5, -6), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, hdr)
        UI.Round(bar, 2)
        UI.New("TextLabel", { Size = UDim2.new(1, -10, 1, 0), Position = UDim2.fromOffset(9, 0), BackgroundTransparency = 1, Text = string.upper(title), Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left }, hdr)
        UI.New("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Theme.Border, BorderSizePixel = 0 }, card)
        return card
    end
    local VisRules = {}
    function UI.BindVis(obj, pred)
        if not obj or type(pred) ~= "function" then return obj end
        table.insert(VisRules, { Obj = obj, Pred = pred })
        return obj
    end
    function UI.RefreshVisibility()
        for _, r in ipairs(VisRules) do
            if r.Obj and r.Obj.Parent then
                local okP, resP = pcall(r.Pred)
                local show = okP and (resP == true)
                if r.Obj.Visible ~= show then
                    r.Obj.Visible = show
                    if not show then
                        for _, dd in ipairs(OpenDropdowns) do
                            if dd and dd.Parent and dd:IsDescendantOf(r.Obj) then dd.Visible = false end
                        end
                    end
                end
            end
        end
    end
    function UI.Toggle(parent, label, key, cb)
        local row = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, parent)
        local lbl = UI.New("TextLabel", { Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, row)
        local track = UI.New("Frame", { Size = UDim2.fromOffset(30, 16), Position = UDim2.new(1, -30, 0.5, -8), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0 }, row)
        UI.Round(track, 8); local st = UI.New("UIStroke", { Color = Theme.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, track)
        local knob = UI.New("Frame", { Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(2, 2), BackgroundColor3 = Theme.TextMuted, BorderSizePixel = 0 }, track)
        UI.Round(knob, 6)
        local function ref()
            local v = Config[key] == true
            track.BackgroundColor3 = v and Theme.Accent or Theme.BgControl
            st.Color = v and Theme.Accent or Theme.Border
            knob.Position = v and UDim2.fromOffset(16, 2) or UDim2.fromOffset(2, 2)
            knob.BackgroundColor3 = v and Color3.fromRGB(255, 255, 255) or Theme.TextMuted
            lbl.TextColor3 = v and Theme.TextPrimary or Theme.TextMuted
        end
        ref(); table.insert(UISync, ref)
        Util.Track(row.MouseButton1Click:Connect(function() Config[key] = not Config[key]; ref(); UI.RefreshVisibility(); scheduleSave(); if cb then cb(Config[key]) end end))
        return row
    end
    function UI.Slider(parent, label, minV, maxV, key, cb)
        local box = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1 }, parent)
        UI.New("TextLabel", { Size = UDim2.new(0.72, 0, 0, 15), BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left }, box)
        local vb = UI.New("TextBox", { Size = UDim2.new(0.26, 0, 0, 15), Position = UDim2.new(0.74, 0, 0, 0), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = tostring(Config[key]), Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.Accent, ClearTextOnFocus = false }, box); UI.Round(vb, 3)
        local hit = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 16), Position = UDim2.fromOffset(0, 16), BackgroundTransparency = 1 }, box)
        local trk = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 7), Position = UDim2.new(0, 0, 0.5, -3), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0 }, hit); UI.Round(trk, 3)
        local fill = UI.New("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, trk); UI.Round(fill, 3)
        local function ref() local v = math.clamp(tonumber(Config[key]) or minV, minV, maxV); Config[key] = v; fill.Size = UDim2.new((v - minV) / math.max(maxV - minV, 1), 0, 1, 0); vb.Text = tostring(v) end
        ref(); table.insert(UISync, ref)
        Util.Track(vb.FocusLost:Connect(function() local n = tonumber(vb.Text); if n then Config[key] = math.floor(math.clamp(n, minV, maxV) + 0.5) end; ref(); UI.RefreshVisibility(); scheduleSave(); if cb then cb(Config[key]) end end))
        local slInput = nil
        local function upd(x) local rel = math.clamp((x - trk.AbsolutePosition.X) / math.max(trk.AbsoluteSize.X, 1), 0, 1); Config[key] = math.floor(minV + (maxV - minV) * rel + 0.5); ref(); UI.RefreshVisibility(); scheduleSave(); if cb then cb(Config[key]) end end
        Util.Track(hit.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then slInput = i; upd(i.Position.X) end end))
        Util.Track(S.UIS.InputEnded:Connect(function(i) if i == slInput then slInput = nil end end))
        Util.Track(S.UIS.InputChanged:Connect(function(i) if slInput and ((slInput.UserInputType == Enum.UserInputType.MouseButton1 and i.UserInputType == Enum.UserInputType.MouseMovement) or (slInput.UserInputType == Enum.UserInputType.Touch and i == slInput)) then upd(i.Position.X) end end))
        return box
    end
    function UI.Dropdown(parent, label, options, key, cb)
        local wrap = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, parent)
        UI.New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, wrap)
        UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, wrap)
        local hdr = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 23), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = "  " .. tostring(Config[key]), Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false }, wrap)
        UI.Round(hdr, 4); UI.Stroke(hdr, Theme.Border)
        local list = UI.New("ScrollingFrame", { Size = UDim2.new(1, 0, 0, math.min(#options * 20, 100)), BackgroundColor3 = Theme.BgMain, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = Theme.Accent, CanvasSize = UDim2.fromOffset(0, #options * 20), Visible = false }, wrap)
        UI.Round(list, 4); UI.Stroke(list, Theme.Border); UI.New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)
        table.insert(OpenDropdowns, list)
        local function ref() hdr.Text = "  " .. tostring(Config[key]) end
        table.insert(UISync, ref)
        local function pop(opts)
            for _, ch in ipairs(list:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
            list.Size = UDim2.new(1, 0, 0, math.min(#opts * 20, 100)); list.CanvasSize = UDim2.fromOffset(0, #opts * 20)
            for _, opt in ipairs(opts) do
                local it = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "  " .. opt, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, list)
                Util.Track(it.MouseButton1Click:Connect(function() Config[key] = opt; ref(); list.Visible = false; UI.RefreshVisibility(); scheduleSave(); if cb then cb(opt) end end))
            end
        end
        pop(options)
        Util.Track(hdr.MouseButton1Click:Connect(function() local w = list.Visible; for _, dd in ipairs(OpenDropdowns) do dd.Visible = false end; list.Visible = not w end))
        return pop, wrap
    end
    function UI.TextBox(parent, label, key, cb)
        local wrap = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1 }, parent)
        UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, wrap)
        local tb = UI.New("TextBox", { Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 16), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = tostring(Config[key]), Font = Enum.Font.Code, TextSize = 10, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false }, wrap)
        UI.Round(tb, 4); UI.Stroke(tb, Theme.Border)
        table.insert(UISync, function() tb.Text = tostring(Config[key]) end)
        Util.Track(tb.FocusLost:Connect(function() Config[key] = tb.Text; UI.RefreshVisibility(); scheduleSave(); if cb then cb(tb.Text) end end))
        return tb, wrap
    end
    function UI.Keybind(parent, label, key)
        local row = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1 }, parent)
        UI.New("TextLabel", { Size = UDim2.new(1, -110, 1, 0), BackgroundTransparency = 1, Text = label, Font = Enum.Font.GothamMedium, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left }, row)
        local btn = UI.New("TextButton", { Size = UDim2.fromOffset(78, 20), Position = UDim2.new(1, -102, 0.5, -10), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = tostring(Config[key]), Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = Theme.Accent, AutoButtonColor = false }, row); UI.Round(btn, 4); UI.Stroke(btn, Theme.Border)
        local clr = UI.New("TextButton", { Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, -20, 0.5, -10), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = "×", Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = Theme.TextMuted, AutoButtonColor = false }, row); UI.Round(clr, 4); UI.Stroke(clr, Theme.Border)
        local function ref() btn.Text = (State.ListeningKey == key) and "..." or tostring(Config[key]) end
        ref(); table.insert(UISync, ref)
        Util.Track(btn.MouseButton1Click:Connect(function() State.ListeningKey = key; ref() end))
        Util.Track(clr.MouseButton1Click:Connect(function() Config[key] = "None"; if State.ListeningKey == key then State.ListeningKey = nil end; ref(); scheduleSave() end))
    end
    function UI.Button(parent, text, cb)
        local b = UI.New("TextButton", { Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0, Text = text, Font = Enum.Font.GothamSemibold, TextSize = 11, TextColor3 = Theme.TextPrimary, AutoButtonColor = false }, parent)
        UI.Round(b, 6); local st = UI.New("UIStroke", { Color = Theme.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
        Util.Track(b.MouseEnter:Connect(function() b.BackgroundColor3 = Theme.BgHover; st.Color = Theme.AccentSoft end))
        Util.Track(b.MouseLeave:Connect(function() b.BackgroundColor3 = Theme.BgControl; st.Color = Theme.Border end))
        if type(cb) == "function" then
            bindClick(b, function() cb() end)
        end
        return b
    end

    StopAll = function(silent)
        if not silent then Config.RetroAutoFarm = false; Config.RetroAutoMobs = false end
        State.IsConverting = false; State.BagFullSince = nil; State.FreeFlying = false; State.FlyVert = 0
        State.LastMobActive = false; State.MobLootActive = false; State.MobLootCenter = nil
        State._combatMobModel = nil; State._combatMissSince = nil; State._curTokenObj = nil
        State.SprinklerField = nil; State.SprinklerPlaced = false
        if FlyBtns then FlyBtns.Visible = false end
        if (not silent) and State.CurrentMaskOverride == "Demon Mask" then
            task.spawn(function() Hive.EquipMask(Config.MainMask) end)
        end
        Nav.Stop(); UI.SetStatus("Stopped", "None")
        if not silent then Util.SyncUI() end
    end

    -- Build Tabs
    do
        local HomeL, HomeR = UI.Tab("Home")
        local sHS = UI.Section(HomeL, "Retro Session")
        Labels.HomeStats = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 128), BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 11, TextColor3 = Theme.TextPrimary, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, sHS)
        local bagT = UI.New("Frame", { Size = UDim2.new(1, 0, 0, 7), BackgroundColor3 = Theme.BgControl, BorderSizePixel = 0 }, sHS); UI.Round(bagT, 3)
        Labels.BagFill = UI.New("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, bagT); UI.Round(Labels.BagFill, 3)

        local sHC = UI.Section(HomeR, "Quick Actions")
        UI.Toggle(sHC, "Status Overlay", "ShowStatusOverlay", function(v) Watermark.Visible = v end)
        UI.Button(sHC, "Toggle Free Fly", function()
            State.FreeFlying = not State.FreeFlying; State.FlyVert = 0; FlyBtns.Visible = State.FreeFlying and IsMobile
            if not State.FreeFlying then Nav.SetNoclip(false); local _, _, hrp = Nav.Char(); if hrp then hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end end
        end)
        UI.Button(sHC, "STOP ALL", function() StopAll(false) end)
        UI.Button(sHC, "Reset Session", function() ensureCoreStats(); State.SessionStart = os.clock(); State.MobKillCount = 0; if Refs.Honey then State.StartHoney = Refs.Honey.Value end; UI.RefreshActiveTabUI() end)
    end

    do
        local RetroL, RetroR = UI.Tab("Retro")
        local sRF = UI.Section(RetroL, "Retro Auto Farm")
        local popRetro = nil
        UI.Toggle(sRF, "Auto Farm Retro", "RetroAutoFarm", function(v)
            if v then local list = RefreshRetroFields(); if popRetro and #list > 0 then popRetro(list) end; Util.SyncUI()
            else Nav.Stop(); UI.SetStatus("Idle", "None") end
        end)
        popRetro = UI.Dropdown(sRF, "Retro Field", RetroFields, "RetroField", function() State.FieldWaypoint = nil; State.SprinklerPlaced = false end)
        UI.Button(sRF, "Refresh Retro Fields", function() local list = RefreshRetroFields(); if popRetro and #list > 0 then popRetro(list) end; Util.SyncUI() end)
        UI.Dropdown(sRF, "Collect Mode", { "Tokens", "Pattern" }, "FieldFarmMode", function() State.FieldWaypoint = nil end)
        local _, wRTok = UI.Dropdown(sRF, "Token Priority", { "Ability & Rare", "Closest" }, "TokenPriority")
        UI.BindVis(wRTok, function() return Config.FieldFarmMode == "Tokens" end)
        local _, wRPat = UI.Dropdown(sRF, "Movement Pattern", Patterns, "FarmPattern", function() State.FieldWaypoint = nil; State.PatternStepIdx = 0 end)
        UI.BindVis(wRPat, function() return Config.FieldFarmMode == "Pattern" end)
        UI.BindVis(UI.Slider(sRF, "Pattern Size", 8, 36, "PatternRadius"), function() return Config.FieldFarmMode == "Pattern" end)
        UI.Toggle(sRF, "Auto Dig", "AutoDig")
        UI.Toggle(sRF, "Auto Sprinkler", "AutoSprinkler", function() State.SprinklerPlaced = false end)
        UI.Toggle(sRF, "Avoid Mobs (When Not Fighting)", "AvoidMobs")
        UI.BindVis(UI.Toggle(sRF, "Ignore Honey Tokens", "IgnoreHoneyTokens"), function() return Config.FieldFarmMode == "Tokens" end)

        local sRC = UI.Section(RetroR, "Retro Combat & Events")
        UI.Toggle(sRC, "Auto Attack Mobs", "RetroAutoMobs")
        local function isRMob() return Config.RetroAutoMobs end
        UI.BindVis(UI.Slider(sRC, "Mob Search Radius", 60, 400, "MobSearchRadius"), isRMob)
        UI.BindVis(UI.Slider(sRC, "Combat Hover Height", 10, 28, "MobHoverHeight"), isRMob)
        UI.BindVis(UI.Toggle(sRC, "Loot Mob Drops", "LootMobDrops"), isRMob)
        UI.BindVis(UI.Toggle(sRC, "Demon Mask in Combat", "AutoDemonMask"), isRMob)
        local _, wRMask = UI.Dropdown(sRC, "Main Mask", { "Diamond Mask", "Bubble Mask", "Gummy Mask", "Demon Mask", "Honey Mask" }, "MainMask")
        UI.BindVis(wRMask, function() return Config.RetroAutoMobs and Config.AutoDemonMask end)
        UI.BindVis(UI.Toggle(sRC, "Use Stinger in Combat", "ItemStingerCombat"), isRMob)
        UI.Toggle(sRC, "Pop Bubbles", "FarmBubbles")
        UI.Toggle(sRC, "Walk Through Flames", "FarmFlames")
        UI.Toggle(sRC, "Collect Fuzzy Bombs", "FarmFuzzyBombs")

        local sRV = UI.Section(RetroR, "Conversion")
        UI.Toggle(sRV, "Micro-Converter", "ItemMicroConverter")
        UI.BindVis(UI.Slider(sRV, "Micro-Converter At (%)", 80, 100, "MicroConvertAt"), function() return Config.ItemMicroConverter end)
        UI.Toggle(sRV, "Auto Convert (If Hive Exists)", "AutoConvert")
        UI.BindVis(UI.Slider(sRV, "Convert At (%)", 50, 100, "ConvertPercent"), function() return Config.AutoConvert end)
    end

    do
        local SetL, SetR = UI.Tab("Settings")
        local sSM = UI.Section(SetL, "Movement")
        UI.Slider(sSM, "Fly Speed", 16, 120, "FlySpeed")
        UI.Toggle(sSM, "Custom WalkSpeed", "WalkSpeedEnabled", function(v) if not v then local _, h = Nav.Char(); if h then h.WalkSpeed = 28 end end end)
        UI.BindVis(UI.Slider(sSM, "WalkSpeed", 16, 200, "WalkSpeed"), function() return Config.WalkSpeedEnabled end)
        UI.Toggle(sSM, "Anti-Glide", "AntiGlide")
        UI.Toggle(sSM, "Custom JumpPower", "JumpPowerEnabled", function(v) if not v then local _, h = Nav.Char(); if h then if h.UseJumpPower then h.JumpPower = 50 else h.JumpHeight = 7.2 end end end end)
        UI.BindVis(UI.Slider(sSM, "JumpPower", 50, 200, "JumpPower"), function() return Config.JumpPowerEnabled end)
        UI.Toggle(sSM, "Auto Jump", "AutoJump")
        UI.Slider(sSM, "Token Radius", 20, 120, "TokenRadius")

        local sSK = UI.Section(SetL, "Keybinds")
        UI.Keybind(sSK, "Toggle Menu", "MenuKey")
        UI.Keybind(sSK, "Free Fly", "FreeFlyKey")

        local sSR = UI.Section(SetL, "Auto Reconnect (On Kick)")
        UI.Toggle(sSR, "Auto Reconnect", "AutoReconnect")
        local function isRec() return Config.AutoReconnect end
        local _, wRecMode = UI.Dropdown(sSR, "VIP Mode", { "VIP Link", "Personal VIP" }, "ReconnectMode")
        UI.BindVis(wRecMode, isRec)
        local _, wRecLink = UI.TextBox(sSR, "VIP Server Link", "ReconnectVipLink")
        UI.BindVis(wRecLink, function() return Config.AutoReconnect and Config.ReconnectMode == "VIP Link" end)
        UI.BindVis(UI.Slider(sSR, "Reconnect Delay (s)", 1, 30, "ReconnectDelay"), isRec)

        local sSO = UI.Section(SetR, "Performance")
        UI.Toggle(sSO, "Hide Bees", "HideBees", Opt.HideBees)
        UI.Toggle(sSO, "Hide Balloons", "HideBalloons", Opt.HideBalloons)
        UI.Toggle(sSO, "Hide Tokens", "HideTokens", Opt.HideTokens)
        UI.Toggle(sSO, "Hide Other Players", "HidePlayers", Opt.HidePlayers)
        UI.Toggle(sSO, "Hide Decorations", "HideDecorations", Opt.HideDecorations)
        UI.Toggle(sSO, "Hide Particles", "HideParticles", Opt.HideParticles)
        UI.Toggle(sSO, "Disable 3D Render", "Disable3DRender", function(v) Opt.Set3D(not v) end)
        UI.Toggle(sSO, "FPS Cap", "FPSCapEnabled", Opt.ApplyFPS)
        UI.BindVis(UI.Slider(sSO, "FPS Limit", 10, 144, "FPSCap", function() if Config.FPSCapEnabled then Opt.ApplyFPS() end end), function() return Config.FPSCapEnabled end)
        UI.Toggle(sSO, "Anti-AFK", "AntiAFK")
        UI.Button(sSO, "Potato Mode", Opt.PotatoMode)

        local sSC = UI.Section(SetR, "Config & Window")
        Labels.Cfg = UI.New("TextLabel", { Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, Text = CFG_FILE, Font = Enum.Font.Gotham, TextSize = 10, TextColor3 = Theme.TextMuted, TextXAlignment = Enum.TextXAlignment.Left }, sSC)
        UI.Button(sSC, "Save Config", function() local _, msg = saveConfigRaw(); Labels.Cfg.Text = msg end)
        if IsMobile then
            UI.Slider(sSC, "UI Scale (%)", 70, 120, "UIScale", function() UI.ApplyResponsiveLayout(false) end)
        end
        UI.Button(sSC, "Center Window", function() UI.ApplyResponsiveLayout(true) end)
        UI.Button(sSC, "Reset Defaults", function()
            StopAll(true); for k, v in pairs(DefaultConfig) do Config[k] = v end; RefreshRetroFields(); Util.SyncUI(); UI.ApplyResponsiveLayout(true); Labels.Cfg.Text = "Defaults restored"
        end)
        UI.Button(sSC, "Switch to Main Mode", function() task.spawn(function() SwitchMode("Main") end) end)
    end

    local Reconnect = {}
    function Reconnect.GetErrorPrompt()
        local pg = S.CoreGui:FindFirstChild("RobloxPromptGui")
        local ov = pg and pg:FindFirstChild("promptOverlay")
        return ov and ov:FindFirstChild("ErrorPrompt") or nil
    end
    function Reconnect.ClickPromptButton()
        local ep = Reconnect.GetErrorPrompt()
        if not ep then return false end
        local btn = nil
        for _, d in ipairs(ep:GetDescendants()) do
            if (d:IsA("TextButton") or d:IsA("ImageButton")) and d.Visible then
                local lowN = string.lower(d.Name)
                local lbl = d:IsA("TextButton") and d.Text or ""
                if lbl == "" then local tl = d:FindFirstChildWhichIsA("TextLabel", true); if tl then lbl = tl.Text or "" end end
                local lowT = string.lower(lbl)
                if string.find(lowN, "reconnect", 1, true) or string.find(lowN, "rejoin", 1, true)
                    or string.find(lowT, "reconnect", 1, true) or string.find(lowT, "rejoin", 1, true) then
                    btn = d; break
                end
            end
        end
        if not btn or not btn.Parent then return false end
        local clicked = false
        if firesignal then
            if pcall(firesignal, btn.MouseButton1Click) then clicked = true end
            if pcall(firesignal, btn.Activated) then clicked = true end
        end
        if S.VIM and btn:IsA("GuiObject") and btn.Visible then
            local p, sz = btn.AbsolutePosition, btn.AbsoluteSize
            if sz.X > 2 and sz.Y > 2 then
                local cx, cy = p.X + sz.X * 0.5, p.Y + sz.Y * 0.5 + 36
                pcall(function() S.VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 1); task.wait(0.05); S.VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 1) end)
                clicked = true
            end
        end
        return clicked
    end
    function Reconnect.LaunchVipLink(raw)
        local url = string.match(tostring(raw or ""), "^%s*(.-)%s*$")
        if url == "" then return false end
        local deepUrl, webUrl = nil, url
        if string.sub(string.lower(url), 1, 9) == "roblox://" then deepUrl = url
        else
            local lc = string.match(url, "privateServerLinkCode=([%w_%-%+%%]+)")
            if lc and lc ~= "" then
                local pid = string.match(url, "/games/(%d+)") or tostring(game.PlaceId)
                deepUrl = "roblox://placeId=" .. tostring(pid) .. "&linkCode=" .. lc
            else
                local sc = string.match(url, "[%?&]code=([%w_%-%+%%]+)")
                if sc and sc ~= "" then deepUrl = "roblox://navigation/share_links?code=" .. sc .. "&type=Server" end
            end
        end
        local launched = false
        local okLS, ls = pcall(function() return game:GetService("LinkingService") end)
        if okLS and ls and (deepUrl or webUrl) then if pcall(function() ls:OpenUrl(deepUrl or webUrl) end) then launched = true end end
        if not launched then
            local okBS, bs = pcall(function() return game:GetService("BrowserService") end)
            if okBS and bs then if pcall(function() bs:OpenBrowserWindow(webUrl) end) then launched = true end end
        end
        if not launched then pcall(function() S.Gui:OpenBrowserWindow(webUrl) end) end
        return launched
    end
    function Reconnect.Execute()
        if State.Reconnecting or State.Unloaded then return end
        State.Reconnecting = true
        task.spawn(function()
            local delaySec = math.clamp(tonumber(Config.ReconnectDelay) or 5, 1, 30)
            UI.SetStatus("Reconnect in " .. tostring(delaySec) .. "s", Config.ReconnectMode or "VIP Link")
            task.wait(delaySec)
            if State.Unloaded then State.Reconnecting = false; return end
            local vipLink = string.match(tostring(Config.ReconnectVipLink or ""), "^%s*(.-)%s*$")
            if (Config.ReconnectMode or "VIP Link") == "VIP Link" and vipLink ~= "" then
                Reconnect.LaunchVipLink(vipLink)
                task.wait(3.5)
                if not State.Unloaded and Reconnect.GetErrorPrompt() then Reconnect.ClickPromptButton() end
            else
                if not Reconnect.ClickPromptButton() and game.JobId ~= "" then
                    pcall(function() S.Teleport:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
                end
            end
            task.wait(8); State.Reconnecting = false
        end)
    end
    Util.Track(S.Teleport.TeleportInitFailed:Connect(function(plr)
        if plr == LP and not State.Unloaded and Config.AutoReconnect then
            task.delay(3, function() if not State.Unloaded and Config.AutoReconnect then State.Reconnecting = false; Reconnect.Execute() end end)
        end
    end))
    Util.Track(S.Gui.ErrorMessageChanged:Connect(function(m) if Config.AutoReconnect and not State.Unloaded and m and m ~= "" then Reconnect.Execute() end end))
    do
        local function bindOv(ov)
            if ov then Util.Track(ov.ChildAdded:Connect(function(ch) if Config.AutoReconnect and not State.Unloaded and ch.Name == "ErrorPrompt" then task.wait(0.25); Reconnect.Execute() end end)) end
        end
        local pg = S.CoreGui:FindFirstChild("RobloxPromptGui")
        local ov = pg and pg:FindFirstChild("promptOverlay")
        if ov then bindOv(ov)
        elseif pg then Util.Track(pg.ChildAdded:Connect(function(ch) if ch.Name == "promptOverlay" then bindOv(ch) end end)) end
    end

    UI.RefreshVisibility()
    UI.SelectTab("Home")
    if Config.HideBees then Opt.HideBees(true) end
    if Config.HideBalloons then Opt.HideBalloons(true) end
    if Config.HideTokens then Opt.HideTokens(true) end
    if Config.HidePlayers then Opt.HidePlayers(true) end
    if Config.HideDecorations then Opt.HideDecorations(true) end
    if Config.HideParticles then Opt.HideParticles(true) end
    if Config.Disable3DRender then Opt.Set3D(false) end
    if Config.FPSCapEnabled then Opt.ApplyFPS() end

    Util.Track(S.UIS.InputBegan:Connect(function(i, gp)
        if State.ListeningKey and i.UserInputType == Enum.UserInputType.Keyboard then
            if i.KeyCode ~= Enum.KeyCode.Escape and i.KeyCode ~= Enum.KeyCode.Unknown then Config[State.ListeningKey] = i.KeyCode.Name end
            State.ListeningKey = nil; Util.SyncUI(); return
        end
        if gp or i.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local kn = i.KeyCode.Name
        if Config.MenuKey ~= "None" and kn == Config.MenuKey then
            State.MenuOpen = not State.MenuOpen; Main.Visible = State.MenuOpen; if State.MenuOpen then UI.ApplyResponsiveLayout(false) end
        end
        if Config.FreeFlyKey ~= "None" and kn == Config.FreeFlyKey then
            State.FreeFlying = not State.FreeFlying; State.FlyVert = 0; FlyBtns.Visible = State.FreeFlying and IsMobile
            if not State.FreeFlying then Nav.SetNoclip(false); local _, _, hrp = Nav.Char(); if hrp then hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end end
        end
    end))

    Util.Track(LP.Idled:Connect(function()
        if Config.AntiAFK and not State.Unloaded then
            pcall(function() local cam = workspace.CurrentCamera; local cf = cam and cam.CFrame or CFrame.new(); S.VUser:CaptureController(); S.VUser:Button2Down(Vector2.zero, cf); task.wait(0.1); S.VUser:Button2Up(Vector2.zero, cf) end)
        end
    end))

    Util.Track(S.Run.Stepped:Connect(function()
        if not isRunAlive() then return end
        if State.FreeFlying or (State.NavActive and State.NavMode == "Fly") then
            local c, hum, hrp = Nav.Char()
            if c then
                local parts = Nav.RefreshCharParts(c)
                for i = 1, #parts do local p = parts[i]; if p and p.Parent and p.CanCollide then p.CanCollide = false end end
                if hum and hrp then Nav.SetFlyPhysics(hum, hrp, true) end
                State.NoclipApplied = true
            end
        end
    end))

    do
        local fCount, fTime = 0, os.clock()
        Util.Track(S.Run.Heartbeat:Connect(function(dt)
            if not isRunAlive() then return end
            fCount += 1; local now = os.clock()
            if (now - fTime) >= 0.5 then State.FPS = math.floor(fCount / (now - fTime) + 0.5); fCount = 0; fTime = now end
            local _, hum, hrp = Nav.Char(); if not hum or not hrp then return end

            if State.FreeFlying then
                Nav.SetFlyPhysics(hum, hrp, true)
                local cam = workspace.CurrentCamera
                if cam then
                    local move = Vector3.zero
                    local typing = S.UIS:GetFocusedTextBox() ~= nil
                    if not typing then
                        if S.UIS:IsKeyDown(Enum.KeyCode.W) then move += cam.CFrame.LookVector end
                        if S.UIS:IsKeyDown(Enum.KeyCode.S) then move -= cam.CFrame.LookVector end
                        if S.UIS:IsKeyDown(Enum.KeyCode.D) then move += cam.CFrame.RightVector end
                        if S.UIS:IsKeyDown(Enum.KeyCode.A) then move -= cam.CFrame.RightVector end
                        if S.UIS:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
                        if S.UIS:IsKeyDown(Enum.KeyCode.LeftControl) then move -= Vector3.new(0, 1, 0) end
                    end
                    if move.Magnitude < 0.01 and hum.MoveDirection.Magnitude > 0.05 then move += hum.MoveDirection end
                    if State.FlyVert ~= 0 then move += Vector3.new(0, State.FlyVert, 0) end
                    if move.Magnitude > 0.01 then
                        local mult = (not typing and S.UIS:IsKeyDown(Enum.KeyCode.LeftShift)) and 1.6 or 1.0
                        local np = hrp.Position + move.Unit * (math.clamp(Config.FlySpeed, 16, 120) * mult * math.min(dt, 0.1))
                        if Util.IsFiniteVec(np) then hrp.CFrame = Nav.UprightCFrame(np, hrp.CFrame) end
                    end
                end
                return
            end

            if State.NavActive and State.NavTarget and State.NavMode == "Fly" then
                Nav.SetFlyPhysics(hum, hrp, true)
                local tgt = State.NavTarget
                local spd = State.NavFastTween and math.max(Config.FlySpeed, 95) or math.clamp(Config.FlySpeed, 16, 120)
                local step = spd * math.min(dt, 0.08)
                local delta = tgt - hrp.Position
                local np = (delta.Magnitude <= math.max(step, 1.2)) and tgt or (hrp.Position + delta.Unit * step)
                if Util.IsFiniteVec(np) then hrp.CFrame = Nav.UprightCFrame(np, hrp.CFrame) end
                return
            end

            if State.NoclipApplied or State.FlyPhysicsApplied then Nav.SetNoclip(false) end
            if Config.AntiGlide and (not State.NavActive) and (not hum.Sit) and (not hrp.Anchored) and hum.FloorMaterial ~= Enum.Material.Air then
                local fu = Util.SafeFlatUnit(hum.MoveDirection)
                local vy = hrp.AssemblyLinearVelocity.Y
                if fu.Magnitude < 0.05 then hrp.AssemblyLinearVelocity = Vector3.new(0, vy, 0)
                else local fl = fu * hum.WalkSpeed; hrp.AssemblyLinearVelocity = Vector3.new(fl.X, vy, fl.Z) end
            end
        end))
    end

    task.spawn(function()
        while isRunAlive() do
            if not State.FreeFlying and State.NavActive and State.NavTarget and State.NavMode == "Walk" then pcall(Nav.StepWalk, State.NavTarget) end
            task.wait(0.03)
        end
    end)

    task.spawn(function()
        while isRunAlive() do
            if Config.ShowStatusOverlay and Labels.WmTop and Labels.WmTop.Parent and Labels.WmBot and Labels.WmBot.Parent then
                local ping = 0
                pcall(function() local it = S.Stats.Network.ServerStatsItem["Data Ping"]; if it then ping = math.floor(it:GetValue()) end end)
                Labels.WmTop.Text = string.format("AERO Retro    %d FPS | %d ms", State.FPS, ping)
                Labels.WmBot.Text = string.format("%s | %s", State.FreeFlying and "Free Fly" or State.LastStatus, State.LastTarget)
            end
            if Config.AutoReconnect and not State.Reconnecting and Reconnect.GetErrorPrompt() then Reconnect.Execute() end
            if State.MenuOpen and not State.Minimized then pcall(UI.RefreshActiveTabUI) end
            task.wait(1)
        end
    end)

    task.spawn(function()
        while isRunAlive() do
            local _, hum, hrp = Nav.Char()
            if hum then
                if Config.WalkSpeedEnabled and hum.WalkSpeed ~= Config.WalkSpeed then hum.WalkSpeed = Config.WalkSpeed end
                if Config.JumpPowerEnabled then if hum.UseJumpPower then hum.JumpPower = Config.JumpPower else hum.JumpHeight = Config.JumpPower * 0.14 end end
            end
            if Config.AutoDig and hrp and not State.FreeFlying and not State.IsConverting and (Config.RetroAutoFarm or Config.RetroAutoMobs) then
                pcall(Farm.DoDig)
            end
            task.wait(0.10)
        end
    end)

    -- Main Retro Loop (Priority: Mob Loot > Combat > Convert > Retro Auto Farm)
    task.spawn(function()
        local lastRetroErrAt = 0
        local function finishRetroMob()
            State._combatMobModel = nil; State._combatMissSince = nil
            State.LastMobActive = false; State.MobKillCount += 1
            if Config.AutoDemonMask and (State.CurrentMaskOverride == "Demon Mask" or State.CurrentMaskOverride == "Fire Mask") then Hive.EquipMask((type(State.CachedStats) == "table" and not State.OwnedGear[Config.MainMask] and Prog and Prog.BestOwnedInSlot and Prog.BestOwnedInSlot("Mask") and Prog.BestOwnedInSlot("Mask").Name) or Config.MainMask) end
            if Config.LootMobDrops and State.MobLootCenter then
                State.MobLootActive = true; State.MobLootStart = os.clock(); State.MobLootEmptySince = nil
            end
        end

        local function retroLoopTick()
            if State.FreeFlying then return 0.08 end
            if not (Config.RetroAutoFarm or Config.RetroAutoMobs or State.MobLootActive) then
                if State.NavActive then Nav.Stop() end
                return 0.12
            end

            local _, hum, hrp = Nav.Char()
            if not hrp or not hum then Nav.Stop(); UI.SetStatus("Waiting", "Character"); return 0.25 end

            if State.LastMobActive and State._combatMobModel then
                local hL = State._combatMobModel:FindFirstChildOfClass("Humanoid")
                if (not State._combatMobModel.Parent) or (hL and hL.Health <= 0) then
                    finishRetroMob()
                end
            end

            if State.MobLootActive and State.MobLootCenter then
                local now = os.clock()
                local loot = Farm.FindAnyTokenAround(State.MobLootCenter, 65, hrp.Position)
                if loot and loot.Parent and (now - State.MobLootStart) < 20 then
                    if Farm.TrackTokenStuck(loot, hrp.Position) then return 0.03 end
                    State.MobLootEmptySince = nil; UI.SetStatus("Mob Loot", tostring(State.LastMobName or "Drops"))
                    local lPos = loot.Position
                    local flatD = Util.FlatDist(hrp.Position, lPos); local dy = math.abs(hrp.Position.Y - lPos.Y)
                    if flatD <= 8.5 and dy <= 7.5 and firetouchinterest then pcall(firetouchinterest, hrp, loot, 0); pcall(firetouchinterest, hrp, loot, 1) end
                    Nav.Go(Vector3.new(lPos.X, lPos.Y + 0.4, lPos.Z), "FastTween", 0.3)
                    return 0.03
                else
                    State._curTokenObj = nil
                    local cPos = State.MobLootCenter
                    if Util.FlatDist(hrp.Position, cPos) > 10 or math.abs(hrp.Position.Y - cPos.Y) > 6 then
                        Nav.Go(Vector3.new(cPos.X, cPos.Y + 2.0, cPos.Z), "FastTween", 2.0)
                        if (now - State.MobLootStart) >= 20 then
                            State.MobLootActive = false; State.MobLootCenter = nil; State.MobLootEmptySince = nil; Nav.Stop()
                        else return 0.04 end
                    else
                        if State.NavMode == "Fly" then Nav.Stop() end
                        if not State.MobLootEmptySince then State.MobLootEmptySince = now
                        elseif (now - State.MobLootEmptySince) >= 2.4 or (now - State.MobLootStart) >= 20 then
                            State.MobLootActive = false; State.MobLootCenter = nil; State.MobLootEmptySince = nil; Nav.Stop()
                        end
                        return 0.04
                    end
                end
            end

            if Config.RetroAutoMobs then
                local mob, mobName, mobMod = Farm.FindMobNear(hrp.Position, Config.MobSearchRadius)
                if mob and mob.Parent then
                    State._combatMissSince = nil; State.LastMobActive = true; State.LastMobName = mobName; State.MobLootCenter = mob.Position
                    if mobMod then State._combatMobModel = mobMod end
                    if Config.AutoDemonMask and State.CurrentMaskOverride ~= "Demon Mask" then Hive.EquipMask("Demon Mask") end
                    if Config.ItemStingerCombat and Util.FlatDist(hrp.Position, mob.Position) <= 45 then useItem("Stinger", 31) end
                    UI.SetStatus("Retro Combat", mobName or "Mob")
                    Nav.Go(mob.Position + Vector3.new(0, Config.MobHoverHeight, 0), "Fly", 1.0)
                    return 0.03
                elseif State.LastMobActive then
                    local now = os.clock()
                    if not State._combatMissSince then State._combatMissSince = now; return 0.05
                    elseif (now - State._combatMissSince) < 0.55 then return 0.05 end
                    finishRetroMob()
                    return 0.03
                end
            elseif State.LastMobActive then
                State.LastMobActive = false; State._combatMobModel = nil; State._combatMissSince = nil
                if Config.AutoDemonMask and (State.CurrentMaskOverride == "Demon Mask" or State.CurrentMaskOverride == "Fire Mask") then Hive.EquipMask((type(State.CachedStats) == "table" and not State.OwnedGear[Config.MainMask] and Prog and Prog.BestOwnedInSlot and Prog.BestOwnedInSlot("Mask") and Prog.BestOwnedInSlot("Mask").Name) or Config.MainMask) end
            end

            local _, cap, pct = Hive.PollenRatio()
            if Config.ItemMicroConverter and cap > 0 and pct >= Config.MicroConvertAt then
                if useItem("Micro-Converter", 6) then task.wait(0.25); _, cap, pct = Hive.PollenRatio() end
            end

            local retroNeedBag = false
            if Config.AutoConvert and cap > 0 and pct >= Config.ConvertPercent then
                local nowBag = os.clock()
                if not State.BagFullSince then
                    State.BagFullSince = nowBag
                elseif (nowBag - State.BagFullSince) >= 5.0 then
                    local _, cap2, pct2 = Hive.PollenRatio()
                    if cap2 > 0 and pct2 >= Config.ConvertPercent then
                        retroNeedBag = true
                    end
                    State.BagFullSince = nil
                end
            else
                State.BagFullSince = nil
            end
            if retroNeedBag then
                local hivePos = Hive.MySpawn()
                if hivePos then
                    State.IsConverting = true
                    UI.SetStatus("Converting", "Hive")
                    local okC = pcall(function()
                        if Nav.MoveWait(hivePos, 30, 3.0) then
                            Util.Call(Util.Remote("PlayerHiveCommand"), "ToggleHoneyMaking")
                            local t0 = os.clock()
                            while Config.AutoConvert and not State.Unloaded and not State.FreeFlying and (os.clock() - t0) < 120 do
                                local curP = select(1, Hive.PollenRatio())
                                if curP <= 1 then break end
                                task.wait(0.35)
                            end
                        end
                    end)
                    State.IsConverting = false
                    if not okC then Nav.Stop() end
                    return 0.05
                end
            end

            if Config.RetroAutoFarm then
                local rName = Farm.ResolveRetroField(hrp.Position)
                local field = rName and Farm.FieldPart(rName) or nil
                if not field then
                    Nav.Stop(); UI.SetStatus("Retro Wait", "No retro fields")
                    return 0.25
                end

                local rGy = Farm.FieldGroundY(field)
                if (not Farm.InField(hrp.Position, field, 2.0)) or hrp.Position.Y < (rGy - 5.5) or hrp.Position.Y > (rGy + 12) then
                    UI.SetStatus("Travel", rName)
                    Nav.Go(Vector3.new(field.Position.X, rGy, field.Position.Z), nil, 4)
                    return 0.03
                end

                if Config.AutoSprinkler and (State.SprinklerField ~= rName or not State.SprinklerPlaced) then
                    Nav.Stop()
                    local tG = os.clock()
                    while not State.Unloaded and not State.FreeFlying and (os.clock() - tG) < 1.2 do
                        local _, h2, r2 = Nav.Char()
                        if not h2 or not r2 then break end
                        if h2.FloorMaterial ~= Enum.Material.Air and math.abs(r2.AssemblyLinearVelocity.Y) < 1.8 then task.wait(0.08); break end
                        task.wait(0.04)
                    end
                    State.SprinklerField = rName; State.SprinklerPlaced = true
                    local actR = Util.Remote("PlayerActivesCommand")
                    local sprR = Util.Remote("PlayerSprinklerCommand")
                    if actR then Util.Call(actR, { Name = "Sprinkler Builder" })
                    elseif sprR then Util.Call(sprR, "Place")
                    else useItem("Sprinkler Builder", 2) end
                    task.wait(0.22)
                end

                local mobs = Farm.GetFieldMobs(field)
                local evade = Farm.MobEvadePos(field, hrp, hum, mobs)
                if evade then
                    UI.SetStatus("Avoid Mob", rName); Nav.Go(evade, "Walk", 1.0)
                    return 0.03
                end

                local evP, evK = Farm.FindFieldEvent(field, hrp.Position, mobs)
                if Config.FieldFarmMode == "Tokens" then
                    local tok = Farm.FindToken(field, hrp.Position, mobs)
                    if tok and tok.Parent and not Farm.TrackTokenStuck(tok, hrp.Position) then
                        if Util.FlatDist(hrp.Position, tok.Position) <= 7.5 and math.abs(hrp.Position.Y - tok.Position.Y) <= 7.5 and firetouchinterest then
                            pcall(firetouchinterest, hrp, tok, 0); pcall(firetouchinterest, hrp, tok, 1)
                        end
                        UI.SetStatus(State.BagFullSince and ("Full Check (" .. tostring(math.max(1, math.ceil(5.0 - (os.clock() - State.BagFullSince)))) .. "s)") or "Token", rName)
                        local dir = Util.SafeFlatUnit(tok.Position - hrp.Position)
                        Nav.Go(Farm.Clamp(Vector3.new(tok.Position.X, hrp.Position.Y, tok.Position.Z) + dir * 2.5, field, 1.5, hrp.Position.Y), "Walk", 0.25)
                        return 0.03
                    elseif evP and evP.Parent then
                        UI.SetStatus(evK, rName)
                        Nav.Go(Vector3.new(evP.Position.X, hrp.Position.Y, evP.Position.Z), "Walk", 1.2)
                        return 0.03
                    end
                elseif evP and evP.Parent then
                    UI.SetStatus(evK, rName)
                    Nav.Go(Vector3.new(evP.Position.X, hrp.Position.Y, evP.Position.Z), "Walk", 1.2)
                    return 0.03
                end

                local now, spd = os.clock(), Nav.GetSpeed(hum)
                local reachTol = math.clamp(spd * 0.16, 4.5, 9.5)
                local timeout = math.clamp(38 / spd, 0.55, 2.0)
                if (not State.FieldWaypoint) or (not Farm.InField(State.FieldWaypoint, field, 3))
                    or (Util.FlatDist(hrp.Position, State.FieldWaypoint) <= reachTol) or ((now - State.FieldWaypointTime) > timeout) then
                    State.FieldWaypoint = Farm.NextPatternPoint(field, hrp.Position.Y)
                    State.FieldWaypointTime = now
                end
                UI.SetStatus("Retro Farm", (Config.FieldFarmMode == "Tokens") and rName or Config.FarmPattern)
                Nav.Go(State.FieldWaypoint, "Walk", 1.0)
            else
                if State.NavActive then Nav.Stop() end
                UI.SetStatus("Waiting Mobs", "Retro")
            end
            return 0.03
        end

        while isRunAlive() do
            local okR, waitSec = pcall(retroLoopTick)
            if not okR then
                local nowE = os.clock()
                if (nowE - lastRetroErrAt) >= 3 then lastRetroErrAt = nowE; warn("[AERO-Retro/Loop] " .. tostring(waitSec)) end
                task.wait(0.10)
            else
                task.wait(tonumber(waitSec) or 0.03)
            end
        end
    end)

    Cleanup = function()
        if State.Unloaded then return end
        State.Unloaded = true
        if ScreenGui then pcall(function() ScreenGui:Destroy() end) end
        for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
        table.clear(Conns); table.clear(UISync); table.clear(OpenDropdowns); table.clear(VisRules); table.clear(Labels)
        pcall(StopAll, true)
        pcall(saveConfigRaw)
        Opt._gen.potato = (Opt._gen.potato or 0) + 1
        Opt._gen.hideParticles = (Opt._gen.hideParticles or 0) + 1
        if Config.HideBees then pcall(Opt.HideBees, false, true) end
        if Config.HideBalloons then pcall(Opt.HideBalloons, false, true) end
        if Config.HideTokens then pcall(Opt.HideTokens, false, true) end
        if Config.HidePlayers then pcall(Opt.HidePlayers, false, true) end
        if Config.HideDecorations then pcall(Opt.HideDecorations, false, true) end
        if Config.Disable3DRender then pcall(Opt.Set3D, true) end
        if State.SavedLighting then
            pcall(function()
                S.Lighting.GlobalShadows = State.SavedLighting.GlobalShadows
                S.Lighting.FogEnd = State.SavedLighting.FogEnd
                S.Lighting.Brightness = State.SavedLighting.Brightness
                for fxObj, wasOn in pairs(State.SavedLighting.Effects) do if fxObj and fxObj.Parent then fxObj.Enabled = wasOn end end
            end)
            State.SavedLighting = nil
        end
        if Config.FPSCapEnabled then Config.FPSCapEnabled = false; Opt.ApplyFPS() end
        local _, humC, hrpC = Nav.Char()
        if hrpC then
            local bv = hrpC:FindFirstChild("AERO_FlyBV"); if bv then pcall(function() bv:Destroy() end) end
        end
        if humC then
            pcall(function() humC.PlatformStand = false end)
            if Config.WalkSpeedEnabled then pcall(function() humC.WalkSpeed = 28 end) end
            if Config.JumpPowerEnabled then pcall(function() if humC.UseJumpPower then humC.JumpPower = 50 else humC.JumpHeight = 7.2 end end) end
        end
        for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
        table.clear(Conns); table.clear(UISync); table.clear(OpenDropdowns); table.clear(VisRules); table.clear(Labels)
        if ScreenGui then pcall(function() ScreenGui:Destroy() end) end
        if getgenv then
            if getgenv().AERO_RETRO_Cleanup == Cleanup then getgenv().AERO_RETRO_Cleanup = nil end
            if getgenv().AERO_ActiveCleanup == Cleanup then getgenv().AERO_ActiveCleanup = nil end
        end
        if _G.AERO_RETRO_Cleanup == Cleanup then _G.AERO_RETRO_Cleanup = nil end
        if _G.AERO_ActiveCleanup == Cleanup then _G.AERO_ActiveCleanup = nil end
        if type(shared) == "table" then
            if shared.AERO_RETRO_Cleanup == Cleanup then shared.AERO_RETRO_Cleanup = nil end
            if shared.AERO_ActiveCleanup == Cleanup then shared.AERO_ActiveCleanup = nil end
        end
    end

    if getgenv then getgenv().AERO_RETRO_Cleanup = Cleanup; getgenv().AERO_ActiveCleanup = Cleanup end
    _G.AERO_RETRO_Cleanup = Cleanup; _G.AERO_ActiveCleanup = Cleanup
    if type(shared) == "table" then shared.AERO_RETRO_Cleanup = Cleanup; shared.AERO_ActiveCleanup = Cleanup end
end

SwitchMode = function(mode)
    if IsSwitchingMode then return end
    IsSwitchingMode = true
    local ok, err = pcall(function()
        CleanupAllVersions()
        task.wait(0.08)
        if mode == "Retro" then
            RunRetro()
        else
            RunMain()
        end
    end)
    IsSwitchingMode = false
    if not ok then warn("[AERO.bss] SwitchMode error: " .. tostring(err)) end
end

if getgenv then
    getgenv().AERO_SwitchMode = SwitchMode
    getgenv().AERO_DetectVersion = DetectVersion
end
_G.AERO_SwitchMode = SwitchMode

local detectedMode, detectReason = DetectVersion()
pcall(print, string.format("[AERO.bss] Auto-loaded: %s (%s | PlaceId=%s)", tostring(detectedMode), tostring(detectReason), tostring(game.PlaceId)))
SwitchMode(detectedMode)
