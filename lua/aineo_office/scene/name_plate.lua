--- The name plate of a desk: what the agent whose desk it is is shown as
--- (`agent_names.label_in()`), written into the `name` area of the piece, no
--- wider than the area.

local agent_names = require('aineo_office.scene.agent_names')
local areas = require('aineo_office.scene.areas')

local M = {}

--- The agent whose desk `placed` is: the one with the place the desk was
--- given.
---
---@param drawing aineo_office.scene.Drawing
---@param placed aineo_office.scene.PlacedPiece
---@return aineo_office.states.Agent|nil
local function owner_of(drawing, placed)
  return placed.owner_place
    and vim.iter(drawing.agents):find(function(agent)
      return drawing.desks[agent.id] == placed.owner_place
    end)
end

--- Writes what the owner of the desk `placed` is shown as into its `name`
--- area.
---
---@param canvas aineo_office.scene.Canvas
---@param drawing aineo_office.scene.Drawing
---@param placed aineo_office.scene.PlacedPiece
---@param piece aineo_office.pack.Piece the art the desk is drawn in
function M.paint(canvas, drawing, placed, piece)
  local owner = owner_of(drawing, placed)
  local plate = areas.on_canvas(placed, piece, 'name')
  if not (owner and plate) then
    return
  end
  areas.write_text_above_the_list(
    canvas,
    drawing,
    { column = plate.column, row = math.floor(plate.row / 2) },
    agent_names.label_in(owner, drawing.names[owner.id], plate.width),
    { foreground = drawing.pack.text_colours.name }
  )
end

return M
