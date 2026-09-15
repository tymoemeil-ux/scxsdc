local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GlobalMessageEvent = ReplicatedStorage:FindFirstChild("GlobalMessageEvent")
	or (function()
		local re = Instance.new("RemoteEvent")
		re.Name = "GlobalMessageEvent"
		re.Parent = ReplicatedStorage
		return re
	end)()

return function(context, message, isWarning)
	local sender = context.Executor
	GlobalMessageEvent:FireAllClients({
		senderName        = sender.Name,
		senderDisplayName = sender.DisplayName,
		senderUserId      = sender.UserId,
		messageText       = message,
		isWarning         = isWarning or false,
	})
	return string.format("Global message sent by %s: \"%s\"", sender.Name, message)
end