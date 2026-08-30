return {
	Name = "globelmessage",
	Aliases = { "gm", "globalmsg", "shout" }, 
	Description = "Send an annoucement to all servers in the game.",
	Group = "Admin",
	Args = {
		{
			Type = "string",
			Name = "message",
			Description = "What do you wanna yell at everyone?",
		},
	},
}
