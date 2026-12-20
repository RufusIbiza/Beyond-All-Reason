function widget:GetInfo()
	return {
		name      = "Secondary Monitor UI Host",
		desc      = "Routes Build menu, Order menu, Selected Units, Info, and Tooltip widgets to the secondary monitor window",
		author    = "Antigravity",
		date      = "2026-12-18",
		license   = "GNU GPL, v2 or later",
		layer     = -9999999,
		enabled   = true,
		handler   = true,
	}
end

local SECONDARY_WIDGETS = {
	["Secondary Build Menu"]            = true,
	["Secondary Order Menu"]            = true,
	["Secondary Info"]                  = true,
	["Secondary AdvPlayersList"]        = true,
	["Secondary Unit Groups"]           = true,
	["Secondary Idle Builders"]         = true,
	["AdvPlayersList Music Player New"] = true,
	["AdvPlayersList Game Info"]        = true,
	["Selected Units GL4"]              = true,
	["Tooltip"]                         = true,
	["Unit Stats"]                      = true,
}

local HIDE_ON_MAIN_WIDGETS = {
	["Grid menu"]                       = true,
	["Build menu"]                      = true,
	["Order menu"]                      = true,
	["Info"]                            = true,
	["AdvPlayersList"]                  = true,
	["Unit Groups"]                     = true,
	["Idle Builders"]                   = true,
	["Player-TV"]                       = true,
	["Minimap"]                         = true,
	["Picture-in-Picture Minimap"]      = true,
}

local DETACH_CALLINS = {
	"DrawScreen",
	"DrawScreenEffects",
	"DrawScreenPost",
	"MousePress",
	"MouseMove",
	"MouseWheel",
	"IsAbove",
	"ViewResize",
}

local HIDE_EXTRA_CALLINS = {
	"KeyPress",
	"KeyRelease",
	"Update",
	"GameFrame",
	"SelectionChanged",
	"CommandsChanged",
	"UnitCommand",
	"CommandNotify",
	"ActiveCommandChanged",
	"DrawWorld",
}

local realWH = nil
local capturedSet = {}
local capturedList = {} -- sorted by layer descending (back to front for DrawScreen)
local hiddenMainSet = {}
local lastRevision = -1
local mouseOwner = nil

local function getWH()
	if not realWH then
		if Spring.GetRealWidgetHandler then
			realWH = Spring.GetRealWidgetHandler()
		end
		if not realWH then
			realWH = widgetHandler
		end
	end
	return realWH
end

local function getLayer(w)
	if w.whInfo and w.whInfo.layer then
		return w.whInfo.layer
	end
	if w.GetInfo then
		local ok, info = pcall(w.GetInfo, w)
		if ok and info and info.layer then
			return info.layer
		end
	end
	return 0
end

local function detachFromMain(w, alsoHiddenExtras)
	local wh = getWH()
	for _, callin in ipairs(DETACH_CALLINS) do
		if w[callin] and wh.RemoveWidgetCallInRaw then
			pcall(wh.RemoveWidgetCallInRaw, wh, callin, w)
		end
	end
	if alsoHiddenExtras and wh.RemoveWidgetCallInRaw then
		for _, callin in ipairs(HIDE_EXTRA_CALLINS) do
			if w[callin] then
				pcall(wh.RemoveWidgetCallInRaw, wh, callin, w)
			end
		end
	end
end

local function syncWidgets()
	local wh = getWH()
	if not wh or not wh.widgets then
		return
	end
	local rev = wh.widgetsRevision or 0
	if rev == lastRevision then
		return
	end
	lastRevision = rev

	local newlyCaptured = {}
	local activeNow = {}

	for _, w in ipairs(wh.widgets) do
		if w ~= widget then
			local name = w.whInfo and w.whInfo.name
			if name and SECONDARY_WIDGETS[name] then
				activeNow[w] = true
				if not capturedSet[w] then
					capturedSet[w] = true
					detachFromMain(w)
					newlyCaptured[#newlyCaptured + 1] = w
					Spring.Echo("[SecondaryMonitor] Captured widget for secondary window: " .. name)
				end
			elseif name and HIDE_ON_MAIN_WIDGETS[name] then
				if not hiddenMainSet[w] then
					hiddenMainSet[w] = true
					detachFromMain(w, true)
					Spring.Echo("[SecondaryMonitor] Detached duplicate main-screen widget: " .. name)
				end
			end
		end
	end

	-- Rebuild sorted capturedList (back to front: higher layer first)
	capturedList = {}
	for w in pairs(capturedSet) do
		if activeNow[w] then
			capturedList[#capturedList + 1] = w
		else
			capturedSet[w] = nil
			if mouseOwner == w then
				mouseOwner = nil
			end
		end
	end
	table.sort(capturedList, function(a, b)
		return getLayer(a) > getLayer(b)
	end)

	-- Notify newly captured widgets of secondary UI dimensions
	if #newlyCaptured > 0 and Spring.GetSecondaryViewGeometry then
		local sw, sh = Spring.GetSecondaryViewGeometry()
		if sw and sh and sw > 0 and sh > 0 then
			for _, w in ipairs(newlyCaptured) do
				if w.ViewResize then
					local ok, err = pcall(w.ViewResize, w, sw, sh)
					if not ok then
						Spring.Echo("[SecondaryMonitor] ViewResize error in " .. tostring(w.whInfo and w.whInfo.name) .. ": " .. tostring(err))
					end
				end
			end
		end
	end
end

local GUISHADER_PURGE_NAMES = {
	"buildmenu",
	"buildmenubuilders",
	"buildmenubuildersnext",
	"gridmenu",
	"ordermenu",
	"info",
	"selectedunits",
	"selectedunits_gl4",
	"tooltip",
	"tooltip_buildmenu",
	"2tooltip_buildmenu",
	"tooltip_ordermenu",
	"2tooltip_ordermenu",
	"tooltip_music",
	"2tooltip_music",
	"tooltip_advplayerlist",
	"2tooltip_advplayerlist",
	"unitstats",
	"unit_stats_title",
	"unit_stats_data",
	"minimap",
	"music",
	"advplayerlist",
	"displayinfo",
	"unittotals",
	"unitgroups",
	"idlebuilders",
}

local function purgeSecondaryBlurRects()
	if not WG or not WG.guishader then
		return
	end
	local gs = WG.guishader
	for i = 1, #GUISHADER_PURGE_NAMES do
		local name = GUISHADER_PURGE_NAMES[i]
		if gs.DeleteDlist then
			pcall(gs.DeleteDlist, name)
		elseif gs.RemoveDlist then
			pcall(gs.RemoveDlist, name)
		end
		if gs.DeleteScreenDlist then
			pcall(gs.DeleteScreenDlist, name)
		elseif gs.RemoveScreenDlist then
			pcall(gs.RemoveScreenDlist, name)
		end
		if gs.RemoveScreenRect then
			pcall(gs.RemoveScreenRect, name)
		end
		if gs.RemoveRect then
			pcall(gs.RemoveRect, name)
		end
	end
end

local function onSecondaryDraw(w, h)
	syncWidgets()
	purgeSecondaryBlurRects()
	-- Temporarily hide WG.guishader while secondary widgets draw so none of them
	-- (including Tooltip's dynamic tooltip_* / 2tooltip_* rects) can register blur
	-- rectangles on the main BenQ screen.
	local savedGuiShader = WG and WG.guishader
	if WG and savedGuiShader then
		WG.guishader = nil
	end
	for i = 1, #capturedList do
		local cw = capturedList[i]
		if cw.DrawScreen then
			local ok, err = pcall(cw.DrawScreen, cw, w, h)
			if not ok then
				Spring.Echo("[SecondaryMonitor] DrawScreen error in " .. tostring(cw.whInfo and cw.whInfo.name) .. ": " .. tostring(err))
			end
		end
	end
	if WG and savedGuiShader then
		WG.guishader = savedGuiShader
	end
	purgeSecondaryBlurRects()
end

local function onSecondaryMousePress(x, y, button)
	for i = #capturedList, 1, -1 do
		local cw = capturedList[i]
		if cw.MousePress then
			local ok, handled = pcall(cw.MousePress, cw, x, y, button)
			if not ok then
				Spring.Echo("[SecondaryMonitor] MousePress error in " .. tostring(cw.whInfo and cw.whInfo.name) .. ": " .. tostring(handled))
			elseif handled then
				mouseOwner = cw
				return true
			end
		end
	end
	return false
end

local function onSecondaryMouseMove(x, y, dx, dy, button)
	if mouseOwner and mouseOwner.MouseMove then
		pcall(mouseOwner.MouseMove, mouseOwner, x, y, dx, dy, button)
	end
end

local function onSecondaryMouseRelease(x, y, button)
	if mouseOwner then
		local owner = mouseOwner
		mouseOwner = nil
		if owner.MouseRelease then
			pcall(owner.MouseRelease, owner, x, y, button)
		end
	end
end

local function onSecondaryMouseWheel(up, value)
	for i = #capturedList, 1, -1 do
		local cw = capturedList[i]
		if cw.MouseWheel then
			local ok, handled = pcall(cw.MouseWheel, cw, up, value)
			if ok and handled then
				return true
			end
		end
	end
	return false
end

local function onSecondaryResize(w, h)
	for i = 1, #capturedList do
		local cw = capturedList[i]
		if cw.ViewResize then
			pcall(cw.ViewResize, cw, w, h)
		end
	end
end

local function registerSecondaryHandler()
	if Spring.SetSecondaryWindowHandler and Spring.IsSecondaryWindowActive and Spring.IsSecondaryWindowActive() then
		Spring.SetSecondaryWindowHandler({
			Draw         = onSecondaryDraw,
			MousePress   = onSecondaryMousePress,
			MouseMove    = onSecondaryMouseMove,
			MouseRelease = onSecondaryMouseRelease,
			MouseWheel   = onSecondaryMouseWheel,
			Resize       = onSecondaryResize,
		})
	end
end

local customOptionsRegistered = false
local customOptionIds = {
	"multiwin_monitor_mode",
	"multiwin_secondary_resolution",
	"multiwin_swap_displays",
}

local function registerCustomOptions()
	if customOptionsRegistered or not WG or not WG.options or not WG.options.addOptions then
		return
	end
	-- If the BAR fork's native Video Settings options are already present, don't duplicate them.
	if WG.options.getOptionsList then
		for _, id in ipairs(WG.options.getOptionsList()) do
			if id == "monitor_mode" then
				return
			end
		end
	end

	local screenModes = WG.screenMode and WG.screenMode.GetScreenModes() or {}
	local displays = WG.screenMode and WG.screenMode.GetDisplays() or {}

	local function getSecondaryDisplay()
		if Spring.GetSecondaryDisplayIndex then
			local idx = Spring.GetSecondaryDisplayIndex()
			if idx and idx >= 1 and idx <= #displays then
				return idx
			end
		end
		return (#displays >= 2) and 2 or 1
	end

	local secondaryModes, secondaryResolutionNames = {}, {}
	local function listSecondaryModes(displayIndex)
		secondaryModes = {}
		secondaryResolutionNames = {}
		for _, m in ipairs(screenModes) do
			if m.display == displayIndex then
				secondaryModes[#secondaryModes + 1] = m
				secondaryResolutionNames[#secondaryResolutionNames + 1] = m.name
			end
		end
		if #secondaryResolutionNames == 0 and displays[displayIndex] then
			local d = displays[displayIndex]
			secondaryModes[1] = { width = d.width, height = d.height, type = 2 }
			secondaryResolutionNames[1] = "Borderless " .. d.width .. " × " .. d.height
		end
		if #secondaryResolutionNames == 0 then
			secondaryModes[1] = { width = 1440, height = 2560, type = 2 }
			secondaryResolutionNames[1] = "Borderless (Native)"
		end
	end
	listSecondaryModes(getSecondaryDisplay())

	local function readMonitorMode()
		if Spring.GetConfigInt("SecondaryWindow", 0) == 1 then
			return 3
		elseif Spring.GetConfigInt("DualScreenMode", 0) == 1 then
			return 2
		end
		return 1
	end

	WG.options.addOptions({
		{
			id = "multiwin_monitor_mode",
			name = "Monitors",
			type = "select",
			options = { "Single", "Stretched-Window", "Dual-Window" },
			value = readMonitorMode(),
			description = "Single: default single-monitor play. Stretched-Window: span one window across two monitors. Dual-Window: independent OS window per monitor.",
			onchange = function(option, value)
				if value == 1 then
					Spring.SetConfigInt("DualScreenMode", 0)
					Spring.SetConfigInt("SecondaryWindow", 0)
					if Spring.SetSecondaryWindowEnabled then
						Spring.SetSecondaryWindowEnabled(false)
					end
				elseif value == 2 then
					Spring.SetConfigInt("SecondaryWindow", 0)
					if Spring.SetSecondaryWindowEnabled then
						Spring.SetSecondaryWindowEnabled(false)
					end
					Spring.SetConfigInt("DualScreenMode", 1)
				elseif value == 3 then
					Spring.SetConfigInt("DualScreenMode", 0)
					Spring.SetConfigInt("SecondaryWindow", 1)
					if Spring.SetSecondaryWindowEnabled then
						Spring.SetSecondaryWindowEnabled(true)
						registerSecondaryHandler()
					end
				end
			end,
		},
		{
			id = "multiwin_secondary_resolution",
			name = "Secondary Monitor Resolution",
			type = "select",
			options = secondaryResolutionNames,
			value = 1,
			description = "Resolution and window mode for the secondary tactical display (Dual-Window mode).",
			onchange = function(option, value)
				local m = secondaryModes[value]
				if m and Spring.SetSecondaryWindowResolution then
					Spring.SetSecondaryWindowResolution(m.width, m.height, m.type ~= 3)
				end
			end,
		},
		{
			id = "multiwin_swap_displays",
			name = "Swap Displays",
			type = "click",
			description = "Flip which monitor shows the main 3D game vs. the minimap and tactical UI.",
			onclick = function()
				local mode = readMonitorMode()
				if mode == 2 then
					local cur = Spring.GetConfigInt("DualScreenMiniMapOnLeft", 0)
					Spring.SetConfigInt("DualScreenMiniMapOnLeft", cur == 1 and 0 or 1)
				elseif mode == 3 and Spring.SwapSecondaryWindowDisplays then
					Spring.SwapSecondaryWindowDisplays()
					listSecondaryModes(getSecondaryDisplay())
				end
			end,
		},
	})
	customOptionsRegistered = true
end

function widget:Initialize()
	if not Spring.IsSecondaryWindowActive and not Spring.SetSecondaryWindowEnabled then
		widgetHandler:RemoveWidget(widget)
		return
	end

	registerSecondaryHandler()
	registerCustomOptions()
end

function widget:Update()
	if not customOptionsRegistered and WG and WG.options and WG.options.addOptions then
		registerCustomOptions()
	end
end

function widget:Shutdown()
	if Spring.SetSecondaryWindowHandler then
		Spring.SetSecondaryWindowHandler(nil)
	end
	if customOptionsRegistered and WG and WG.options and WG.options.removeOptions then
		WG.options.removeOptions(customOptionIds)
		customOptionsRegistered = false
	end
end
