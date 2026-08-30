local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local rewardEvent = ReplicatedStorage:WaitForChild("Playtime")

-- Your reward definitions
local rewards = {
	[1] = { Cash = 100 },
	[2] = { Cash = 250 },
	[3] = { Cash = 600 },
	[4] = { Cash = 1750 },
	[5] = { Cash = 2500 },
	[6] = { Cash = 6500 }
}
rewardEvent.OnServerEvent:Connect(function(player, rewardIndex)
	local reward = rewards[rewardIndex]
	if not reward then return end

	local stats = player:FindFirstChild("leaderstats")
	if not stats then return end

	local Cash = stats:FindFirstChild("Cash")
	if Cash then
		Cash.Value += reward.Cash
	end
end)
