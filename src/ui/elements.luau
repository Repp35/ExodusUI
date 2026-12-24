--!strict
--!optimize 2
-- [[ elements ]]

local Inputs = require(script.Parent.Parent.elements.inputs)
local Dropdown = require(script.Parent.Parent.elements.dropdown)
local Selection = require(script.Parent.Parent.elements.selection)
local Actions = require(script.Parent.Parent.elements.actions)
local Content = require(script.Parent.Parent.elements.content)
local Data = require(script.Parent.Parent.elements.data)
local Elements = {}
for _, group in ipairs({ Inputs, Dropdown, Selection, Actions, Content, Data }) do
  for key, create in pairs(group) do
    Elements[key] = create
  end
end

return Elements
