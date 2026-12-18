local CRaidFrame = LibStub("AceAddon-3.0"):NewAddon("CRaidFrame","AceConsole-3.0","AceEvent-3.0")

local issecretvalue = issecretvalue or function() return false end
local issecrettable = issecrettable or function() return false end
local function is_secret(value)
	return issecretvalue(value)
end
CRaidFrame.is_secret = is_secret
CRaidFrame.issecrettable = issecrettable

------------------------------------------------------------------------------
-- PSEUDO API: healer buff/spell list
--
-- Blizzard currently exempts a small set of healer buffs/HoTs from the Secret
-- Values restrictions (12.x). Blizzard has said this is temporary and may
-- replace the mechanism (for example with a native API or different filter
-- model). Keep all knowledge of that list behind this pseudo API so Core.lua
-- and the AuraContainer code do not need to change when it does.
--
-- Default provider contract:
--   provider:GetCurrentSpecID() -> specID|nil
--   provider:GetSpellIDsForSpec(specID) -> { [spellID] = true }|nil
--   provider:GetCandidateFilter(specID) -> AuraContainer candidateFilters|nil (optional)
--
-- Replace the provider with:
--   CRaidFrame.SetHealerBuffProvider(newProvider)
-- or edit only the provider / pseudo API implementation below.
------------------------------------------------------------------------------

-- Blizzard's Midnight non-secret healer buff/HoT spell IDs, used by the default
-- provider while the temporary exemption list is in effect.
local HEALER_HOT_PRESETS = {
	[1468] = { [355941]=true, [363502]=true, [364343]=true, [366155]=true, [367364]=true, [373267]=true, [376788]=true }, -- Preservation Evoker
	[105] = { [774]=true, [8936]=true, [33763]=true, [48438]=true, [155777]=true }, -- Restoration Druid
	[256] = { [17]=true, [194384]=true, [1253593]=true }, -- Discipline Priest
	[257] = { [139]=true, [41635]=true, [77489]=true }, -- Holy Priest
	[270] = { [115175]=true, [119611]=true, [124682]=true, [450769]=true }, -- Mistweaver Monk
	[264] = { [974]=true, [383648]=true, [61295]=true }, -- Restoration Shaman
	[65] = { [53563]=true, [156322]=true, [156910]=true, [1244893]=true }, -- Holy Paladin
}

local function copy_spell_set(source)
	local set = {}
	if source then
		for id, value in pairs(source) do
			if value then
				set[id] = true
			end
		end
	end
	return set
end

local default_healer_buff_provider = {}

function default_healer_buff_provider:GetCurrentSpecID()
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

function default_healer_buff_provider:GetSpellIDsForSpec(spec_id)
	local preset = spec_id and HEALER_HOT_PRESETS[spec_id]
	if not preset then return nil end
	return copy_spell_set(preset)
end

function default_healer_buff_provider:GetCandidateFilter(spec_id)
	local ids = self:GetSpellIDsForSpec(spec_id)
	if not ids then return nil end
	return { includeSpellIDs = ids }
end

CRaidFrame.HealerBuffProvider = default_healer_buff_provider

function CRaidFrame.SetHealerBuffProvider(provider)
	CRaidFrame.HealerBuffProvider = provider or default_healer_buff_provider
	if type(CRaidFrame.Update) == "function" and not InCombatLockdown() then
		CRaidFrame.Update()
	end
end

function CRaidFrame.GetHealerBuffSpellIDs(spec_id)
	local provider = CRaidFrame.HealerBuffProvider
	if not provider then return nil end
	if not spec_id then
		local resolver = provider.GetCurrentSpecID or default_healer_buff_provider.GetCurrentSpecID
		local ok, value = pcall(resolver, provider)
		if ok then spec_id = value end
	end
	if not spec_id then return nil end
	if provider.GetSpellIDsForSpec then
		local ok, ids = pcall(provider.GetSpellIDsForSpec, provider, spec_id)
		if ok and ids then
			return copy_spell_set(ids)
		end
	end
	return nil
end

function CRaidFrame.GetHealerBuffFilter(spec_id)
	local provider = CRaidFrame.HealerBuffProvider
	if not provider then return nil end
	if not spec_id then
		local resolver = provider.GetCurrentSpecID or default_healer_buff_provider.GetCurrentSpecID
		local ok, value = pcall(resolver, provider)
		if ok then spec_id = value end
	end
	if not spec_id then return nil end
	if provider.GetCandidateFilter then
		local ok, filter = pcall(provider.GetCandidateFilter, provider, spec_id)
		if ok and filter then
			if filter.includeSpellIDs then
				filter.includeSpellIDs = copy_spell_set(filter.includeSpellIDs)
			end
			return filter
		end
	end
	if provider.GetSpellIDsForSpec then
		local ok, ids = pcall(provider.GetSpellIDsForSpec, provider, spec_id)
		if ok and ids then
			return { includeSpellIDs = copy_spell_set(ids) }
		end
	end
	return nil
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
