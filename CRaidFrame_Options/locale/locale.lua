-- Embedded localization tables for World of Warcraft.
-- English is the fallback; only existing translations from this addon are embedded.
local LOCALE = GetLocale()

local enUS = {
	["Anchor"] = "Anchor",
	["Border"] = "Border",
	["Border Size"] = "Border Size",
	["Bottom"] = "Bottom",
	["Font"] = "Font",
	["Left"] = "Left",
	["Resource Bar"] = "Resource Bar",
	["Resource Bar Length"] = "Resource Bar Length",
	["Timer"] = "Timer",
	["castablebuffsonly_desc"] = "\"Display Only Castable Buffs\" is a feature or setting in a game or application that enables the user to view and access only the buffs or beneficial effects that can be cast or applied in the current situation or scenario.\n\nThis feature is handy in games where buffs have limited duration or usage, and the player needs to identify which buffs are still available to use quickly. By filtering out buffs that cannot be cast or applied, the player can save time and focus on the buffs that are relevant to their current needs.\n\nIn summary, \"Display Only Castable Buffs\" is a convenient tool for gamers and application users who want to streamline their buff management and optimize their performance.",
	["castablebuffsonly_name"] = "Display Only Castable Buffs",
	["font_scale_desc"] = "A scaling factor is applied to the font size when it is approaching the width of the frame.",
	["font_scale_name"] = "Font Scale",
	["max_font_width_diff_desc"] = "Specify the variances for the maximum allowable font width in relation to the frame width.",
	["max_font_width_diff_name"] = "Max font width diff",
	["playerbuffsonly_desc"] = "Display only the buffs cast by your character.",
	["playerbuffsonly_name"] = "Display Only Player Buffs",
}

local zhCN = {
	["Anchor"] = "锚点",
	["Border"] = "边框",
	["Border Size"] = "边框大小",
	["Bottom"] = "底",
	["Font"] = "字体",
	["Left"] = "左",
	["Resource Bar"] = "资源条",
	["Resource Bar Length"] = "资源条长度",
	["Timer"] = "计时器",
	["castablebuffsonly_desc"] = "\"仅显示可施放的增益效果\" 是游戏或应用程序中的一个功能或设置，使用户能够查看并仅访问当前情况下可以施放或应用的增益效果。\n\n此功能在增益效果的持续时间或使用次数有限的游戏中特别有用，玩家需要快速确定仍可用于使用的增益效果。通过过滤无法施放或应用的增益效果，玩家可以节省时间并集中精力处理与其当前需求相关的增益效果。\n\n总之，“仅显示可施放的增益效果”是游戏玩家和应用程序用户的方便工具，帮助其简化增益效果管理并优化其性能。",
	["castablebuffsonly_name"] = "仅显示可施放的增益效果",
	["font_scale_desc"] = "当字体接近框架的宽度时，会应用一个缩放因子到字体大小上。",
	["font_scale_name"] = "字体缩放",
	["max_font_width_diff_desc"] = "指定最大允许字体宽度与框架宽度相关的差异。",
	["max_font_width_diff_name"] = "最大字体宽度差",
	["playerbuffsonly_desc"] = "只显示你的角色施放的增益效果。",
	["playerbuffsonly_name"] = "只显示玩家自身的增益效果",
}

local tables = {
	enUS = enUS, enGB = enUS,
	zhCN = zhCN,
}
setmetatable(enUS, { __index = function(_, key) return key end })
local L = tables[LOCALE] or enUS
if L ~= enUS then
	setmetatable(L, { __index = enUS })
end
CRaidFrame_Locale = L
