--[[
    Thiodesma Boost  v2.0
    FPS-бустер · растяг/стяг экрана · адаптивный буст · анализ карты · быстрая панель.
    Матово-стеклянное меню, полная адаптация под телефон.
    Всё, что меняет скрипт, обратимо ("Сбросить всё" или "Выгрузить").
]]

local BRAND, VERSION = "Thiodesma Boost", "2.0"

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")

local LP = Players.LocalPlayer
local IS_MOBILE = UIS.TouchEnabled and not UIS.KeyboardEnabled
local WHITE = Color3.new(1, 1, 1)
local SUB = Color3.fromRGB(165, 170, 190)
local FONT, FONT_B = Enum.Font.GothamMedium, Enum.Font.GothamBold

-- повторный запуск = перезагрузка
local genv = (getgenv and getgenv()) or _G
if genv.ThiodesmaBoost and genv.ThiodesmaBoost.Unload then pcall(genv.ThiodesmaBoost.Unload) end

local ALIVE = true
local focused = true
local Flags, Items, Binds, Conns = {}, {}, {}, {}
local Notify = function() end

local function conn(signal, fn)
	local c = signal:Connect(fn)
	Conns[#Conns + 1] = c
	return c
end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function tw(obj, t, props, style)
	TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local function fpsColor(fps)
	if fps >= 50 then return Color3.fromRGB(120, 235, 150) end
	if fps >= 30 then return Color3.fromRGB(255, 210, 100) end
	return Color3.fromRGB(255, 110, 110)
end

---------------------------------------------------------------------
-- ТЕМА
---------------------------------------------------------------------
local ACCENTS = {
	["Фиолет"] = { Color3.fromRGB(150, 110, 255), Color3.fromRGB(80, 190, 255) },
	["Океан"] = { Color3.fromRGB(60, 150, 255), Color3.fromRGB(80, 235, 220) },
	["Роза"] = { Color3.fromRGB(255, 100, 170), Color3.fromRGB(255, 170, 100) },
	["Мята"] = { Color3.fromRGB(60, 220, 160), Color3.fromRGB(120, 200, 255) },
	["Янтарь"] = { Color3.fromRGB(255, 170, 60), Color3.fromRGB(255, 110, 90) },
}
local Theme = { a = ACCENTS["Фиолет"][1], b = ACCENTS["Фиолет"][2] }
local function accentSeq() return ColorSequence.new(Theme.a, Theme.b) end

local function bind(fn) Binds[#Binds + 1] = fn; fn() end
local function repaint() for _, f in ipairs(Binds) do pcall(f) end end

Flags.glass = 0.22
Flags.ui_scale = IS_MOBILE and 0.95 or 1
local GlassFrames = {}
local function applyGlass(f, offset, radius)
	offset = offset or 0
	GlassFrames[#GlassFrames + 1] = { f, offset }
	f.BackgroundColor3 = WHITE
	f.BackgroundTransparency = math.clamp(Flags.glass + offset, 0, 1)
	f.BorderSizePixel = 0
	new("UICorner", { CornerRadius = UDim.new(0, radius or 16) }, f)
	new("UIStroke", { Color = WHITE, Transparency = 0.86, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(54, 58, 84), Color3.fromRGB(17, 19, 29)),
	}, f)
end
local function updateGlass()
	for i = #GlassFrames, 1, -1 do
		local e = GlassFrames[i]
		if e[1].Parent then
			e[1].BackgroundTransparency = math.clamp(Flags.glass + e[2], 0, 1)
		else
			table.remove(GlassFrames, i)
		end
	end
end

---------------------------------------------------------------------
-- БУСТ-ДВИЖОК
---------------------------------------------------------------------
local Boost = {}
local GROUPS = { "smooth", "shadow", "tex", "fx", "parts", "lights", "acc" }
local function weak() return setmetatable({}, { __mode = "k" }) end
local Saved, Active, Pending, Hold = {}, {}, {}, {}
for _, g in ipairs(GROUPS) do Saved[g] = weak() end

local function put(group, inst, prop, val)
	local g = Saved[group]
	local rec = g[inst]
	if not rec then rec = {}; g[inst] = rec end
	if rec[prop] == nil then
		local ok, cur = pcall(function() return inst[prop] end)
		if not ok then return end
		rec[prop] = cur
	end
	pcall(function() inst[prop] = val end)
end

local PARTICLES = { ParticleEmitter = true, Trail = true, Beam = true, Fire = true, Smoke = true, Sparkles = true }
local LIGHTS = { PointLight = true, SpotLight = true, SurfaceLight = true }
local FX = { BloomEffect = true, BlurEffect = true, SunRaysEffect = true, DepthOfFieldEffect = true }
local KEEP_MATERIAL = {
	[Enum.Material.Neon] = true, [Enum.Material.Glass] = true,
	[Enum.Material.ForceField] = true, [Enum.Material.SmoothPlastic] = true,
}

local Rules = {}
Rules.smooth = function(i)
	if i:IsA("BasePart") and not i:IsA("Terrain") then
		if not KEEP_MATERIAL[i.Material] then put("smooth", i, "Material", Enum.Material.SmoothPlastic) end
		if i.Reflectance ~= 0 then put("smooth", i, "Reflectance", 0) end
	end
end
Rules.shadow = function(i)
	if i:IsA("BasePart") and i.CastShadow then put("shadow", i, "CastShadow", false) end
end
Rules.tex = function(i)
	if i:IsA("Decal") or i:IsA("Texture") then
		put("tex", i, "Transparency", 1)
	elseif i:IsA("SurfaceAppearance") then
		Saved.tex[i] = { __parent = i.Parent }
		Hold[#Hold + 1] = i
		pcall(function() i.Parent = nil end)
	end
end
Rules.fx = function(i)
	if FX[i.ClassName] and i.Name ~= "ThiodesmaBlur" then put("fx", i, "Enabled", false) end
end
Rules.parts = function(i)
	if PARTICLES[i.ClassName] then put("parts", i, "Enabled", false) end
end
Rules.lights = function(i)
	if LIGHTS[i.ClassName] then put("lights", i, "Enabled", false) end
end
Rules.acc = function(i) -- аксессуары чужих персонажей
	if i.Name == "Handle" and i:IsA("BasePart") then
		local acc = i.Parent
		if acc and acc:IsA("Accessory") then
			local char = acc.Parent
			if char and char ~= LP.Character and char:FindFirstChildOfClass("Humanoid") then
				put("acc", i, "Transparency", 1)
			end
		end
	end
end

local sweepToken, sweepQueued = 0, false
function Boost.sweep()
	if sweepQueued then return end
	sweepQueued = true
	task.defer(function()
		sweepQueued = false
		if not ALIVE then return end
		sweepToken += 1
		local token = sweepToken
		local groups = {}
		for g in pairs(Pending) do groups[#groups + 1] = g end
		if #groups == 0 then return end
		task.spawn(function()
			local count = 0
			for _, root in ipairs({ Workspace, Lighting }) do
				local ok, list = pcall(root.GetDescendants, root)
				if ok then
					for idx = 1, #list do
						if token ~= sweepToken or not ALIVE then return end
						local inst = list[idx]
						for _, g in ipairs(groups) do Rules[g](inst) end
						count += 1
						if count % 400 == 0 then RunService.Heartbeat:Wait() end
					end
				end
			end
			if token == sweepToken then
				for _, g in ipairs(groups) do Pending[g] = nil end
				Notify("Готово", "Обработано объектов: " .. count, 3)
			end
		end)
	end)
end

function Boost.restore(g)
	Active[g] = false
	Pending[g] = nil
	local rec = Saved[g]
	Saved[g] = weak()
	task.spawn(function()
		local n = 0
		for inst, props in pairs(rec) do
			for p, v in pairs(props) do
				if p == "__parent" then
					pcall(function() if v and v.Parent then inst.Parent = v end end)
				else
					pcall(function() inst[p] = v end)
				end
			end
			n += 1
			if n % 400 == 0 then RunService.Heartbeat:Wait() end
		end
		if g == "tex" then table.clear(Hold) end
	end)
end

-- новые объекты обрабатываются порциями
local queue, qHead = {}, 1
local function enqueue(inst) queue[#queue + 1] = inst end
conn(Workspace.DescendantAdded, enqueue)
conn(Lighting.DescendantAdded, enqueue)
conn(RunService.Heartbeat, function()
	if qHead > #queue then
		if #queue > 0 then table.clear(queue); qHead = 1 end
		return
	end
	local stop = math.min(qHead + 120, #queue)
	for i = qHead, stop do
		local inst = queue[i]
		if inst and inst.Parent then
			for g, on in pairs(Active) do
				if on then pcall(Rules[g], inst) end
			end
		end
	end
	qHead = stop + 1
end)

function Boost.group(group)
	return function(on)
		if on then
			Active[group] = true
			Pending[group] = true
			Boost.sweep()
		else
			Boost.restore(group)
		end
	end
end

-- глобальные настройки
local Orig = {}
local function once(key, value) if Orig[key] == nil then Orig[key] = value end end

function Boost.shadows(on)
	pcall(function()
		once("GlobalShadows", Lighting.GlobalShadows)
		Lighting.GlobalShadows = on and false or Orig.GlobalShadows
	end)
end

function Boost.water(on)
	pcall(function()
		local t = Workspace.Terrain
		once("WaveSize", t.WaterWaveSize); once("WaveSpeed", t.WaterWaveSpeed); once("WaterRefl", t.WaterReflectance)
		t.WaterWaveSize = on and 0 or Orig.WaveSize
		t.WaterWaveSpeed = on and 0 or Orig.WaveSpeed
		t.WaterReflectance = on and 0 or Orig.WaterRefl
		if sethiddenproperty and gethiddenproperty then
			once("Decoration", gethiddenproperty(t, "Decoration"))
			sethiddenproperty(t, "Decoration", on and false or Orig.Decoration)
		end
	end)
end

function Boost.mesh(on)
	pcall(function()
		local r = settings().Rendering
		once("MeshLOD", r.MeshPartDetailLevel)
		r.MeshPartDetailLevel = on and Enum.MeshPartDetailLevel.Level04 or Orig.MeshLOD
	end)
end

function Boost.compat(on)
	if not (sethiddenproperty and gethiddenproperty) then
		if on then Notify("Недоступно", "Экзекутор не поддерживает sethiddenproperty", 4) end
		return
	end
	pcall(function()
		once("Tech", gethiddenproperty(Lighting, "Technology"))
		sethiddenproperty(Lighting, "Technology", on and Enum.Technology.Compatibility or Orig.Tech)
	end)
end

function Boost.quality(level)
	pcall(function()
		local r = settings().Rendering
		once("Quality", r.QualityLevel)
		if level <= 0 then
			r.QualityLevel = Orig.Quality
		else
			r.QualityLevel = Enum.QualityLevel[string.format("Level%02d", level)]
		end
	end)
end

function Boost.fog(on)
	pcall(function()
		once("FogEnd", Lighting.FogEnd); once("FogStart", Lighting.FogStart)
		if on then
			Lighting.FogEnd = Flags.fogdist
			Lighting.FogStart = Flags.fogdist * 0.6
		else
			Lighting.FogEnd = Orig.FogEnd
			Lighting.FogStart = Orig.FogStart
		end
	end)
end

local origCap
function Boost.fpsCap()
	if not setfpscap then return false end
	if origCap == nil then
		origCap = 60
		if getfpscap then
			local ok, v = pcall(getfpscap)
			if ok and type(v) == "number" and v > 0 then origCap = v end
		end
	end
	local want = origCap
	if Flags.afk or (not focused and Flags.bg_save) then
		want = 15
	elseif Flags.fpscap_on then
		want = Flags.fpscap
	end
	pcall(setfpscap, want)
	return true
end

function Boost.afk(on)
	pcall(function() RunService:Set3dRenderingEnabled(not on) end)
	Boost.fpsCap()
end

-- скрытие далёких игроков
local hidden = weak()
local function setHidden(char, hide)
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then pcall(function() p.LocalTransparencyModifier = hide and 1 or 0 end) end
	end
	hidden[char] = hide or nil
end
local function clearHidden()
	for char in pairs(hidden) do
		if char.Parent then setHidden(char, false) end
	end
end
task.spawn(function()
	while ALIVE do
		task.wait(0.5)
		if Flags.hide_far then
			local mine = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
			if mine then
				for _, plr in ipairs(Players:GetPlayers()) do
					local char = plr ~= LP and plr.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					if hrp then
						local far = (hrp.Position - mine.Position).Magnitude > Flags.hide_dist
						if far and not hidden[char] then setHidden(char, true)
						elseif not far and hidden[char] then setHidden(char, false) end
					end
				end
			end
		end
	end
end)

-- анализ карты: считает "тяжёлые" объекты и советует пресет
function Boost.analyze(callback)
	if Boost.analyzing then return end
	Boost.analyzing = true
	task.spawn(function()
		local c = { total = 0, parts = 0, particles = 0, lights = 0, decals = 0, pbr = 0 }
		local ok, list = pcall(Workspace.GetDescendants, Workspace)
		if ok then
			for idx = 1, #list do
				if not ALIVE then return end
				local i = list[idx]
				local cn = i.ClassName
				c.total += 1
				if PARTICLES[cn] then c.particles += 1
				elseif LIGHTS[cn] then c.lights += 1
				elseif cn == "Decal" or cn == "Texture" then c.decals += 1
				elseif cn == "SurfaceAppearance" then c.pbr += 1
				elseif i:IsA("BasePart") then c.parts += 1 end
				if idx % 600 == 0 then RunService.Heartbeat:Wait() end
			end
		end
		Boost.analyzing = false
		local rec = "Лёгкий"
		if c.parts > 30000 or c.particles > 300 or c.lights > 150 or c.pbr > 400 then rec = "Картошка"
		elseif c.parts > 15000 or c.particles > 100 or c.lights > 60 or c.pbr > 150 then rec = "Жёсткий"
		elseif c.parts > 6000 or c.particles > 30 or c.lights > 20 or c.decals > 800 then rec = "Средний" end
		callback(c, rec)
	end)
end

---------------------------------------------------------------------
-- ЭКРАН: растяг / стяг / FOV (с плавным переходом)
---------------------------------------------------------------------
local STRETCH_BIND = "ThiodesmaStretch"
local lastBase, lastOut
local curX, curY = 1, 1
RunService:BindToRenderStep(STRETCH_BIND, Enum.RenderPriority.Camera.Value + 1, function(dt)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	if Flags.fov_on then cam.FieldOfView = Flags.fov end
	local mode = Flags.stretch_mode
	local tx, ty = 1, 1
	if mode == "Растяг" then tx = Flags.stretch_amt
	elseif mode == "Стяг" then ty = Flags.stretch_amt
	elseif mode == "Своё" then tx, ty = Flags.sx, Flags.sy end
	local a = math.min(dt * 10, 1)
	curX += (tx - curX) * a
	curY += (ty - curY) * a
	if tx == 1 and ty == 1 and math.abs(curX - 1) < 0.002 and math.abs(curY - 1) < 0.002 then
		curX, curY = 1, 1
		lastBase, lastOut = nil, nil
		return
	end
	local base = cam.CFrame
	if lastOut and base == lastOut then base = lastBase end -- камеру никто не обновил: не копим искажение
	lastBase = base
	lastOut = base * CFrame.new(0, 0, 0, curX, 0, 0, 0, curY, 0, 0, 0, 1)
	cam.CFrame = lastOut
end)

---------------------------------------------------------------------
-- GUI: основа
---------------------------------------------------------------------
local function guiParent()
	if gethui then
		local ok, r = pcall(gethui)
		if ok and r then return r end
	end
	if pcall(function() return CoreGui.Name end) then return CoreGui end
	return LP:WaitForChild("PlayerGui")
end

local gui = new("ScreenGui", {
	Name = "ThiodesmaBoost", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 999999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets end)
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
gui.Parent = guiParent()

local ROW_H = IS_MOBILE and 44 or 38
local TS = IS_MOBILE and 13 or 14
local GAP = IS_MOBILE and 6 or 8

local Spinners = {}
-- ЛОГО: кольцо-градиент + буква T + искра
local function Logo(parent, size, pos, static, spin)
	local ring = new("Frame", {
		Size = UDim2.fromOffset(size, size), Position = pos or UDim2.new(), BackgroundColor3 = WHITE, BorderSizePixel = 0,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
	local g1 = new("UIGradient", { Rotation = 45, Color = accentSeq() }, ring)
	local inner = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.82),
		BackgroundColor3 = Color3.fromRGB(14, 16, 26), BorderSizePixel = 0,
	}, ring)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, inner)
	local t = new("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "T", Font = Enum.Font.GothamBlack,
		TextSize = math.floor(size * 0.52), TextColor3 = WHITE,
	}, inner)
	local g2 = new("UIGradient", { Rotation = 90, Color = accentSeq() }, t)
	local spark = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.86, 0.16), Size = UDim2.fromOffset(size * 0.16, size * 0.16),
		BackgroundColor3 = WHITE, BorderSizePixel = 0, Rotation = 45,
	}, ring)
	local g3 = new("UIGradient", { Color = accentSeq() }, spark)
	if not static then
		bind(function() local s = accentSeq(); g1.Color, g2.Color, g3.Color = s, s, s end)
	end
	if spin then Spinners[#Spinners + 1] = g1 end
	return ring
end

local function winSize()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local s = Flags.ui_scale or 1
	if IS_MOBILE then
		local w = math.min(math.clamp((vp.X - 32) / s, 300, 540), (vp.X - 12) / s)
		local h = math.min(math.clamp((vp.Y - 28) / s, 220, 360), (vp.Y - 12) / s)
		return Vector2.new(w, h)
	end
	return Vector2.new(math.min(560, (vp.X - 40) / s), math.min(440, (vp.Y - 40) / s))
end

-- ОКНО
local Window = new("CanvasGroup", {
	Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
}, gui)
new("UICorner", { CornerRadius = UDim.new(0, 18) }, Window)
local winScale = new("UIScale", { Scale = Flags.ui_scale }, Window)
Window.Size = UDim2.fromOffset(winSize().X, winSize().Y)

local glassBg = new("Frame", { Name = "Glass", Size = UDim2.fromScale(1, 1) }, Window)
applyGlass(glassBg, 0, 18)

local HEADER_H, TAB_H = IS_MOBILE and 46 or 52, 36

local header = new("Frame", { Name = "Header", Size = UDim2.new(1, 0, 0, HEADER_H), BackgroundTransparency = 1 }, Window)
local logoSize = HEADER_H - 16
Logo(header, logoSize, UDim2.fromOffset(12, 8), false, true)
new("TextLabel", {
	Position = UDim2.fromOffset(14 + logoSize, IS_MOBILE and 5 or 8), Size = UDim2.new(1, -120, 0, 20), BackgroundTransparency = 1,
	Text = BRAND, Font = FONT_B, TextSize = IS_MOBILE and 15 or 17, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left,
}, header)
new("TextLabel", {
	Position = UDim2.fromOffset(14 + logoSize, IS_MOBILE and 24 or 28), Size = UDim2.new(1, -120, 0, 14), BackgroundTransparency = 1,
	Text = "FPS · Экран · Инструменты  ·  v" .. VERSION, Font = FONT, TextSize = 11, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left,
}, header)
local closeBtn = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(30, 30),
	BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, Text = "×", Font = FONT_B, TextSize = 22, TextColor3 = WHITE, AutoButtonColor = false,
}, header)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, closeBtn)

new("Frame", {
	Position = UDim2.new(0, 12, 0, HEADER_H + TAB_H), Size = UDim2.new(1, -24, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0,
}, Window)

local tabBar = new("ScrollingFrame", {
	Position = UDim2.fromOffset(8, HEADER_H), Size = UDim2.new(1, -16, 0, TAB_H), BackgroundTransparency = 1, BorderSizePixel = 0,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X,
}, Window)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, tabBar)

local pagesHolder = new("Frame", {
	Position = UDim2.fromOffset(0, HEADER_H + TAB_H + 4), Size = UDim2.new(1, 0, 1, -(HEADER_H + TAB_H + 4)), BackgroundTransparency = 1, ClipsDescendants = true,
}, Window)

---------------------------------------------------------------------
-- Страницы и виджеты
---------------------------------------------------------------------
local Page = {}
Page.__index = Page
local Pages, TabButtons = {}, {}

local function selectTab(name)
	for n, t in pairs(TabButtons) do
		local on = n == name
		t.btn.TextColor3 = on and WHITE or SUB
		t.line.Visible = on
		local list = Pages[n].list
		if on and not list.Visible then
			list.Position = UDim2.fromOffset(0, 10)
			list.Visible = true
			tw(list, 0.18, { Position = UDim2.fromOffset(0, 0) })
		elseif not on then
			list.Visible = false
		end
	end
end

local tabOrder = 0
local function addTab(name)
	tabOrder += 1
	local btn = new("TextButton", {
		Size = UDim2.fromOffset(0, TAB_H), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1, Text = name,
		Font = FONT_B, TextSize = TS, TextColor3 = SUB, AutoButtonColor = false, LayoutOrder = tabOrder,
	}, tabBar)
	new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, btn)
	local line = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -1), Size = UDim2.new(1, -20, 0, 2),
		BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false,
	}, btn)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, line)
	local lg = new("UIGradient", { Color = accentSeq() }, line)
	bind(function() lg.Color = accentSeq() end)

	local list = new("ScrollingFrame", {
		Name = name, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = IS_MOBILE and 2 or 3, ScrollBarImageTransparency = 0.5,
		ElasticBehavior = Enum.ElasticBehavior.Never, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false,
	}, pagesHolder)
	new("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 14) }, list)

	local page = setmetatable({ list = list, order = 0, cur = nil }, Page)
	Pages[name] = page
	TabButtons[name] = { btn = btn, line = line }
	conn(btn.Activated, function() selectTab(name) end)
	return page
end

local function reg(page, inst)
	local s = page.cur
	if s then
		s.rows[#s.rows + 1] = inst
		if not s.open then inst.Visible = false end
	end
end

local function row(page, height, nohover)
	page.order += 1
	local f = new("Frame", {
		Size = UDim2.new(1, 0, 0, height or ROW_H), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93,
		BorderSizePixel = 0, LayoutOrder = page.order,
	}, page.list)
	new("UICorner", { CornerRadius = UDim.new(0, 11) }, f)
	new("UIStroke", { Color = WHITE, Transparency = 0.92 }, f)
	if not IS_MOBILE and not nohover then
		conn(f.MouseEnter, function() tw(f, 0.12, { BackgroundTransparency = 0.89 }) end)
		conn(f.MouseLeave, function() tw(f, 0.12, { BackgroundTransparency = 0.93 }) end)
	end
	reg(page, f)
	return f
end

local function label(parent, text, pos, size, props)
	local l = new("TextLabel", {
		Position = pos, Size = size, BackgroundTransparency = 1, Text = text, Font = FONT, TextSize = TS, TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, parent)
	for k, v in pairs(props or {}) do l[k] = v end
	return l
end

-- сворачиваемая секция
function Page:Section(title, collapsed)
	self.order += 1
	local btn = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = self.order,
	}, self.list)
	local t = label(btn, string.upper(title), UDim2.fromOffset(4, 0), UDim2.new(1, -30, 1, 0), { Font = FONT_B, TextSize = 11, TextColor3 = Theme.a })
	local arrow = new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(16, 16),
		BackgroundTransparency = 1, Text = ">", Font = FONT_B, TextSize = 13, TextColor3 = SUB, Rotation = collapsed and 0 or 90,
	}, btn)
	local sec = { rows = {}, open = not collapsed }
	self.cur = sec
	conn(btn.Activated, function()
		sec.open = not sec.open
		tw(arrow, 0.15, { Rotation = sec.open and 90 or 0 })
		for _, r in ipairs(sec.rows) do r.Visible = sec.open end
	end)
	bind(function() t.TextColor3 = Theme.a end)
end

function Page:Note(text)
	self.order += 1
	local l = new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = text,
		Font = FONT, TextSize = 12, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, LayoutOrder = self.order,
	}, self.list)
	new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, l)
	reg(self, l)
	return l
end

function Page:Toggle(o)
	local f = row(self, o.desc and (ROW_H + 10) or ROW_H)
	if o.desc then
		label(f, o.name, UDim2.fromOffset(12, 6), UDim2.new(1, -80, 0, 18))
		label(f, o.desc, UDim2.fromOffset(12, ROW_H - 12), UDim2.new(1, -80, 0, 14), { TextSize = 11, TextColor3 = SUB })
	else
		label(f, o.name, UDim2.fromOffset(12, 0), UDim2.new(1, -80, 1, 0))
	end
	local track = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(42, 22), BorderSizePixel = 0, BackgroundColor3 = WHITE,
	}, f)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local grad = new("UIGradient", { Color = accentSeq() }, track)
	local knob = new("Frame", { Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, track)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, f)

	Flags[o.flag] = o.default or false
	local item = { persist = o.persist ~= false }
	local function paint(animate)
		local on = Flags[o.flag]
		grad.Enabled = on
		grad.Color = accentSeq()
		local goal = { Position = UDim2.fromOffset(on and 23 or 3, 3) }
		if animate then tw(knob, 0.15, goal) else knob.Position = goal.Position end
		track.BackgroundColor3 = on and WHITE or Color3.fromRGB(72, 76, 96)
	end
	function item.set(v, silent)
		Flags[o.flag] = v and true or false
		paint(true)
		if not silent and o.callback then task.spawn(o.callback, Flags[o.flag]) end
	end
	conn(hit.Activated, function() item.set(not Flags[o.flag]) end)
	Items[o.flag] = item
	bind(function() paint(false) end)
end

function Page:Slider(o)
	local h = ROW_H + 12
	local f = row(self, h)
	label(f, o.name, UDim2.fromOffset(12, 6), UDim2.new(1, -90, 0, 18))
	local val = label(f, "", UDim2.new(1, -82, 0, 6), UDim2.fromOffset(70, 18), { TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = SUB })
	local bar = new("Frame", {
		Position = UDim2.new(0, 12, 0, h - 16), Size = UDim2.new(1, -24, 0, 6), BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0,
	}, f)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, bar)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local fg = new("UIGradient", { Color = accentSeq() }, fill)
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = WHITE, BorderSizePixel = 0,
	}, bar)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local hit = new("TextButton", {
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
	}, f)

	local step = o.step or 1
	Flags[o.flag] = o.default
	local item = { persist = o.persist ~= false }
	local function fmt(v)
		local s = (step < 1) and string.format("%.2f", v) or tostring(math.floor(v + 0.5))
		return s .. (o.suffix or "")
	end
	local function paint()
		local t = (Flags[o.flag] - o.min) / (o.max - o.min)
		fill.Size = UDim2.fromScale(t, 1)
		knob.Position = UDim2.fromScale(t, 0.5)
		val.Text = fmt(Flags[o.flag])
		fg.Color = accentSeq()
	end
	function item.set(v, silent)
		v = math.clamp(math.floor(v / step + 0.5) * step, o.min, o.max)
		Flags[o.flag] = v
		paint()
		if not silent and o.callback then task.spawn(o.callback, v) end
	end
	local dragging = false
	local function fromX(x)
		local t = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		item.set(o.min + (o.max - o.min) * t, o.commit)
	end
	local function isPointer(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
	conn(hit.InputBegan, function(i)
		if isPointer(i) then
			dragging = true
			self.list.ScrollingEnabled = false
			fromX(i.Position.X)
		end
	end)
	conn(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then fromX(i.Position.X) end
	end)
	conn(UIS.InputEnded, function(i)
		if dragging and isPointer(i) then
			dragging = false
			self.list.ScrollingEnabled = true
			if o.commit and o.callback then task.spawn(o.callback, Flags[o.flag]) end
		end
	end)
	Items[o.flag] = item
	bind(paint)
end

function Page:Segment(o)
	local f = row(self, 70, true)
	label(f, o.name, UDim2.fromOffset(12, 6), UDim2.new(1, -24, 0, 18))
	local holder = new("Frame", { Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 32), BackgroundTransparency = 1 }, f)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
	local n = #o.options
	local buttons = {}
	Flags[o.flag] = o.default
	local item = { persist = o.persist ~= false }
	local function paint()
		for opt, b in pairs(buttons) do
			local on = Flags[o.flag] == opt
			b.btn.BackgroundTransparency = on and 0 or 0.9
			b.grad.Enabled = on
			b.grad.Color = accentSeq()
			b.btn.TextColor3 = on and WHITE or SUB
		end
	end
	function item.set(v, silent)
		Flags[o.flag] = v
		paint()
		if not silent and o.callback then task.spawn(o.callback, v) end
	end
	for idx, opt in ipairs(o.options) do
		local btn = new("TextButton", {
			Size = UDim2.new(1 / n, -4 * (n - 1) / n, 1, 0), BackgroundColor3 = WHITE, Text = opt, Font = FONT_B,
			TextSize = IS_MOBILE and 11 or 12, AutoButtonColor = false, LayoutOrder = idx, TextTruncate = Enum.TextTruncate.AtEnd,
		}, holder)
		new("UICorner", { CornerRadius = UDim.new(0, 9) }, btn)
		local grad = new("UIGradient", { Rotation = 20, Color = accentSeq() }, btn)
		buttons[opt] = { btn = btn, grad = grad }
		conn(btn.Activated, function() item.set(opt) end)
	end
	Items[o.flag] = item
	bind(paint)
end

function Page:Buttons(list)
	local f = row(self, ROW_H, true)
	f.BackgroundTransparency = 1
	local stroke = f:FindFirstChildOfClass("UIStroke")
	if stroke then stroke:Destroy() end
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, f)
	local n = #list
	for idx, b in ipairs(list) do
		local base = UDim2.new(1 / n, -6 * (n - 1) / n, 1, 0)
		local btn = new("TextButton", {
			Size = base, BackgroundColor3 = WHITE, BackgroundTransparency = b.accent and 0 or 0.9,
			Text = b.text, Font = FONT_B, TextSize = TS, TextColor3 = WHITE, AutoButtonColor = false, LayoutOrder = idx,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, f)
		new("UICorner", { CornerRadius = UDim.new(0, 11) }, btn)
		if b.accent then
			local g = new("UIGradient", { Rotation = 20, Color = accentSeq() }, btn)
			bind(function() g.Color = accentSeq() end)
		end
		conn(btn.Activated, function()
			tw(btn, 0.07, { BackgroundTransparency = b.accent and 0.25 or 0.8 })
			task.delay(0.08, function() if btn.Parent then tw(btn, 0.12, { BackgroundTransparency = b.accent and 0 or 0.9 }) end end)
			task.spawn(b.callback, btn)
		end)
		if b.ref then b.ref(btn) end
	end
end

-- горячая клавиша (только ПК)
local Keybinds, capturing = {}, false
function Page:Keybind(o)
	local f = row(self, ROW_H)
	label(f, o.name, UDim2.fromOffset(12, 0), UDim2.new(1, -130, 1, 0))
	local btn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(104, 26),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, Text = "", Font = FONT_B, TextSize = 12, TextColor3 = WHITE, AutoButtonColor = false,
	}, f)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, btn)
	Flags[o.flag] = o.default or "None"
	local item = { persist = true }
	function item.set(v)
		Flags[o.flag] = v
		btn.Text = (v == "None") and "—" or v
	end
	item.set(Flags[o.flag])
	conn(btn.Activated, function()
		capturing = true
		btn.Text = "нажми клавишу…"
		local c
		c = UIS.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Keyboard then
				c:Disconnect()
				capturing = false
				if i.KeyCode == Enum.KeyCode.Escape then
					item.set(o.required and (o.default or "None") or "None")
				else
					item.set(i.KeyCode.Name)
				end
			end
		end)
	end)
	Items[o.flag] = item
	Keybinds[#Keybinds + 1] = { flag = o.flag, callback = o.callback }
end

-- поле ввода
function Page:Input(o)
	local f = row(self, 70, true)
	label(f, o.name, UDim2.fromOffset(12, 6), UDim2.new(1, -24, 0, 18))
	local box = new("TextBox", {
		Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 32), BackgroundColor3 = WHITE, BackgroundTransparency = 0.9,
		Text = "", PlaceholderText = o.placeholder or "", PlaceholderColor3 = SUB, Font = FONT, TextSize = 12, TextColor3 = WHITE,
		ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	}, f)
	new("UICorner", { CornerRadius = UDim.new(0, 9) }, box)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, box)
	conn(box.FocusLost, function()
		local text = box.Text
		if text ~= "" then
			box.Text = ""
			task.spawn(o.callback, text)
		end
	end)
end

-- панель мониторинга: FPS, 1% low, пинг, память и график
local Dash
function Page:Dashboard()
	local h = IS_MOBILE and 120 or 128
	local f = row(self, h, true)
	local big = label(f, "--", UDim2.fromOffset(14, 6), UDim2.fromOffset(104, 38), { Font = Enum.Font.GothamBlack, TextSize = 32 })
	label(f, "FPS", UDim2.fromOffset(16, 42), UDim2.fromOffset(100, 14), { TextSize = 11, TextColor3 = SUB })
	local none = Enum.TextTruncate.None
	label(f, "1% low\nПинг\nПамять", UDim2.fromOffset(122, 8), UDim2.fromOffset(66, 52),
		{ TextSize = 12, TextColor3 = SUB, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = none })
	local vals = label(f, "--\n--\n--", UDim2.fromOffset(190, 8), UDim2.new(1, -200, 0, 52),
		{ TextSize = 12, Font = FONT_B, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = none })
	local holder = new("Frame", { Position = UDim2.new(0, 12, 0, 64), Size = UDim2.new(1, -24, 0, h - 74), BackgroundTransparency = 1 }, f)
	local N, bars = 40, {}
	for i = 1, N do
		local b = new("Frame", {
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((i - 1) / N, 0, 1, 0), Size = UDim2.new(1 / N, -2, 0.04, 0),
			BackgroundColor3 = Theme.a, BackgroundTransparency = 0.25, BorderSizePixel = 0,
		}, holder)
		new("UICorner", { CornerRadius = UDim.new(0, 2) }, b)
		bars[i] = b
	end
	Dash = {}
	function Dash.visible() return f.Visible and f.Parent ~= nil and Pages["Буст"].list.Visible end
	function Dash.update(fps, low, ping, mem, hist)
		big.Text = tostring(math.floor(fps + 0.5))
		big.TextColor3 = fpsColor(fps)
		vals.Text = string.format("%d\n%d ms\n%d MB", low, ping, mem)
		local mx = 60
		for _, v in ipairs(hist) do if v > mx then mx = v end end
		mx *= 1.1
		for i = 1, N do
			local v = hist[#hist - N + i]
			if v then
				bars[i].Size = UDim2.new(1 / N, -2, math.clamp(v / mx, 0.04, 1), 0)
				bars[i].BackgroundColor3 = fpsColor(v)
			else
				bars[i].Size = UDim2.new(1 / N, -2, 0.04, 0)
			end
		end
	end
end

---------------------------------------------------------------------
-- Уведомления, blur, перетаскивание, открытие меню
---------------------------------------------------------------------
local toastHolder = new("Frame", {
	AnchorPoint = IS_MOBILE and Vector2.new(0.5, 0) or Vector2.new(1, 0),
	Position = IS_MOBILE and UDim2.new(0.5, 0, 0, 10) or UDim2.new(1, -14, 0, 14),
	Size = UDim2.fromOffset(IS_MOBILE and 250 or 290, 400), BackgroundTransparency = 1,
}, gui)
new("UIListLayout", {
	Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = IS_MOBILE and Enum.HorizontalAlignment.Center or Enum.HorizontalAlignment.Right,
}, toastHolder)
local toastN = 0
Notify = function(title, text, dur)
	if not ALIVE then return end
	dur = dur or 3
	toastN += 1
	local t = new("CanvasGroup", {
		Size = UDim2.fromOffset(IS_MOBILE and 250 or 280, 56), BackgroundTransparency = 1, GroupTransparency = 1, LayoutOrder = -toastN,
	}, toastHolder)
	new("UICorner", { CornerRadius = UDim.new(0, 14) }, t)
	local g = new("Frame", { Size = UDim2.fromScale(1, 1) }, t)
	applyGlass(g, -0.04, 14)
	Logo(t, 30, UDim2.fromOffset(12, 11), true)
	label(t, tostring(title), UDim2.fromOffset(52, 8), UDim2.new(1, -62, 0, 18), { Font = FONT_B })
	label(t, tostring(text or ""), UDim2.fromOffset(52, 27), UDim2.new(1, -62, 0, 18), { TextSize = 12, TextColor3 = SUB })
	local life = new("Frame", {
		Position = UDim2.new(0, 14, 1, -5), Size = UDim2.new(1, -28, 0, 2), BackgroundColor3 = Theme.a, BackgroundTransparency = 0.2, BorderSizePixel = 0,
	}, t)
	tw(t, 0.25, { GroupTransparency = 0 })
	TweenService:Create(life, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()
	task.delay(dur, function()
		if t.Parent then
			tw(t, 0.3, { GroupTransparency = 1 })
			task.wait(0.32)
			t:Destroy()
		end
	end)
end

-- blur мира под меню даёт эффект матового стекла
local blur = new("BlurEffect", { Name = "ThiodesmaBlur", Size = 0, Enabled = false }, Lighting)
local function blurTo(size)
	if size > 0 then
		blur.Enabled = true
		tw(blur, 0.25, { Size = size })
	else
		tw(blur, 0.2, { Size = 0 })
		task.delay(0.22, function() if blur.Parent and blur.Size < 0.1 then blur.Enabled = false end end)
	end
end

local function clampToScreen(t)
	local vp, ap, sz, pos = gui.AbsoluteSize, t.AnchorPoint, t.AbsoluteSize, t.AbsolutePosition
	local x = math.clamp(pos.X, 0, math.max(vp.X - sz.X, 0))
	local y = math.clamp(pos.Y, 0, math.max(vp.Y - sz.Y, 0))
	t.Position = UDim2.fromOffset(x + ap.X * sz.X, y + ap.Y * sz.Y)
end
local function draggable(handle, target, onTap)
	local dragging, moved, dragStart, startPos = false, false, nil, nil
	local function isPointer(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
	conn(handle.InputBegan, function(i)
		if isPointer(i) then dragging, moved, dragStart, startPos = true, false, i.Position, target.Position end
	end)
	conn(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart
			if d.Magnitude > 6 then moved = true end
			if moved then
				target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end
	end)
	conn(UIS.InputEnded, function(i)
		if dragging and isPointer(i) then
			dragging = false
			if moved then clampToScreen(target) elseif onTap then onTap() end
		end
	end)
end

local isOpen = false
local function setOpen(v)
	if v == isOpen then return end
	isOpen = v
	local base = Flags.ui_scale or 1
	if v then
		Window.Visible = true
		winScale.Scale = base * 0.94
		Window.GroupTransparency = 1
		tw(winScale, 0.22, { Scale = base }, Enum.EasingStyle.Back)
		tw(Window, 0.2, { GroupTransparency = 0 })
		blurTo(Flags.menu_blur and Flags.blur_size or 0)
	else
		tw(winScale, 0.15, { Scale = base * 0.95 })
		tw(Window, 0.15, { GroupTransparency = 1 })
		blurTo(0)
		task.delay(0.17, function() if not isOpen then Window.Visible = false end end)
	end
end
draggable(header, Window)
conn(closeBtn.Activated, function() setOpen(false) end)

-- плавающая кнопка с логотипом
local floatSize = IS_MOBILE and 50 or 44
local floatBtn = new("Frame", {
	Position = UDim2.new(1, -66, 0.35, 0), Size = UDim2.fromOffset(floatSize, floatSize), BackgroundTransparency = 1, Visible = false,
}, gui)
Logo(floatBtn, floatSize, nil, false, true)
local floatHit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, floatBtn)
draggable(floatHit, floatBtn, function() setOpen(not isOpen) end)

-- FPS-монитор
local hud = new("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, Visible = false }, gui)
applyGlass(hud, 0.05, 15)
new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 12) }, hud)
Logo(hud, 20, UDim2.fromOffset(0, 5))
local hudText = new("TextLabel", {
	Position = UDim2.fromOffset(28, 0), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 1,
	Text = "-- FPS", Font = FONT_B, TextSize = 12, TextColor3 = WHITE,
}, hud)
local hudHit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5 }, hud)
draggable(hudHit, hud)

-- быстрая панель (особенно удобна на телефоне)
local dock = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(0, 52),
	AutomaticSize = Enum.AutomaticSize.X, Visible = false,
}, gui)
applyGlass(dock, 0.02, 16)
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }, dock)
new("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
}, dock)
local gripHolder = new("Frame", { Size = UDim2.fromOffset(14, 44), BackgroundTransparency = 1, LayoutOrder = 0 }, dock)
local grip = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 24),
	BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, BorderSizePixel = 0,
}, gripHolder)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, grip)
local gripHit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, gripHolder)
draggable(gripHit, dock)

local dockBtns = {}
local function dockButton(order, key, title, cb)
	local btn = new("TextButton", {
		Size = UDim2.fromOffset(IS_MOBILE and 56 or 60, 44), BackgroundColor3 = WHITE, BackgroundTransparency = 0.92,
		Text = "", AutoButtonColor = false, LayoutOrder = order,
	}, dock)
	new("UICorner", { CornerRadius = UDim.new(0, 12) }, btn)
	label(btn, title, UDim2.fromOffset(0, 5), UDim2.new(1, 0, 0, 14), { TextSize = 10, TextColor3 = SUB, TextXAlignment = Enum.TextXAlignment.Center })
	local val = label(btn, "", UDim2.fromOffset(2, 21), UDim2.new(1, -4, 0, 18), { TextSize = 11, Font = FONT_B, TextXAlignment = Enum.TextXAlignment.Center })
	conn(btn.Activated, function() task.spawn(cb) end)
	dockBtns[key] = val
end
local function dockSet(key, text, on)
	local v = dockBtns[key]
	if v then
		v.Text = text
		v.TextColor3 = on and Theme.a or WHITE
	end
end
local function dockRefresh()
	if not dock.Visible then return end
	dockSet("boost", Flags.preset or "Выкл", (Flags.preset or "Выкл") ~= "Выкл")
	dockSet("screen", Flags.stretch_mode or "Выкл", (Flags.stretch_mode or "Выкл") ~= "Выкл")
	dockSet("afk", Flags.afk and "Вкл" or "Выкл", Flags.afk)
	dockSet("fps", Flags.hud_on and "Вкл" or "Выкл", Flags.hud_on)
	dockSet("menu", isOpen and "Скрыть" or "Открыть", isOpen)
end
local function cycle(list, cur)
	for i, v in ipairs(list) do if v == cur then return list[i % #list + 1] end end
	return list[1]
end

---------------------------------------------------------------------
-- МОНИТОРИНГ, ЗАМЕР FPS
---------------------------------------------------------------------
local fpsFrames, fpsAccum = 0, 0
local fpsHist, fpsRecent = {}, {}
local dts, dtIdx, dtCount = {}, 1, 0
local lowVal, lowTick = 60, 0
local bench

local function computeLow(list, n)
	if n < 10 then return 0 end
	local tmp = table.create(n)
	for i = 1, n do tmp[i] = list[i] end
	table.sort(tmp, function(a, b) return a > b end)
	local k = math.max(1, math.floor(n * 0.01 + 0.5))
	local s = 0
	for i = 1, k do s += tmp[i] end
	return 1 / (s / k)
end

conn(RunService.RenderStepped, function(dt)
	fpsAccum += dt
	fpsFrames += 1
	dts[dtIdx] = dt
	dtIdx = dtIdx % 300 + 1
	if dtCount < 300 then dtCount += 1 end
	if bench then bench.sum += dt; bench.n += 1; bench.list[#bench.list + 1] = dt end

	if isOpen or floatBtn.Visible then
		local r = (os.clock() * 60) % 360
		for i = #Spinners, 1, -1 do
			local g = Spinners[i]
			if g.Parent then g.Rotation = r else table.remove(Spinners, i) end
		end
	end

	if fpsAccum >= 0.25 then
		local fps = fpsFrames / fpsAccum
		fpsFrames, fpsAccum = 0, 0
		fpsHist[#fpsHist + 1] = fps
		if #fpsHist > 60 then table.remove(fpsHist, 1) end
		fpsRecent[#fpsRecent + 1] = fps
		if #fpsRecent > 16 then table.remove(fpsRecent, 1) end

		local needHud = hud.Visible
		local needDash = Dash and Dash.visible() and isOpen
		lowTick += 1
		if (needHud or needDash) and lowTick % 4 == 0 then lowVal = computeLow(dts, dtCount) end

		if needHud or needDash then
			local ping, mem = 0, 0
			pcall(function() ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
			pcall(function() mem = Stats:GetTotalMemoryUsageMb() end)
			if needHud then
				if Flags.hud_mode == "Компакт" then
					hudText.Text = string.format("%d FPS", fps)
				else
					hudText.Text = string.format("%d FPS  ·  low %d  ·  %d ms  ·  %d MB", fps, lowVal, ping, mem)
				end
				hudText.TextColor3 = fpsColor(fps)
			end
			if needDash then Dash.update(fps, lowVal, ping, mem, fpsHist) end
		end
		dockRefresh()
	end
end)

local benchPrev, benchLast
local benchInfo
local function benchText()
	local function fmt(b) return string.format("%d FPS (low %d)", b.avg, b.low) end
	if benchPrev and benchLast then
		local pct = (benchLast.avg / benchPrev.avg - 1) * 100
		return string.format("До: %s\nПосле: %s\nИзменение: %+.0f%%", fmt(benchPrev), fmt(benchLast), pct)
	elseif benchLast then
		return "Замер: " .. fmt(benchLast) .. "\nВключи буст и сделай второй замер для сравнения."
	end
	return "Замеров пока нет."
end
local function runBench()
	if bench then return end
	bench = { sum = 0, n = 0, list = {} }
	Notify("Замер FPS", "5 секунд, не закрывай игру…", 4)
	task.delay(5, function()
		local b = bench
		bench = nil
		if not ALIVE or not b or b.sum <= 0 then return end
		local res = { avg = b.n / b.sum, low = computeLow(b.list, #b.list) }
		benchPrev, benchLast = benchLast, res
		if benchInfo then benchInfo.Text = benchText() end
		if benchPrev then
			Notify("Замер FPS", string.format("%d → %d  (%+.0f%%)", benchPrev.avg, res.avg, (res.avg / benchPrev.avg - 1) * 100), 6)
		else
			Notify("Замер FPS", string.format("Средний: %d · low: %d", res.avg, res.low), 5)
		end
	end)
end

---------------------------------------------------------------------
-- ПРЕСЕТЫ И АДАПТИВНЫЙ БУСТ
---------------------------------------------------------------------
local LEVELS = { "Выкл", "Лёгкий", "Средний", "Жёсткий", "Картошка" }
local BOOST_DEFAULTS = {
	shadow = false, fx = false, parts = false, lights = false, smooth = false, tex = false, acc = false,
	water = false, mesh = false, compat = false, fog = false, fogdist = 500, quality = 0,
}
local PRESETS = {
	["Выкл"] = {},
	["Лёгкий"] = { shadow = true, fx = true },
	["Средний"] = { shadow = true, fx = true, parts = true, lights = true, smooth = true, water = true, quality = 5 },
	["Жёсткий"] = { shadow = true, fx = true, parts = true, lights = true, smooth = true, water = true, tex = true, mesh = true, compat = true, acc = true, quality = 2 },
	["Картошка"] = { shadow = true, fx = true, parts = true, lights = true, smooth = true, water = true, tex = true, mesh = true, compat = true, acc = true, quality = 1, fog = true, fogdist = 350 },
}
local function applyPreset(name)
	local p = PRESETS[name] or {}
	for flag, def in pairs(BOOST_DEFAULTS) do
		local want = p[flag]
		if want == nil then want = def end
		if Flags[flag] ~= want and Items[flag] then Items[flag].set(want) end
	end
end
local function levelIndex()
	for i, n in ipairs(LEVELS) do if n == Flags.preset then return i end end
	return 1
end

local adaptLow, adaptHigh, adaptCool = 0, 0, 0
task.spawn(function()
	while ALIVE do
		task.wait(2)
		if Flags.adaptive and not Flags.afk and not bench and focused and #fpsRecent >= 12 and os.clock() >= adaptCool and Items.preset then
			local sum = 0
			for _, v in ipairs(fpsRecent) do sum += v end
			local avg = sum / #fpsRecent
			local lvl = levelIndex()
			local function go(n)
				Items.preset.set(LEVELS[n])
				Notify("Адаптивный буст", string.format("Уровень: %s (было %d FPS)", LEVELS[n], avg), 4)
				table.clear(fpsRecent)
				adaptLow, adaptHigh = 0, 0
			end
			if avg < Flags.target_fps * 0.9 then
				adaptLow += 1; adaptHigh = 0
				if adaptLow >= 2 and lvl < #LEVELS then go(lvl + 1); adaptCool = os.clock() + 12 end
			elseif avg > Flags.target_fps * 1.7 and lvl > 1 then
				adaptHigh += 1; adaptLow = 0
				if adaptHigh >= 5 then go(lvl - 1); adaptCool = os.clock() + 20 end
			else
				adaptLow, adaptHigh = 0, 0
			end
		end
	end
end)

---------------------------------------------------------------------
-- КОНФИГ (общий, для каждой игры, буфер обмена)
---------------------------------------------------------------------
local CFG_DIR = "ThiodesmaBoost"
local CFG_FILE = CFG_DIR .. "/config.json"
local GAME_FILE = CFG_DIR .. "/game_" .. tostring(game.PlaceId) .. ".json"

local function collectConfig()
	local d = {}
	for flag, item in pairs(Items) do
		if item.persist then d[flag] = Flags[flag] end
	end
	return d
end
local function applyConfigTable(data)
	if type(data) ~= "table" then return false end
	if type(data.preset) == "string" and Items.preset then Items.preset.set(data.preset, true) end
	for flag, v in pairs(data) do
		local item = Items[flag]
		if flag ~= "preset" and item and item.persist and type(v) == type(Flags[flag]) then item.set(v) end
	end
	repaint(); updateGlass()
	return true
end
local function saveConfig(path, text)
	if not (writefile and makefolder) then Notify("Конфиг", "Файлы недоступны в этом экзекуторе", 4); return end
	pcall(function() if isfolder and not isfolder(CFG_DIR) then makefolder(CFG_DIR) end end)
	local ok = pcall(writefile, path, HttpService:JSONEncode(collectConfig()))
	Notify("Конфиг", ok and ("Сохранено: " .. text) or "Не удалось сохранить", 3)
end
local function loadFile(path, needAutoload)
	if not (readfile and isfile and isfile(path)) then return false end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
	if not ok or type(data) ~= "table" then return false end
	if needAutoload and not data.autoload then return false end
	return applyConfigTable(data)
end

---------------------------------------------------------------------
-- СТРАНИЦЫ
---------------------------------------------------------------------
local pBoost = addTab("Буст")
local pScreen = addTab("Экран")
local pTools = addTab("Инструменты")
local pMenu = addTab("Меню")

-- ===== БУСТ =====
pBoost:Dashboard()

pBoost:Section("Пресет и автоматика")
pBoost:Segment({
	name = "Профиль производительности", flag = "preset", default = "Выкл",
	options = LEVELS, callback = applyPreset,
})
local sceneInfo
local lastRec
pBoost:Buttons({
	{ text = "Анализ карты", accent = true, callback = function()
		if Boost.analyzing then return end
		sceneInfo.Text = "Анализирую карту…"
		Boost.analyze(function(c, rec)
			lastRec = rec
			sceneInfo.Text = string.format(
				"Объектов: %d · деталей: %d\nЧастиц: %d · света: %d · декалей: %d · PBR: %d\nРекомендую: %s",
				c.total, c.parts, c.particles, c.lights, c.decals, c.pbr, rec)
		end)
	end },
	{ text = "Применить совет", callback = function()
		if lastRec and Items.preset then Items.preset.set(lastRec) else Notify("Совет", "Сначала сделай анализ карты", 3) end
	end },
})
sceneInfo = pBoost:Note("Анализ карты считает частицы, свет и детали и подсказывает подходящий пресет.")
pBoost:Toggle({ name = "Адаптивный буст", flag = "adaptive", desc = "Сам повышает или понижает пресет по FPS" })
pBoost:Slider({ name = "Целевой FPS", flag = "target_fps", min = 30, max = 144, default = 60, step = 5, suffix = " fps" })

pBoost:Section("Графика")
pBoost:Toggle({ name = "Убрать тени", flag = "shadow", desc = "Глобальные тени и тени деталей",
	callback = function(on) Boost.group("shadow")(on); Boost.shadows(on) end })
pBoost:Toggle({ name = "Убрать пост-эффекты", flag = "fx", desc = "Bloom, Blur, SunRays, DepthOfField", callback = Boost.group("fx") })
pBoost:Toggle({ name = "Гладкие материалы", flag = "smooth", desc = "Всё становится SmoothPlastic", callback = Boost.group("smooth") })
pBoost:Toggle({ name = "Убрать текстуры и декали", flag = "tex", desc = "Самый большой прирост, картинка проще", callback = Boost.group("tex") })
pBoost:Toggle({ name = "Убрать частицы и следы", flag = "parts", desc = "Огонь, дым, трейлы, лучи", callback = Boost.group("parts") })
pBoost:Toggle({ name = "Выключить динамический свет", flag = "lights", desc = "Point, Spot и Surface light", callback = Boost.group("lights") })
pBoost:Toggle({ name = "Упростить чужих персонажей", flag = "acc", desc = "Скрывает аксессуары других игроков", callback = Boost.group("acc") })
pBoost:Toggle({ name = "Упростить воду и траву", flag = "water", desc = "Без волн, отражений и декора", callback = Boost.water })
pBoost:Toggle({ name = "Низкая детализация мешей", flag = "mesh", callback = Boost.mesh })
pBoost:Toggle({ name = "Упрощённое освещение", flag = "compat", desc = "Compatibility, нужен sethiddenproperty", callback = Boost.compat })
pBoost:Slider({ name = "Уровень графики (0 = не менять)", flag = "quality", min = 0, max = 10, default = 0, step = 1, commit = true, callback = Boost.quality })

pBoost:Section("Дальность и игроки", IS_MOBILE)
pBoost:Toggle({ name = "Ограничить дальность (туман)", flag = "fog", callback = Boost.fog })
pBoost:Slider({ name = "Дальность тумана", flag = "fogdist", min = 100, max = 2000, default = 500, step = 50, suffix = " st", commit = true,
	callback = function() if Flags.fog then Boost.fog(true) end end })
pBoost:Toggle({ name = "Скрывать далёких игроков", flag = "hide_far", desc = "Только у тебя на экране",
	callback = function(on) if not on then clearHidden() end end })
pBoost:Slider({ name = "Дистанция скрытия", flag = "hide_dist", min = 50, max = 600, default = 150, step = 10, suffix = " st" })

pBoost:Section("Частота кадров")
pBoost:Toggle({ name = "Снять лимит FPS", flag = "fpscap_on", desc = "Нужен setfpscap", callback = function(on)
	if not Boost.fpsCap() and on then Notify("Недоступно", "Экзекутор не поддерживает setfpscap", 4) end
end })
pBoost:Slider({ name = "Лимит FPS", flag = "fpscap", min = 30, max = 360, default = 144, step = 10, commit = true, callback = function() Boost.fpsCap() end })
pBoost:Toggle({ name = "Экономия в фоне", flag = "bg_save", desc = "15 FPS, пока окно игры не активно", callback = function() Boost.fpsCap() end })
pBoost:Toggle({ name = "Режим AFK (выкл. 3D-рендер)", flag = "afk", persist = false, desc = "Минимальная нагрузка, экран пустой", callback = Boost.afk })

-- ===== ЭКРАН =====
local RATIOS = { ["16:9"] = 16 / 9, ["16:10"] = 1.6, ["3:2"] = 1.5, ["4:3"] = 4 / 3, ["5:4"] = 1.25, ["1:1"] = 1 }
pScreen:Section("Растяг / стяг")
pScreen:Segment({ name = "Режим", flag = "stretch_mode", default = "Выкл", options = { "Выкл", "Растяг", "Стяг", "Своё" } })
pScreen:Segment({ name = "Целевое соотношение (для Растяг)", flag = "stretch_ratio", persist = false, default = "", options = { "16:9", "16:10", "3:2", "4:3", "5:4", "1:1" },
	callback = function(name)
		local cam = Workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(16, 9)
		local cur = vp.X / vp.Y
		local target = RATIOS[name]
		if not target then return end
		Items.stretch_amt.set(math.clamp(target / cur, 0.4, 0.95))
		if Flags.stretch_mode == "Выкл" then Items.stretch_mode.set("Растяг") end
		if target >= cur then Notify("Соотношение", "Твой экран уже уже этого формата, эффект слабый", 4) end
	end })
pScreen:Slider({ name = "Сила (для Растяг / Стяг)", flag = "stretch_amt", min = 0.4, max = 0.95, default = 0.75, step = 0.01 })
pScreen:Slider({ name = "Своё: по горизонтали", flag = "sx", min = 0.4, max = 1.6, default = 1, step = 0.01 })
pScreen:Slider({ name = "Своё: по вертикали", flag = "sy", min = 0.4, max = 1.6, default = 1, step = 0.01 })
pScreen:Note("Растяг делает картинку шире, Стяг уже. Меньше значение = сильнее эффект. Если в твоей игре эффект зеркальный, поменяй режимы местами или используй «Своё». Растяг и стяг меняют только картинку и на FPS не влияют.")
pScreen:Section("Камера")
pScreen:Toggle({ name = "Свой FOV", flag = "fov_on" })
pScreen:Slider({ name = "Поле зрения", flag = "fov", min = 40, max = 120, default = 70, step = 1, suffix = "°" })

-- ===== ИНСТРУМЕНТЫ =====
pTools:Section("Отображение")
pTools:Toggle({ name = "FPS-монитор", flag = "hud_on", default = true, desc = "Можно двигать пальцем или мышью", callback = function(on) hud.Visible = on; dockRefresh() end })
pTools:Segment({ name = "Вид монитора", flag = "hud_mode", default = "Полный", options = { "Компакт", "Полный" } })
pTools:Toggle({ name = "Плавающая кнопка меню", flag = "float_btn", default = IS_MOBILE, callback = function(on) floatBtn.Visible = on end })
pTools:Toggle({ name = "Быстрая панель", flag = "dock_on", default = IS_MOBILE, desc = "Буст, экран, AFK, FPS и меню в одно касание",
	callback = function(on) dock.Visible = on; dockRefresh() end })

pTools:Section("Диагностика")
benchInfo = nil
pTools:Buttons({
	{ text = "Замер FPS (5с)", accent = true, callback = runBench },
	{ text = "Сбросить замеры", callback = function()
		benchPrev, benchLast = nil, nil
		if benchInfo then benchInfo.Text = benchText() end
	end },
})
benchInfo = pTools:Note("Замеров пока нет.")
pTools:Buttons({
	{ text = "Очистить память", callback = function()
		local before = collectgarbage("count")
		pcall(collectgarbage, "collect")
		Notify("Память", string.format("Освобождено ~%.1f MB", math.max(before - collectgarbage("count"), 0) / 1024), 3)
	end },
})

pTools:Section("Сессия")
pTools:Toggle({ name = "Анти-AFK", flag = "anti_afk", desc = "Не даёт кикнуть за бездействие" })
pTools:Buttons({
	{ text = "Перезайти", callback = function()
		pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
	end },
	{ text = "Сбросить всё", callback = function()
		if Items.adaptive then Items.adaptive.set(false) end
		applyPreset("Выкл")
		Items.preset.set("Выкл", true)
		Items.hide_far.set(false); Items.afk.set(false); Items.fpscap_on.set(false); Items.bg_save.set(false)
		Items.stretch_mode.set("Выкл"); Items.fov_on.set(false)
		Notify("Сброс", "Все настройки возвращены", 3)
	end },
})

pTools:Section("Конфиг", true)
pTools:Buttons({
	{ text = "Сохранить для игры", accent = true, callback = function() saveConfig(GAME_FILE, "эта игра") end },
	{ text = "Сохранить везде", callback = function() saveConfig(CFG_FILE, "общий") end },
})
pTools:Buttons({
	{ text = "Загрузить", callback = function()
		if loadFile(GAME_FILE, false) then Notify("Конфиг", "Загружен конфиг игры", 3)
		elseif loadFile(CFG_FILE, false) then Notify("Конфиг", "Загружен общий конфиг", 3)
		else Notify("Конфиг", "Сохранённого конфига нет", 3) end
	end },
	{ text = "Копировать", callback = function()
		if setclipboard then
			pcall(setclipboard, HttpService:JSONEncode(collectConfig()))
			Notify("Конфиг", "Скопирован в буфер обмена", 3)
		else
			Notify("Конфиг", "Нет доступа к буферу обмена", 3)
		end
	end },
})
pTools:Input({ name = "Вставить конфиг", placeholder = "Вставь JSON и нажми Enter", callback = function(text)
	local ok, data = pcall(function() return HttpService:JSONDecode(text) end)
	if ok and applyConfigTable(data) then Notify("Конфиг", "Импортирован", 3) else Notify("Конфиг", "Не удалось прочитать", 3) end
end })
pTools:Toggle({ name = "Автозагрузка конфига", flag = "autoload", desc = "Применять при запуске (для игры, иначе общий)" })

-- ===== МЕНЮ =====
pMenu:Section("Внешний вид")
local accentNames = {}
for name in pairs(ACCENTS) do accentNames[#accentNames + 1] = name end
table.sort(accentNames)
pMenu:Segment({ name = "Акцентный цвет", flag = "accent", default = "Фиолет", options = accentNames, callback = function(v)
	local c = ACCENTS[v]
	if c then Theme.a, Theme.b = c[1], c[2]; repaint(); dockRefresh() end
end })
pMenu:Slider({ name = "Прозрачность стекла", flag = "glass", min = 0.05, max = 0.6, default = 0.22, step = 0.01, callback = updateGlass })
pMenu:Slider({ name = "Размер меню", flag = "ui_scale", min = 0.8, max = 1.3, default = Flags.ui_scale, step = 0.05, commit = true, callback = function(v)
	if isOpen then winScale.Scale = v end
	local s = winSize()
	Window.Size = UDim2.fromOffset(s.X, s.Y)
	task.defer(function() if Window.Parent then clampToScreen(Window) end end)
end })
pMenu:Toggle({ name = "Размытие мира под меню", flag = "menu_blur", default = not IS_MOBILE, desc = "Эффект матового стекла", callback = function(on)
	if isOpen then blurTo(on and Flags.blur_size or 0) end
end })
pMenu:Slider({ name = "Сила размытия", flag = "blur_size", min = 4, max = 30, default = 14, step = 1, callback = function(v)
	if isOpen and Flags.menu_blur then blur.Size = v end
end })

if not IS_MOBILE then
	pMenu:Section("Горячие клавиши")
	local lastPreset, lastStretch = "Средний", "Растяг"
	pMenu:Keybind({ name = "Открыть меню", flag = "menu_key", default = "RightShift", required = true, callback = function() setOpen(not isOpen) end })
	pMenu:Keybind({ name = "Буст вкл/выкл", flag = "boost_key", callback = function()
		if Flags.preset ~= "Выкл" then lastPreset = Flags.preset; Items.preset.set("Выкл") else Items.preset.set(lastPreset) end
	end })
	pMenu:Keybind({ name = "Растяг вкл/выкл", flag = "stretch_key", callback = function()
		if Flags.stretch_mode == "Выкл" then Items.stretch_mode.set(lastStretch) else lastStretch = Flags.stretch_mode; Items.stretch_mode.set("Выкл") end
	end })
	pMenu:Keybind({ name = "FPS-монитор", flag = "hud_key", callback = function() Items.hud_on.set(not Flags.hud_on) end })
end

pMenu:Section("О скрипте")
pMenu:Note(BRAND .. " v" .. VERSION .. ". Прирост FPS зависит от игры и устройства: на тяжёлых картах с эффектами он заметный, на лёгких играх почти нет. Используй «Замер FPS» и «Анализ карты», чтобы увидеть реальный результат.")
pMenu:Buttons({ { text = "Выгрузить " .. BRAND, accent = true, callback = function() if genv.ThiodesmaBoost then genv.ThiodesmaBoost.Unload() end end } })

-- быстрая панель: кнопки
dockButton(1, "boost", "БУСТ", function() Items.preset.set(cycle(LEVELS, Flags.preset)); dockRefresh() end)
dockButton(2, "screen", "ЭКРАН", function() Items.stretch_mode.set(cycle({ "Выкл", "Растяг", "Стяг" }, Flags.stretch_mode)); dockRefresh() end)
dockButton(3, "afk", "AFK", function() Items.afk.set(not Flags.afk); dockRefresh() end)
dockButton(4, "fps", "FPS", function() Items.hud_on.set(not Flags.hud_on); dockRefresh() end)
dockButton(5, "menu", "МЕНЮ", function() setOpen(not isOpen); task.defer(dockRefresh) end)

---------------------------------------------------------------------
-- СОБЫТИЯ, ЗАПУСК, ВЫГРУЗКА
---------------------------------------------------------------------
conn(UIS.InputBegan, function(i, gp)
	if gp or capturing or i.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local name = i.KeyCode.Name
	for _, kb in ipairs(Keybinds) do
		if Flags[kb.flag] == name then task.spawn(kb.callback) end
	end
end)

conn(LP.Idled, function()
	if Flags.anti_afk then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
end)

conn(UIS.WindowFocusReleased, function() focused = false; if Flags.bg_save then Boost.fpsCap() end end)
conn(UIS.WindowFocused, function() focused = true; if Flags.bg_save then Boost.fpsCap() end end)

local function onViewport()
	local s = winSize()
	Window.Size = UDim2.fromOffset(s.X, s.Y)
	task.defer(function() if Window.Parent then clampToScreen(Window) end end)
end
local function hookCamera()
	local cam = Workspace.CurrentCamera
	if cam then conn(cam:GetPropertyChangedSignal("ViewportSize"), onViewport) end
end
hookCamera()
conn(Workspace:GetPropertyChangedSignal("CurrentCamera"), function() hookCamera(); onViewport() end)

local function Unload()
	if not ALIVE then return end
	ALIVE = false
	pcall(function() RunService:UnbindFromRenderStep(STRETCH_BIND) end)
	for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
	for _, g in ipairs(GROUPS) do
		local rec = Saved[g]
		if rec then
			for inst, props in pairs(rec) do
				for p, v in pairs(props) do
					if p == "__parent" then pcall(function() if v and v.Parent then inst.Parent = v end end)
					else pcall(function() inst[p] = v end) end
				end
			end
		end
	end
	clearHidden()
	Boost.shadows(false); Boost.water(false); Boost.mesh(false); Boost.compat(false); Boost.quality(0)
	if Orig.FogEnd then Boost.fog(false) end
	pcall(function() RunService:Set3dRenderingEnabled(true) end)
	Flags.afk, Flags.fpscap_on, Flags.bg_save = false, false, false
	if origCap then Boost.fpsCap() end
	pcall(function() blur:Destroy() end)
	pcall(function() gui:Destroy() end)
	genv.ThiodesmaBoost = nil
end
genv.ThiodesmaBoost = { Unload = Unload, Flags = Flags, Version = VERSION }

-- заставка
local function splash()
	local c = new("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(240, 160),
		BackgroundTransparency = 1, GroupTransparency = 1,
	}, gui)
	new("UICorner", { CornerRadius = UDim.new(0, 20) }, c)
	local g = new("Frame", { Size = UDim2.fromScale(1, 1) }, c)
	applyGlass(g, 0, 20)
	Logo(c, 64, UDim2.new(0.5, -32, 0, 20), false, true)
	label(c, BRAND, UDim2.fromOffset(0, 94), UDim2.new(1, 0, 0, 22), { Font = FONT_B, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Center })
	local bar = new("Frame", {
		Position = UDim2.new(0.5, -60, 0, 130), Size = UDim2.fromOffset(120, 4), BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0,
	}, c)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, bar)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	new("UIGradient", { Color = accentSeq() }, fill)
	tw(c, 0.25, { GroupTransparency = 0 })
	tw(fill, 1.1, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Sine)
	task.wait(1.3)
	tw(c, 0.25, { GroupTransparency = 1 })
	task.wait(0.27)
	c:Destroy()
end

selectTab("Буст")
hud.Visible = Flags.hud_on
floatBtn.Visible = Flags.float_btn
dock.Visible = Flags.dock_on
benchInfo.Text = benchText()
if not (loadFile(GAME_FILE, true) or loadFile(CFG_FILE, true)) then repaint() end
hud.Visible, floatBtn.Visible, dock.Visible = Flags.hud_on, Flags.float_btn, Flags.dock_on
dockRefresh()

task.spawn(function()
	splash()
	if not ALIVE then return end
	setOpen(true)
	dockRefresh()
	Notify(BRAND, IS_MOBILE and "Готов. Кнопка с логотипом открывает меню" or ("Готов. " .. tostring(Flags.menu_key or "RightShift") .. " открывает меню"), 4)
end)
