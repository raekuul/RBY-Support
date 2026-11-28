-- pokemon.lua
-- Version 1 "Carol"
require 'pkmn_g1_data'

-- gui.use_surface("client")
memory.usememorydomain("System Bus")

game_offset = 0
yellow = false
pikachu = 0xd46f
pikachu_happy = 0

drawSpace = gui.createcanvas(32*6,32*5)
controls = forms.newform(160,144, "Pokemon Support Controls")

function cleanLog()
	console.clear()
end

function discernGame()
	gameflag = memory.read_u8(0x13c)
	if gameflag == 0x59 then
		console.log("Pokemon Yellow detected, using Yellow addresses.")
		game_offset = 1
		yellow = true
	else
		console.log("Pokemon Yellow not detected, using Red/Blue addresses.")
	end
end

discernGame()

function contains(list,target)
	for _,value in ipairs(list) do
		if (value == target) then
			return true
		end
	end
	return false
end

function getPokemonDexState(pokemon)
	ownedFirstAddr = 0xD2F7
	seenFirstAddr = 0xD30A
	dexNumber = translateSpriteToDex(pokemon)
	block = math.floor(dexNumber / 8)
	pos = dexNumber % 8

	mySeenBit = bit.check(memory.read_u8(seenFirstAddr + block),pos)
	if (mySeenBit) then
		myCaughtBit = bit.check(memory.read_u8(ownedFirstAddr + block),pos)
		if (myCaughtBit) then
			return 2
		else
			return 1
		end
	else
		return 0
	end
end

function translateSpriteToDex(pokemon)
	return tonumber(string.sub(pokemon.sprite,13,15))
end

function drawArray(array)
	width = 32
	height = 32
	row = 0
	column = 0
	drawSpace.Clear(0xff000000)
	if array[1].sprite then 
		for k, v in pairs(array) do
			if column > 5 then
				column = 0
				row = row + 1
			end
			drawSpace.DrawImage(v.sprite,width*column,height*row)
			column = column + 1
		end
	else
		console.log(debug.traceback())
		error("Error in drawArray - target array does not define sprites")
	end
	drawSpace.Refresh()
end

function generateArray(address)
	array = { }
	i = memory.read_u8(address)
	for j=1,i do
		array[j] = getPokemonByIndex(memory.read_u8(address + j))
	end
	return array
end

function updateParty()
	partyAddress = 0xD163
	partyArray = generateArray(partyAddress - game_offset)
	
	if yellow then
		pikachu_happy = memory.read_u8(pikachu)
	end
	drawArray(partyArray)
	drawSpace.SetTitle("Party Mode")
end

function updateMapEncounterTable()
	mapEncounterTableAddress = 0xD877
	mapArray = { }
	for j=0,18,2 do
		o = getPokemonByIndex(memory.read_u8(mapEncounterTableAddress - game_offset + j))
		if (not (contains(mapArray,o))) then
			table.insert(mapArray,o)
		end
	end
	drawArray(mapArray)
	drawSpace.SetTitle("Encounter Table")
end
--[[
function updateBox()
	box_total = 0xDA80
	boxArray = generateArray(box_total - game_offset)
	box_total = memory.read_u8(box_total)
	message = "There are ".. box_total .." pokemon in the active box."
	console.log(message)
	if box_total > 17 then
		gui.addmessage(message)
	end
	drawArray(boxArray)
	drawSpace.SetTitle("Box Mode")
end
]]
manualPartyUpdate = forms.button(controls, "Party", updateParty, 5, 5)
-- manualBoxUpdate = forms.button(controls, "Box", updateBox, 5, 40)
manualEncounterUpdate = forms.button(controls, "Encounters", updateMapEncounterTable, 5, 75)
manualLogClear = forms.button(controls, "Clear Log", cleanLog, 5, 110)
console.log("Controls dialog has been assigned handle "..controls)
