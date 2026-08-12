Characters = Characters or {}
Characters.Jobs = Characters.Jobs or {}
Characters.Language = Characters.Language or {}

Characters.MainLanguage = "ua" -- "en", "ru", "ua" languages
Characters.VRSession = true -- enable VR support
Characters.ForceKill = true -- enable force kill on character reset, disable to just remove character without killing player
Characters.StandardNamePrefix = ""

Characters.AllowedEveryone = {"None"}
Characters.Thirdslot = {"operator", "admin", "superadmin", "user", "greatadmin"}
Characters.Admins = {"operator", "admin", "superadmin", "greatadmin"} -- use "!character" chat command to open menu, use console command "OpenCharactersMenu" to open menu, use "!resetcharacter" chat command to remove players character

Characters.LevelTimeMultiply = 0.7
Characters.NameLengthMin = 8
Characters.NameLengthMax = 36
Characters.DescLengthMin = 16
Characters.DescLengthMax = 46

-- Max skill level per stat: 12
-- Scale calculations: base_multiplier * skill_per_point * max_skill * 0.01

Characters.Skillperpoint = {
	2.5,  -- Physical conditioning: 12 * 2.5 * 0.01 = 0.30 (30% damage reduction, scale 1 → 0.7)
	5,    -- Movement efficiency: 12 * 5 * 0.01 = 0.60 (60% speed boost, scale 1 → 1.6)
	2.5,  -- Balance and stability: 12 * 2.5 * 0.01 = 0.30 (30% jump boost, scale 1 → 1.3)
	2.5,  -- Load handling: 12 * 2.5 * 0.01 = 0.30 (compensates 0.3 speed penalty from armor)
	
	2.5,  -- Suppression resistance: 12 * 2.5 * 0.01 = 0.30 (30% recoil reduction)
	2.5,  -- Fatigue resistance: 12 * 2.5 * 0.01 = 0.30 (30% stamina drain reduction)
	2.5,  -- Focus/reaction: 12 * 2.5 * 0.01 = 0.30 (30% camera kick reduction)
	
	2.5,  -- Weapon handling: 12 * 2.5 * 0.01 = 0.30 (30% weapon recoil reduction)
	1.67  -- Situational awareness: 12 * 1.67 * 0.01 = 0.20 (20% interact range increase)
}

-- Base values for scaling
Characters.BaseValues = {
	InteractRange = 100,
	StaminaMax = 100,
	StaminaDrainRate = 1
}

hook.Add("loadCustomDarkRPItems", "CharactersJobsLoading", function()
	local count = 1
	
	for k, v in ipairs(RPExtraTeams) do
		if table.HasValue(Characters.AllowedEveryone, k) then continue end
		
		local doeshave = false
		
		for kk, vv in pairs(Characters.Jobs) do
			if vv.Name == v.category then 
				doeshave = true  
			end
		end
		 
		if doeshave == false then
			Characters.Jobs[count] = {}
			Characters.Jobs[count].Name = ""
			Characters.Jobs[count].Team = {}
			Characters.Jobs[count].Model = ""
			
			count = count + 1
			
			local NewTab = {}
			NewTab.Name = v.category
			NewTab.Team = {}
			NewTab.Model = v.model
			
			for a, b in ipairs(RPExtraTeams) do
				if v.category == b.category then
					table.insert(NewTab.Team, a)
				end
			end
			 
			table.Merge(Characters.Jobs[#Characters.Jobs], NewTab )
		end
	end 
end)
