local MiniTest = require('mini.test')
local children = dofile('tests/helpers/child.lua')
local fixture = dofile('tests/helpers/fixture.lua')

local eq = MiniTest.expect.equality

--- The help file under test, in this checkout.
local HELP_FILE = vim.fs.joinpath(vim.uv.cwd(), 'doc', 'aineo-office.txt')

--- aineo's help file, in the pinned aineo (`make deps`).
local AINEO_HELP_FILE = vim.fs.joinpath(vim.uv.cwd(), 'deps', 'aineo', 'doc', 'aineo.txt')

local child = MiniTest.new_child_neovim()

local T = MiniTest.new_set({ hooks = { post_case = child.stop } })

--- A copy of the help file in a `doc/` directory of its own under `.tests/`,
--- so that its tags file is generated there and never in the checkout's
--- `doc/`.
---
---@return string directory the copy's runtime directory, holding `doc/aineo-office.txt`
local function copied_help()
  local directory = fixture.directory('doc-help')
  local copy = vim.fs.joinpath(directory, 'doc', 'aineo-office.txt')
  vim.fn.mkdir(vim.fs.dirname(copy), 'p')
  assert(vim.fn.writefile(vim.fn.readfile(HELP_FILE, 'b'), copy, 'b') == 0, 'cannot copy ' .. copy)
  return directory
end

--- Starts `child` afresh with the copied help first on 'runtimepath' and its
--- tags generated, and returns whether `:helptags` succeeded and, when it
--- did not, its error.
---
---@return { generated: boolean, failure?: string }
local function start_with_help()
  local directory = copied_help()
  children.restart(child)
  return child.lua(
    [[
      local directory = ...
      vim.opt.runtimepath:prepend(directory)
      local generated, failure = pcall(vim.cmd.helptags, vim.fs.joinpath(directory, 'doc'))
      return { generated = generated, failure = (not generated) and tostring(failure) or nil }
    ]],
    { directory }
  )
end

--- Where `:help <tag>` lands in `child`: the help file's name and the line
--- the cursor is on; when `:help` finds nothing, no file but its error.
local HELP_LANDING = [[
  local tag = ...
  local found, failure = pcall(vim.cmd.help, tag)
  if not found then
    return { file = 'no help: ' .. tostring(failure), line = '' }
  end
  return { file = vim.fn.expand('%:t'), line = vim.api.nvim_get_current_line() }
]]

T['the help'] = MiniTest.new_set()

T['the help']['generates its tags without an error'] = function()
  local helptags = start_with_help()

  eq(helptags, { generated = true })
end

--- Every tag the help must hold: each section a user is sent to, and each
--- highlight group the office defines.
local TAGS = {
  'aineo-office.txt',
  'aineo-office-packs',
  'aineo-office-pack-lua',
  'aineo-office-characters',
  'aineo-office-effects',
  'aineo-office-art',
  'aineo-office-floor',
  'aineo-office-activities',
  'aineo-office-triggers',
  'aineo-office-check',
  'aineo-office-cards',
  'aineo-office-states',
  'aineo-office-session',
  'aineo-office-poses',
  'aineo-office-live',
  'aineo-office-steps',
  'aineo-office-spots',
  'aineo-office-desks',
  'aineo-office-random-life',
  'aineo-office-things',
  'aineo-office-cat',
  'aineo-office-mouse',
  'aineo-office-pack-states',
  'aineo-office-tiny',
  'aineo-office-default',
  'aineo-office-space-station',
  'aineo-office-making',
  'aineo-office-sharing',
  'aineo-office-hooks',
  'aineo-office-limits',
  'hl-AineoOfficeCardDone',
  'hl-AineoOfficeCardProgress',
  'hl-AineoOfficeCardProblem',
  'hl-AineoOfficeCardMore',
}

T['the help']['has the tag'] = MiniTest.new_set({
  parametrize = vim.tbl_map(function(tag)
    return { tag }
  end, TAGS),
})

T['the help']['has the tag']['on the line :help takes you to'] = function(tag)
  start_with_help()

  local landing = child.lua(HELP_LANDING, { tag })

  eq(landing.file, 'aineo-office.txt')
  eq(landing.line:find('*' .. tag .. '*', 1, true) ~= nil, true)
end

--- The tags the help file at `path` defines, sorted.
---
---@param path string
---@return string[]
local function tags_defined_in(path)
  local tags = {}
  for _, line in ipairs(vim.fn.readfile(path)) do
    for tag in line:gmatch('%*([^%s*|]+)%*') do
      table.insert(tags, tag)
    end
  end
  table.sort(tags)
  return tags
end

T['the help']['defines no tag aineo’s own help defines'] = function()
  local aineo_tags = {}
  for _, tag in ipairs(tags_defined_in(AINEO_HELP_FILE)) do
    aineo_tags[tag] = true
  end

  local in_both = vim.tbl_filter(function(tag)
    return aineo_tags[tag] == true
  end, tags_defined_in(HELP_FILE))

  eq(in_both, {})
end

--- The lines of the help file wider than its `textwidth`, 78 columns.
---
---@return string[]
local function lines_wider_than_textwidth()
  return vim.tbl_filter(function(line)
    return vim.fn.strdisplaywidth(line) > 78
  end, vim.fn.readfile(HELP_FILE))
end

T['the help']['fits in 78 columns'] = function()
  eq(lines_wider_than_textwidth(), {})
end

T['the help']['is a help file: its own tag first, its modeline last'] = function()
  local lines = vim.fn.readfile(HELP_FILE)

  eq(vim.startswith(lines[1], '*aineo-office.txt*'), true)
  eq(lines[#lines], ' vim:tw=78:ts=8:ft=help:norl:')
end

return T
