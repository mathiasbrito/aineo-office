local MiniTest = require('mini.test')

local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

--- The Lua files under `folders`, as paths from the checkout's root, sorted.
---
---@param folders string[]
---@return string[]
local function lua_files_under(folders)
  local paths = {}
  for _, folder in ipairs(folders) do
    for name, type in vim.fs.dir(folder, { depth = math.huge }) do
      if type == 'file' and name:match('%.lua$') then
        table.insert(paths, vim.fs.joinpath(folder, name))
      end
    end
  end
  table.sort(paths)
  return paths
end

--- The lines of the file at `path` that are code: a line that is a comment
--- alone is left out.
---
---@param path string
---@return string[]
local function code_lines_of(path)
  return vim.tbl_filter(function(line)
    return not line:match('^%s*%-%-')
  end, vim.fn.readfile(path))
end

--- The module names of aineo's namespace — `aineo` and `aineo.<home>…` —
--- that `line` holds as string literals, quoted or in long brackets: what a
--- `require` of one would be handed, whether the name is written in the
--- call, kept in a constant or a table first, or split from the call across
--- lines. A name made by concatenation is not seen.
---
---@param line string
---@return string[]
local function aineo_modules_named_in(line)
  local names = {}
  for _, pattern in ipairs({
    '[\'"](aineo)[\'"]',
    '[\'"](aineo%.[%w_.]+)[\'"]',
    '%[=*%[(aineo)%]=*%]',
    '%[=*%[(aineo%.[%w_.]+)%]=*%]',
  }) do
    for name in line:gmatch(pattern) do
      table.insert(names, name)
    end
  end
  return names
end

--- Each module of aineo's namespace a Lua file under `folders` names in its
--- code, as `<path>: <module>`.
---
---@param folders string[]
---@return string[]
local function aineo_modules_named_under(folders)
  local reaching_out = {}
  for _, path in ipairs(lua_files_under(folders)) do
    for _, line in ipairs(code_lines_of(path)) do
      for _, name in ipairs(aineo_modules_named_in(line)) do
        table.insert(reaching_out, path .. ': ' .. name)
      end
    end
  end
  return reaching_out
end

T['the office'] = MiniTest.new_set()

T['the office']['names no module of aineo’s: it takes aineo through the host it is handed'] = function()
  eq(aineo_modules_named_under({ 'lua' }), {})
end

T['the office']['keeps every module of its own under the namespace aineo_office'] = function()
  local outside = vim.tbl_filter(function(path)
    return not vim.startswith(path, 'lua/aineo_office/')
  end, lua_files_under({ 'lua' }))

  eq(outside, {})
end

return T
