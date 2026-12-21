# TimTxt
API for creating animated textTasks/animated text tasks

# Installation

```lua
local TimTxt = require("TimTxt")

TimTxt:newText({
    Parent = models:newPart("",""), -- if parent is nil it will create a newpart for you
    DefaultColor = "#ffffff", -- The default text color
    Speed = 2, -- Speed the text will appear in
    Gradients = {}, -- Index ur gradients with [string] = {vector3,vector3,vector3 as many as you want}
    Effects = {}, -- Index ur Effects with [string] = "ExampleEffect"
    Solids = {}, -- Index solid colors with [string] = "#ffffff"
    capsColor = "#ffffff", -- Color if the text is in full caps (defaults to the DefaultColor)
    DelayedCharacters = {}, -- Delay if the text is that leter [string] = number
    Bold = true, -- If the text should be bold
},"Example")
:onRender(function(self,dt,ctx)
    -- self is the textClass
end)
:onTick(function(self)
    -- self is the textClass
end)
:onLetter(function(self)
    -- self is the letter self can be nil
end)
:applySine(function(self,idx,effect,tick)
        -- self is the letter
        if effect == "CAPS" then
            return vec(math.random(),math.random(),math.random()),math.sin((tick+idx*10)*3)*3
        else
            return vec(0,(1+math.sin(tick+idx*5)/2)*0.1,0),math.sin((tick+idx*2)*0.1)*5 -- First return is position 2nd return is rotation on Z
        end
    end)
:setText("Hello!")
```

# Documentations/Functions

## setText(text)
- sets the text of the textClass

## destroy()
- Removes the textClass

## setOutline(boolean)
- If outline should be enabled

## setSeeThrough(bool)
- If textClass should be seen through walls

## setShadow(bool)
- if textClass should have a shadow

## setLight(number,number)
- Sets light

## setAlignment(str)
- Sets the alignment
- "CENTER"|"LEFT"|"RIGHT"

## setOutlineColor(vector3|string)
- Sets the outlineColor

## setScale(number|Vector3|3 numbers)
- Sets the scale


## onRender(fun)
- Runs every render
- fun(self,dt,ctx)
- ``self`` textClass
- ``dt`` number
- ``ctx`` string

## onTick(fun)
- Runs every tick
- fun(self)
- ``self`` textClass

## onLetter(fun)
- Runs whenever a letter is created
- fun(self)
- ``self`` letterTable

## applySine(fun)
- Runs every tick for every letter
- fun(self)
- ``self`` letterTable
- ``idx`` number (The index of the letter in the letter table (TO make a wave))
- ``effect`` string (The effect of the letter/word
