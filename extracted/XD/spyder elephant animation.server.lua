local ReplicatedStorage = game:GetService("ReplicatedStorage")

local animation = ReplicatedStorage
	:WaitForChild("Animations")
	:WaitForChild("Animals")
	:WaitForChild("Spyder Elephant")
	:WaitForChild("Idle")

local model = workspace:WaitForChild("Spyder Elephant")

local function playIdle()
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animator

	if humanoid then
		animator = humanoid:FindFirstChildOfClass("Animator")
		if not animator then
			animator = Instance.new("Animator")
			animator.Parent = humanoid
		end
	else
		local controller = model:FindFirstChildOfClass("AnimationController")
		if not controller then
			controller = Instance.new("AnimationController")
			controller.Parent = model
		end

		animator = controller:FindFirstChildOfClass("Animator")
		if not animator then
			animator = Instance.new("Animator")
			animator.Parent = controller
		end
	end

	local track = animator:LoadAnimation(animation)
	track.Looped = true
	track:Play()
end

playIdle()