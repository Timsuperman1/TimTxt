---@alias timTxt.alignment "CENTER"|"LEFT"|"RIGHT"

---@alias timTxt.events.onRender fun(self: timTxt.instance, dt: number, ctx: string)
---@alias timTxt.events.onTick fun(self: timTxt.instance)
---@alias timTxt.events.onLetter fun(info: timTxt.instance.Letter)
---@alias timTxt.events.applySine fun(letter: timTxt.instance.Letter, i: integer, Effect: string, tick: integer): Vector3?, Vector3

---@class timTxt.events
---@field render timTxt.events.onRender
---@field tick timTxt.events.onTick
---@field letter timTxt.events.onLetter
---@field sineWave timTxt.events.applySine

---@class timTxt.Json
---@field text string
---@field color string|Vector3
---@field bold boolean?
---@field Effect string
---@field gradient Vector3[]?
---@field gradIdx integer?
---@field gradLen integer?

---@class timTxt.instance.Letter
---@field task TextTask
---@field Offset number
---@field Json timTxt.Json
---@field line integer
---@field LocalPos Vector3
---@field LocalRot Vector3

---@class timTxt.instance : timTxt
---@field id string Instance identifier
---@field Text string Current text it's displaying
---@field IncomingLetters table<integer,string|Json>
---@field Letters table<integer,timTxt.instance.Letter>
---@field LineWidths table<integer,integer>
---@field Parent ModelPart Model that the letters are parented to
---@field LetterParent ModelPart Part for all the letters cuz of billboard
---@field SineTick integer tick for sines :aga:
---@field CharIndex integer How many letters are spoken
---@field ChatTick integer how many ticks between last spoken letter
---@field Offset integer Letter offset
---@field Line integer Current line
---@field DespawnTick integer Ticks up when text is done
---@field Scale Vector3 Current text scale
---@field Bold boolean? If text should be bold
---@field Alignment timTxt.alignment
---@field Color string Color in hex
---@field capsColor string?
---@field Speed number Text speed
---@field DelayedCharacters table<string,integer> Characters that should be delayed
---@field Gradients table<string,table<integer,Vector3>> Words that should have gradients
---@field Effects table<string,string> Words that should have special effects
---@field Solids table<string,string> Words that should have solid colors
---@field maxWidth number Max width between lines
---@field Outline boolean?
---@field OutlineColor Vector3?
---@field seeThrough boolean?
---@field Shadow boolean?
---@field Light integer?
---@field Overran boolean?
---@field FallBackText TextTask?
---@field events timTxt.events

---@class timTxt.config
---@field Parent ModelPart?
---@field Scale Vector3?
---@field Bold boolean?
---@field Alignment timTxt.alignment?
---@field DefaultColor string?
---@field capsColor string?
---@field Speed number?
---@field DelayedCharacters table<string,integer>?
---@field Gradients table<string,table>?
---@field Effects table<string,string>?
---@field Solids table<string,string>?


---@class timTxt
---@field tick integer
---@field MainParent ModelPart
---@field LetterInstance table<string,timTxt.instance>
local timTxt = {
    tick = 0,
    LetterInstance = {},
}
timTxt.MainParent = models:newPart("TimTxt_Parent")
timTxt.__index = timTxt

---@type fun(...:any)
local noop = function() end
---@param Config timTxt.config
---@param id string Instance identifier
---@return timTxt.instance
function timTxt:newText(Config,id)
    if timTxt.LetterInstance[id] then return timTxt.LetterInstance[id] end
    local Parent = Config.Parent or timTxt.MainParent:newPart("TextInstance_"..id,"")
    ---@type timTxt.instance
    local ins = setmetatable({
        id = id,
        Text = "",
        IncomingLetters = {},
        Letters = {},
        LineWidths = {},
        Parent = Parent,
        LetterParent = Parent:newPart("LetterParent"),
        CharIndex = 0,
        ChatTick = 0,
        Offset = 0,
        Line = 0,
        DespawnTick = 0,
        
        Scale = Config.Scale or vec(1,1,1),
        Bold = Config.Bold or nil,
        Alignment = Config.Alignment or "LEFT",
        Color = Config.DefaultColor or "#f15858",
        capsColor = Config.capsColor,
        Speed = Config.Speed or 1,
        DelayedCharacters = Config.DelayedCharacters or {},
        Gradients = Config.Gradients or {},
        Effects = Config.Effects or {},
        Solids = Config.Solids or {},
        maxWidth = math.huge,
        ---@type timTxt.events
        Events = {
            render = noop,
            tick = noop,
            letter = noop,
            sineWave = noop,
        }
    },timTxt)
    timTxt.LetterInstance[id] = ins
    return timTxt.LetterInstance[id]
end

--- Sets the text for the text instance
---@param text? string Text that should be displayed (default "")
---@return timTxt.instance
function timTxt:setText(text)
    text = text or ""
    if self.Text ~= text then self:reset() end
    self.Text = text
    self.IncomingLetters = self:parseString()
    return self
end

--- Destroys text instance
function timTxt:destroy()
    self.LetterParent:removeTask()
    setmetatable(self,nil)
    timTxt.LetterInstance[self.id] = nil
end

--- If the outline should be enabled
---@param bool boolean
---@return timTxt.instance
function timTxt:setOutline(bool)
    self:update("setOutline",bool)
    self.Outline = bool
    return self
end

---If text should be seethrough
---@param bool boolean
---@return timTxt.instance
function timTxt:setSeeThrough(bool)
    self:update("setSeeThrough",bool)
    self.seeThrough = bool
    return self
end

---If text should have shadow
---@param bool boolean
---@return timTxt.instance
function timTxt:setShadow(bool)
    self:update("setShadow",bool)
    self.Shadow = bool
    return self
end

---Sets light for text instance
---@param ... number
---@overload fun(self: timTxt.instance, a: number, b: number): timTxt.instance
---@return timTxt.instance
function timTxt:setLight(...)
    self:update("setLight",...)
    self.Light = ...
    return self
end

---Sets max width for text
---@param int integer
---@return timTxt.instance
function timTxt:setWidth(int)
    self.maxWidth = int
    return self
end

---Sets the alignment
---@param str? timTxt.alignment (default "LEFT")
---@return timTxt.instance
function timTxt:setAlignment(str)
    self.Alignment = str:upper() or "LEFT"
    return self
end

---Sets outline color (default vec(0.12549, 0.12549, 0.12549))
---@param ...? string|Vector3
---@return timTxt.instance
function timTxt:setOutlineColor(...)
    if type(...) == "nil" then self.OutlineColor = nil return self end
    local args = ... or nil
    self.OutlineColor = type(...) == "string" and vectors.hexToRGB(...) or vec(...)
        self:update("setOutlineColor",self.OutlineColor)
    return self
end

---Sets the scale of the text (default vec(1,1,1))
---@overload fun(all: number): timTxt.instance
---@overload fun(x:number, y:number, z:number):timTxt.instance
---@overload fun(v: Vector3): timTxt.instance
---@return timTxt.instance
function timTxt:setScale(...)
    if type(...) == "nil" then self.Scale = vec(1,1,1) return self end
    self.Scale = type(...):find("Vector") and ... or select("#",...) == 1 and vec(...,...,...) or vec(...)
    self:update("setScale",self.Scale)
    return self
end

---@param func timTxt.events.onRender
---@return timTxt.instance
function timTxt:onRender(func)
    self.Events.render = func
    return self
end

---@param func timTxt.events.onTick
---@return timTxt.instance
function timTxt:onTick(func)
    self.Events.tick = func
    return self
end

---@param func timTxt.events.onLetter
---@return timTxt.instance
function timTxt:onLetter(func)
    self.Events.letter = func
    return self
end

---@param func timTxt.events.applySine
---@return timTxt.instance
function timTxt:applySine(func)
    self.Events.sineWave = func
    return self
end

--- Resets all the data for the instance (mainly for setText)
function timTxt:reset()
    self.LetterParent:removeTask()
    self.Text = ""
    self.IncomingLetters = {}
    self.Letters = {}
    self.LineWidths = {}
    self.Offset = 0
    self.Line = 0
    self.CharIndex = 0
    self.ChatTick = 0
    self.DespawnTick = 0
end

---@param type string function to call
function timTxt:update(type,...)
    for i,l in pairs(self.LetterParent:getTask()) do
        l[type](l,...)
    end
end

---Gets the current word index
---@param text string
---@param index integer
---@return string,integer,integer
local function getWordIndex(text,index)
    for startPos,word,endPos in text:gmatch("()(%S+)()") do
        if index >= startPos and index < endPos then
            return word,startPos,endPos -1
        end
    end
    return " ",1,1
end

---@param text string
---@return boolean
local function isFiguraEmoji(text)
    local orginalText = nameplate.LIST:getText()
    local testText = ('a'):rep(63)..':'..text:match('^:?(.-):?$')..':'
    local success = pcall(nameplate.LIST.setText, nameplate.LIST, testText)
    nameplate.LIST:setText(orginalText)
    return success
end

---Parses the word string into json
---@return table<integer,table>
function timTxt:parseString()
    local ParsedString = {}
    local match = '[\x00-\x7F\xC2-\xF4][\x80-\xBF]*'
    for capture,char in self.Text:gmatch('()('.. match ..')') do
        if char == " " then
            table.insert(ParsedString," ")
        else
            local word,start = getWordIndex(self.Text,capture)

            local startPos,emoji,endPos = word:match("()(:[%S]+:)()")
            local isEmoji
            if emoji then
                local isEmojier
                for _emoji in emoji:gmatch(":(.-):") do
                    if isFiguraEmoji(_emoji) then
                        isEmojier = true
                        break
                    end
                end
                if isEmojier then
                    local emojiStart = start + startPos -1
                    local emojiEnd = start + endPos -1

                    isEmoji = capture >= emojiStart and capture < emojiEnd
                    if isEmoji and capture == emojiStart then
                        local trueLen = 0
                        local ignorenext = false
                        for _emoji in emoji:gmatch(":(.-):") do
                            if _emoji == ":back:" then
                                ignorenext = true
                            else
                                ignorenext = false
                                if not ignorenext then
                                    trueLen = trueLen + 2
                                end
                            end
                        end
                        table.insert(ParsedString,{text = emoji,color = self.Color,emoji = trueLen})
                    end
                end
            end

            if not isEmoji then
                local key = (word:lower():gsub("%p",""))
                local solid = self.Solids[key] or self.Color
                local gradient = self.Gradients[key]
                local SpecialEffect = self.Effects[key] or "NONE"
                if SpecialEffect == "NONE" then
                    if word:upper() == word:gsub("%A","") and #word > 1 then
                        SpecialEffect = "CAPS"
                        solid = self.capsColor or self.Color
                    end
                end
                if gradient then
                    table.insert(ParsedString,{
                        text = char,
                        gradient = gradient,
                        gradIdx = (capture - start + 1),
                        gradLen = #word,
                        bold = self.Bold or false,
                        Effect = SpecialEffect,
                        color = solid
                    })
                else
                    table.insert(ParsedString,{
                        text = char,
                        color = solid,
                        bold = self.Bold or false,
                        Effect = SpecialEffect
                    })
                end
            end
        end
    end
    return ParsedString
end

---Checks if anything is overrunning
---@return boolean
local function CheckPerms()
    local Comp = avatar:getMaxComplexity() - avatar:getComplexity()
    local Tick = avatar:getMaxTickCount() - avatar:getTickCount()
    local Render = avatar:getMaxRenderCount() - avatar:getRenderCount()
    return Comp <= 50 or Tick <= 50 or Render <= 50
end

---Creates a gradient for a word/letter
---@param gradient table<integer,string>
---@param idx integer
---@param len integer
---@param tick integer
---@return string
local function lerpGrad(gradient,idx,len,tick)
    local t = ((idx-1)/math.max(len - 1,1)+tick * 0.02) % 1
    local scaled = (len-1)*t
    local n = #gradient
    local i1 = math.floor((n-1)*t)+1
    local i2 = math.min(i1+1,n)
    local frac = (n - 1) * t - (i1 - 1)
    local c1,c2= gradient[i1],gradient[i2]
    return "#"..vectors.rgbToHex(math.lerp(c1,c2,frac))
end

---Adds a new letter index to the instance
function timTxt:addLetter()
    local word,start,endIndex = getWordIndex(self.Text,self.CharIndex)
    if word ~= "" and self.CharIndex == start and self.Offset > 0 then
        local wordWidth = client:getTextWidth(word)*self.Scale.x
        if self.Offset + wordWidth > self.maxWidth then
            self.Line = self.Line + 1
            self.Offset = 0
        end
    end
    if #word >= 15 and self.Offset >= self.maxWidth + 60 then
        self.Line = self.Line + 1
        self.Offset = 0
    end
    local Json = table.remove(self.IncomingLetters,1) or {text = self.Text:sub(self.CharIndex,self.CharIndex),color = self.Color,Effect = "NONE"}

    if Json == " " then
        self.Offset = self.Offset + 4 + (self.Bold and 2 or 0)
        return
    end
    
    local task = self.LetterParent:newText("Letter_"..self.CharIndex)
    :setOutline(self.Outline or false)
    :setOutlineColor(self.OutlineColor or vec(0.12549, 0.12549, 0.12549))
    :setSeeThrough(self.seeThrough or false)
    :setShadow(self.Shadow or false)
    :setLight(self.Light or nil)
    :setScale(self.Scale or 1)
    :setText(toJson(Json))
    ---@type timTxt.instance.Letter
    local Info = {
        task = task,
        Offset = self.Offset,
        Json = Json,
        line = self.Line,
        LocalPos = vec(0,0,0),
        LocalRot = vec(0,0,0),
    }
    self.Events.letter(Info)
    self.Letters[self.CharIndex] = Info
    self.Offset = self.Offset + client:getTextWidth(self.Text:sub(self.CharIndex,self.CharIndex)) + (self.Bold and 2 or 0)
    self.LineWidths[self.Line] = self.Offset
    if Json.emoji then
        self.Offset = self.Offset + Json.emoji
    end
end


events.RENDER:register(function(dt,ctx)
    if ctx == "PAPERDOLL" then return end
    local overrunning = CheckPerms()
    for i,self in pairs(timTxt.LetterInstance) do
        if overrunning then
            self.Overran = true
            self.Letters = {}
            self.LetterParent:removeTask()
            self.LetterParent:setParentType("CAMERA")
            self.FallBackText = self.LetterParent:newText("Permission_Fallback")
            :setOutline(self.Outline or false)
            :setOutlineColor(self.OutlineColor or vec(0.12549, 0.12549, 0.12549))
            :setSeeThrough(self.seeThrough or false)
            :setShadow(self.Shadow or false)
            :setLight(self.Light or nil)
            :setScale(self.Scale or 1)
            :setAlignment(self.Alignment or "LEFT")
            :setWidth(self.maxWidth)
        end
        self.Events.render(self,dt,ctx)
        local trueTime = math.trueTime(13)
        for i,l in pairs(self.Letters) do
            l.task:setPos(math.lerp(l.task:getPos(),l.LocalPos,trueTime)):setRot(l.LocalRot)
        end
    end
end,"TimTxt_Render")


events.TICK:register(function ()
    timTxt.tick = timTxt.tick + 1
    for i,self in pairs(timTxt.LetterInstance) do
        if self.Overran then
            local txt = self.Text:sub(1,self.CharIndex)
            self.FallBackText:setText(toJson({text = txt,color = self.Color}))
            :setPos(0,client:getTextDimensions(txt,self.maxWidth,true).y/2.75,0)
        end
        if self.CharIndex < #self.Text then
            self.ChatTick = self.ChatTick + 1
            local speed = self.DelayedCharacters[self.Text:sub(self.CharIndex+1,self.CharIndex+1)] or self.Speed
            if self.ChatTick >= speed then
                self.ChatTick = 0
                local letter = self.IncomingLetters[1]
                local addon = type(letter) == "table" and #letter.text or #letter
                self.CharIndex = self.CharIndex + addon
                if not self.Overran then
                    self:addLetter()
                end
            end
        else
            self.DespawnTick = self.DespawnTick + 1
        end
        self.Events.tick(self)
        for i,l in pairs(self.Letters) do
            local lineW = self.LineWidths[l.line] or 0
            local alignOff = (self.Alignment == "CENTER" and lineW/2) or (self.Alignment == "RIGHT" and lineW) or 0
            local posSine, rotSine = self.Events.sineWave(l, i, l.Json.Effect or "NONE",timTxt.tick)
            posSine = posSine or vec(0,0,0)
            rotSine = rotSine or vec(0,0,0)
            local xScale = self.Scale.x
            l.LocalPos = vec(-l.Offset*xScale + alignOff*xScale,-l.line*xScale*10,0) + posSine
            l.LocalRot = rotSine
            if l.Json.gradient then
                l.Json.color = lerpGrad(l.Json.gradient, l.Json.gradIdx, l.Json.gradLen, timTxt.tick*2)
                l.task:setText(toJson(l.Json))
            end
        end
    end
end,"TimTxt_Tick")

-- God help me please
return timTxt
