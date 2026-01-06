_G.FastAttack = true
_G.AttackSpeed = 1000 -- [MỚI] Số lần chém trong 1 nhịp (Chỉnh lên 5 nếu muốn nhanh hơn, nhưng dễ lag)

if _G.FastAttack then
    local _ENV = (getgenv or getrenv or getfenv)()

    local function SafeWaitForChild(parent, childName)
        local success, result = pcall(function()
            return parent:WaitForChild(childName)
        end)
        if not success or not result then
            warn("noooooo: " .. childName)
        end
        return result
    end

    local function WaitChilds(path, ...)
        local last = path
        for _, child in {...} do
            last = last:FindFirstChild(child) or SafeWaitForChild(last, child)
            if not last then break end
        end
        return last
    end

    local VirtualInputManager = game:GetService("VirtualInputManager")
    local CollectionService = game:GetService("CollectionService")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local TeleportService = game:GetService("TeleportService")
    local RunService = game:GetService("RunService")
    local Players = game:GetService("Players")
    local Player = Players.LocalPlayer

    if not Player then
        warn("Không tìm thấy người chơi cục bộ.")
        return
    end

    local Remotes = SafeWaitForChild(ReplicatedStorage, "Modules")
    local Net = SafeWaitForChild(Remotes, "Net")
    local RegisterAttack = WaitChilds(Net, "RE/RegisterAttack")
    local RegisterHit = WaitChilds(Net, "RE/RegisterHit")

    if not RegisterAttack or not RegisterHit then
        warn("Không tìm thấy Remote Events.")
        return
    end

    local FastAttack = {
        Distance = 250,
        attackMobs = true,
        attackPlayers = true
    }

    local function IsAlive(character)
        return character and character:FindFirstChild("Humanoid") and character.Humanoid.Health > 0
    end

    local function ProcessEnemies(OthersEnemies, Folder)
        local BasePart = nil
        if not Folder then return end
        for _, Enemy in pairs(Folder:GetChildren()) do
            local Head = Enemy:FindFirstChild("Head")
            if Head and IsAlive(Enemy) and Player:DistanceFromCharacter(Head.Position) < FastAttack.Distance then
                if Enemy ~= Player.Character then
                    table.insert(OthersEnemies, { Enemy, Head })
                    BasePart = Head
                end
            end
        end
        return BasePart
    end

    -- [CHỈNH SỬA] Hàm Attack được thêm vòng lặp để tăng tốc độ và độ nhạy
    function FastAttack:Attack(BasePart, OthersEnemies)
        if not BasePart or #OthersEnemies == 0 then return end
        
        -- Spam gói tin nhiều lần để đảm bảo server nhận được đòn đánh (Fix lỗi không đánh)
        for i = 1, _G.AttackSpeed do
            RegisterAttack:FireServer(0)
            RegisterHit:FireServer(BasePart, OthersEnemies)
        end
    end

    function FastAttack:AttackNearest()
        local OthersEnemies = {}
        local Enemies = workspace:FindFirstChild("Enemies")
        local Characters = workspace:FindFirstChild("Characters")
        
        local Part1 = ProcessEnemies(OthersEnemies, Enemies)
        local Part2 = ProcessEnemies(OthersEnemies, Characters)
        
        if #OthersEnemies > 0 then
            self:Attack(Part1 or Part2, OthersEnemies)
        end
        -- Bỏ đoạn else wait(0) ở đây để loop chính xử lý nhanh hơn
    end

    task.spawn(function()
        while _G.FastAttack do
             -- Dùng RunService.Heartbeat:Wait() thay cho task.wait(0) để đồng bộ với nhịp game, giúp mượt hơn
            local dt = RunService.Heartbeat:Wait()
            
            local Character = Player.Character
            if IsAlive(Character) then
                local Equipped = Character:FindFirstChildOfClass("Tool")
                if Equipped and Equipped.ToolTip ~= "Gun" then
                    FastAttack:AttackNearest()
                end
            end
        end
    end)
end
