local CRaidFrame = LibStub("AceAddon-3.0"):GetAddon("CRaidFrame")
local issecretvalue = issecretvalue or function() return false end
local function is_secret(value)
	return issecretvalue(value)
end
local C_UnitAuras_GetAuraDuration = C_UnitAuras and C_UnitAuras.GetAuraDuration
local UnitExists = UnitExists
local UnitClass = UnitClass
local UnitHealth = UnitHealth
local UnitHealthMax = UnitHealthMax
local CLASS_COLORS = CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS
local table_concat = table.concat
local wipe = wipe
local UnitIsUnit = UnitIsUnit
local UnitPhaseReason = UnitPhaseReason
local math_floor = math.floor
local text_ctb = {}
local self_buff
local GetSpellInfo = CRaidFrame.GetSpellInfo
local GHOST = GetSpellInfo(8326)
local aura_filters = {}
local resource_bar_healer_only
local UnitIsFriend = UnitIsFriend
local CheckInteractDistance = CheckInteractDistance
local UnitInRange = UnitInRange
local IsItemInRange = IsItemInRange
if IsItemInRange == nil then
	if C_Item then
		IsItemInRange = C_Item.IsItemInRange
	end
end
local UnitName = UnitName
local UnitIsGhost = UnitIsGhost
local UnitIsDead = UnitIsDead
local UnitIsGroupLeader = UnitIsGroupLeader
local GetRaidTargetIndex = GetRaidTargetIndex
local UnitHasIncomingResurrection = UnitHasIncomingResurrection
local UnitGetIncomingHeals = UnitGetIncomingHeals
local GetReadyCheckStatus = GetReadyCheckStatus
local UnitPowerType = UnitPowerType
local UnitPowerMax = UnitPowerMax
local UnitPower = UnitPower
local UnitIsConnected = UnitIsConnected
local UnitGroupRolesAssigned = UnitGroupRolesAssigned
local UnitGetTotalAbsorbs = UnitGetTotalAbsorbs
local UnitGetTotalHealAbsorbs = UnitGetTotalHealAbsorbs
local lshift = bit.lshift
local band = bit.band
local table_sort = table.sort
local tonumber = tonumber
local CreateFrame = CreateFrame
local InCombatLockdown = InCombatLockdown
local UnitIsUnit = UnitIsUnit
local UnitAura = CRaidFrame.UnitAura

local function aura_onenter(self)
	local unit, index, filter, instanceID, isDebuff = self[2], self[3], self[4], self[5], self[6]
	if not unit then return end
	GameTooltip_SetDefaultAnchor(GameTooltip, UIParent)
	if not is_secret(instanceID) and instanceID then
		if isDebuff then
			if GameTooltip.SetUnitDebuffByAuraInstanceID then
				GameTooltip:SetUnitDebuffByAuraInstanceID(unit, instanceID)
				return
			end
		elseif GameTooltip.SetUnitBuffByAuraInstanceID then
			GameTooltip:SetUnitBuffByAuraInstanceID(unit, instanceID)
			return
		end
	end
	if index and filter then
		GameTooltip:SetUnitAura(unit, index, filter)
	end
end

local function aura_onleave()
	GameTooltip:Hide()
end

local function create_cooldown(frame)
	local cd = CreateFrame("Cooldown",nil,frame,"CooldownFrameTemplate")
	cd:SetHideCountdownNumbers(true)
	local texture = frame:CreateTexture(nil,"OVERLAY")
	texture:SetTexCoord(0.1,0.9,0.1,0.9)
	cd[1] = texture
	return cd
end

local function create_multiple_cooldown(frame,buffs,tooltip)
	local tb = {}
	for i = 1,buffs do
		local ele = create_cooldown(frame)
		if tooltip then
			ele:SetScript("OnEnter",aura_onenter)
			ele:SetScript("OnLeave",aura_onleave)
		end
		tb[i] = ele
	end
	return tb
end

local function set_point_multiple_cooldown(tb,frame,b,e,size)
	tb[1]:ClearAllPoints()
	tb[1]:SetPoint(b,frame,b)
	size = size / #tb
	tb[1]:SetSize(size,size)
	tb[1][1]:SetAllPoints(tb[1])
	for i = 2, #tb-1 do
		tb[i]:ClearAllPoints()
		tb[i]:SetPoint(b,tb[i-1],e)
		tb[i]:SetSize(size,size)
		tb[i][1]:SetAllPoints(tb[i])
	end
	tb[#tb]:ClearAllPoints()
	tb[#tb]:SetPoint(e,frame,e)
	tb[#tb]:SetSize(size,size)
	tb[#tb][1]:SetAllPoints(tb[#tb])
end

local backdrop
local fontsize,fontsizescale
local fontwidth
local fontpath
local statusbartexturepath

local function config_unitbutton(frame,secure)
	local profile = CRaidFrame.db.profile
	local vertical = profile.vertical
	local virtualframe,statusbar,resourcebar,absorb_bar,border_frame = frame[1],frame[2],frame[3],frame[4],frame[9]
	local rb = profile.resourcebar~=false
	local rsbsz = profile.resourcebar_length
	local width,height = profile.width,profile.height
	border_frame:SetBackdrop(backdrop)
	if not secure and frame:CanChangeAttribute() then
		local bindings = profile.bindings
		for i=1,#bindings do
			local ele = bindings[i]
			local ele1,ele2,ele3,ele4,ele5 = ele[1],ele[2],ele[3],ele[4],ele[5]
			frame:SetAttribute(ele1,ele2)
			if ele3 and ele4 then
				frame:SetAttribute(ele3,ele4)
			end
			if ele5 then
				frame:SetAttribute(ele5,nil)
			end
		end
		frame:SetSize(width,height)
	end
	local frame_width,frame_height = frame:GetSize()
	local border_size = backdrop.edgeSize
	virtualframe:SetSize(frame_width-border_size,frame_height-border_size)
	statusbar:ClearAllPoints()
	statusbar:SetStatusBarTexture(statusbartexturepath)
	resourcebar:ClearAllPoints()
	resourcebar:SetStatusBarTexture(statusbartexturepath)
	absorb_bar:SetStatusBarTexture(statusbartexturepath)
	absorb_bar:SetAllPoints(statusbar)
--	frame[3]:SetTexture(bgtx)
	local frame5 = frame[5]
	frame5:SetFont(fontpath,fontsize)
	local dispel = frame[8]
	dispel:ClearAllPoints()
	if vertical then
		statusbar:SetOrientation("VERTICAL")
		statusbar:SetRotatesTexture(true)
		absorb_bar:SetOrientation("VERTICAL")
		absorb_bar:SetRotatesTexture(true)
		statusbar:SetPoint("TOPLEFT")
		statusbar:SetPoint("BOTTOMLEFT")
		if rb then
			resourcebar:SetOrientation("VERTICAL")
			resourcebar:SetRotatesTexture(true)
			resourcebar:SetPoint("BOTTOMRIGHT")
			resourcebar:SetPoint("TOPRIGHT")
			statusbar:SetPoint("TOPRIGHT",resourcebar,"TOPLEFT")
			statusbar:SetPoint("BOTTOMRIGHT",resourcebar,"BOTTOMLEFT")
			resourcebar:SetWidth(rsbsz)
			resourcebar:Show()
		else
			resourcebar:Hide()
			statusbar:SetPoint("BOTTOMLEFT")
			statusbar:SetPoint("BOTTOMRIGHT")
		end
		set_point_multiple_cooldown(frame[6],statusbar,"TOPLEFT","BOTTOMLEFT",height)
		set_point_multiple_cooldown(frame[7],statusbar,"TOPRIGHT","BOTTOMRIGHT",height)
		dispel:SetPoint("BOTTOM",statusbar,"BOTTOM")
	else
		statusbar:SetOrientation("HORIZONTAL")
		statusbar:SetRotatesTexture(false)
		absorb_bar:SetOrientation("HORIZONTAL")
		absorb_bar:SetRotatesTexture(false)
		statusbar:SetPoint("TOPLEFT")
		statusbar:SetPoint("TOPRIGHT")
		if rb then
			statusbar:SetPoint("BOTTOMLEFT",resourcebar,"TOPLEFT")
			statusbar:SetPoint("BOTTOMRIGHT",resourcebar,"TOPRIGHT")
			resourcebar:SetOrientation("HORIZONTAL")
			resourcebar:SetRotatesTexture(false)
			resourcebar:SetPoint("BOTTOMLEFT")
			resourcebar:SetPoint("BOTTOMRIGHT")
			resourcebar:SetHeight(rsbsz)
			resourcebar:Show()
		else
			resourcebar:Hide()
			statusbar:SetPoint("BOTTOMLEFT")
			statusbar:SetPoint("BOTTOMRIGHT")
		end
		set_point_multiple_cooldown(frame[6],statusbar,"TOPLEFT","TOPRIGHT",width)
		set_point_multiple_cooldown(frame[7],statusbar,"BOTTOMLEFT","BOTTOMRIGHT",width)
		dispel:SetPoint("RIGHT",statusbar,"RIGHT")
	end

	local mn = width
	if height < mn then
		mn = height
	end
	mn = mn / 4
	dispel:SetSize(mn,mn)
	dispel[1]:SetAllPoints(dispel)
	CRaidFrame:SendMessage("CRFCfg",frame,profile)
end

local buffs,bf
local debuffs,df
local simple

local harmfulfilter
local helpfulfilter

local aura_records = {}

local function cooldown_from_aura_duration(cooldown, unit, auraInstanceID)
	if not C_UnitAuras_GetAuraDuration or not cooldown.SetCooldownFromDurationObject or not auraInstanceID then
		return false
	end
	local ok, duration = pcall(C_UnitAuras_GetAuraDuration, unit, auraInstanceID)
	if not ok or not duration then return false end
	return pcall(cooldown.SetCooldownFromDurationObject, cooldown, duration)
end

local function clear_aura_cooldown(cooldown)
	if cooldown.Clear then
		pcall(cooldown.Clear, cooldown)
	else
		pcall(cooldown.SetCooldown, cooldown, 0, 0)
	end
end

local function update_auras(unit,tb,dispeldebuff)
	wipe(aura_records)
	local filter
	local isplayer
	if dispeldebuff then
		filter = harmfulfilter
	else
		filter = helpfulfilter
		local is_unit = UnitIsUnit(unit,"player")
		if not is_secret(is_unit) then
			isplayer = not not is_unit
		end
	end
	local index = 1
	while true do
		local aura = CRaidFrame.GetAuraDataByIndex(unit,index,filter)
		if is_secret(aura) then break end
		if not aura then break end
		local icon = aura.icon
		local duration = aura.duration
		local expires = aura.expirationTime
		local spellID = aura.spellId
		local caster = aura.sourceUnit
		local dispelType = aura.dispelName
		local isBossDebuff = aura.isBossAura
		local instanceID = aura.auraInstanceID
		if is_secret(instanceID) then instanceID = nil end

		local duration_secret = is_secret(duration)
		local expires_secret = is_secret(expires)
		local duration_num, expires_num
		local active = true
		if duration_secret or expires_secret then
			active = true
		else
			duration_num, expires_num = duration, expires
			if not duration or not expires then
				active = false
			elseif type(duration) == "number" and duration < 0 then
				active = false
			end
		end

		if active then
			local spell_secret = is_secret(spellID)
			local readable_spell = (not spell_secret) and spellID ~= nil
			local include = false
			local key = 63
			local has_dispel = false
			if not is_secret(dispelType) then
				has_dispel = (dispelType ~= nil and dispelType ~= "")
			end

			if dispeldebuff then
				if df then
					if spell_secret or not readable_spell then
						include = true
						key = 63
					else
						local v = debuffs[spellID]
						if v ~= nil then
							include = true
							key = v
						end
					end
				else
					if spell_secret or not readable_spell then
						include = true
						key = 63
					else
						local v = debuffs[spellID]
						if v ~= 0 then
							include = true
							if v ~= nil then key = v else key = 63 end
						end
					end
				end
			else
				if bf then
					if spell_secret or not readable_spell then
						include = true
						key = 63
					else
						local v = buffs[spellID]
						if v ~= nil then
							include = true
							key = (v == 0 and 63 or 63 - v)
						end
					end
				else
					if spell_secret or not readable_spell then
						include = true
						key = 63
					else
						local v = buffs[spellID]
						if v ~= 0 then
							if v ~= nil then key = 63 - v else key = 63 end
							local allowed = true
							if not is_secret(isBossDebuff) and isBossDebuff then
								allowed = true
							elseif is_secret(caster) then
								allowed = true
							elseif caster ~= "player" then
								allowed = false
							elseif isplayer == false then
								allowed = true
							elseif isplayer == true then
								allowed = self_buff and self_buff[spellID] and true or false
							else
								allowed = true
							end
							if allowed then
								include = true
								if self_buff then self_buff[spellID] = true end
							end
						end
					end
				end
			end

			if include then
				aura_records[#aura_records+1] = {
					index = index,
					key = key or 63,
					icon = icon,
					duration = duration_num,
					expires = expires_num,
					duration_secret = duration_secret,
					expires_secret = expires_secret,
					instanceID = instanceID,
					has_dispel = (dispeldebuff and has_dispel) and true or false,
				}
			end
		end
		index = index + 1
	end

	table_sort(aura_records, function(a,b)
		if a.key == b.key then
			return a.index < b.index
		end
		return a.key < b.key
	end)

	local n = #tb
	if #aura_records < n then
		n = #aura_records
	end
	local j = 1
	local dispel_shown = false
	for i=1,n do
		local rec = aura_records[i]
		local t
		if rec.has_dispel and dispeldebuff and not dispel_shown then
			t = dispeldebuff
			dispel_shown = true
		else
			t = tb[j]
			j = j + 1
		end
		if t then
			local set_by_duration = false
			if rec.instanceID then
				set_by_duration = cooldown_from_aura_duration(t, unit, rec.instanceID)
			end
			if not set_by_duration then
				if not rec.duration_secret and not rec.expires_secret
					and type(rec.duration) == "number" and type(rec.expires) == "number" then
					pcall(t.SetCooldown, t, rec.expires - rec.duration, rec.duration)
				else
					clear_aura_cooldown(t)
				end
			end
			local t1 = t[1]
			if t1 then
				pcall(t1.SetTexture, t1, rec.icon)
				t1:Show()
			end
			t[2] = unit
			t[3] = rec.index
			t[4] = filter
			t[5] = rec.instanceID
			t[6] = dispeldebuff and true or false
			t:Show()
		end
	end
	for i=j,#tb do
		local tbi = tb[i]
		tbi:Hide()
		tbi[1]:Hide()
	end
	if dispeldebuff and not dispel_shown then
		dispeldebuff:Hide()
		dispeldebuff[1]:Hide()
	end
end

local function update(self,tag)
	local unit = self:GetAttribute("unit")
	self.unit = unit
	local virtualframe = self[1]
	local exists = UnitExists(unit)
	if not is_secret(exists) and not exists then
		virtualframe:Hide()
		return
	end
	local statusbar = self[2]
	local resourcebar = self[3]
	local absorb_bar = self[4]
	if tag < 1 then
		local _,class = UnitClass(unit)
		if is_secret(class) then class = nil end
		local color = class and CLASS_COLORS[class]
		if color then
			local r,g,b = color.r,color.g,color.b
			statusbar:SetStatusBarColor(r,g,b)
			absorb_bar:SetStatusBarColor(r,g,b)
		elseif class then
			virtualframe:Hide()
			return
		else
			statusbar:SetStatusBarColor(1,1,1)
			absorb_bar:SetStatusBarColor(1,1,1)
		end
		if resource_bar_healer_only ~= nil then
			local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
			if is_secret(role) then role = nil end
			local roleishealer = (role == "HEALER")
			if roleishealer then
				if resource_bar_healer_only then
					statusbar:SetPoint("TOPRIGHT",resourcebar,"TOPLEFT")
					statusbar:SetPoint("BOTTOMRIGHT",resourcebar,"BOTTOMLEFT")
				else
					statusbar:SetPoint("BOTTOMLEFT",resourcebar,"TOPLEFT")
					statusbar:SetPoint("BOTTOMRIGHT",resourcebar,"TOPRIGHT")
				end
				resourcebar:Show()
			else
				resourcebar:Hide()
				if resource_bar_healer_only then
					statusbar:SetPoint("TOPRIGHT")
					statusbar:SetPoint("BOTTOMRIGHT")
				else
					statusbar:SetPoint("BOTTOMLEFT",virtualframe,"BOTTOMLEFT")
					statusbar:SetPoint("BOTTOMRIGHT",virtualframe,"BOTTOMRIGHT")
				end
			end
		end
	end
	if tag == 4 or tag < 2 then
		local in_different_phase = false
		if UnitPhaseReason then
			local reason = UnitPhaseReason(unit)
			if not is_secret(reason) and reason then
				in_different_phase = true
			end
		end
		local friendly = UnitIsFriend("player",unit)
		if is_secret(friendly) then friendly = true end
		local is_self = UnitIsUnit(unit,"player")
		if is_secret(is_self) then is_self = false end
		local alpha
		if in_different_phase or not friendly then
			alpha = 0.1
		elseif is_self then
			alpha = 0.9
		elseif InCombatLockdown() then
			local in_range, checked_range = UnitInRange(unit)
			if is_secret(in_range) or is_secret(checked_range) then
				in_range = nil
			end
			if in_range == true then
				alpha = 0.9
			else
				local visible = UnitIsVisible(unit)
				if is_secret(visible) then visible = nil end
				if visible == true then
					alpha = 0.5
				else
					alpha = 0.25
				end
			end
		else
			local d3 = CheckInteractDistance(unit,3)
			if is_secret(d3) then d3 = nil end
			local d1 = CheckInteractDistance(unit,1)
			if is_secret(d1) then d1 = nil end
			local in_range, checked_range = UnitInRange(unit)
			if is_secret(in_range) or is_secret(checked_range) then
				in_range = nil
			end
			local item_in_range
			if IsItemInRange then
				item_in_range = IsItemInRange(35278, unit)
				if is_secret(item_in_range) then item_in_range = nil end
			end
			if d3 == true then
				alpha = 0.9
			elseif d1 == true then
				alpha = 0.78
			elseif in_range == true then
				alpha = 0.65
			elseif item_in_range == true then
				alpha = 0.25
			else
				alpha = 0.2
			end
		end
		if self:IsMouseOver() then
			alpha = alpha + 0.1
		end
		statusbar:SetAlpha(alpha)
		resourcebar:SetAlpha(alpha)
		absorb_bar:SetAlpha(alpha)
		if tag < 2 then
			local raw_healthmax = UnitHealthMax(unit)
			local health = UnitHealth(unit)
			local health_secret = is_secret(raw_healthmax) or is_secret(health)
			local healthmax = raw_healthmax
			if not health_secret and UnitGetTotalHealAbsorbs then
				local heal_absorb = UnitGetTotalHealAbsorbs(unit)
				if not is_secret(heal_absorb) and heal_absorb ~= nil then
					healthmax = raw_healthmax + heal_absorb
				end
			end
			local absorbs = UnitGetTotalAbsorbs and UnitGetTotalAbsorbs(unit)
			local absorbs_secret = is_secret(absorbs)
			if not absorbs_secret and absorbs == nil then absorbs = 0 end

			local name = UnitName(unit)
			if is_secret(name) then name = nil end
			wipe(text_ctb)
			local ghost = UnitIsGhost(unit)
			if is_secret(ghost) then ghost = nil end
			local dead = UnitIsDead(unit)
			if is_secret(dead) then dead = nil end
			if ghost == true then dead = true end
			if name then
				if dead then
					text_ctb[#text_ctb+1] = "|cffff0000"
					text_ctb[#text_ctb+1] = name
					text_ctb[#text_ctb+1] = "|r"
				else
					text_ctb[#text_ctb+1] = name
				end
			end
			local role
			if not simple then
				if UnitGroupRolesAssigned then
					local assigned_role = UnitGroupRolesAssigned(unit)
					if not is_secret(assigned_role) then role = assigned_role end
					if role then
						if role == "TANK" then
							text_ctb[#text_ctb+1] = "\n|T337497:16:16:0:0:64:64:0:19:22:41|t"
						elseif role == "HEALER" and resource_bar_healer_only == nil then
							text_ctb[#text_ctb+1] = "\n|T337497:16:16:0:0:64:64:20:39:1:20|t"
						else
							role = nil
						end
					end
				end
				local group_leader = UnitIsGroupLeader(unit)
				if not is_secret(group_leader) and group_leader then
					if role then
						text_ctb[#text_ctb+1] = ' '
					else
						text_ctb[#text_ctb+1] = '\n'
						role = true
					end
					text_ctb[#text_ctb+1] = "|T337497:16:16:0:0:64:64:0:19:1:20|t"
				end
				local raid_target_index = GetRaidTargetIndex(unit)
				if not is_secret(raid_target_index) and raid_target_index then
					if role then
						text_ctb[#text_ctb+1] = ' '
					else
						text_ctb[#text_ctb+1] = '\n'
					end
					text_ctb[#text_ctb+1] = "|T"
					text_ctb[#text_ctb+1] = 137000 + raid_target_index
					text_ctb[#text_ctb+1] = ":0|t"
				end
			end
			if in_different_phase then
				if role then
					text_ctb[#text_ctb+1] = ' '
					role = true
				else
					text_ctb[#text_ctb+1] = '\n'
				end
				text_ctb[#text_ctb+1] = "|T446212:0:0:0:0:32:32:5:27:5:27|t"
			end
			local connected = UnitIsConnected(unit)
			if is_secret(connected) then connected = nil end
			if connected == false then
				text_ctb[#text_ctb+1] = '\n'
				text_ctb[#text_ctb+1] = PLAYER_OFFLINE
			end
			if not simple then
				if dead == true then
					local incoming_res = UnitHasIncomingResurrection(unit)
					if is_secret(incoming_res) then incoming_res = nil end
					if incoming_res == true then
						text_ctb[#text_ctb+1] = '\nRESCUE'
					elseif ghost == true then
						text_ctb[#text_ctb+1] = '\n'
						text_ctb[#text_ctb+1] = GHOST
					end
				else
					local incoming = UnitGetIncomingHeals and UnitGetIncomingHeals(unit)
					local incoming_secret = is_secret(incoming)
					if not incoming_secret and incoming == nil then incoming = 0 end
					if not health_secret and not absorbs_secret and not incoming_secret and healthmax > 0 then
						if health < healthmax or 0 < incoming then
							text_ctb[#text_ctb+1] = '\n'
							text_ctb[#text_ctb+1] = math_floor(((incoming+health-healthmax)/(healthmax+absorbs))*100 + 0.5)
						end
					end
				end
			end
			local status = GetReadyCheckStatus(unit)
			if not is_secret(status) and status then
				if status == "notready" then
					text_ctb[#text_ctb+1] = "\n|T136813:14|t"
				elseif status == "ready" then
					text_ctb[#text_ctb+1] = "\n|T136814:14|t"
				elseif status == "waiting" then
					text_ctb[#text_ctb+1] = "\n|T136815:14|t"
				end
			end
			local concatstr = table_concat(text_ctb)
			local fontobj = self[5]
			fontobj:SetText(concatstr)
			local strwidth = fontobj:GetStringWidth()
			if fontwidth < strwidth then
				fontobj:SetFont(fontpath,fontsizescale)
			else
				fontobj:SetFont(fontpath,fontsize)
			end
			if health_secret then
				pcall(statusbar.SetMinMaxValues, statusbar, 0, healthmax)
				pcall(statusbar.SetValue, statusbar, health)
			else
				statusbar:SetMinMaxValues(0,healthmax)
				statusbar:SetValue(health)
			end
			if not health_secret and not absorbs_secret and absorbs ~= 0 then
				absorb_bar:SetValue(health+absorbs)
				absorb_bar:SetMinMaxValues(0,healthmax)
				local r,g,b = statusbar:GetStatusBarColor()
				absorb_bar:SetStatusBarColor(1-r,1-g,1-b)
				absorb_bar:Show()
			else
				absorb_bar:Hide()
			end
		end
	end

	if (tag < 1 or tag == 2) and resourcebar:IsShown() then
		local powerType = UnitPowerType(unit)
		local powerType_secret = is_secret(powerType)
		if powerType_secret or powerType ~= nil then
			if not powerType_secret then
				local powercolor = PowerBarColor[powerType]
				if powercolor then
					resourcebar:SetStatusBarColor(powercolor.r,powercolor.g,powercolor.b,powercolor.a)
				end
			end
			local powermax = UnitPowerMax(unit)
			local power = UnitPower(unit)
			if is_secret(powermax) or is_secret(power) then
				pcall(resourcebar.SetMinMaxValues, resourcebar, 0, powermax)
				pcall(resourcebar.SetValue, resourcebar, power)
			else
				resourcebar:SetMinMaxValues(0,powermax)
				resourcebar:SetValue(power)
			end
		end
	end
	if tag == -1 or tag == 3 then
		update_auras(unit,self[6])
		update_auras(unit,self[7],self[8])
	end
	local crfunit = CRaidFrame.crfunit
	if crfunit then
		for i=1,#crfunit do
			crfunit(self,unit,tag)
		end
	end
	virtualframe:Show()
end

local function on_enter(self)
	update(self,0)
	UnitFrame_OnEnter(self)
end

local function on_leave(self)
	update(self,0)
	UnitFrame_OnLeave(self)
end

local buttons = {}

local function feedback(tag,event,...)
	for i=1,#buttons do
		local bi = buttons[i]
		for j=1,#bi do
			update(bi[j],tag)
		end
	end
	local feedbacks=CRaidFrame.feedbacks
	if feedbacks then
		for i=1,#feedbacks do
			feedbacks[i](buttons,tag)
		end
	end
end

local function time_feedback()
	feedback(4)
end


local function configure(tb,h)
	local frame = _G[h]
	local k1,v1 = h:match("CRaidFrame([0-9]+)UnitButton([0-9]+)")
	k1=tonumber(k1)
	v1=tonumber(v1)
	local bk1 = buttons[k1]
	if bk1 == nil then
		bk1 = {}
		buttons[k1] = bk1
	end
	bk1[v1] = frame
	frame:RegisterForClicks("AnyDown")
	local virtualframe = CreateFrame("Frame",nil,frame)
	virtualframe:SetFrameLevel(frame:GetFrameLevel())
	virtualframe:SetPoint("CENTER")
	local statusbar = CreateFrame("StatusBar",nil,virtualframe)
	statusbar:SetFrameLevel(virtualframe:GetFrameLevel())
	local absorb_bar = CreateFrame("StatusBar",nil,virtualframe)
	absorb_bar:SetFrameLevel(virtualframe:GetFrameLevel()-1)
	local resourcebar = CreateFrame("StatusBar",nil,virtualframe)
	resourcebar:SetFrameLevel(virtualframe:GetFrameLevel())

	local font = virtualframe:CreateFontString(nil,nil,"GameFontNormalSmall")
	font:SetPoint("CENTER",statusbar,"CENTER",0,0)

	local profile = CRaidFrame.db.profile
	if not profile.player_tooltip then
		frame:SetScript("OnEnter",on_enter)
		frame:SetScript("OnLeave",on_leave)
	end
	frame[1]=virtualframe
	frame[2]=statusbar
	frame[3]=resourcebar
	frame[4]=absorb_bar
	frame[5]=font
	frame[6]=create_multiple_cooldown(statusbar,profile.buffs,not profile.tooltip)
	frame[7]=create_multiple_cooldown(statusbar,profile.debuffs,not profile.tooltip)
	frame[8]=create_cooldown(statusbar)
	local border_frame = CreateFrame("Frame",nil,virtualframe, "BackdropTemplate")
	border_frame:SetAllPoints(frame)
	border_frame:SetFrameLevel(frame:GetFrameLevel())
	frame[9]=border_frame
	CRaidFrame.SendMessage(CRaidFrame,"CRFNew",frame,profile,create_cooldown)
	config_unitbutton(frame,true)
end

local function unit_event(tag,event,unit)
	local ui = unit:match("raid([0-9]+)")
	local bi
	if ui then
		ui = tonumber(ui)
		local name, rank, subgroup = GetRaidRosterInfo(ui)
		bi = buttons[subgroup]
	elseif unit=="player" or unit:find("party([0-9]+)") then
		bi = buttons[1]
	else
		return
	end
	for i=1,#bi do
		local ele = bi[i]
		if ele:GetAttribute("unit") == unit then
			update(ele,tag)
			return
		end
	end
end

local has_absort_event
if UnitGetTotalAbsorbs then
	has_absort_event = true
end
local crf_frame

function CRaidFrame.Update()
	local profile = CRaidFrame.db.profile
	if profile.release then
		CRaidFrame.Update = nil
	end

	if profile.dispellabledebuffsonly then
		harmfulfilter = "HARMFUL|RAID"
	else
		harmfulfilter = "HARMFUL"
	end
	if profile.castablebuffsonly then
		helpfulfilter = "HELPFUL|RAID|"
	else
		helpfulfilter = "HELPFUL"
	end
	if not profile.notplayerbuffsonly then
		helpfulfilter = helpfulfilter .. "|PLAYER"
	end
	local width,height = profile.width,profile.height
	local LSM = LibStub("LibSharedMedia-3.0")
	fontpath = LSM:HashTable("font")[profile.font]
	statusbartexturepath = LSM:HashTable("statusbar")[profile.statusbar]
	fontsize = profile.font_size
	fontwidth = width + profile.max_font_width_diff
	fontsizescale = fontsize*profile.font_scale
	simple = height <= 55
	local tb = {[[
	RegisterUnitWatch(self)
	local w,h=]],width,",",height,[[	
	self:SetWidth(w)
	self:SetHeight(h)
	self:SetAttribute("initial-width",w)
	self:SetAttribute("initial-height",h)
	self:GetParent():CallMethod("initialConfigFunction", self:GetName(),self)
	]]}
	local bindings = profile.bindings
	for i=1,#bindings do
		local ele = bindings[i]
		local ele1,ele2,ele3,ele4,ele5 = ele[1],ele[2],ele[3],ele[4],ele[5]
		tb[#tb+1]=[[self:SetAttribute("]]
		tb[#tb+1]=ele1
		tb[#tb+1]=[[","]]
		tb[#tb+1]=ele2
		tb[#tb+1]=[[")
		]]
		if ele3 and ele4 then
			tb[#tb+1]=[[self:SetAttribute("]]
			tb[#tb+1]=ele3
			tb[#tb+1]=[[","]]
			tb[#tb+1]=ele4
			tb[#tb+1]=
			[[")
			]]
		end
		if ele5 then
			tb[#tb+1]="self:SetAttribute(\""
			tb[#tb+1]=ele5
			tb[#tb+1]=
			[[",nil)
			]]
		end
	end
	local str = table_concat(tb)
	local anchor = profile.anchor
	local anchor_point = profile.width
	local left,bottom = profile.left,profile.bottom
	crf_frame:ClearAllPoints()
	local anchor_string = "BOTTOMLEFT"
	if anchor == 1 then
		anchor_string="TOPLEFT"
		crf_frame:SetPoint(anchor_string,left,-bottom)
	elseif anchor == 2 then
		anchor_string="TOPRIGHT"
		crf_frame:SetPoint(anchor_string,-left,-bottom)
		anchor_point = -anchor_point
	elseif anchor == 4 then
		anchor_string="BOTTOMRIGHT"
		crf_frame:SetPoint(anchor_string,-left,bottom)
		anchor_point = -anchor_point
	else
		crf_frame:SetPoint(anchor_string,left,bottom)
	end
	crf_frame:SetSize(width*8,height*5)
	local show_solo = not profile.show_solo
	for i=1,#crf_frame do
		local ele = crf_frame[i]
		ele:ClearAllPoints()
		ele:SetPoint(anchor_string,(i-1)*anchor_point,0)
		ele:SetAttribute("initialConfigFunction",str)
		ele:SetAttribute("showSolo",show_solo)
	end	
	backdrop ={bgFile = LSM:HashTable("background")[profile.background],
	edgeFile = LSM:HashTable("border")[profile.border],
	edgeSize = profile.border_size}
	for i=1,#buttons do
		local bi=buttons[i]
		for j=1,#bi do
			config_unitbutton(bi[j])
		end
	end
	if CRaidFrame.timer then
		CRaidFrame.timer:Cancel()
	end
	CRaidFrame:UnregisterAllEvents()
	if not profile.event then
		CRaidFrame:RegisterEvent("UNIT_PHASE",unit_event,0)
		CRaidFrame:RegisterEvent("UNIT_CONNECTION",unit_event,0)
		CRaidFrame:RegisterEvent("UNIT_FLAGS",unit_event,0)
		CRaidFrame:RegisterEvent("UNIT_HEALTH", unit_event,1)
		CRaidFrame:RegisterEvent("UNIT_MAXHEALTH", unit_event,1)
		if has_absort_event then
			CRaidFrame:RegisterEvent("UNIT_ABSORB_AMOUNT_CHANGED",unit_event,1)
			CRaidFrame:RegisterEvent("UNIT_HEAL_ABSORB_AMOUNT_CHANGED",unit_event,1)
			CRaidFrame:RegisterEvent("UNIT_HEAL_PREDICTION",unit_event,1)
		end
		if profile.resourcebar~=false then
			CRaidFrame:RegisterEvent("UNIT_POWER_UPDATE",unit_event,2)
			CRaidFrame:RegisterEvent("UNIT_MAXPOWER",unit_event,2)
			CRaidFrame:RegisterEvent("UNIT_POWER_FREQUENT",unit_event,2)
		end
		local v = 0
		if not profile.disable_unit_aura then
			CRaidFrame:RegisterEvent("UNIT_AURA",unit_event,3)
			v = -1
		end
		CRaidFrame:RegisterEvent("PLAYER_REGEN_DISABLED",feedback,v)
		CRaidFrame:RegisterEvent("PLAYER_REGEN_ENABLED",feedback,v)
		CRaidFrame:RegisterEvent("RAID_TARGET_UPDATE",feedback,v)
		CRaidFrame:RegisterEvent("GROUP_ROSTER_UPDATE",feedback,v)
		CRaidFrame:RegisterEvent("RAID_ROSTER_UPDATE",feedback,v)
		CRaidFrame:RegisterEvent("READY_CHECK",feedback,v)
		CRaidFrame:RegisterEvent("READY_CHECK_CONFIRM",feedback,v)
		CRaidFrame:RegisterEvent("READY_CHECK_FINISHED",feedback,v)
		CRaidFrame:RegisterEvent("PLAYER_ROLES_ASSIGNED",feedback,v)
		CRaidFrame:RegisterEvent("INCOMING_RESURRECT_CHANGED",feedback,v)
		CRaidFrame:RegisterEvent("UNIT_NAME_UPDATE",feedback,v)
	end
	if profile.timer then
		CRaidFrame.timer = C_Timer.NewTicker(profile.refresh_rate,time_feedback)
	end
	crf_frame:SetMovable(profile.lock or false)
	crf_frame:EnableMouse(profile.lock or false)
	if profile.resourcebar == nil then
		resource_bar_healer_only = profile.vertical or false
	else
		resource_bar_healer_only = nil
	end
	buffs = profile[1] or {}
	debuffs = profile[2] or {}
	self_buff = profile.self_buff or {}
	profile.self_buff = self_buff
	bf = profile.b
	df = profile.d
	crf_frame:Show()
	feedback(0)
end

function CRaidFrame:OnEnable()
	crf_frame = CreateFrame("Frame",nil,UIParent)
	crf_frame:Hide()
	crf_frame:SetScript("OnMouseDown",function(self) 
		if not InCombatLockdown() then
			self:StartMoving()
		end
	end)
	crf_frame:SetScript("OnMouseUp", function(self)
		self:StopMovingOrSizing()
		local left,bottom=self:GetLeft(),self:GetBottom()
		local profile = CRaidFrame.db.profile
		local rswidth,rsheight = CRaidFrame.GetScreenSize()
		local anchor = profile.anchor
		if anchor == 1 then
			bottom = rsheight - bottom
			bottom = bottom - 5*profile.height
		elseif anchor == 2 then
			bottom = rsheight - bottom
			bottom = bottom + 5*profile.height
			left = rswidth - left
			left = left - 8*profile.width
		elseif anchor == 4 then
			left = rswidth - left
			left = left - 8*profile.width
		end
		profile.left,profile.bottom = left,bottom
	end)
	crf_frame:SetScript("OnDragStop", crf_frame.StopMoving)
	local show_solo = not CRaidFrame.db.profile.show_solo
	for i=1,8 do
		local ele = CreateFrame("Frame", "CRaidFrame"..i, crf_frame, "SecureGroupHeaderTemplate")
		ele:SetAttribute("template", "SecureUnitButtonTemplate")
		ele:SetAttribute("templateType", "Button")
		ele:SetAttribute("showParty", true)
		ele:SetAttribute("showRaid", 	true)
		ele:SetAttribute("showPlayer", true)
		ele:SetAttribute("showSolo",show_solo)
		ele:SetAttribute("groupFilter",i)
		ele.initialConfigFunction = configure
		ele:Show()
		crf_frame[i] = ele
	end
	CRaidFrame.crf_frame = crf_frame	-- allow other addons to access crf_frame
	CRaidFrame.Update()
	self.OnInitialize = nil
	self.OnEnable = nil
end
