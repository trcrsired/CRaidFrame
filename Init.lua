-- CurseForge release build trigger
local CRaidFrame = LibStub("AceAddon-3.0"):NewAddon("CRaidFrame","AceConsole-3.0","AceEvent-3.0")

local issecretvalue = issecretvalue or function() return false end
local issecrettable = issecrettable or function() return false end
local function is_secret(value)
	return issecretvalue(value)
end
CRaidFrame.is_secret = is_secret
CRaidFrame.issecrettable = issecrettable

------------------------------------------------------------------------------
-- PSEUDO API: temporary healer buff list (Blizzard 12.x non-secret exemption)
--
-- GetSpellIds(specID) returns the healer-buff spell-ID set for that spec.
-- With no specID it resolves the current spec. If no spec can be resolved it
-- falls back to the union so callers still have a valid list.
-- Replace GetSpellIds (or its data source) here if Blizzard changes the API.
------------------------------------------------------------------------------

local HEALER_HOT_PRESETS = {
	[1468] = { [355941]=true, [363502]=true, [364343]=true, [366155]=true, [367364]=true, [373267]=true, [376788]=true }, -- Preservation Evoker
	[105] = { [774]=true, [8936]=true, [33763]=true, [48438]=true, [155777]=true }, -- Restoration Druid
	[256] = { [17]=true, [194384]=true, [1253593]=true }, -- Discipline Priest
	[257] = { [139]=true, [41635]=true, [77489]=true }, -- Holy Priest
	[270] = { [115175]=true, [119611]=true, [124682]=true, [450769]=true }, -- Mistweaver Monk
	[264] = { [974]=true, [383648]=true, [61295]=true }, -- Restoration Shaman
	[65] = { [53563]=true, [156322]=true, [156910]=true, [1244893]=true }, -- Holy Paladin
}

local HEALER_HOT_ALL = {}
for _, preset in pairs(HEALER_HOT_PRESETS) do
	for id in pairs(preset) do
		HEALER_HOT_ALL[id] = true
	end
end

local function get_current_spec_id()
	local info = C_SpecializationInfo
	local index
	if info and info.GetSpecialization then
		local ok, value = pcall(info.GetSpecialization)
		if ok then index = value end
	elseif GetSpecialization then
		local ok, value = pcall(GetSpecialization)
		if ok then index = value end
	end
	if not index then return nil end
	local spec_id
	if info and info.GetSpecializationInfo then
		local ok, value = pcall(info.GetSpecializationInfo, index)
		if ok then spec_id = value end
	elseif GetSpecializationInfo then
		local ok, value = pcall(GetSpecializationInfo, index)
		if ok then spec_id = value end
	end
	return spec_id
end

local function copy_spell_set(source)
	local ids = {}
	if source then
		for id, value in pairs(source) do
			if value then ids[id] = true end
		end
	end
	return ids
end

function CRaidFrame.GetSpellIds(spec_id)
	local preset
	if spec_id then
		preset = HEALER_HOT_PRESETS[spec_id]
		if not preset then return nil end
	else
		local current_spec_id = get_current_spec_id()
		if current_spec_id then
			preset = HEALER_HOT_PRESETS[current_spec_id]
			if not preset then return nil end
		else
			preset = HEALER_HOT_ALL
		end
	end
	return copy_spell_set(preset)
end

function CRaidFrame.GetScreenSize()
	if GetCurrentScaledResolution then
		local w,h = GetCurrentScaledResolution()
		if w and h then return w,h end
	end
	local res = GetCVar and GetCVar("gxFullscreenResolution")
	if res then
		local w,h = res:match("(%d+)x(%d+)")
		if w and h then return tonumber(w),tonumber(h) end
	end
	if GetScreenWidth and GetScreenHeight then
		return GetScreenWidth(), GetScreenHeight()
	end
	return 1920,1080
end

local C_AddOns = C_AddOns
if C_AddOns == nil then
	C_AddOns = _G
end

local LoadAddOn = C_AddOns.LoadAddOn
local GetNumAddOns = C_AddOns.GetNumAddOns
local GetAddOnMetadata = C_AddOns.GetAddOnMetadata
local IsAddOnLoaded = C_AddOns.IsAddOnLoaded
local GetAddOnInfo = C_AddOns.GetAddOnInfo

function CRaidFrame:OnInitialize()
	local LSM = LibStub("LibSharedMedia-3.0")
	local nulltb = {}
	self.db = LibStub("AceDB-3.0"):New("CRaidFrameDB",
	{
		profile =
		{
			bottom = 370,
			left = 0,
			width = 70,
			height = 60,
			show_solo = false,
			refresh_rate = 0.05,
			font_size = 12,
			resourcebar_length = 10,
			font = LSM:GetDefault("font"),
			statusbar = "Solid",
			background = LSM:GetDefault("background"),
			border = "None",
			border_size = 0,
			bindings = {{"type1","target"},{"type2","togglemenu"}},
			self_buff = nulltb,
			buffs = 5,
			debuffs = 5,
			font_scale = 0.8,
			max_font_width_diff = -8,
			[1] = nulltb,
			[2] = nulltb
		}
	})
	local LibDualSpec = LibStub('LibDualSpec-1.0',true)
	if LibDualSpec then
		LibDualSpec:EnhanceDatabase(self.db, "CRaidFrame")
	end
	self:RegisterChatCommand("CRaidFrame", "ChatCommand")
	self:RegisterChatCommand("CRF", "ChatCommand")
--	self:RegisterEvent("GROUP_ROSTER_UPDATE")
--	self:RegisterEvent("PLAYER_REGEN_ENABLED","GROUP_ROSTER_UPDATE")
	if not self.db.profile.enable_blizzardcompactraidframes then
		self:RegisterEvent("ADDON_LOADED")
		CRaidFrame:ADDON_LOADED("ADDON_LOADED","Blizzard_CompactRaidFrames")
	end
	local class = select(2,UnitClass("player"))
	for i = 1, GetNumAddOns() do
		local metadata = GetAddOnMetadata(i, "X-CRF")
		if metadata and (metadata == "1" or metadata == class) then
			LoadAddOn(i)
		end
		local event = GetAddOnMetadata(i, "X-CRF-EVENT")
		if event then
			self:RegisterEvent(event,"loadevent",i)
		end
		local message = GetAddOnMetadata(i,"X-CRF-MESSAGE")
		if message then
			self:RegisterMessage(message,"loadevent",i)
		end
	end
end

function CRaidFrame:loadevent(p,event,...)
	self:UnregisterEvent(event)
	self:UnregisterMessage(event)
	LoadAddOn(p)
	if IsAddOnLoaded(p) then
		local addon = GetAddOnInfo(p)
		local a = LibStub("AceAddon-3.0"):GetAddon(addon)
		a[event](a,event,...)
		return true
	end
end

function CRaidFrame:ChatCommand(input)
	self:SendMessage("CRF_ChatCommand",input)
end

function CRaidFrame:ADDON_LOADED(_,addonname)
	if addonname ~= "Blizzard_CompactRaidFrames" then
		return
	end
	if not self.db.profile.enable_blizzardcompactraidframes then
		local CompactRaidFrameManager = CompactRaidFrameManager
		if CompactRaidFrameManager then
			local UIHider = CRaidFrame.UIHider
			if UIHider == nil then
				UIHider = CreateFrame("Frame")
				UIHider:Hide()
				CRaidFrame.UIHider = UIHider
			end
			CompactRaidFrameManager:SetParent(UIHider)
			CompactRaidFrameManager:UnregisterAllEvents()
			if CompactRaidFrameContainer then
				CompactRaidFrameContainer:SetParent(UIHider)
				CompactRaidFrameContainer:UnregisterAllEvents()
			end
			self:UnregisterEvent("ADDON_LOADED")
		end
	end
end

local C_UnitAuras_GetAuraDataByIndex = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
local legacy_UnitAura = UnitAura

local function is_nil_value(value)
	if is_secret(value) then return false end
	return value == nil
end

function CRaidFrame.GetAuraDataByIndex(unit,index,filter)
	if C_UnitAuras_GetAuraDataByIndex then
		local ok, aura = pcall(C_UnitAuras_GetAuraDataByIndex, unit, index, filter)
		if not ok then return nil end
		if is_secret(aura) then return nil end
		if not aura then return nil end
		return aura
	elseif legacy_UnitAura then
		local ok, name, icon, count, debuffType, duration, expirationTime, source, isStealable, nameplateShowPersonal, spellId = pcall(legacy_UnitAura, unit, index, filter)
		if not ok then return nil end
		if is_nil_value(name) and is_nil_value(icon) and is_nil_value(spellId) then
			return nil
		end
		return {
			name = name,
			icon = icon,
			applications = count,
			dispelName = debuffType,
			duration = duration,
			expirationTime = expirationTime,
			sourceUnit = source,
			isStealable = isStealable,
			nameplateShowPersonal = nameplateShowPersonal,
			spellId = spellId,
		}
	end
end

function CRaidFrame.UnitAura(unit,index,filter)
	local aura = CRaidFrame.GetAuraDataByIndex(unit,index,filter)
	if not aura then return end
	return aura.name, aura.icon, aura.applications, aura.dispelName,
		aura.duration, aura.expirationTime, aura.sourceUnit, aura.isStealable,
		aura.nameplateShowPersonal, aura.spellId, aura.canApplyAura, aura.isBossAura,
		aura.isFromPlayerOrPlayerPet, aura.nameplateShowAll, aura.timeMod
end

local legacy_GetSpellInfo = GetSpellInfo
local C_Spell_GetSpellInfo = C_Spell and C_Spell.GetSpellInfo
function CRaidFrame.GetSpellInfo(...)
	if C_Spell_GetSpellInfo then
		local spellInfo = C_Spell_GetSpellInfo(...)
		if spellInfo == nil or issecrettable(spellInfo) then
			return
		end
		local name = spellInfo.name
		if is_secret(name) then return end
		-- name, rank, icon, castTime, minRange, maxRange, spellID, originalIcon
		return name, spellInfo.rank, spellInfo.iconID, spellInfo.castTime,
			spellInfo.minRange, spellInfo.maxRange, spellInfo.spellID, spellInfo.originalIconID
	elseif legacy_GetSpellInfo then
		return legacy_GetSpellInfo(...)
	end
end
