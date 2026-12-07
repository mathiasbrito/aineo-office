--- The painter of the office: draws the floor, the pieces of the plan and the
--- agents the director placed onto a canvas, back to front, then the note of
--- the agents that wait for a desk, and gives the canvas's picture.

local canvas_module = require('aineo_office.scene.canvas')
local figures = require('aineo_office.scene.figures')
local furniture = require('aineo_office.scene.furniture')
local items = require('aineo_office.scene.items')
local lying_pieces = require('aineo_office.scene.lying_pieces')
local status_list = require('aineo_office.scene.status_list')
local waiting_note = require('aineo_office.scene.waiting_note')

local M = {}

--- The colours of the floor and the wall when a pack names none.
local DEFAULT_FLOOR_COLOUR = '#303446'
local DEFAULT_WALL_COLOUR = '#292c3c'

--- Paints the floor everywhere and the wall where the layout has it.
---
---@param canvas aineo_office.scene.Canvas
---@param drawing aineo_office.scene.Drawing
local function paint_backdrop(canvas, drawing)
  local pack = drawing.pack
  local floor_colour = pack.colours[pack.floor.floor_colour or ''] or DEFAULT_FLOOR_COLOUR
  local wall_colour = pack.colours[pack.floor.wall_colour or ''] or DEFAULT_WALL_COLOUR
  canvas.fill(floor_colour)
  for row = 0, drawing.height - 1 do
    for column = 0, drawing.width - 1 do
      if drawing.layout.is_wall(column, row) then
        canvas.paint_pixel(column, 2 * row, wall_colour)
        canvas.paint_pixel(column, 2 * row + 1, wall_colour)
      end
    end
  end
end

--- The picture of the office as `drawing` describes it.
---
---@param drawing aineo_office.scene.Drawing
---@return aineo_office.scene.Picture
function M.paint(drawing)
  local canvas = canvas_module.new_canvas(drawing.width, drawing.height)
  paint_backdrop(canvas, drawing)
  local to_paint = furniture.items(canvas, drawing)
  vim.list_extend(to_paint, lying_pieces.items(canvas, drawing))
  vim.list_extend(to_paint, figures.items(canvas, drawing))
  items.paint_in_depth_order(to_paint)
  figures.write_effects(canvas, drawing)
  waiting_note.paint(canvas, drawing)
  if drawing.plan_height < drawing.height then
    status_list.paint(canvas, drawing)
  end
  local picture = canvas.picture()
  picture.status_list_height = drawing.height - drawing.plan_height
  return picture
end

return M
