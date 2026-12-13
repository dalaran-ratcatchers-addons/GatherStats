-- GatherStats: one-screen overview of gathered materials on all characters.
-- Item data (bags, bank, mail) comes from Syndicator, which caches every character you log in on.
-- Each category is a row of item icons with the total count; hover an icon for the per-character split.

local ICON = 36
local GAP = 4
local LABEL_W = 110
local MAX_PER_LINE = 14
local CRAFT_PER_LINE = 8
local PANEL_GAP = 24
local SECTION_GAP = 8
local PAD = 12
local TOP = 60
local BOTTOM = 40

local db
local Refresh

-- ** Categories **

local CATEGORIES = { "Ore", "Bars", "Stone", "Gems", "Metal & Stone", "Herbs", "Leather", "Cloth", "Elemental", "Cooking" }

-- Known vanilla materials, listed in tier order so they sort naturally
local KNOWN, ORDER = {}, {}
local nextOrder = 0
local function Add(category, ids)
	for _, id in ipairs(ids) do
		nextOrder = nextOrder + 1
		KNOWN[id] = category
		ORDER[id] = nextOrder
	end
end

Add("Ore", { 2770, 2771, 2775, 2772, 2776, 3858, 7911, 10620, 11370 })
Add("Bars", { 2840, 3576, 2841, 2842, 3575, 3859, 3577, 3860, 6037, 12359, 11371, 12360 })
Add("Stone", { 2835, 2836, 2838, 7912, 12365 })
Add("Gems", { 774, 818, 1210, 1206, 1705, 1529, 3864, 7909, 7910, 12361, 12799, 12800, 12364, 12363 })
Add("Herbs", { 2447, 765, 2449, 785, 2450, 2452, 3820, 2453, 3355, 3369, 3356, 3357, 3818, 3821, 3358, 3819,
	4625, 8153, 8831, 8836, 8838, 8839, 8845, 8846, 13464, 13463, 13465, 13466, 13467, 13468 })
Add("Leather", { 2934, 783, 2318, 4232, 2319, 4235, 4234, 8169, 4304, 8171, 8170 })
Add("Cloth", { 2589, 2592, 4306, 4338, 14047, 14256, 14342 })
Add("Elemental", { 7067, 7068, 7069, 7070 })
-- Cooking: meat and other drops, then raw fish, then vendor spices
Add("Cooking", { 769, 2672, 2886, 2673, 2674, 2675, 723, 729, 730, 731, 1015, 1080, 1081, 2677, 2924, 3173, 3404,
	3667, 3685, 3712, 3730, 3731, 5465, 5467, 5469, 5470, 5471, 5503, 5504, 6889, 7974, 12037, 12184, 12202, 12203,
	12204, 12205, 12206, 12207, 12208, 20424 })
Add("Cooking", { 6291, 6303, 6289, 6317, 6361, 6308, 6362, 21071, 8365, 6358, 6359, 4603, 21153, 13754, 13755, 13756,
	13758, 13759, 13760, 13888, 13889 })
Add("Cooking", { 2678, 2692, 3713 })

-- Crafted intermediate materials, shown in the right-hand panel. reagents = { itemID, count, ... }
local CRAFTED = {
	{ profession = "Blacksmithing", items = {
		{ 2862, { 2835, 1 } },	-- Rough Sharpening Stone
		{ 3239, { 2835, 1, 2589, 1 } },	-- Rough Weightstone
		{ 3470, { 2835, 2 } },	-- Rough Grinding Stone
		{ 2863, { 2836, 1 } },	-- Coarse Sharpening Stone
		{ 3240, { 2836, 1, 2592, 1 } },	-- Coarse Weightstone
		{ 3478, { 2836, 2 } },	-- Coarse Grinding Stone
		{ 2871, { 2838, 1 } },	-- Heavy Sharpening Stone
		{ 3241, { 2838, 1, 2592, 1 } },	-- Heavy Weightstone
		{ 3486, { 2838, 3 } },	-- Heavy Grinding Stone
		{ 7964, { 7912, 1 } },	-- Solid Sharpening Stone
		{ 7965, { 7912, 1, 4338, 1 } },	-- Solid Weightstone
		{ 7966, { 7912, 4 } },	-- Solid Grinding Stone
		{ 12404, { 12365, 1 } },	-- Dense Sharpening Stone
		{ 12643, { 12365, 1, 14047, 1 } },	-- Dense Weightstone
		{ 12644, { 12365, 4 } },	-- Dense Grinding Stone
		{ 7071, { 3575, 1 } },	-- Iron Buckle
		{ 6338, { 2842, 1, 3470, 2 } },	-- Silver Rod
		{ 11128, { 3577, 1, 3478, 2 } },	-- Golden Rod
		{ 11144, { 6037, 1, 3486, 1 } },	-- Truesilver Rod
	} },
	{ profession = "Engineering", items = {
		{ 4357, { 2835, 1 } },	-- Rough Blasting Powder
		{ 4359, { 2840, 1 } },	-- Handful of Copper Bolts
		{ 4361, { 2840, 2, 2880, 1 } },	-- Copper Tube
		{ 4364, { 2836, 1 } },	-- Coarse Blasting Powder
		{ 4371, { 2841, 2, 2880, 1 } },	-- Bronze Tube
		{ 4375, { 2841, 2, 2592, 1 } },	-- Whirring Bronze Gizmo
		{ 4377, { 2838, 1 } },	-- Heavy Blasting Powder
		{ 4387, { 3575, 2 } },	-- Iron Strut
		{ 10558, { 3577, 1 } },	-- Gold Power Core
		{ 4389, { 3575, 1, 10558, 1 } },	-- Gyrochronatom
		{ 10498, { 3859, 4 } },	-- Gyromatic Micro-Adjustor
		{ 10505, { 7912, 2 } },	-- Solid Blasting Powder
		{ 10559, { 3860, 3 } },	-- Mithril Tube
		{ 10560, { 3860, 1, 4338, 1, 10505, 1 } },	-- Unstable Trigger
		{ 10561, { 3860, 3 } },	-- Mithril Casing
		{ 15992, { 12365, 2 } },	-- Dense Blasting Powder
		{ 15994, { 12359, 3, 14047, 1 } },	-- Thorium Widget
	} },
	{ profession = "Leatherworking", items = {
		{ 2304, { 2318, 1 } },	-- Light Armor Kit
		{ 4231, { 783, 1, 4289, 1 } },	-- Cured Light Hide
		{ 2313, { 2319, 4, 2320, 1 } },	-- Medium Armor Kit
		{ 4233, { 4232, 1, 4289, 1 } },	-- Cured Medium Hide
		{ 4265, { 4234, 5, 2321, 1 } },	-- Heavy Armor Kit
		{ 4236, { 4235, 1, 4289, 3 } },	-- Cured Heavy Hide
		{ 8173, { 4304, 5 } },	-- Thick Armor Kit
		{ 8172, { 8169, 1, 8150, 1 } },	-- Cured Thick Hide
		{ 15564, { 8170, 5 } },	-- Rugged Armor Kit
		{ 15407, { 8171, 1, 8150, 1 } },	-- Cured Rugged Hide
	} },
	{ profession = "Tailoring", items = {
		{ 2996, { 2589, 2 } },	-- Bolt of Linen Cloth
		{ 2997, { 2592, 3 } },	-- Bolt of Woolen Cloth
		{ 4305, { 4306, 4 } },	-- Bolt of Silk Cloth
		{ 4339, { 4338, 5 } },	-- Bolt of Mageweave
		{ 14048, { 14047, 5 } },	-- Bolt of Runecloth
	} },
}

-- Items to count besides gathered materials: the crafted ones and their bought reagents
local RECIPES = {}	-- itemID -> reagents
local CRAFTED_SET, WATCH = {}, {
	[4289] = true,	-- Salt
	[8150] = true,	-- Refined Deeprock Salt
	[2880] = true,	-- Weak Flux
	[2320] = true,	-- Coarse Thread
	[2321] = true,	-- Fine Thread
}
for _, p in ipairs(CRAFTED) do
	for _, entry in ipairs(p.items) do
		CRAFTED_SET[entry[1]] = true
		WATCH[entry[1]] = true
		RECIPES[entry[1]] = entry[2]
	end
end

local CRAFTED_SECTIONS = {}
for _, p in ipairs(CRAFTED) do
	local items = {}
	for _, entry in ipairs(p.items) do table.insert(items, entry[1]) end
	table.insert(CRAFTED_SECTIONS, { category = p.profession, items = items })
end

-- ** Writs & Waylaid Crates (second tab) **
-- showAll: list every item (dimmed when you have none); otherwise only the ones you own
local function Range(from, to)
	local ids = {}
	for id = from, to do table.insert(ids, id) end
	return ids
end

local WRIT_SECTIONS = {
	{ name = "Apprentice", showAll = true, ids = { 248682, 248683, 248684, 248685, 248702, 248703, 248704 } },
	{ name = "Journeyman", showAll = true, ids = { 248686, 248687, 248688, 248689, 248705, 248706, 248707 } },
	{ name = "Expert", showAll = true, ids = { 248690, 248691, 248692, 248693, 248694, 248708, 248709, 248710 } },
	{ name = "Artisan", showAll = true, ids = { 248695, 248696, 248697, 248698, 248699, 248711, 248712, 248713 } },
	{ name = "Other crates", ids = { 248549, 275642 } },
	{ name = "Sealed Writs", showAll = true, ids = { 262887, 262888, 262889, 262890, 248206 } },
	{ name = "Craftsman's Writs", ids = Range(264011, 264160) },
}
local OTHER_CRATES, SEALED_WRITS, CRAFTSMAN_WRITS = 5, 6, 7

local WRIT_OF = {}	-- itemID -> index in WRIT_SECTIONS
for i, s in ipairs(WRIT_SECTIONS) do
	for _, id in ipairs(s.ids) do
		WRIT_OF[id] = i
		nextOrder = nextOrder + 1
		ORDER[id] = nextOrder
	end
end

-- Writs and crates not in the lists above (added in a later patch) are recognised by name
local function MatchWritLink(id, link)
	if not link then return false end
	local section
	if link:find("|h%[Craftsman's Writ") then
		section = CRAFTSMAN_WRITS
	elseif link:find("|h%[Sealed [^%]]*Writ%]") then
		section = SEALED_WRITS
	elseif link:find("|h%[Waylaid ") then
		section = OTHER_CRATES
	else
		return false
	end
	WRIT_OF[id] = section
	table.insert(WRIT_SECTIONS[section].ids, id)
	return true
end

-- Anything else that is a Trade Good of these subclasses is picked up too (scales, essences, new items...)
local TRADEGOODS = Enum.ItemClass and Enum.ItemClass.Tradegoods or 7
local SUBCLASS_CATEGORY = { [5] = "Cloth", [6] = "Leather", [7] = "Metal & Stone", [8] = "Cooking", [9] = "Herbs", [10] = "Elemental" }

local GetItemInfoInstant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant

local categoryCache = {}
local function Categorize(id)
	local category = categoryCache[id]
	if category ~= nil then return category end

	category = KNOWN[id]
	if CRAFTED_SET[id] then
		category = false	-- shown in the crafting panel instead (bolts, cured hides...)
	elseif not category then
		local _, _, _, _, _, classID, subclassID = GetItemInfoInstant(id)
		if not classID then return nil end	-- not cached by the client yet, try again next refresh
		category = classID == TRADEGOODS and SUBCLASS_CATEGORY[subclassID] or false
	end
	categoryCache[id] = category
	return category
end

-- ** Data **

local function CharName(key)
	local d = Syndicator.API.GetByCharacterFullName(key).details
	local name = d.character or key
	local color = d.className and RAID_CLASS_COLORS[d.className]
	if color then
		return string.format("|cff%02x%02x%02x%s|r", color.r * 255, color.g * 255, color.b * 255, name)
	end
	return name
end

-- counts[itemID] = { total = n, byChar = { [charKey] = { total, bags, bank, mail } } }
local function Collect()
	local counts, chars = {}, {}
	local realm = GetNormalizedRealmName()

	for _, key in ipairs(Syndicator.API.GetAllCharacters()) do
		local data = Syndicator.API.GetByCharacterFullName(key)
		local d = data and data.details
		if d and (not d.show or d.show.inventory ~= false) and (not db.realmOnly or d.realmNormalized == realm) then
			local found = false
			local function Count(slot, source)
				local id = slot.itemID
				if id and (WATCH[id] or WRIT_OF[id] or Categorize(id) or MatchWritLink(id, slot.itemLink)) then
					local entry = counts[id] or { total = 0, byChar = {} }
					counts[id] = entry
					local c = entry.byChar[key] or { total = 0, bags = 0, bank = 0, mail = 0 }
					entry.byChar[key] = c
					local n = slot.itemCount or 1
					c[source] = c[source] + n
					c.total = c.total + n
					entry.total = entry.total + n
					found = true
				end
			end

			for _, bag in pairs(data.bags or {}) do
				for _, slot in pairs(bag) do Count(slot, "bags") end
			end
			for _, bag in pairs(data.bank or {}) do
				for _, slot in pairs(bag) do Count(slot, "bank") end
			end
			for _, tab in pairs(data.bankTabs or {}) do
				for _, slot in pairs(tab.slots or {}) do Count(slot, "bank") end
			end
			for _, slot in pairs(data.mail or {}) do Count(slot, "mail") end

			if found then table.insert(chars, key) end
		end
	end

	table.sort(chars, function(a, b)
		local da = Syndicator.API.GetByCharacterFullName(a).details
		local db_ = Syndicator.API.GetByCharacterFullName(b).details
		if da.character ~= db_.character then return (da.character or a) < (db_.character or b) end
		return a < b
	end)
	return counts, chars
end

-- One section per category that has items: { category, items = { itemID, ... } }
local function BuildSections(counts)
	local sections = {}
	for _, category in ipairs(CATEGORIES) do
		local items = {}
		for id in pairs(counts) do
			if categoryCache[id] == category then table.insert(items, id) end
		end
		if #items > 0 then
			table.sort(items, function(a, b)
				return (ORDER[a] or (100000 + a)) < (ORDER[b] or (100000 + b))
			end)
			table.insert(sections, { category = category, items = items })
		end
	end
	return sections
end

local function BuildWritSections(counts)
	local sections = {}
	for _, s in ipairs(WRIT_SECTIONS) do
		local items = {}
		for _, id in ipairs(s.ids) do
			if s.showAll or counts[id] then table.insert(items, id) end
		end
		if #items > 0 then table.insert(sections, { category = s.name, items = items }) end
	end
	return sections
end

-- ** Formatting **

local function Short(n)
	if not n or n == 0 then return "" end
	if n >= 10000 then return string.format("%dk", math.floor(n / 1000)) end
	if n >= 1000 then return string.format("%.1fk", n / 1000) end
	return tostring(n)
end

local namesPending = false
local function ItemName(id)
	local name = C_Item.GetItemNameByID(id)
	if not name then
		C_Item.RequestLoadItemDataByID(id)
		namesPending = true
		return "item:" .. id
	end
	return name
end

-- ** Prices (Auctionator) **

-- Latest auction price in copper from Auctionator's scan data, or nil (not installed / never seen on the AH)
local function Price(id)
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if not api or not api.GetAuctionPriceByItemID then return nil end
	local ok, price = pcall(api.GetAuctionPriceByItemID, "GatherStats", id)
	if ok and type(price) == "number" and price > 0 then return price end
	return nil
end

-- Compact price for the icon corner: 125g, 4.5g, 36s, 80c
local function ShortPrice(copper)
	if not copper then return "" end
	if copper >= 100000 then return string.format("|cffffd100%dg|r", math.floor(copper / 10000)) end
	if copper >= 10000 then return string.format("|cffffd100%.1fg|r", math.floor(copper / 1000) / 10) end
	if copper >= 100 then return string.format("|cffc7c7cf%ds|r", math.floor(copper / 100)) end
	return string.format("|cffeda55f%dc|r", copper)
end

local function Money(copper)
	copper = math.floor(copper + 0.5)
	if GetMoneyString then return GetMoneyString(copper, true) end
	return (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString)(copper)
end

-- ** UI **

local UI =CreateFrame("Frame", "GatherStatsFrame", UIParent, "BasicFrameTemplateWithInset")
UI:SetPoint("CENTER")
UI:SetFrameStrata("DIALOG")
UI:SetMovable(true)
UI:SetClampedToScreen(true)
UI:EnableMouse(true)
UI:RegisterForDrag("LeftButton")
UI:SetScript("OnDragStart", UI.StartMoving)
UI:SetScript("OnDragStop", UI.StopMovingOrSizing)
UI:Hide()
table.insert(UISpecialFrames, "GatherStatsFrame")	-- close with Escape

local title = UI:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
title:SetPoint("TOP", 0, -5)
title:SetText("GatherStats")

local footer = UI:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
footer:SetPoint("BOTTOMLEFT", PAD + 4, 14)

local emptyText = UI:CreateFontString(nil, "OVERLAY", "GameFontDisable")
emptyText:SetPoint("TOPLEFT", PAD + 4, -(TOP + 4))
emptyText:SetWidth(LABEL_W + 6 * (ICON + GAP))
emptyText:SetJustifyH("LEFT")
emptyText:SetText("No gathered materials found.\nLog in on your characters (and open their banks) so Syndicator can record them.")

local realmCheck = CreateFrame("CheckButton", nil, UI, "UICheckButtonTemplate")
realmCheck:SetSize(22, 22)
realmCheck:SetPoint("BOTTOMRIGHT", -110, 8)
local realmLabel = UI:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
realmLabel:SetPoint("LEFT", realmCheck, "RIGHT", 2, 0)
realmLabel:SetText("This realm only")
-- keep the (now longer) footer from running under the checkbox
footer:SetPoint("RIGHT", realmCheck, "LEFT", -8, 0)
footer:SetJustifyH("LEFT")
footer:SetWordWrap(false)
realmCheck:SetScript("OnClick", function(self)
	db.realmOnly = self:GetChecked() and true or false
	Refresh()
end)

local current = { counts = {}, chars = {} }

local function Owned(id)
	local entry = current.counts[id]
	return entry and entry.total or 0
end

-- How many can be crafted from the reagents on all characters together
local function CanMake(reagents)
	local n = math.huge
	for i = 1, #reagents, 2 do
		n = math.min(n, math.floor(Owned(reagents[i]) / reagents[i + 1]))
	end
	return n
end

local function ShowItemTooltip(button)
	local id = button.itemID
	local entry = current.counts[id]
	local reagents = RECIPES[id]

	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
	GameTooltip:AddDoubleLine(ItemName(id), Owned(id), 1, 0.82, 0, 1, 1, 1)
	for _, key in ipairs(entry and current.chars or {}) do
		local c = entry.byChar[key]
		if c then
			GameTooltip:AddDoubleLine(CharName(key), string.format("%d  |cff808080(bags %d, bank %d, mail %d)|r",
				c.total, c.bags, c.bank, c.mail), nil, nil, nil, 1, 1, 1)
		end
	end

	GameTooltip:AddLine(" ")
	local price = Price(id)
	if price then
		GameTooltip:AddDoubleLine("Auction price (each)", Money(price), 1, 0.82, 0, 1, 1, 1)
		if Owned(id) > 0 then
			GameTooltip:AddDoubleLine("Value of all", Money(price * Owned(id)), 1, 0.82, 0, 1, 1, 1)
		end
	else
		GameTooltip:AddLine("No Auctionator price (scan the auction house)", 0.5, 0.5, 0.5)
	end

	if reagents then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Reagents")
		local cost, unpriced = 0, false
		for i = 1, #reagents, 2 do
			local have, need = Owned(reagents[i]), reagents[i + 1]
			local color = have >= need and "|cff20ff20" or "|cffff4040"
			GameTooltip:AddDoubleLine(string.format("%dx %s", need, ItemName(reagents[i])),
				string.format("%s%d|r", color, have), 1, 1, 1)
			local reagentPrice = Price(reagents[i])
			if reagentPrice then cost = cost + reagentPrice * need else unpriced = true end
		end
		GameTooltip:AddDoubleLine("Can make (all characters)", CanMake(reagents), 1, 0.82, 0, 1, 1, 1)
		if cost > 0 then
			GameTooltip:AddDoubleLine(unpriced and "Reagent cost (some unpriced)" or "Reagent cost",
				Money(cost), 1, 0.82, 0, 1, 1, 1)
			if price and not unpriced then
				local profit = price - cost
				GameTooltip:AddDoubleLine(profit >= 0 and "Profit per craft" or "Loss per craft",
					Money(math.abs(profit)), 1, 0.82, 0, profit >= 0 and 0.2 or 1, profit >= 0 and 1 or 0.25, 0.25)
			end
		end
	end
	GameTooltip:Show()
end

-- Widget pools, reused between refreshes
local buttonPool, labelPool = {}, {}

local function GetButton(i)
	if buttonPool[i] then return buttonPool[i] end
	local button = CreateFrame("Button", nil, UI)
	button:SetSize(ICON, ICON)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetAllPoints()
	button.border = button:CreateTexture(nil, "OVERLAY")
	button.border:SetAllPoints()
	button.border:SetTexture("Interface\\Common\\WhiteIconFrame")
	button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	button.count:SetPoint("BOTTOMRIGHT", -2, 2)
	button.price = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	button.price:SetPoint("TOPLEFT", 2, -2)
	button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	button:SetScript("OnEnter", ShowItemTooltip)
	button:SetScript("OnLeave", GameTooltip_Hide)
	-- Shift-click links the item in chat
	button:SetScript("OnClick", function(self)
		if IsModifiedClick("CHATLINK") then
			local _, link = C_Item.GetItemInfo(self.itemID)
			if link then ChatEdit_InsertLink(link) end
		end
	end)
	buttonPool[i] = button
	return button
end

-- Search: items whose name doesn't contain the text are greyed out
local searchText = ""

local function Matches(id)
	if searchText == "" then return true end
	return ItemName(id):lower():find(searchText, 1, true) ~= nil
end

local function ApplyDim(button)
	local match = Matches(button.itemID)
	local dim = button.owned == 0 or not match
	button.icon:SetDesaturated(dim)
	button:SetAlpha(not match and 0.2 or (button.owned == 0 and 0.45) or 1)
end

local function SetupButton(button, id, owned)
	button.itemID = id
	button.owned = owned
	button.icon:SetTexture(C_Item.GetItemIconByID(id))
	ApplyDim(button)
	button.count:SetText(Short(owned))
	button.price:SetText(ShortPrice(Price(id)))

	local quality = C_Item.GetItemQualityByID(id)
	local color = quality and quality > 1 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
	if color then
		button.border:SetVertexColor(color.r, color.g, color.b)
		button.border:Show()
	else
		button.border:Hide()
	end
	ItemName(id)	-- warm the name cache for the tooltip and search
	button:Show()
end

local searchBox = CreateFrame("EditBox", "GatherStatsSearchBox", UI, "SearchBoxTemplate")
searchBox:SetSize(220, 20)
searchBox:SetPoint("TOPLEFT", PAD + 10, -30)
searchBox:SetAutoFocus(false)
searchBox:HookScript("OnTextChanged", function(self)
	searchText = strtrim(self:GetText() or ""):lower()
	for _, button in ipairs(buttonPool) do
		if button:IsShown() then ApplyDim(button) end
	end
end)

local divider = UI:CreateTexture(nil, "ARTWORK")
divider:SetWidth(1)
divider:SetColorTexture(1, 1, 1, 0.15)

local function GetLabel(i)
	if labelPool[i] then return labelPool[i] end
	local label = UI:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	label:SetWidth(LABEL_W - 8)
	label:SetJustifyH("LEFT")
	labelPool[i] = label
	return label
end

-- Lays out sections ({ category, items }) as label + icon rows from (x, y); returns the new y and pool counts
local function DrawSections(sections, x, y, perLine, b, l)
	for _, s in ipairs(sections) do
		l = l + 1
		local label = GetLabel(l)
		label:ClearAllPoints()
		label:SetPoint("TOPLEFT", x + 4, -(y + (ICON - 12) / 2))
		label:SetText(s.category)
		label:Show()
		for j, id in ipairs(s.items) do
			b = b + 1
			local button = GetButton(b)
			local col = (j - 1) % perLine
			local line = math.floor((j - 1) / perLine)
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", x + LABEL_W + col * (ICON + GAP), -(y + line * (ICON + GAP)))
			SetupButton(button, id, Owned(id))
		end
		y = y + math.ceil(#s.items / perLine) * (ICON + GAP) + SECTION_GAP
	end
	return y, b, l
end

-- ** Tabs (down the left side of the window) **

local TABS = {
	{ key = "materials", text = "Materials", noun = "materials",
		empty = "No gathered materials found.\nLog in on your characters (and open their banks) so Syndicator can record them." },
	{ key = "writs", text = "Writs & Crates", noun = "writs and crates",
		empty = "No writs or Waylaid Crates found on your characters." },
}
local TAB_W, TAB_H = 120, 26
UI:SetClampRectInsets(-TAB_W, 0, 0, 0)	-- keep the tabs on screen too

local function CurrentTab()
	for _, t in ipairs(TABS) do
		if t.key == db.tab then return t end
	end
	return TABS[1]
end

for i, t in ipairs(TABS) do
	local tab = CreateFrame("Button", nil, UI, "UIPanelButtonTemplate")
	tab:SetSize(TAB_W, TAB_H)
	tab:SetPoint("TOPRIGHT", UI, "TOPLEFT", 2, -(TOP - 2) - (i - 1) * (TAB_H + 4))
	tab:SetText(t.text)
	tab:SetScript("OnClick", function()
		db.tab = t.key
		Refresh()
	end)
	t.button = tab
end

Refresh = function()
	if not UI:IsShown() then return end
	namesPending = false
	realmCheck:SetChecked(db.realmOnly)

	local counts, chars = Collect()
	current.counts, current.chars = counts, chars

	local tab = CurrentTab()
	for _, t in ipairs(TABS) do
		if t == tab then t.button:LockHighlight() else t.button:UnlockHighlight() end
	end

	local sections, width, height, b, l, y
	if tab.key == "writs" then
		sections = BuildWritSections(counts)
		y, b, l = DrawSections(sections, PAD, TOP, MAX_PER_LINE, 0, 0)
		divider:Hide()
		width = PAD + LABEL_W + MAX_PER_LINE * (ICON + GAP) + PAD
		height = math.max(160, y + BOTTOM)
	else
		sections = BuildSections(counts)
		local widest = 0
		for _, s in ipairs(sections) do
			widest = math.max(widest, math.min(#s.items, MAX_PER_LINE))
		end
		y, b, l = DrawSections(sections, PAD, TOP, MAX_PER_LINE, 0, 0)

		-- right-hand panel: crafted materials per profession, all shown (dimmed when you have none)
		local panelX = PAD + LABEL_W + math.max(widest, 6) * (ICON + GAP) + PANEL_GAP
		divider:ClearAllPoints()
		divider:SetPoint("TOPLEFT", panelX - PANEL_GAP / 2, -TOP)
		divider:SetPoint("BOTTOMLEFT", panelX - PANEL_GAP / 2, BOTTOM)
		divider:Show()
		local craftY
		craftY, b, l = DrawSections(CRAFTED_SECTIONS, panelX - 4, TOP, CRAFT_PER_LINE, b, l)

		width = panelX - 4 + LABEL_W + CRAFT_PER_LINE * (ICON + GAP) + PAD
		height = math.max(160, math.max(y, craftY) + BOTTOM)
	end

	for i = b + 1, #buttonPool do buttonPool[i]:Hide() end
	for i = l + 1, #labelPool do labelPool[i]:Hide() end

	UI:SetSize(width, height)
	UI:SetScale(math.min(1, UIParent:GetWidth() * 0.96 / (width + TAB_W), UIParent:GetHeight() * 0.94 / height))

	emptyText:SetText(tab.empty)
	emptyText:SetShown(#sections == 0)

	-- items owned in this tab, and their total auction value
	local itemCount, value, seen = 0, 0, {}
	for _, s in ipairs(sections) do
		for _, id in ipairs(s.items) do
			if counts[id] and not seen[id] then
				seen[id] = true
				itemCount = itemCount + 1
				value = value + (Price(id) or 0) * counts[id].total
			end
		end
	end
	if tab.key == "materials" then
		-- also crafted materials and their bought reagents
		for id, entry in pairs(counts) do
			if not seen[id] and not WRIT_OF[id] then
				value = value + (Price(id) or 0) * entry.total
			end
		end
	end
	if value > 0 then
		footer:SetFormattedText("%d %s on %d characters, worth %s at auction", itemCount, tab.noun, #chars, Money(value))
	else
		footer:SetFormattedText("%d %s on %d characters", itemCount, tab.noun, #chars)
	end
end

local refreshQueued = false
local function QueueRefresh()
	if refreshQueued or not UI:IsShown() then return end
	refreshQueued = true
	C_Timer.After(0.3, function()
		refreshQueued = false
		Refresh()
	end)
end

UI:SetScript("OnShow", function() Refresh() end)

function GatherStats_Toggle()
	UI:SetShown(not UI:IsShown())
end

SLASH_GATHERSTATS1 = "/gather"
SLASH_GATHERSTATS2 = "/gs"
SlashCmdList.GATHERSTATS = GatherStats_Toggle

-- ** Events **

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		GatherStatsDB = GatherStatsDB or {}
		db = GatherStatsDB

		local owner = {}
		for _, name in ipairs({ "BagCacheUpdate", "MailCacheUpdate", "CharacterDeleted" }) do
			Syndicator.CallbackRegistry:RegisterCallback(name, QueueRefresh, owner)
		end
		-- new prices after an auction house scan
		local api = Auctionator and Auctionator.API and Auctionator.API.v1
		if api and api.RegisterForDBUpdate then
			pcall(api.RegisterForDBUpdate, "GatherStats", QueueRefresh)
		end
	elseif event == "GET_ITEM_INFO_RECEIVED" and namesPending then
		QueueRefresh()
	end
end)
