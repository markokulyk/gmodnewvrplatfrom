if SERVER then return end
local open = false
local PADDING_X = 1
local CELL_W = 85
local CELL_H = 96
local BTN_W = 79
local BTN_H = 80
local GRID_Y = 142
local LINE_H = 16
local clrBg       = Color(16, 18, 24, 235)
local clrHeader   = Color(22, 24, 34, 255)
local clrAccent   = Color(66, 133, 244, 255)
local clrBtn      = Color(32, 35, 48, 220)
local clrBtnHover = Color(66, 133, 244, 220)
local clrText     = Color(180, 186, 210, 255)
local clrTextHov  = Color(255, 255, 255, 255)
local clrTitle    = Color(235, 238, 248, 255)
local clrShadow   = Color(0, 0, 0, 50)
surface.CreateFont("VRQuickTitle", {
	font = "Tahoma",
	size = 24,
	weight = 700,
	antialias = true,
})
surface.CreateFont("VRQuickBtn", {
	font = "Tahoma",
	size = 14,
	weight = 600,
	antialias = true,
})
function g_VR.MenuOpen()
	if hook.Call("VRMod_OpenQuickMenu") == false then return end
	if open then return end
	open = true
	local items = {}
	for k, v in pairs(g_VR.menuItems) do
		local slot, slotPos = v.slot, v.slotPos
		local index = #items + 1
		for i = 1, #items do
			if items[i].slot > slot or items[i].slot == slot and items[i].slotPos > slotPos then
				index = i
				break
			end
		end
		table.insert(items, index, {
			index = k,
			slot = slot,
			slotPos = slotPos
		})
	end
	local currentSlot, actualSlotPos = 0, 0
	for i = 1, #items do
		if items[i].slot ~= currentSlot then
			actualSlotPos = 0
			currentSlot = items[i].slot
		end
		items[i].actualSlotPos = actualSlotPos
		actualSlotPos = actualSlotPos + 1
	end
	local prevHoveredItem = -2
	VRUtilMenuOpen("miscmenu", 512, 512, nil, true, Vector(4, 3, 9.5), Angle(0, -90, 60), 0.03, true, function()
		hook.Remove("PreRender", "vrutil_hook_renderigm")
		open = false
		if items[prevHoveredItem] and g_VR.menuItems[items[prevHoveredItem].index] then g_VR.menuItems[items[prevHoveredItem].index].func() end
	end)
	local btnOffX = math.floor((CELL_W - BTN_W) / 2)
	local btnOffY = math.floor((CELL_H - BTN_H) / 2)
	hook.Add("PreRender", "vrutil_hook_renderigm", function()
		hoveredItem = -1
		local hoveredSlot, hoveredSlotPos = -1, -1
		if g_VR.menuFocus == "miscmenu" then
			hoveredSlot = math.floor((g_VR.menuCursorX - PADDING_X) / CELL_W)
			hoveredSlotPos = math.floor((g_VR.menuCursorY - GRID_Y) / CELL_H)
		end
		for i = 1, #items do
			if items[i].slot == hoveredSlot and items[i].actualSlotPos == hoveredSlotPos then
				hoveredItem = i
				break
			end
		end
		local changes = hoveredItem ~= prevHoveredItem
		prevHoveredItem = hoveredItem
		if not changes then return end
		VRUtilMenuRenderStart("miscmenu")
		draw.RoundedBox(10, 0, 0, 512, 512, clrBg)
		draw.RoundedBoxEx(10, 0, 0, 512, 52, clrHeader, true, true, false, false)
		draw.SimpleText("Меню швидкого доступу", "VRQuickTitle", 256, 26, clrTitle, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		surface.SetDrawColor(clrAccent)
		surface.DrawRect(14, 52, 484, 2)
		for i = 1, #items do
			local col = items[i].slot
			local row = items[i].actualSlotPos
			local bx = PADDING_X + col * CELL_W + btnOffX
			local by = GRID_Y + row * CELL_H + btnOffY
			local hovered = (hoveredItem == i)
			draw.RoundedBox(6, bx + 1, by + 2, BTN_W, BTN_H, clrShadow)
			draw.RoundedBox(6, bx, by, BTN_W, BTN_H, hovered and clrBtnHover or clrBtn)
			local txtClr = hovered and clrTextHov or clrText
			local words = string.Explode(" ", g_VR.menuItems[items[i].index].name, false)
			local cx, cy = bx + BTN_W / 2, by + BTN_H / 2
			for j = 1, #words do
				local yOff = (j - 1 - (#words - 1) / 2) * LINE_H
				draw.SimpleText(words[j], "VRQuickBtn", cx, cy + yOff, txtClr, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
		VRUtilMenuRenderEnd()
	end)
end
function g_VR.MenuClose()
	VRUtilMenuClose("miscmenu")
end
