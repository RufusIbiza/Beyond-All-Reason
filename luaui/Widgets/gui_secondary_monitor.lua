local widget = widget ---@type Widget

function widget:GetInfo()
	return {
		name = "Secondary Monitor UI Host",
		desc = "Routes tactical UI widgets to the secondary monitor window when Dual-Window mode is active",
		author = "RufusIbiza",
		date = "2026-12-20",
		license = "GNU GPL, v2 or later",
		layer = -9999999,
		enabled = true,
		handler = true,
	}
end

local LAYOUTS = {
	portrait = {
		buildmenu = {
			posX = 0.245,
			width = 0.755,
			posY = 1.0,
			posY2 = 0.34,
			minCols = 8,
			maxCols = 12,
		},
		ordermenu = {
			posX = 0.58,
			width = 0.42,
			height = 0.33,
		},
		info = {
			leftFrac = 0.245,
			rightFrac = 0.575,
			aspectRatio = 2.55,
		},
		advplayerslist = {
			posX = 0.0,
			posY = 0.0,
			scaleFactor = 1.32,
			baseHeight = 980,
		},
		unitgroups = {
			posX = 0.245,
			posY = 0.236,
			height = 0.048,
			maxCols = 7,
		},
		idlebuilders = {
			posX = 0.245,
			posY = 0.288,
			height = 0.048,
			maxCols = 7,
		},
		playertv = {
			baseHeight = 880,
			rightWidth = 220,
		},
	},
	landscape_left = {
		buildmenu = {
			posX = 0.57,
			width = 0.43,
			posY = 0.44,
			posY2 = 0.0,
			minCols = 6,
			maxCols = 9,
		},
		ordermenu = {
			posX = 0.38,
			width = 0.185,
			height = 0.44,
		},
		info = {
			leftFrac = 0.0,
			rightFrac = 0.375,
			aspectRatio = 3.2,
		},
		advplayerslist = {
			posX = 0.0,
			posY = 0.185,
			scaleFactor = 1.15,
			baseHeight = 1080,
		},
		idlebuilders = {
			posX = 0.255,
			posY = 0.185,
			height = 0.056,
			maxCols = 1,
		},
		unitgroups = {
			posX = 0.315,
			posY = 0.185,
			height = 0.056,
			maxCols = 1,
		},
		playertv = {
			baseHeight = 880,
			rightWidth = 220,
		},
	},
	landscape_right = {
		buildmenu = {
			posX = 0.0,
			width = 0.43,
			posY = 0.44,
			posY2 = 0.0,
			minCols = 6,
			maxCols = 9,
		},
		ordermenu = {
			posX = 0.435,
			width = 0.185,
			height = 0.44,
		},
		info = {
			leftFrac = 0.625,
			rightFrac = 1.0,
			aspectRatio = 3.2,
		},
		advplayerslist = {
			posX = 0.745,
			posY = 0.185,
			scaleFactor = 1.15,
			baseHeight = 1080,
		},
		idlebuilders = {
			posX = 0.685,
			posY = 0.185,
			height = 0.056,
			maxCols = 1,
		},
		unitgroups = {
			posX = 0.625,
			posY = 0.185,
			height = 0.056,
			maxCols = 1,
		},
		playertv = {
			baseHeight = 880,
			rightWidth = 220,
		},
	},
}

local SECONDARY_WIDGETS = {
	["Build menu"] = true,
	["Order menu"] = true,
	["Info"] = true,
	["AdvPlayersList"] = true,
	["Unit Groups"] = true,
	["Idle Builders"] = true,
	["AdvPlayersList Music Player New"] = true,
	["AdvPlayersList Game Info"] = true,
	["Selected Units GL4"] = true,
	["Tooltip"] = true,
	["Unit Stats"] = true,
}

local HIDE_ON_MAIN_WIDGETS = {
	["Grid menu"] = true,
	["Minimap"] = true,
	["Picture-in-Picture Minimap"] = true,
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

local spGetViewGeometry = Spring.GetViewGeometry

local capturedSet = {}
local capturedList = {}
local hiddenMainSet = {}
local lastRevision = -1
local mouseOwner = nil

local function isSecondaryActive()
	return Spring.IsSecondaryWindowActive ~= nil and Spring.IsSecondaryWindowActive()
end

local function getLayoutMode()
	local mode = Spring.GetConfigInt("SecondaryWindowLayout", 0)
	if mode == 3 then
		return "landscape_right"
	elseif mode == 2 then
		return "landscape_left"
	elseif mode == 1 then
		return "portrait"
	end
	if Spring.GetSecondaryViewGeometry then
		local sw, sh, _, _, fullW, fullH = Spring.GetSecondaryViewGeometry()
		local w = fullW or sw or 0
		local h = fullH or sh or 0
		if w > 0 and h > 0 and w > h then
			return "landscape_left"
		end
	end
	return "portrait"
end

local function getSecondaryViewGeometry()
	if isSecondaryActive() and Spring.GetSecondaryViewGeometry then
		local sw, sh = Spring.GetSecondaryViewGeometry()
		if sw and sh and sw > 0 and sh > 0 then
			return sw, sh
		end
	end
	return spGetViewGeometry()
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
	if not widgetHandler or not widgetHandler.RemoveWidgetCallInRaw then
		return
	end
	for _, callin in ipairs(DETACH_CALLINS) do
		if w[callin] then
			pcall(widgetHandler.RemoveWidgetCallInRaw, widgetHandler, callin, w)
		end
	end
	if alsoHiddenExtras then
		for _, callin in ipairs(HIDE_EXTRA_CALLINS) do
			if w[callin] then
				pcall(widgetHandler.RemoveWidgetCallInRaw, widgetHandler, callin, w)
			end
		end
	end
end

local function syncWidgets()
	if not widgetHandler or not widgetHandler.widgets then
		return
	end
	local rev = widgetHandler.widgetsRevision or 0
	if rev == lastRevision then
		return
	end
	lastRevision = rev

	local newlyCaptured = {}
	local activeNow = {}

	for _, w in ipairs(widgetHandler.widgets) do
		if w ~= widget then
			local name = w.whInfo and w.whInfo.name
			if name and SECONDARY_WIDGETS[name] then
				activeNow[w] = true
				if not capturedSet[w] then
					capturedSet[w] = true
					detachFromMain(w, false)
					newlyCaptured[#newlyCaptured + 1] = w
				end
			elseif name and HIDE_ON_MAIN_WIDGETS[name] then
				if not hiddenMainSet[w] then
					hiddenMainSet[w] = true
					detachFromMain(w, true)
				end
			end
		end
	end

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

	if #newlyCaptured > 0 and Spring.GetSecondaryViewGeometry then
		local sw, sh = Spring.GetSecondaryViewGeometry()
		if sw and sh and sw > 0 and sh > 0 then
			for _, w in ipairs(newlyCaptured) do
				if w.ViewResize then
					local ok, err = pcall(w.ViewResize, w, sw, sh)
					if not ok then
						Spring.Echo(
							"[SecondaryMonitor] ViewResize error in "
								.. tostring(w.whInfo and w.whInfo.name)
								.. ": "
								.. tostring(err)
						)
					end
				end
			end
		end
	end
end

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

	-- Hide WG.guishader during secondary draws so blur rects are not registered on the main screen.
	local savedGuiShader = WG and WG.guishader
	if WG and savedGuiShader then
		WG.guishader = nil
	end

	for i = 1, #capturedList do
		local cw = capturedList[i]
		if cw.DrawScreen then
			local ok, err = pcall(cw.DrawScreen, cw, w, h)
			if not ok then
				Spring.Echo(
					"[SecondaryMonitor] DrawScreen error in "
						.. tostring(cw.whInfo and cw.whInfo.name)
						.. ": "
						.. tostring(err)
				)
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
				Spring.Echo(
					"[SecondaryMonitor] MousePress error in "
						.. tostring(cw.whInfo and cw.whInfo.name)
						.. ": "
						.. tostring(handled)
				)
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
	if Spring.SetSecondaryWindowHandler and isSecondaryActive() then
		Spring.SetSecondaryWindowHandler({
			Draw = onSecondaryDraw,
			MousePress = onSecondaryMousePress,
			MouseMove = onSecondaryMouseMove,
			MouseRelease = onSecondaryMouseRelease,
			MouseWheel = onSecondaryMouseWheel,
			Resize = onSecondaryResize,
		})
	end
end

function widget:Initialize()
	if not Spring.IsSecondaryWindowActive and not Spring.SetSecondaryWindowEnabled then
		widgetHandler:RemoveWidget(widget)
		return
	end

	WG.SecondaryMonitor = {
		IsActive = isSecondaryActive,
		GetViewGeometry = getSecondaryViewGeometry,
		GetLayoutMode = getLayoutMode,
		GetLayout = function(widgetKey)
			return LAYOUTS[getLayoutMode()][widgetKey]
		end,
		SetLayoutMode = function(mode)
			Spring.SetConfigInt("SecondaryWindowLayout", mode)
			if Spring.SetSecondaryWindowLayout then
				Spring.SetSecondaryWindowLayout(mode)
			end
			if Spring.GetSecondaryViewGeometry then
				local sw, sh = Spring.GetSecondaryViewGeometry()
				if sw and sh and sw > 0 and sh > 0 then
					onSecondaryResize(sw, sh)
				end
			end
		end,
	}

	if isSecondaryActive() and widgetHandler and widgetHandler.EnableWidget then
		if widgetHandler.IsWidgetKnown and widgetHandler:IsWidgetKnown("Build menu") then
			widgetHandler:EnableWidget("Build menu")
		end
	end

	registerSecondaryHandler()
end

function widget:Shutdown()
	if Spring.SetSecondaryWindowHandler then
		Spring.SetSecondaryWindowHandler(nil)
	end
	if WG and WG.SecondaryMonitor then
		WG.SecondaryMonitor = nil
	end
end
