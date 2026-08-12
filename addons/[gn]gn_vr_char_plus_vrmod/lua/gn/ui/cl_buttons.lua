if SERVER then return end
local function InitializeMenuItems()
	g_VR.menuItems = {}
	vrmod.AddInGameMenuItem("Спавн меню", 0, 0, function()
		if not IsValid(g_SpawnMenu) then return end
		g_SpawnMenu:Open()
		hook.Add("VRMod_OpenQuickMenu", "close_spawnmenu", function()
			hook.Remove("VRMod_OpenQuickMenu", "close_spawnmenu")
			g_SpawnMenu:Close()
			return false
		end)
	end)
	vrmod.AddInGameMenuItem("Контекстне меню", 1, 0, function()
		if not IsValid(g_ContextMenu) then return end
		g_ContextMenu:Open()
		hook.Add("VRMod_OpenQuickMenu", "closecontextmenu", function()
			hook.Remove("VRMod_OpenQuickMenu", "closecontextmenu")
			g_ContextMenu:Close()
			return false
		end)
	end)
	vrmod.AddInGameMenuItem("Меню агентів", 2, 0, function() LocalPlayer():ConCommand("charactermenu") end)
	vrmod.AddInGameMenuItem("Ліхтарик", 0, 1, function() LocalPlayer():ConCommand("impulse 100") end)
	vrmod.AddInGameMenuItem("Лазерна указка", 1, 1, function() LocalPlayer():ConCommand("vrmod_togglelaserpointer") end)
	vrmod.AddInGameMenuItem("Нокліп", 2, 1, function() LocalPlayer():ConCommand("noclip") end)
	vrmod.AddInGameMenuItem("Відміна", 3, 1, function() LocalPlayer():ConCommand("gmod_undo") end)
	vrmod.AddInGameMenuItem("Очистка", 4, 1, function() LocalPlayer():ConCommand("gmod_cleanup") end)
	vrmod.AddInGameMenuItem("Адмін очистка", 5, 1, function() LocalPlayer():ConCommand("gmod_admin_cleanup") end)
	vrmod.AddInGameMenuItem("Респавн", 4, 2, function() LocalPlayer():ConCommand("kill") end)
	vrmod.AddInGameMenuItem("Вихід", 5, 2, function() LocalPlayer():ConCommand("vrmod_exit") end)
end
hook.Add("VRMod_Start", "ReloadMenuItems", function() InitializeMenuItems() end)
hook.Add("VRMod_Exit", "restore_spawnmenu", function(ply)
	if ply ~= LocalPlayer() then return end
	timer.Simple(0.1, function() if IsValid(g_SpawnMenu) and g_SpawnMenu.HorizontalDivider ~= nil then g_SpawnMenu.HorizontalDivider:SetLeftWidth(ScrW()) end end)
end)
