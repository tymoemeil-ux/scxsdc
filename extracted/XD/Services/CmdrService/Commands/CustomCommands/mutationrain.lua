return {
	Name = "mutationrain";
	Aliases = { "mrain", "globalmutationrain" };
	Description = "Admin: start a GLOBAL mutation rain on every server (blank mutation = cycle all mutations).";
	Group = "CustomAdmin";

	Args = {
		{
			Type = "number";
			Name = "amount";
			Description = "How many brainrots the rain affects.";
		},
		{
			Type = "string";
			Name = "mutation";
			Description = "Mutation name. Leave blank to cycle through all mutations.";
			Optional = true;
		},
	};
}
