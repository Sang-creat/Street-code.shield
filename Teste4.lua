-- ==========================================
-- SCRIPT: TROLL HUB MOBILE - MASTER (8 ABAS INTEGRADAS - MULTI-ALVO)
-- ==========================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer

-- Remotes (Com verificação segura)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 5)
local InteractGiftRE = Remotes and Remotes:FindFirstChild("InteractGiftRE")
local SpawnVehiclesRE = Remotes and Remotes:FindFirstChild("SpawnVehiclesRE")
local AvatarMainRE = Remotes and Remotes:FindFirstChild("AvatarMainRE")

-- Lista dos itens enviados em rajada para cada alvo selecionado
local FreezeItems = {
    "VacuumCleaner",
    "Toothbrush",
    "TravelBag",
    "Mop",
    "CupCoffee"
}

-- Variáveis de Estado Globais (Toggles - Abas 1 a 5)
local MAX_TARGETS = 4
local selectedTargets = {} -- [UserId] = Player
local selectedTargetPlayer = nil -- Mantido como alvo principal para Abas 4, 5 e LoopGoto

local giftFreezeActive = false
local loopBringActive = false
local kaijuPoseActive = false -- Alterna entre Pose Normal e Pose Arremesso Kaiju
local loopGotoEnabled = false
local activeLoopTarget = nil
local loopTask = nil
local isTeleporting = false

local multiLoopBringConn = nil
local multiLoopBringSteppedConn = nil
local multiFreezeTask = nil
local lastBroughtCFrame = {} -- [UserId] = CFrame

-- Variáveis de Controle Global (8ª Aba - Void, Fling e WalkFling)
getgenv().SelectedTarget = getgenv().SelectedTarget or nil
getgenv().VoidModeActive = getgenv().VoidModeActive or false
getgenv().FlingModeActive = getgenv().FlingModeActive or false

local VOID_POSITION = Vector3.new(0, -450, 0)
local lastTargetPosition = CFrame.new(0, 5, 0)

-- Variáveis do Sistema de Combate / Reach
local reachValue = 5
local boxReachValue = 1000
local handlerValue = 1000

local reachActive = false
local boxReachActive = false
local handlerActive = false

local reachConnection = nil
local boxReachConnection = nil
local handlerConnection = nil

-- Variáveis de Estado da 5ª Aba (Super Ring 1, Super Ring 2, Paintball)
local isTornado1Enabled = false
local tornado1StoppedTime = 0
local tornado1AimConn = nil

local isTornado2Running = false
local isWaitingTornado2 = false

local isPaintballEnabled = false
local paintballStoppedTime = 0
local paintballAimConn = nil

-- Variáveis de Estado da 6ª Aba (Proteções + IY)
local antiVoidActive = false
local antiFlingActive = false
local antiTouchedActive = false

local flyActive = false
local flySpeed = 2
local currentBv = nil

local antiLagActive = false

local espActive = false
local espContainer = nil
local updateConnection = nil

local antiVoidTask = nil
local antiFlingTask = nil
local antiTouchedConn = nil

-- Grupos de Gears (Aba 3)
local GearGroups = {
    {Name = "DEFESA", Color = Color3.fromRGB(52, 152, 219), Gears = {94794847, 236441643, 80661504}, Active = false},
    {Name = "ESPADAS", Color = Color3.fromRGB(231, 76, 60), Gears = {99119240, 93136746, 108158379, 268586231}, Active = false},
    {Name = "1-ATAQUE BÁSICO", Color = Color3.fromRGB(46, 204, 113), Gears = {26017478, 70476425, 1208300505}, Active = false},
    {Name = "2-ATAQUE INDIRETO", Color = Color3.fromRGB(241, 196, 15), Gears = {127506257, 108158379, 70476425}, Active = false},
    {Name = "3-ATAQUE DIRETO OP", Color = Color3.fromRGB(155, 89, 182), Gears = {127506257, 268586231, 1117745433}, Active = false},
    {Name = "INVISIBILIDADE", Color = Color3.fromRGB(149, 165, 166), Special = true, CapaID = 129471121, Active = false}
}

-- Gears Individuais (Aba 7)
local IndividualGears = {
    {Name = "Azure Dragon", Color = Color3.fromRGB(41, 128, 185), ID = 268586231, Active = false},
    {Name = "Espada Biografic", Color = Color3.fromRGB(192, 57, 43), ID = 66416579, Active = false},
    {Name = "Sabre de Luz", Color = Color3.fromRGB(39, 174, 96), ID = 1208300505, Active = false},
    {Name = "Braços de Kaiju", Color = Color3.fromRGB(142, 68, 173), ID = 1117745433, Active = false},
    {Name = "Espada Periastron de Páscoa", Color = Color3.fromRGB(211, 84, 0), ID = 233520257, Active = false}
}

-- Forward declarations
local setMultiLoopBring
local releasePlayerLocalPhysics

-- Remove GUI anterior se já existir
if CoreGui:FindFirstChild("TrollHubMobile") then
    CoreGui.TrollHubMobile:Destroy()
end

-- Criação da ScreenGui principal
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TrollHubMobile"
ScreenGui.Parent = CoreGui
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

-- Botão Flutuante
local ToggleGuiBtn = Instance.new("TextButton", ScreenGui)
ToggleGuiBtn.Size = UDim2.new(0, 60, 0, 35)
ToggleGuiBtn.Position = UDim2.new(0.05, 0, 0.1, 0)
ToggleGuiBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
ToggleGuiBtn.Text = "HUB"
ToggleGuiBtn.TextColor3 = Color3.new(1, 1, 1)
ToggleGuiBtn.Font = Enum.Font.SourceSansBold
ToggleGuiBtn.TextSize = 13
Instance.new("UICorner", ToggleGuiBtn)

-- Janela Principal
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Parent = ScreenGui
MainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
MainFrame.Position = UDim2.new(0.15, 0, 0.15, 0)
MainFrame.Size = UDim2.new(0, 340, 0, 460)
MainFrame.Active = true
MainFrame.Draggable = true

local UICornerMain = Instance.new("UICorner")
UICornerMain.CornerRadius = UDim.new(0, 10)
UICornerMain.Parent = MainFrame

-- Barra Superior
local TopBar = Instance.new("Frame", MainFrame)
TopBar.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
TopBar.Size = UDim2.new(1, 0, 0, 35)
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 10)

local Title = Instance.new("TextLabel", TopBar)
Title.BackgroundTransparency = 1
Title.Position = UDim2.new(0.03, 0, 0, 0)
Title.Size = UDim2.new(0.7, 0, 1, 0)
Title.Font = Enum.Font.SourceSansBold
Title.Text = "Troll Hub - Master Mobile"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 15
Title.TextXAlignment = Enum.TextXAlignment.Left

-- Botão de Encerrar Script (X)
local CloseScriptBtn = Instance.new("TextButton", TopBar)
CloseScriptBtn.Size = UDim2.new(0, 28, 0, 25)
CloseScriptBtn.Position = UDim2.new(1, -32, 0.5, -12)
CloseScriptBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
CloseScriptBtn.Text = "X"
CloseScriptBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseScriptBtn.Font = Enum.Font.SourceSansBold
CloseScriptBtn.TextSize = 14
Instance.new("UICorner", CloseScriptBtn).CornerRadius = UDim.new(0, 6)

CloseScriptBtn.MouseButton1Click:Connect(function()
    giftFreezeActive = false
    loopGotoEnabled = false
    reachActive = false
    boxReachActive = false
    handlerActive = false
    isTornado1Enabled = false
    isTornado2Running = false
    isPaintballEnabled = false
    antiVoidActive = false
    antiFlingActive = false
    antiTouchedActive = false
    flyActive = false
    antiLagActive = false
    espActive = false
    getgenv().VoidModeActive = false
    getgenv().FlingModeActive = false

    if setMultiLoopBring then setMultiLoopBring(false) end
    if multiLoopBringConn then multiLoopBringConn:Disconnect() end
    if multiLoopBringSteppedConn then multiLoopBringSteppedConn:Disconnect() end
    if multiFreezeTask then task.cancel(multiFreezeTask) end
    if reachConnection then reachConnection:Disconnect() end
    if boxReachConnection then boxReachConnection:Disconnect() end
    if handlerConnection then handlerConnection:Disconnect() end
    if tornado1AimConn then tornado1AimConn:Disconnect() end
    if paintballAimConn then paintballAimConn:Disconnect() end
    if antiTouchedConn then antiTouchedConn:Disconnect() end
    if updateConnection then updateConnection:Disconnect() end
    if loopTask then task.cancel(loopTask) end

    if currentBv and currentBv.Parent then currentBv:Destroy() end
    if espContainer then espContainer:Destroy() end

    for _, g in ipairs(GearGroups) do g.Active = false end
    for _, ig in ipairs(IndividualGears) do ig.Active = false end

    local myChar = LocalPlayer.Character
    if myChar then
        local myHum = myChar:FindFirstChildOfClass("Humanoid")
        if myHum then myHum.PlatformStand = false end
    end

    ScreenGui:Destroy()
end)

ToggleGuiBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = not MainFrame.Visible
end)

-- Sistema de Abas
local TabBar = Instance.new("Frame", MainFrame)
TabBar.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
TabBar.Position = UDim2.new(0, 0, 0, 40)
TabBar.Size = UDim2.new(1, 0, 0, 30)

local TabListLayout = Instance.new("UIListLayout", TabBar)
TabListLayout.FillDirection = Enum.FillDirection.Horizontal
TabListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
TabListLayout.Padding = UDim.new(0, 1)

-- Container Geral de Páginas
local PageContainer = Instance.new("Frame", MainFrame)
PageContainer.BackgroundTransparency = 1
PageContainer.Position = UDim2.new(0, 0, 0, 75)
PageContainer.Size = UDim2.new(1, 0, 1, -75)

local function createPage()
    local scroll = Instance.new("ScrollingFrame", PageContainer)
    scroll.BackgroundTransparency = 1
    scroll.Size = UDim2.new(1, 0, 1, 0)
    scroll.CanvasSize = UDim2.new(0, 0, 2, 0)
    scroll.ScrollBarThickness = 4
    scroll.Visible = false
    
    local layout = Instance.new("UIListLayout", scroll)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, 8)
    return scroll, layout
end

local PageAlvo = createPage()
local PageTroll, TrollLayout = createPage()
local PageGears = createPage()
local PageCombat, CombatLayout = createPage()
local PageExtra, ExtraLayout = createPage()
local PageProt, ProtLayout = createPage()
local PageIndiv, IndivLayout = createPage()
local PageFlingVoid, FlingVoidLayout = createPage()
PageAlvo.Visible = true

local function switchPage(targetPage)
    PageAlvo.Visible = false
    PageTroll.Visible = false
    PageGears.Visible = false
    PageCombat.Visible = false
    PageExtra.Visible = false
    PageProt.Visible = false
    PageIndiv.Visible = false
    PageFlingVoid.Visible = false
    targetPage.Visible = true
end

local function createTabButton(name, targetPage)
    local btn = Instance.new("TextButton", TabBar)
    btn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
    btn.Size = UDim2.new(0.12, 0, 0.8, 0)
    btn.Font = Enum.Font.SourceSansBold
    btn.Text = name
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.TextSize = 8
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    
    btn.MouseButton1Click:Connect(function()
        switchPage(targetPage)
    end)
end

createTabButton("1.Alvo", PageAlvo)
createTabButton("2.Troll", PageTroll)
createTabButton("3.Gears", PageGears)
createTabButton("4.Comb", PageCombat)
createTabButton("5.Extra", PageExtra)
createTabButton("6.Prot", PageProt)
createTabButton("7.Indiv", PageIndiv)
createTabButton("8.Void", PageFlingVoid)

-- ================= FUNÇÃO DE RAJADA DE ITENS (4+1 ITENS POR ALVO) =================
local function sendItemBurstToPlayer(plr)
    if not InteractGiftRE or not plr or plr.Parent ~= Players or not plr.UserId then return end
    task.spawn(function()
        for _, toolId in ipairs(FreezeItems) do
            if not plr or plr.Parent ~= Players then break end
            pcall(function()
                InteractGiftRE:FireServer({
                    GiftBox = "UAV",
                    TargetUserId = plr.UserId,
                    Action = "GiveGift",
                    ToolId = toolId
                })
            end)
            task.wait(0.05)
        end
    end)
end

-- ================= PAGE 1: SELEÇÃO DE MÚLTIPLOS ALVOS (ATÉ 4) =================
local function createSectionTitle(parent, text)
    local lbl = Instance.new("TextLabel", parent)
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.new(0.9, 0, 0, 25)
    lbl.Font = Enum.Font.SourceSansBold
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(200, 100, 100)
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
end

createSectionTitle(PageAlvo, "Alvos Selecionados (Máx. 4 - Envia Kit ao Marcar):")

local TargetDisplay = Instance.new("TextLabel", PageAlvo)
TargetDisplay.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
TargetDisplay.Size = UDim2.new(0.9, 0, 0, 38)
TargetDisplay.Font = Enum.Font.SourceSansBold
TargetDisplay.Text = "Nenhum alvo selecionado (0/4)"
TargetDisplay.TextColor3 = Color3.fromRGB(255, 255, 100)
TargetDisplay.TextSize = 11
TargetDisplay.TextWrapped = true
Instance.new("UICorner", TargetDisplay).CornerRadius = UDim.new(0, 6)

local ClearTargetsBtn = Instance.new("TextButton", PageAlvo)
ClearTargetsBtn.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
ClearTargetsBtn.Size = UDim2.new(0.9, 0, 0, 26)
ClearTargetsBtn.Font = Enum.Font.SourceSansBold
ClearTargetsBtn.Text = "Limpar Todos os Alvos"
ClearTargetsBtn.TextColor3 = Color3.new(1, 1, 1)
ClearTargetsBtn.TextSize = 12
Instance.new("UICorner", ClearTargetsBtn).CornerRadius = UDim.new(0, 6)

createSectionTitle(PageAlvo, "Lista de Jogadores (Toque p/ Marcar + Enviar Kit):")

local PlayerListScroll = Instance.new("ScrollingFrame", PageAlvo)
PlayerListScroll.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
PlayerListScroll.Size = UDim2.new(0.9, 0, 0, 230)
PlayerListScroll.CanvasSize = UDim2.new(0, 0, 2, 0)
PlayerListScroll.ScrollBarThickness = 4
Instance.new("UICorner", PlayerListScroll).CornerRadius = UDim.new(0, 6)

local UIListPlayers = Instance.new("UIListLayout", PlayerListScroll)
UIListPlayers.SortOrder = Enum.SortOrder.LayoutOrder
UIListPlayers.Padding = UDim.new(0, 4)

local function getSelectedList()
    local list = {}
    for userId, plr in pairs(selectedTargets) do
        if plr and plr.Parent == Players then
            table.insert(list, plr)
        else
            selectedTargets[userId] = nil
        end
    end
    return list
end

local function syncPrimaryTargetAndDisplay()
    local list = getSelectedList()
    selectedTargetPlayer = list[1]
    activeLoopTarget = list[1]
    getgenv().SelectedTarget = list[1]

    if #list == 0 then
        TargetDisplay.Text = "Nenhum alvo selecionado (0/" .. MAX_TARGETS .. ")"
    else
        local names = {}
        for _, plr in ipairs(list) do
            table.insert(names, plr.Name)
        end
        TargetDisplay.Text = "Alvos (" .. #list .. "/" .. MAX_TARGETS .. "): " .. table.concat(names, ", ")
    end
end

local function refreshPlayerList()
    for _, child in ipairs(PlayerListScroll:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end

    syncPrimaryTargetAndDisplay()

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local pBtn = Instance.new("TextButton", PlayerListScroll)
            local isSelected = selectedTargets[plr.UserId] ~= nil
            pBtn.BackgroundColor3 = isSelected and Color3.fromRGB(40, 140, 60) or Color3.fromRGB(50, 50, 60)
            pBtn.Size = UDim2.new(1, -4, 0, 30)
            pBtn.Font = Enum.Font.SourceSansBold
            pBtn.Text = (isSelected and " [✓] " or " ") .. plr.Name .. " (ID: " .. plr.UserId .. ")"
            pBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            pBtn.TextSize = 12
            pBtn.TextXAlignment = Enum.TextXAlignment.Left
            Instance.new("UICorner", pBtn).CornerRadius = UDim.new(0, 4)
            
            pBtn.MouseButton1Click:Connect(function()
                if selectedTargets[plr.UserId] then
                    local removedPlr = selectedTargets[plr.UserId]
                    selectedTargets[plr.UserId] = nil
                    if releasePlayerLocalPhysics then
                        releasePlayerLocalPhysics(removedPlr)
                    end
                    pBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
                    pBtn.Text = " " .. plr.Name .. " (ID: " .. plr.UserId .. ")"
                else
                    local currentCount = #getSelectedList()
                    if currentCount >= MAX_TARGETS then
                        TargetDisplay.Text = "LIMITE: Máximo de " .. MAX_TARGETS .. " alvos atingido!"
                        return
                    end
                    selectedTargets[plr.UserId] = plr
                    pBtn.BackgroundColor3 = Color3.fromRGB(40, 140, 60)
                    pBtn.Text = " [✓] " .. plr.Name .. " (ID: " .. plr.UserId .. ")"
                    
                    -- Envia imediatamente a rajada de itens (VacuumCleaner, Toothbrush, TravelBag, Mop, CupCoffee)
                    sendItemBurstToPlayer(plr)
                end
                syncPrimaryTargetAndDisplay()
            end)
        end
    end

    PlayerListScroll.CanvasSize = UDim2.new(0, 0, 0, UIListPlayers.AbsoluteContentSize.Y + 10)
end

ClearTargetsBtn.MouseButton1Click:Connect(function()
    for _, plr in pairs(selectedTargets) do
        if releasePlayerLocalPhysics then
            releasePlayerLocalPhysics(plr)
        end
    end
    selectedTargets = {}
    refreshPlayerList()
end)

refreshPlayerList()
Players.PlayerAdded:Connect(refreshPlayerList)
Players.PlayerRemoving:Connect(function(plr)
    if selectedTargets[plr.UserId] then
        selectedTargets[plr.UserId] = nil
    end
    lastBroughtCFrame[plr.UserId] = nil
    refreshPlayerList()
end)

-- ================= PAGE 2: FUNÇÕES DE TROLL E TELEPORTE (MULTI-ALVO) =================
createSectionTitle(PageTroll, "Controles de Troller e Alvos:")

local function tweenTeleportTo(targetCFrame)
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root or isTeleporting then return end

    isTeleporting = true
    local noclip = RunService.Stepped:Connect(function()
        if char and char.Parent then
            for _, p in ipairs(char:GetDescendants()) do 
                if p:IsA("BasePart") then p.CanCollide = false end 
            end
        end
    end)

    local distance = (root.Position - targetCFrame.Position).Magnitude
    local tweenTime = math.clamp(distance / 400, 0.1, 15)
    local tween = TweenService:Create(root, TweenInfo.new(tweenTime, Enum.EasingStyle.Linear), {CFrame = targetCFrame})
    tween:Play()
    pcall(function() tween.Completed:Wait() end)

    if noclip then noclip:Disconnect() end
    isTeleporting = false
end

local function startLoopGoto()
    if loopTask then task.cancel(loopTask) end
    loopTask = task.spawn(function()
        while loopGotoEnabled do
            local target = activeLoopTarget or getSelectedList()[1]
            if not target then
                task.wait(0.5)
            else
                local tChar = target.Character
                local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
                if tRoot then
                    tweenTeleportTo(tRoot.CFrame + Vector3.new(0, 3, 0))
                end
                task.wait(0.5)
            end
        end
    end)
end

local LoopGotoBtn = Instance.new("TextButton", PageTroll)
LoopGotoBtn.BackgroundColor3 = Color3.fromRGB(120, 0, 0)
LoopGotoBtn.Size = UDim2.new(0.9, 0, 0, 36)
LoopGotoBtn.Font = Enum.Font.SourceSansBold
LoopGotoBtn.Text = "LoopGoto (1º Alvo): DESLIGADO"
LoopGotoBtn.TextColor3 = Color3.new(1, 1, 1)
LoopGotoBtn.TextSize = 13
Instance.new("UICorner", LoopGotoBtn).CornerRadius = UDim.new(0, 6)

LoopGotoBtn.MouseButton1Click:Connect(function()
    if #getSelectedList() == 0 then
        TargetDisplay.Text = "ERRO: Selecione pelo menos 1 alvo na Aba 1!"
        return
    end
    loopGotoEnabled = not loopGotoEnabled
    if loopGotoEnabled then
        LoopGotoBtn.Text = "LoopGoto (1º Alvo): LIGADO"
        LoopGotoBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
        activeLoopTarget = getSelectedList()[1]
        startLoopGoto()
    else
        LoopGotoBtn.Text = "LoopGoto (1º Alvo): DESLIGADO"
        LoopGotoBtn.BackgroundColor3 = Color3.fromRGB(120, 0, 0)
        if loopTask then task.cancel(loopTask) loopTask = nil end
    end
end)

-- Multi-FreezeLoop (Dispara o kit com os 4 itens + café continuamente para os alvos selecionados)
local function setMultiFreezeLoop(active)
    giftFreezeActive = active
    if multiFreezeTask then
        task.cancel(multiFreezeTask)
        multiFreezeTask = nil
    end
    if not active or not InteractGiftRE then return end

    multiFreezeTask = task.spawn(function()
        while giftFreezeActive do
            local targets = getSelectedList()
            if #targets == 0 then
                task.wait(0.3)
            else
                -- Prioriza o alvo principal em combate se estiver na lista
                local ordered = {}
                if selectedTargetPlayer and selectedTargets[selectedTargetPlayer.UserId] then
                    table.insert(ordered, selectedTargetPlayer)
                end
                for _, plr in ipairs(targets) do
                    if plr ~= selectedTargetPlayer then
                        table.insert(ordered, plr)
                    end
                end

                for _, plr in ipairs(ordered) do
                    if not giftFreezeActive then break end
                    sendItemBurstToPlayer(plr)
                    task.wait(0.3)
                end
                task.wait(1.5)
            end
        end
    end)
end

local FreezeToggleBtn = Instance.new("TextButton", PageTroll)
FreezeToggleBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
FreezeToggleBtn.Size = UDim2.new(0.9, 0, 0, 36)
FreezeToggleBtn.Font = Enum.Font.SourceSansBold
FreezeToggleBtn.Text = "Multi-Freeze Loop (Kit 5 Itens): OFF"
FreezeToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
FreezeToggleBtn.TextSize = 13
Instance.new("UICorner", FreezeToggleBtn).CornerRadius = UDim.new(0, 6)

FreezeToggleBtn.MouseButton1Click:Connect(function()
    if #getSelectedList() == 0 then
        TargetDisplay.Text = "ERRO: Selecione pelo menos 1 alvo na Aba 1!"
        return
    end

    local nextState = not giftFreezeActive
    if nextState then
        FreezeToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 180, 50)
        FreezeToggleBtn.Text = "Multi-Freeze Loop (Kit 5 Itens): ON"
        setMultiFreezeLoop(true)
    else
        FreezeToggleBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
        FreezeToggleBtn.Text = "Multi-Freeze Loop (Kit 5 Itens): OFF"
        setMultiFreezeLoop(false)
    end
end)

-- Multi-LoopBring (Pose Normal 2.5s ou Pose Arremesso Kaiju 1.2Y / -2.8Z / -25° + no-clip no Stepped)
releasePlayerLocalPhysics = function(plr)
    if not plr then return end
    local tChar = plr.Character
    if not tChar then return end
    pcall(function()
        for _, part in ipairs(tChar:GetDescendants()) do
            if part:IsA("BasePart") then
                part.AssemblyLinearVelocity = Vector3.zero
                part.AssemblyAngularVelocity = Vector3.zero
                part.Velocity = Vector3.zero
                part.RotVelocity = Vector3.zero
            end
        end
        local hum = tChar:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.PlatformStand = false
        end
    end)
    lastBroughtCFrame[plr.UserId] = nil
end

local function applyNoCollideToCharacter(char)
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
            part.AssemblyAngularVelocity = Vector3.zero
            part.RotVelocity = Vector3.zero
        end
    end
end

local LoopBringBtn = Instance.new("TextButton", PageTroll)
LoopBringBtn.BackgroundColor3 = Color3.fromRGB(180, 100, 50)
LoopBringBtn.Size = UDim2.new(0.9, 0, 0, 36)
LoopBringBtn.Font = Enum.Font.SourceSansBold
LoopBringBtn.Text = "Multi-LoopBring (Fantasmas): OFF"
LoopBringBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
LoopBringBtn.TextSize = 13
Instance.new("UICorner", LoopBringBtn).CornerRadius = UDim.new(0, 6)

-- Seletor rápido de Pose (Normal vs. Arremesso Kaiju / Void)
local PoseModeBtn = Instance.new("TextButton", PageTroll)
PoseModeBtn.BackgroundColor3 = Color3.fromRGB(55, 95, 140)
PoseModeBtn.Size = UDim2.new(0.9, 0, 0, 34)
PoseModeBtn.Font = Enum.Font.SourceSansBold
PoseModeBtn.Text = "Pose LoopBring: NORMAL (0, 0, -2.5)"
PoseModeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
PoseModeBtn.TextSize = 12
Instance.new("UICorner", PoseModeBtn).CornerRadius = UDim.new(0, 6)

PoseModeBtn.MouseButton1Click:Connect(function()
    kaijuPoseActive = not kaijuPoseActive
    if kaijuPoseActive then
        PoseModeBtn.BackgroundColor3 = Color3.fromRGB(142, 68, 173)
        PoseModeBtn.Text = "Pose LoopBring: KAIJU VOID (+1.2Y | -25°)"
    else
        PoseModeBtn.BackgroundColor3 = Color3.fromRGB(55, 95, 140)
        PoseModeBtn.Text = "Pose LoopBring: NORMAL (0, 0, -2.5)"
    end
end)

setMultiLoopBring = function(active)
    loopBringActive = active
    if multiLoopBringConn then
        multiLoopBringConn:Disconnect()
        multiLoopBringConn = nil
    end
    if multiLoopBringSteppedConn then
        multiLoopBringSteppedConn:Disconnect()
        multiLoopBringSteppedConn = nil
    end

    if not active then
        for userId, plr in pairs(selectedTargets) do
            releasePlayerLocalPhysics(plr)
        end
        table.clear(lastBroughtCFrame)
        LoopBringBtn.BackgroundColor3 = Color3.fromRGB(180, 100, 50)
        LoopBringBtn.Text = "Multi-LoopBring (Fantasmas): OFF"
        return
    end

    multiLoopBringSteppedConn = RunService.Stepped:Connect(function()
        if not loopBringActive then return end
        for _, plr in pairs(selectedTargets) do
            if plr and plr.Parent == Players and plr.Character then
                pcall(function()
                    applyNoCollideToCharacter(plr.Character)
                end)
            end
        end
    end)

    multiLoopBringConn = RunService.Heartbeat:Connect(function()
        if not loopBringActive then return end

        local mChar = LocalPlayer.Character
        local myHRP = mChar and mChar:FindFirstChild("HumanoidRootPart")
        if not myHRP then return end

        local targetCFrame
        if kaijuPoseActive then
            targetCFrame = myHRP.CFrame * CFrame.new(0, 1.2, -2.8) * CFrame.Angles(math.rad(-25), 0, 0)
        else
            targetCFrame = myHRP.CFrame * CFrame.new(0, 0, -2.5)
        end

        for _, plr in pairs(selectedTargets) do
            if plr and plr.Parent == Players then
                local tChar = plr.Character
                local targetHRP = tChar and tChar:FindFirstChild("HumanoidRootPart")
                if targetHRP then
                    pcall(function()
                        applyNoCollideToCharacter(tChar)
                        targetHRP.CFrame = targetCFrame
                        targetHRP.AssemblyLinearVelocity = Vector3.zero
                        targetHRP.AssemblyAngularVelocity = Vector3.zero
                        targetHRP.Velocity = Vector3.zero
                        lastBroughtCFrame[plr.UserId] = targetCFrame
                    end)
                end
            end
        end
    end)
end

LoopBringBtn.MouseButton1Click:Connect(function()
    if #getSelectedList() == 0 then
        TargetDisplay.Text = "ERRO: Selecione pelo menos 1 alvo na Aba 1!"
        return
    end

    local nextState = not loopBringActive
    if nextState then
        LoopBringBtn.BackgroundColor3 = Color3.fromRGB(50, 180, 50)
        LoopBringBtn.Text = "Multi-LoopBring (Fantasmas): ON"
        setMultiLoopBring(true)
    else
        setMultiLoopBring(false)
    end
end)

local SpawnCarBtn = Instance.new("TextButton", PageTroll)
SpawnCarBtn.BackgroundColor3 = Color3.fromRGB(60, 100, 180)
SpawnCarBtn.Size = UDim2.new(0.9, 0, 0, 36)
SpawnCarBtn.Font = Enum.Font.SourceSansBold
SpawnCarBtn.Text = "Spawnar Carro (GTA_Car_10)"
SpawnCarBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SpawnCarBtn.TextSize = 13
Instance.new("UICorner", SpawnCarBtn).CornerRadius = UDim.new(0, 6)

SpawnCarBtn.MouseButton1Click:Connect(function()
    if SpawnVehiclesRE then
        pcall(function() SpawnVehiclesRE:FireServer("GTA_Car_10") end)
    end
end)

-- ================= PAGE 3: HUB DE GEARS =================
createSectionTitle(PageGears, "Gerenciador Automático de Gears:")

local function deactivateAllExcept(currentGroup)
    for _, g in ipairs(GearGroups) do
        if g.Name ~= currentGroup.Name and g.Active then
            g.Active = false
        end
    end
end

local function startGearsLoop(g)
    task.spawn(function()
        while g.Active do
            for _, id in ipairs(g.Gears) do
                if not g.Active then break end
                if AvatarMainRE then
                    pcall(function() AvatarMainRE:FireServer({["id"] = id, ["event"] = "equip", ["equiptype"] = "Gear"}) end)
                end
                task.wait(0.2)
            end
            task.wait(5)
        end
    end)
end

local function executeInvisBug(g)
    task.spawn(function()
        if not g.Active then return end
        local char = LocalPlayer.Character
        if char then
            local ff = char:FindFirstChild("ForceField")
            while ff and g.Active do
                task.wait(0.5)
                ff = char:FindFirstChild("ForceField")
            end
        end
        if not g.Active or not AvatarMainRE then return end
        task.wait(0.5)
        if not g.Active then return end

        pcall(function() AvatarMainRE:FireServer({["id"] = g.CapaID, ["event"] = "equip", ["equiptype"] = "Gear"}) end)
        
        local elapsed = 0
        while elapsed < 2.0 and g.Active do
            task.wait(0.1)
            elapsed = elapsed + 0.1
        end

        if g.Active then
            pcall(function() AvatarMainRE:FireServer({["id"] = g.CapaID, ["event"] = "unequip", ["equiptype"] = "Gear"}) end)
        end
    end)
end

for _, g in ipairs(GearGroups) do
    local GearContainer = Instance.new("Frame", PageGears)
    GearContainer.BackgroundTransparency = 1
    GearContainer.Size = UDim2.new(0.9, 0, 0, 42)

    local btn = Instance.new("TextButton", GearContainer)
    btn.BackgroundColor3 = g.Color
    btn.Size = UDim2.new(0.72, 0, 1, 0)
    btn.Font = Enum.Font.SourceSansBold
    btn.Text = g.Name
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.TextSize = 11
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local toggleKey = Instance.new("TextButton", GearContainer)
    toggleKey.BackgroundColor3 = Color3.fromRGB(120, 0, 0)
    toggleKey.Position = UDim2.new(0.76, 0, 0, 0)
    toggleKey.Size = UDim2.new(0.24, 0, 1, 0)
    toggleKey.Font = Enum.Font.SourceSansBold
    toggleKey.Text = "OFF"
    toggleKey.TextColor3 = Color3.new(1, 1, 1)
    toggleKey.TextSize = 12
    Instance.new("UICorner", toggleKey).CornerRadius = UDim.new(0, 6)

    local function updateKeyVisual()
        if g.Active then
            toggleKey.Text = "ON"
            toggleKey.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
        else
            toggleKey.Text = "OFF"
            toggleKey.BackgroundColor3 = Color3.fromRGB(120, 0, 0)
        end
    end

    local function toggleGroupState()
        g.Active = not g.Active
        if g.Active then
            deactivateAllExcept(g)
            if g.Special then executeInvisBug(g) else startGearsLoop(g) end
        else
            if g.Special and AvatarMainRE then
                pcall(function() AvatarMainRE:FireServer({["id"] = g.CapaID, ["event"] = "unequip", ["equiptype"] = "Gear"}) end)
            end
        end
        updateKeyVisual()
    end

    btn.MouseButton1Click:Connect(toggleGroupState)
    toggleKey.MouseButton1Click:Connect(toggleGroupState)
end

-- ================= PAGE 4: COMBATE / REACH CONTROLLER =================
createSectionTitle(PageCombat, "Configurações de Combate e Alcance:")

local function safeFireTouch(handle, hrp)
    if firetouchinterest then
        pcall(function()
            firetouchinterest(handle, hrp, 0)
            firetouchinterest(handle, hrp, 1)
        end)
    else
        pcall(function()
            if handle and hrp then
                handle.CFrame = hrp.CFrame
            end
        end)
    end
end

local function getEquippedTool()
    local character = LocalPlayer.Character
    if character then
        return character:FindFirstChildOfClass("Tool")
    end
    return nil
end

local function startReach()
    if reachConnection then reachConnection:Disconnect() end
    reachConnection = RunService.Heartbeat:Connect(function()
        if not reachActive then return end
        local tool = getEquippedTool()
        if tool and tool:FindFirstChild("Handle") then
            local handle = tool.Handle
            for _, p in pairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    local hrp = p.Character.HumanoidRootPart
                    local distance = (handle.Position - hrp.Position).Magnitude
                    if distance <= reachValue then
                        safeFireTouch(handle, hrp)
                    end
                end
            end
        end
    end)
end

local function startBoxReach()
    if boxReachConnection then boxReachConnection:Disconnect() end
    boxReachConnection = RunService.Heartbeat:Connect(function()
        if not boxReachActive then return end
        local tool = getEquippedTool()
        if tool and tool:FindFirstChild("Handle") then
            local handle = tool.Handle
            for _, p in pairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    local hrp = p.Character.HumanoidRootPart
                    local distance = (handle.Position - hrp.Position).Magnitude
                    if distance <= boxReachValue then
                        safeFireTouch(handle, hrp)
                    end
                end
            end
        end
    end)
end

local function startHandlerSkill()
    if handlerConnection then handlerConnection:Disconnect() end
    handlerConnection = RunService.Heartbeat:Connect(function()
        if not handlerActive then return end
        local tool = getEquippedTool()
        if tool and tool:FindFirstChild("Handle") and selectedTargetPlayer and selectedTargetPlayer.Parent then
            local targetChar = selectedTargetPlayer.Character
            if targetChar and targetChar:FindFirstChild("HumanoidRootPart") then
                local handle = tool.Handle
                local hrp = targetChar.HumanoidRootPart
                local distance = (handle.Position - hrp.Position).Magnitude
                if distance <= handlerValue then
                    safeFireTouch(handle, hrp)
                end
            end
        end
    end)
end

local function createCombatRow(nameLabel, defaultValue, toggleCallback, textCallback)
    local RowFrame = Instance.new("Frame", PageCombat)
    RowFrame.Size = UDim2.new(0.9, 0, 0, 50)
    RowFrame.BackgroundTransparency = 1
    
    local Label = Instance.new("TextLabel", RowFrame)
    Label.Size = UDim2.new(0.5, 0, 1, 0)
    Label.Text = nameLabel
    Label.TextColor3 = Color3.fromRGB(240, 240, 240)
    Label.Font = Enum.Font.SourceSansBold
    Label.TextSize = 13
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.BackgroundTransparency = 1
    
    local TextBox = Instance.new("TextBox", RowFrame)
    TextBox.Size = UDim2.new(0, 65, 0, 32)
    TextBox.Position = UDim2.new(0.52, 0, 0.15, 0)
    TextBox.BackgroundColor3 = Color3.fromRGB(45, 50, 60)
    TextBox.Text = tostring(defaultValue)
    TextBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    TextBox.Font = Enum.Font.SourceSans
    TextBox.TextSize = 13
    Instance.new("UICorner", TextBox).CornerRadius = UDim.new(0, 4)
    
    TextBox.FocusLost:Connect(function()
        local num = tonumber(TextBox.Text)
        if num then
            textCallback(num)
        end
    end)
    
    local ToggleBtn = Instance.new("TextButton", RowFrame)
    ToggleBtn.Size = UDim2.new(0, 85, 0, 32)
    ToggleBtn.Position = UDim2.new(0.74, 0, 0.15, 0)
    ToggleBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    ToggleBtn.Text = "OFF"
    ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    ToggleBtn.Font = Enum.Font.SourceSansBold
    ToggleBtn.TextSize = 12
    Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 4)
    
    local activeState = false
    ToggleBtn.MouseButton1Click:Connect(function()
        if nameLabel:find("Handler") and not selectedTargetPlayer then
            TargetDisplay.Text = "ERRO: Selecione um alvo na Aba 1!"
            return
        end
        
        activeState = not activeState
        if activeState then
            ToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 160, 80)
            ToggleBtn.Text = "ON"
        else
            ToggleBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
            ToggleBtn.Text = "OFF"
        end
        toggleCallback(activeState)
    end)
end

createCombatRow("Reach Padrão", reachValue, function(state)
    reachActive = state
    if state then startReach() end
end, function(val)
    reachValue = val
end)

createCombatRow("Box Reach", boxReachValue, function(state)
    boxReachActive = state
    if state then startBoxReach() end
end, function(val)
    boxReachValue = val
end)

createCombatRow("Handler Skill", handlerValue, function(state)
    handlerActive = state
    if state then startHandlerSkill() end
end, function(val)
    handlerValue = val
end)

-- ================= PAGE 5: FUNÇÕES EXTRAS =================
createSectionTitle(PageExtra, "Funções Especiais (Dependem da Aba 1):")

local function equipGearTornado1()
    if AvatarMainRE then
        pcall(function()
            AvatarMainRE:FireServer({
                ["id"] = 102705454,
                ["event"] = "equip",
                ["equiptype"] = "Gear"
            })
        end)
    end
end

if tornado1AimConn then tornado1AimConn:Disconnect() end
tornado1AimConn = RunService.RenderStepped:Connect(function(dt)
    if isTornado1Enabled and selectedTargetPlayer and selectedTargetPlayer.Character then
        local targetChar = selectedTargetPlayer.Character
        local targetRoot = targetChar:FindFirstChild("HumanoidRootPart")
        local myChar = LocalPlayer.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local humanoid = myChar and myChar:FindFirstChildOfClass("Humanoid")
        
        if targetRoot and myRoot and humanoid then
            local isMoving = humanoid.MoveDirection.Magnitude > 0.1
            if isMoving then
                tornado1StoppedTime = 0
            else
                tornado1StoppedTime = tornado1StoppedTime + dt
                if tornado1StoppedTime >= 0.5 then
                    local currentPos = myRoot.Position
                    local lookAtPos = Vector3.new(targetRoot.Position.X, currentPos.Y, targetRoot.Position.Z)
                    if (lookAtPos - currentPos).Magnitude > 1 then
                        local targetCFrame = CFrame.lookAt(currentPos, lookAtPos)
                        myRoot.CFrame = myRoot.CFrame:Lerp(targetCFrame, math.clamp(dt * 6, 0, 1))
                    end
                end
            end
        end
    else
        tornado1StoppedTime = 0
    end
end)

local function startTornado1Routine()
    task.spawn(function()
        while isTornado1Enabled do
            local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
            local humanoid = char:WaitForChild("Humanoid", 5)
            
            if humanoid then
                task.wait(1.5)
                if not isTornado1Enabled then break end
                
                equipGearTornado1()
                task.wait(1)
                
                while isTornado1Enabled and humanoid.Health > 0 and LocalPlayer.Character == char do
                    local currentTool = char:FindFirstChildOfClass("Tool")
                    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
                    
                    local hasGear = false
                    if currentTool then
                        hasGear = true
                    elseif backpack then
                        for _, item in ipairs(backpack:GetChildren()) do
                            if item:IsA("Tool") then
                                hasGear = true
                                break
                            end
                        end
                    end
                    
                    if not hasGear then
                        equipGearTornado1()
                    end
                    
                    task.wait(2)
                    if not isTornado1Enabled or humanoid.Health <= 0 or LocalPlayer.Character ~= char then break end
                    
                    currentTool = char:FindFirstChildOfClass("Tool")
                    if currentTool then
                        currentTool:Activate()
                    end
                    
                    task.spawn(function()
                        local radius = 10 
                        local angle = tick() * 5 

                        for _, obj in ipairs(Workspace:GetChildren()) do
                            if (obj.Name == "TornadoMesh" or obj:FindFirstChild("TornadoMesh")) and not obj:GetAttribute("CircularSet") then
                                obj:SetAttribute("CircularSet", true)
                                local myChar = LocalPlayer.Character
                                local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
                                
                                if myRoot and obj:IsA("BasePart") then
                                    local offsetX = math.cos(angle) * radius
                                    local offsetZ = math.sin(angle) * radius
                                    local targetPos = myRoot.Position + Vector3.new(offsetX, 0, offsetZ)
                                    obj.CFrame = CFrame.new(targetPos)
                                end

                                local mesh = obj:FindFirstChild("Mesh") or obj:FindFirstChildWhichIsA("SpecialMesh")
                                if mesh and not mesh:GetAttribute("ScaledCustom") then
                                    mesh:SetAttribute("ScaledCustom", true)
                                    mesh.Scale = Vector3.new(7, 9, 7)
                                end
                            end
                        end
                    end)
                end
            end
            
            if isTornado1Enabled and humanoid then
                pcall(function()
                    humanoid.Died:Wait()
                end)
            end
            task.wait(1)
        end
    end)
end

-- Super Ring 2
local GEAR_ID_2 = 127506257
local GEAR_NAME_STR_2 = "Gear" .. GEAR_ID_2

local function equipGearTornado2()
    if not AvatarMainRE then return end
    local args = {
        [1] = {
            ["id"] = GEAR_ID_2,
            ["event"] = "equip",
            ["equiptype"] = "Gear"
        }
    }
    pcall(function()
        AvatarMainRE:FireServer(unpack(args))
    end)
end

local function fireGearPower2()
    local character = LocalPlayer.Character
    if character and character:FindFirstChild(GEAR_NAME_STR_2) then
        local gearItem = character[GEAR_NAME_STR_2]
        local remoteEvent = gearItem:FindFirstChild("RemoteEvent")
        if remoteEvent then
            pcall(function()
                remoteEvent:FireServer("DO THE THING!!!")
            end)
        end
    end
end

local function aimAtTarget2(targetPlayer)
    pcall(function()
        local char = LocalPlayer.Character
        local targetChar = targetPlayer and targetPlayer.Character
        if char and targetChar then
            local rootPart = char:FindFirstChild("HumanoidRootPart")
            local targetRoot = targetChar:FindFirstChild("HumanoidRootPart") or targetChar:FindFirstChild("Head")
            
            if rootPart and targetRoot then
                local targetPos = targetRoot.Position
                local currentPos = rootPart.Position
                local lookAtPos = Vector3.new(targetPos.X, currentPos.Y, targetPos.Z)
                rootPart.CFrame = CFrame.new(currentPos, lookAtPos)
            end
        end
    end)
end

task.spawn(function()
    while true do
        task.wait(2)
        if isTornado2Running then
            local char = LocalPlayer.Character
            if char and not char:FindFirstChild(GEAR_NAME_STR_2) then
                equipGearTornado2()
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(0.3)
        if isTornado2Running and selectedTargetPlayer and selectedTargetPlayer.Character and not isWaitingTornado2 then
            local char = LocalPlayer.Character
            if char and char:FindFirstChild(GEAR_NAME_STR_2) then
                isWaitingTornado2 = true
                aimAtTarget2(selectedTargetPlayer)
                task.wait(0.1)
                fireGearPower2()
                
                local waitTime = 0
                while waitTime < 1.3 and isTornado2Running do
                    task.wait(0.1)
                    waitTime = waitTime + 0.1
                end
                isWaitingTornado2 = false
            end
        end
    end
end)

-- Paintball
local GEAR_ID_PB = 26017478

local function equipGearPaintball()
    if AvatarMainRE then
        pcall(function()
            AvatarMainRE:FireServer({
                ["id"] = GEAR_ID_PB,
                ["event"] = "equip",
                ["equiptype"] = "Gear"
            })
        end)
    end
end

if paintballAimConn then paintballAimConn:Disconnect() end
paintballAimConn = RunService.RenderStepped:Connect(function(dt)
    if isPaintballEnabled and selectedTargetPlayer and selectedTargetPlayer.Character then
        local targetChar = selectedTargetPlayer.Character
        local targetRoot = targetChar:FindFirstChild("HumanoidRootPart")
        local myChar = LocalPlayer.Character
        local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local humanoid = myChar and myChar:FindFirstChildOfClass("Humanoid")
        
        if targetRoot and myRoot and humanoid then
            local isMoving = humanoid.MoveDirection.Magnitude > 0.1
            if isMoving then
                paintballStoppedTime = 0
            else
                paintballStoppedTime = paintballStoppedTime + dt
                if paintballStoppedTime >= 0.5 then
                    local currentPos = myRoot.Position
                    local lookAtPos = Vector3.new(targetRoot.Position.X, currentPos.Y, targetRoot.Position.Z)
                    if (lookAtPos - currentPos).Magnitude > 1 then
                        local targetCFrame = CFrame.lookAt(currentPos, lookAtPos)
                        myRoot.CFrame = myRoot.CFrame:Lerp(targetCFrame, math.clamp(dt * 6, 0, 1))
                    end
                end
            end
        end
    else
        paintballStoppedTime = 0
    end
end)

local function startPaintballRoutine()
    task.spawn(function()
        while isPaintballEnabled do
            local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
            local humanoid = char:WaitForChild("Humanoid", 5)
            
            if humanoid then
                task.wait(1.5)
                if not isPaintballEnabled then break end
                
                equipGearPaintball()
                task.wait(1)
                
                while isPaintballEnabled and humanoid.Health > 0 and LocalPlayer.Character == char do
                    task.wait(0.1)
                    if not isPaintballEnabled or humanoid.Health <= 0 or LocalPlayer.Character ~= char then break end
                    
                    if selectedTargetPlayer and selectedTargetPlayer.Character then
                        local targetRoot = selectedTargetPlayer.Character:FindFirstChild("HumanoidRootPart")
                        local gearTool = nil
                        
                        for _, item in ipairs(char:GetChildren()) do
                            if item:IsA("Tool") and (item.Name:match(tostring(GEAR_ID_PB)) or item:FindFirstChild("WeaponEvent")) then
                                gearTool = item
                                break
                            end
                        end
                        
                        if not gearTool then
                            gearTool = char:FindFirstChildOfClass("Tool")
                        end
                        
                        if targetRoot and gearTool then
                            local weaponEvent = gearTool:FindFirstChild("WeaponEvent")
                            if weaponEvent then
                                pcall(function()
                                    weaponEvent:FireServer(targetRoot.Position)
                                end)
                            end
                        end
                    end
                end
            end
            
            if isPaintballEnabled and humanoid then
                pcall(function()
                    humanoid.Died:Wait()
                end)
            end
            task.wait(2)
            if isPaintballEnabled then
                equipGearPaintball()
            end
        end
    end)
end

local function createExtraRow(nameLabel, toggleCallback)
    local RowFrame = Instance.new("Frame", PageExtra)
    RowFrame.Size = UDim2.new(0.9, 0, 0, 42)
    RowFrame.BackgroundTransparency = 1
    
    local Label = Instance.new("TextLabel", RowFrame)
    Label.Size = UDim2.new(0.55, 0, 1, 0)
    Label.Text = nameLabel
    Label.TextColor3 = Color3.fromRGB(240, 240, 240)
    Label.Font = Enum.Font.SourceSansBold
    Label.TextSize = 13
    Label.TextXAlignment = Enum.TextXAlignment.Left
    Label.BackgroundTransparency = 1
    
    local ToggleBtn = Instance.new("TextButton", RowFrame)
    ToggleBtn.Size = UDim2.new(0, 110, 0, 34)
    ToggleBtn.Position = UDim2.new(0.58, 0, 0.1, 0)
    ToggleBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    ToggleBtn.Text = "OFF"
    ToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    ToggleBtn.Font = Enum.Font.SourceSansBold
    ToggleBtn.TextSize = 12
    Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 6)
    
    local activeState = false
    ToggleBtn.MouseButton1Click:Connect(function()
        if not selectedTargetPlayer then
            TargetDisplay.Text = "ERRO: Selecione um alvo na Aba 1!"
            return
        end
        
        activeState = not activeState
        if activeState then
            ToggleBtn.BackgroundColor3 = Color3.fromRGB(50, 160, 80)
            ToggleBtn.Text = "ON"
        else
            ToggleBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
            ToggleBtn.Text = "OFF"
        end
        toggleCallback(activeState)
    end)
end

createExtraRow("Super Ring 1", function(state)
    isTornado1Enabled = state
    if state then
        startTornado1Routine()
    else
        tornado1StoppedTime = 0
    end
end)

createExtraRow("Super Ring 2", function(state)
    isTornado2Running = state
    if not state then
        isWaitingTornado2 = false
    end
end)

createExtraRow("Paintball", function(state)
    isPaintballEnabled = state
    if state then
        startPaintballRoutine()
    else
        paintballStoppedTime = 0
    end
end)

-- ================= PAGE 6: PROTEÇÕES + IY FUNCTIONS =================
createSectionTitle(PageProt, "Proteções e Utilidades (IY):")

local function createProtToggleRow(name, callback)
    local row = Instance.new("Frame", PageProt)
    row.Size = UDim2.new(0.9, 0, 0, 40)
    row.BackgroundTransparency = 1
    
    local lbl = Instance.new("TextLabel", row)
    lbl.Size = UDim2.new(0.6, 0, 1, 0)
    lbl.Text = name
    lbl.TextColor3 = Color3.fromRGB(240, 240, 240)
    lbl.Font = Enum.Font.SourceSansBold
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.BackgroundTransparency = 1
    
    local btn = Instance.new("TextButton", row)
    btn.Size = UDim2.new(0, 90, 0, 32)
    btn.Position = UDim2.new(0.62, 0, 0.1, 0)
    btn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
    btn.Text = "OFF"
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.SourceSansBold
    btn.TextSize = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    
    local state = false
    btn.MouseButton1Click:Connect(function()
        state = not state
        if state then
            btn.BackgroundColor3 = Color3.fromRGB(50, 160, 80)
            btn.Text = "ON"
        else
            btn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
            btn.Text = "OFF"
        end
        callback(state)
    end)
end

-- 1. Antivoid
createProtToggleRow("Antivoid", function(state)
    antiVoidActive = state
end)

antiVoidTask = task.spawn(function()
    while true do
        task.wait(0.2)
        if antiVoidActive then
            pcall(function()
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp and hrp.Position.Y < -50 then
                    hrp.CFrame = CFrame.new(hrp.Position.X, 50, hrp.Position.Z)
                    hrp.Velocity = Vector3.new(0, 0, 0)
                end
            end)
        end
    end
end)

-- 2. Antifling
createProtToggleRow("Antifling", function(state)
    antiFlingActive = state
end)

antiFlingTask = task.spawn(function()
    while true do
        task.wait(0.1)
        if antiFlingActive then
            pcall(function()
                local char = LocalPlayer.Character
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if hrp then
                    for _, p in ipairs(Players:GetPlayers()) do
                        if p ~= LocalPlayer and p.Character then
                            local pRoot = p.Character:FindFirstChild("HumanoidRootPart")
                            if pRoot and (hrp.Position - pRoot.Position).Magnitude < 5 then
                                pRoot.Velocity = Vector3.new(0, 0, 0)
                            end
                        end
                    end
                end
            end)
        end
    end
end)

-- 3. Anti Touched
createProtToggleRow("Anti Touched (Espadas)", function(state)
    antiTouchedActive = state
end)

antiTouchedConn = RunService.Heartbeat:Connect(function()
    if antiTouchedActive then
        pcall(function()
            local char = LocalPlayer.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                for _, part in ipairs(Workspace:GetPartsInPart(hrp)) do
                    if part.Parent and part.Parent ~= char and not Players:GetPlayerFromCharacter(part.Parent) then
                        if part.CanCollide then
                            part.CanCollide = false
                        end
                    end
                end
            end
        end)
    end
end)

-- 4. Fly
local flyRow = Instance.new("Frame", PageProt)
flyRow.Size = UDim2.new(0.9, 0, 0, 40)
flyRow.BackgroundTransparency = 1

local flyLbl = Instance.new("TextLabel", flyRow)
flyLbl.Size = UDim2.new(0.4, 0, 1, 0)
flyLbl.Text = "Fly (IY Style)"
flyLbl.TextColor3 = Color3.fromRGB(240, 240, 240)
flyLbl.Font = Enum.Font.SourceSansBold
flyLbl.TextSize = 13
flyLbl.TextXAlignment = Enum.TextXAlignment.Left
flyLbl.BackgroundTransparency = 1

local flySpeedBox = Instance.new("TextBox", flyRow)
flySpeedBox.Size = UDim2.new(0, 45, 0, 32)
flySpeedBox.Position = UDim2.new(0.42, 0, 0.1, 0)
flySpeedBox.BackgroundColor3 = Color3.fromRGB(45, 50, 60)
flySpeedBox.Text = tostring(flySpeed)
flySpeedBox.TextColor3 = Color3.new(1, 1, 1)
flySpeedBox.Font = Enum.Font.SourceSans
flySpeedBox.TextSize = 12
Instance.new("UICorner", flySpeedBox).CornerRadius = UDim.new(0, 4)

flySpeedBox:GetPropertyChangedSignal("Text"):Connect(function()
    local val = tonumber(flySpeedBox.Text)
    if val then flySpeed = val end
end)

flySpeedBox.FocusLost:Connect(function()
    local val = tonumber(flySpeedBox.Text)
    if not val then
        flySpeedBox.Text = tostring(flySpeed)
    end
end)

local flyBtn = Instance.new("TextButton", flyRow)
flyBtn.Size = UDim2.new(0, 85, 0, 32)
flyBtn.Position = UDim2.new(0.58, 0, 0.1, 0)
flyBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
flyBtn.Text = "OFF"
flyBtn.TextColor3 = Color3.new(1, 1, 1)
flyBtn.Font = Enum.Font.SourceSansBold
flyBtn.TextSize = 12
Instance.new("UICorner", flyBtn).CornerRadius = UDim.new(0, 6)

local function getMobileMoveVector()
    local activeController = nil
    pcall(function()
        local PlayerScripts = LocalPlayer:WaitForChild("PlayerScripts")
        local PlayerModule = require(PlayerScripts:WaitForChild("PlayerModule"))
        activeController = PlayerModule:GetControls()
    end)
    
    if activeController and activeController.GetMoveVector then
        return activeController:GetMoveVector()
    end
    return Vector3.new(0, 0, 0)
end

local function startFly()
    local torso = LocalPlayer.Character and (LocalPlayer.Character:FindFirstChild("HumanoidRootPart") or LocalPlayer.Character:FindFirstChild("Torso") or LocalPlayer.Character:FindFirstChild("UpperTorso"))
    if not torso then return end
    
    local cam = Workspace.CurrentCamera

    local bg = Instance.new("BodyGyro", torso)
    bg.Name = "IY_FlyBodyGyro"
    bg.P = 9e4
    bg.maxTorque = Vector3.new(9e9, 9e9, 9e9)
    bg.cframe = torso.CFrame
    
    local bv = Instance.new("BodyVelocity", torso)
    bv.Name = "IY_FlyBodyVelocity"
    bv.velocity = Vector3.new(0, 0.1, 0)
    bv.maxForce = Vector3.new(9e9, 9e9, 9e9)
    currentBv = bv

    task.spawn(function()
        while flyActive and currentBv == bv do
            local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if humanoid then humanoid.PlatformStand = true end
            
            local moveVector = getMobileMoveVector()
            local f = -moveVector.Z  
            local r = moveVector.X   
            
            local calculatedSpeed = flySpeed * 10
            
            if f ~= 0 or r ~= 0 then
                bv.velocity = ((cam.CoordinateFrame.LookVector * f) + ((cam.CoordinateFrame * CFrame.new(r, f * .2, 0).Position) - cam.CoordinateFrame.Position)) * calculatedSpeed
            else
                bv.velocity = Vector3.new(0, 0.1, 0)
            end
            bg.cframe = cam.CoordinateFrame
            RunService.RenderStepped:Wait()
        end
        
        if bv and bv.Parent then bv:Destroy() end
        if bg and bg.Parent then bg:Destroy() end
        local humanoid = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.PlatformStand = false end
    end)
end

flyBtn.MouseButton1Click:Connect(function()
    flyActive = not flyActive
    if flyActive then
        flyBtn.BackgroundColor3 = Color3.fromRGB(50, 160, 80)
        flyBtn.Text = "ON"
        startFly()
    else
        flyBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
        flyBtn.Text = "OFF"
        currentBv = nil
    end
end)

LocalPlayer.CharacterAdded:Connect(function(newChar)
    newChar:WaitForChild("HumanoidRootPart")
    if flyActive then
        task.wait(0.5)
        startFly()
    end
end)

-- 5. AntiLag
createProtToggleRow("AntiLag", function(state)
    antiLagActive = state
    if antiLagActive then
        pcall(function()
            for _, v in ipairs(Workspace:GetDescendants()) do
                if v:IsA("BasePart") then
                    v.Material = Enum.Material.SmoothPlastic
                    v.Reflectance = 0
                elseif v:IsA("Decal") or v:IsA("Texture") then
                    v.Transparency = 1
                end
            end
            Lighting.GlobalShadows = false
            Lighting.FogEnd = 9e9
        end)
    else
        pcall(function()
            Lighting.GlobalShadows = true
        end)
    end
end)

-- 6. ESP
local function createIYTag(player)
    if player == LocalPlayer then return end

    local function setupCharacter(char)
        local root = char:WaitForChild("HumanoidRootPart", 3)
        local hum = char:WaitForChild("Humanoid", 3)
        if not root or not hum or not espContainer then return end

        local existing = espContainer:FindFirstChild(player.Name)
        if existing then existing:Destroy() end

        local billboard = Instance.new("BillboardGui")
        billboard.Name = player.Name
        billboard.AlwaysOnTop = true
        billboard.Size = UDim2.new(0, 200, 0, 50)
        billboard.StudsOffset = Vector3.new(0, 3, 0)
        billboard.Adornee = root
        billboard.Parent = espContainer

        local nameLabel = Instance.new("TextLabel")
        nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
        nameLabel.BackgroundTransparency = 1
        nameLabel.Text = player.Name
        nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        nameLabel.TextStrokeTransparency = 0
        nameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        nameLabel.TextSize = 14
        nameLabel.Font = Enum.Font.SourceSansBold
        nameLabel.Parent = billboard

        local infoLabel = Instance.new("TextLabel")
        infoLabel.Size = UDim2.new(1, 0, 0.5, 0)
        infoLabel.Position = UDim2.new(0, 0, 0.5, 0)
        infoLabel.BackgroundTransparency = 1
        infoLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        infoLabel.TextStrokeTransparency = 0
        infoLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        infoLabel.TextSize = 13
        infoLabel.Font = Enum.Font.SourceSansBold
        infoLabel.Parent = billboard

        local connection
        connection = RunService.RenderStepped:Connect(function()
            if not espActive or not billboard or not billboard.Parent or not char:IsDescendantOf(Workspace) then
                connection:Disconnect()
                return
            end

            local localChar = LocalPlayer.Character
            local localRoot = localChar and localChar:FindFirstChild("HumanoidRootPart")

            if root and hum and localRoot then
                local distance = math.floor((root.Position - localRoot.Position).Magnitude)
                local hp = math.floor(hum.Health)
                infoLabel.Text = "HP: " .. hp .. " | Dist: " .. distance .. " studs"
            else
                infoLabel.Text = "HP: N/A | Dist: N/A studs"
            end
        end)
    end

    if player.Character then
        task.spawn(setupCharacter, player.Character)
    end
    player.CharacterAdded:Connect(setupCharacter)
end

local function toggleESP(state)
    espActive = state
    
    if espActive then
        espContainer = Instance.new("Folder")
        espContainer.Name = "IY_ESP_Container"
        espContainer.Parent = CoreGui

        for _, p in ipairs(Players:GetPlayers()) do
            createIYTag(p)
        end
        updateConnection = Players.PlayerAdded:Connect(createIYTag)
    else
        if updateConnection then
            updateConnection:Disconnect()
            updateConnection = nil
        end
        if espContainer then
            espContainer:Destroy()
            espContainer = nil
        end
    end
end

local espRow = Instance.new("Frame", PageProt)
espRow.Size = UDim2.new(0.9, 0, 0, 40)
espRow.BackgroundTransparency = 1

local espLbl = Instance.new("TextLabel", espRow)
espLbl.Size = UDim2.new(0.6, 0, 1, 0)
espLbl.Text = "ESP (Jogadores)"
espLbl.TextColor3 = Color3.fromRGB(240, 240, 240)
espLbl.Font = Enum.Font.SourceSansBold
espLbl.TextSize = 13
espLbl.TextXAlignment = Enum.TextXAlignment.Left
espLbl.BackgroundTransparency = 1

local espBtn = Instance.new("TextButton", espRow)
espBtn.Size = UDim2.new(0, 90, 0, 32)
espBtn.Position = UDim2.new(0.62, 0, 0.1, 0)
espBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
espBtn.Text = "OFF"
espBtn.TextColor3 = Color3.new(1, 1, 1)
espBtn.Font = Enum.Font.SourceSansBold
espBtn.TextSize = 12
Instance.new("UICorner", espBtn).CornerRadius = UDim.new(0, 6)

espBtn.MouseButton1Click:Connect(function()
    espActive = not espActive
    toggleESP(espActive)
    if espActive then
        espBtn.BackgroundColor3 = Color3.fromRGB(50, 160, 80)
        espBtn.Text = "ON"
    else
        espBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
        espBtn.Text = "OFF"
    end
end)

-- ================= PAGE 7: GEARS INDIVIDUAIS =================
createSectionTitle(PageIndiv, "Auto-Equip de Gears Individuais:")

local function startIndividualGearLoop(ig)
    task.spawn(function()
        while ig.Active do
            if AvatarMainRE then
                pcall(function()
                    AvatarMainRE:FireServer({["id"] = ig.ID, ["event"] = "equip", ["equiptype"] = "Gear"})
                end)
            end
            task.wait(2)
        end
    end)
end

for _, ig in ipairs(IndividualGears) do
    local IndivContainer = Instance.new("Frame", PageIndiv)
    IndivContainer.BackgroundTransparency = 1
    IndivContainer.Size = UDim2.new(0.9, 0, 0, 42)

    local btn = Instance.new("TextButton", IndivContainer)
    btn.BackgroundColor3 = ig.Color
    btn.Size = UDim2.new(0.72, 0, 1, 0)
    btn.Font = Enum.Font.SourceSansBold
    btn.Text = ig.Name
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.TextSize = 12
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    local toggleKey = Instance.new("TextButton", IndivContainer)
    toggleKey.BackgroundColor3 = Color3.fromRGB(120, 0, 0)
    toggleKey.Position = UDim2.new(0.76, 0, 0, 0)
    toggleKey.Size = UDim2.new(0.24, 0, 1, 0)
    toggleKey.Font = Enum.Font.SourceSansBold
    toggleKey.Text = "OFF"
    toggleKey.TextColor3 = Color3.new(1, 1, 1)
    toggleKey.TextSize = 12
    Instance.new("UICorner", toggleKey).CornerRadius = UDim.new(0, 6)

    local function updateKeyVisual()
        if ig.Active then
            toggleKey.Text = "ON"
            toggleKey.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
        else
            toggleKey.Text = "OFF"
            toggleKey.BackgroundColor3 = Color3.fromRGB(120, 0, 0)
        end
    end

    local function toggleGearState()
        ig.Active = not ig.Active
        if ig.Active then
            startIndividualGearLoop(ig)
        end
        updateKeyVisual()
    end

    btn.MouseButton1Click:Connect(toggleGearState)
    toggleKey.MouseButton1Click:Connect(toggleGearState)
end

-- ================= PAGE 8: VOID, FLING & WALKING FLING =================
createSectionTitle(PageFlingVoid, "Funções Táticas Especiais (Void & Fling):")

local BtnVoid = Instance.new("TextButton", PageFlingVoid)
BtnVoid.Size = UDim2.new(0.9, 0, 0, 40)
BtnVoid.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
BtnVoid.TextColor3 = Color3.fromRGB(255, 255, 255)
BtnVoid.Text = "Modo Void + Auto-Kill [OFF]"
BtnVoid.TextSize = 13
BtnVoid.Font = Enum.Font.SourceSansBold
Instance.new("UICorner", BtnVoid).CornerRadius = UDim.new(0, 6)

local BtnFling = Instance.new("TextButton", PageFlingVoid)
BtnFling.Size = UDim2.new(0.9, 0, 0, 40)
BtnFling.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
BtnFling.TextColor3 = Color3.fromRGB(255, 255, 255)
BtnFling.Text = "Modo Trava + Alvo [OFF]"
BtnFling.TextSize = 13
BtnFling.Font = Enum.Font.SourceSansBold
Instance.new("UICorner", BtnFling).CornerRadius = UDim.new(0, 6)

local BtnWalkFling = Instance.new("TextButton", PageFlingVoid)
BtnWalkFling.Size = UDim2.new(0.9, 0, 0, 40)
BtnWalkFling.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
BtnWalkFling.TextColor3 = Color3.fromRGB(255, 255, 255)
BtnWalkFling.Text = "WalkFling [OFF]"
BtnWalkFling.TextSize = 13
BtnWalkFling.Font = Enum.Font.SourceSansBold
Instance.new("UICorner", BtnWalkFling).CornerRadius = UDim.new(0, 6)

RunService.Heartbeat:Connect(function()
    if getgenv().VoidModeActive or getgenv().FlingModeActive then
        local char = LocalPlayer.Character
        if char then
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if hrp and hrp.Position.Y < -300 then
                hrp.CFrame = CFrame.new(VOID_POSITION)
                hrp.AssemblyLinearVelocity = Vector3.zero
            end
        end
    end
end)

BtnVoid.MouseButton1Click:Connect(function()
    if not getgenv().SelectedTarget then
        TargetDisplay.Text = "ERRO: Selecione um alvo na Aba 1!"
        return
    end
    
    getgenv().VoidModeActive = not getgenv().VoidModeActive
    if getgenv().VoidModeActive then
        getgenv().FlingModeActive = false
        BtnFling.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
        BtnFling.Text = "Modo Trava + Alvo [OFF]"
        
        BtnVoid.BackgroundColor3 = Color3.fromRGB(40, 180, 40)
        BtnVoid.Text = "Modo Void + Auto-Kill [ON]"
    else
        BtnVoid.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
        BtnVoid.Text = "Modo Void + Auto-Kill [OFF]"
        
        local myChar = LocalPlayer.Character
        if myChar and myChar:FindFirstChild("HumanoidRootPart") then
            myChar.HumanoidRootPart.CFrame = lastTargetPosition + Vector3.new(0, 3, 0)
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(0.2)
        if getgenv().VoidModeActive then
            local target = getgenv().SelectedTarget
            if target and target.Character and target.Character:FindFirstChild("HumanoidRootPart") then
                local tChar = target.Character
                local tHrp = tChar.HumanoidRootPart
                local tForceField = tChar:FindFirstChildOfClass("ForceField")
                local tHum = tChar:FindFirstChildOfClass("Humanoid")
                
                lastTargetPosition = tHrp.CFrame
                
                local myChar = LocalPlayer.Character
                local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
                
                if tHum and tHum.Health > 0 and myHrp then
                    if tForceField then
                        myHrp.CFrame = CFrame.new(VOID_POSITION)
                        myHrp.AssemblyLinearVelocity = Vector3.zero
                    else
                        local offset = tHrp.CFrame.LookVector * -1
                        myHrp.CFrame = CFrame.new(tHrp.Position + offset, tHrp.Position)
                        
                        local startTime = tick()
                        local successKill = false
                        
                        repeat
                            task.wait(0.05)
                            if not target.Character or not target.Character:FindFirstChildOfClass("Humanoid") or target.Character.Humanoid.Health <= 0 then
                                successKill = true
                                break
                            end
                            if tick() - startTime > 3.7 then
                                break
                            end
                        until not getgenv().VoidModeActive
                        
                        local currentMyChar = LocalPlayer.Character
                        if currentMyChar and currentMyChar:FindFirstChild("HumanoidRootPart") then
                            currentMyChar.HumanoidRootPart.CFrame = CFrame.new(VOID_POSITION)
                        end
                        
                        if not successKill then
                            task.wait(3)
                        end
                    end
                end
            end
        end
    end
end)

BtnFling.MouseButton1Click:Connect(function()
    if not getgenv().SelectedTarget then
        TargetDisplay.Text = "ERRO: Selecione um alvo na Aba 1!"
        return
    end

    getgenv().FlingModeActive = not getgenv().FlingModeActive
    if getgenv().FlingModeActive then
        getgenv().VoidModeActive = false
        BtnVoid.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
        BtnVoid.Text = "Modo Void + Auto-Kill [OFF]"
        
        BtnFling.BackgroundColor3 = Color3.fromRGB(40, 180, 40)
        BtnFling.Text = "Modo Trava + Alvo [ON]"
    else
        BtnFling.BackgroundColor3 = Color3.fromRGB(180, 40, 40)
        BtnFling.Text = "Modo Trava + Alvo [OFF]"
        
        local myChar = LocalPlayer.Character
        if myChar then
            local myHum = myChar:FindFirstChildOfClass("Humanoid")
            if myHum then myHum.PlatformStand = false end
        end
    end
end)

RunService.Stepped:Connect(function()
    if getgenv().FlingModeActive then
        local target = getgenv().SelectedTarget
        local myChar = LocalPlayer.Character
        if target and target.Character and myChar then
            local tHrp = target.Character:FindFirstChild("HumanoidRootPart")
            local myHrp = myChar:FindFirstChild("HumanoidRootPart")
            local myHum = myChar:FindFirstChildOfClass("Humanoid")
            
            if tHrp and myHrp and myHum then
                myHrp.CFrame = tHrp.CFrame * CFrame.new(0, 0, 1.5)
                myHrp.AssemblyLinearVelocity = Vector3.zero
                myHum.PlatformStand = false
            end
        end
    end
end)

local walkFlingEnabled = false
local heartbeatConnectionFling = nil
local characterAddedConnectionFling = nil

local function getRoot(char)
    return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
end

local function startWalkFlingLogic()
    if heartbeatConnectionFling then heartbeatConnectionFling:Disconnect() end
    
    local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local root = getRoot(character)
    
    if not root then return end
    
    local movel = 1
    heartbeatConnectionFling = RunService.Heartbeat:Connect(function()
        if not walkFlingEnabled then
            if heartbeatConnectionFling then heartbeatConnectionFling:Disconnect() end
            return
        end
        
        if character and character.Parent and root and root.Parent then
            local currentVelocity = root.AssemblyLinearVelocity
            
            root.AssemblyLinearVelocity = currentVelocity * 10000 + Vector3.new(0, 10000, 0)
            RunService.RenderStepped:Wait()
            
            if character and character.Parent and root and root.Parent then
                root.AssemblyLinearVelocity = currentVelocity
            end
            
            RunService.RenderStepped:Wait()
            if character and character.Parent and root and root.Parent then
                root.AssemblyLinearVelocity = currentVelocity + Vector3.new(0, movel, 0)
                movel = movel * -1
            end
        end
    end)
end

local function stopWalkFlingLogic()
    walkFlingEnabled = false
    if heartbeatConnectionFling then
        heartbeatConnectionFling:Disconnect()
        heartbeatConnectionFling = nil
    end
    
    local character = LocalPlayer.Character
    if character then
        local root = getRoot(character)
        if root then
            root.AssemblyLinearVelocity = Vector3.zero
        end
    end
end

local function monitorCharacterFling()
    if characterAddedConnectionFling then characterAddedConnectionFling:Disconnect() end
    
    characterAddedConnectionFling = LocalPlayer.CharacterAdded:Connect(function(newCharacter)
        if walkFlingEnabled then
            task.wait(0.5)
            if walkFlingEnabled then
                startWalkFlingLogic()
            end
        end
    end)
end

BtnWalkFling.MouseButton1Click:Connect(function()
    walkFlingEnabled = not walkFlingEnabled
    
    if walkFlingEnabled then
        BtnWalkFling.Text = "WalkFling [ON]"
        BtnWalkFling.BackgroundColor3 = Color3.fromRGB(50, 180, 50)
        startWalkFlingLogic()
    else
        BtnWalkFling.Text = "WalkFling [OFF]"
        BtnWalkFling.BackgroundColor3 = Color3.fromRGB(180, 50, 50)
        stopWalkFlingLogic()
    end
end)

monitorCharacterFling()

-- Ajustes finais de CanvasSize das abas
PageTroll.CanvasSize = UDim2.new(0, 0, 0, TrollLayout.AbsoluteContentSize.Y + 20)
PageCombat.CanvasSize = UDim2.new(0, 0, 0, CombatLayout.AbsoluteContentSize.Y + 20)
PageExtra.CanvasSize = UDim2.new(0, 0, 0, ExtraLayout.AbsoluteContentSize.Y + 20)
PageProt.CanvasSize = UDim2.new(0, 0, 0, ProtLayout.AbsoluteContentSize.Y + 20)
PageIndiv.CanvasSize = UDim2.new(0, 0, 0, IndivLayout.AbsoluteContentSize.Y + 20)
PageFlingVoid.CanvasSize = UDim2.new(0, 0, 0, FlingVoidLayout.AbsoluteContentSize.Y + 20)

print("Troll Hub Master Mobile (Kit 4 Itens + Café + Pose Kaiju) carregado com sucesso!")

