local MiniTest = require('mini.test')
local config = require('aineo.config')

local eq = MiniTest.expect.equality
local expect = MiniTest.expect

--- The office's settings as aineo resolves them when no source sets one.
local DEFAULTS = {
  office = {
    idle_ms = 180000,
    pack = 'default',
    pieces = {},
    commands = {
      tests = {
        'make test',
        'make test_file',
        'npm test',
        'pytest',
        'go test',
        'cargo test',
        'busted',
        'mix test',
        'rspec',
      },
      committing = { 'git commit', 'git push', 'gh pr create' },
      searching = { 'rg', 'grep', 'git grep', 'find', 'fd', 'ag', 'ack' },
      reading = { 'cat', 'head', 'tail', 'less', 'bat', 'sed -n' },
    },
  },
}

--- The office's settings, as its entry module gives them, with the host
--- aineo hands it.
local OFFICE_SETTINGS = require('aineo_office').settings(require('aineo.entry').office_host())

--- aineo's configuration resolved from `global_settings` and `setup_options`
--- with the office's settings (aineo's `resolve_config()`).
---
---@param global_settings? table
---@param setup_options? table
---@return table config
---@return string[] unknown_keys
local function resolve_config(global_settings, setup_options)
  return config.resolve_config(global_settings, setup_options, OFFICE_SETTINGS)
end

local T = MiniTest.new_set()

T['resolve_config()'] = MiniTest.new_set()

T['resolve_config()']["takes the classes of commands from either source, the plan's four by default"] = function()
  local from_global = resolve_config({ office = { commands = { tests = { 'just check' } } } }, nil)
  local from_setup = resolve_config(
    { office = { commands = { tests = { 'just check' } } } },
    { office = { commands = { reading = { 'cat' } } } }
  )

  eq(from_global.office.commands, { tests = { 'just check' } })
  eq(from_setup.office.commands, { reading = { 'cat' } })
  eq(resolve_config(nil, nil).office, DEFAULTS.office)
end

T['resolve_config()']['takes a class of commands that has no match, and one with a glob and a Lua pattern'] = function()
  local commands = {
    tests = {},
    reading = { 'cat *.md', { lua_pattern = '^less%s' } },
  }

  local resolved = resolve_config({ office = { commands = commands } }, nil)

  eq(resolved.office.commands, commands)
end

T['resolve_config()']['refuses classes of commands that are not a table of lists of matches'] =
  MiniTest.new_set({
    parametrize = {
      { 'make test' },
      { { 'make test' } },
      { { building = { 'make' } } },
      { { tests = 'make test' } },
      { { tests = { '' } } },
      { { tests = { 5 } } },
      { { tests = { {} } } },
      { { tests = { { lua_pattern = 5 } } } },
      { { tests = { { lua_pattern = '[' } } } },
      { { tests = { { lua_pattern = '^make', glob = 'x' } } } },
      { false },
    },
  })

T['resolve_config()']['refuses classes of commands that are not a table of lists of matches']['as office.commands'] = function(
  commands
)
  expect.error(function()
    resolve_config({ office = { commands = commands } }, nil)
  end, 'office%.commands: expected')
end

--- Lua patterns the setting refuses: Lua cannot read them whole, or they hold
--- more than one repetition (`*`, `+`, `-`) and could take seconds.
local REFUSED_PATTERNS = {
  { '[' },
  { 'a[' },
  { 'test[' },
  { 'make [' },
  { '[^' },
  { '[a-' },
  { 'a%' },
  { 'test%' },
  { 'a%b' },
  { 'a%bx' },
  { 'a%f' },
  { 'a%fx' },
  { 'a%f[' },
  { 'test(' },
  { 'te(st' },
  { 'test)' },
  { '(a))' },
  { 'a%1' },
  { '(a)%2' },
  { '(a%1)' },
  { '%0' },
  { '.-.-x' },
  { '^a.*b.*c' },
  { '%d+%.%d+' },
  { 'a*b+' },
}

T['resolve_config()']['refuses a Lua pattern of the commands that Lua cannot read whole, or that repeats twice'] =
  MiniTest.new_set({
    parametrize = REFUSED_PATTERNS,
  })

T['resolve_config()']['refuses a Lua pattern of the commands that Lua cannot read whole, or that repeats twice']['as office.commands'] = function(
  pattern
)
  expect.error(function()
    resolve_config({ office = { commands = { tests = { { lua_pattern = pattern } } } } }, nil)
  end, 'office%.commands: expected')
end

--- Lua patterns the setting takes.
local ACCEPTED_PATTERNS = {
  { '^make%s+test' },
  { 'make test$' },
  { '^cat%s[%w_-]+' },
  { '[]]' },
  { '[^]]' },
  { '[%]]' },
  { '%[x%]' },
  { '(%w+)' },
  { '()' },
  { '(a)%1' },
  { '%b()' },
  { '%f[%w]make' },
  { 'a?' },
  { '%a?x' },
  { '[%w_]?x' },
  { '[%w%-]*' },
  { '$a' },
  { 'a$b' },
  { '*a' },
  { '+' },
}

T['resolve_config()']['takes a Lua pattern of the commands that Lua reads whole and that repeats once at most'] =
  MiniTest.new_set({
    parametrize = ACCEPTED_PATTERNS,
  })

T['resolve_config()']['takes a Lua pattern of the commands that Lua reads whole and that repeats once at most']['as office.commands'] = function(
  pattern
)
  local commands = { tests = { { lua_pattern = pattern } } }

  local resolved = resolve_config({ office = { commands = commands } }, nil)

  eq(resolved.office.commands, commands)
end

T['resolve_config()']['says what is wrong with a Lua pattern of the commands'] = function()
  expect.error(function()
    resolve_config({ office = { commands = { tests = { { lua_pattern = 'test%' } } } } }, nil)
  end, 'office%.commands: expected.*the pattern ends with')
  expect.error(function()
    resolve_config({ office = { commands = { tests = { { lua_pattern = '.-.-x' } } } } }, nil)
  end, 'office%.commands: expected.*repeat')
end

T['resolve_config()']['takes the office’s idle time from either source, three minutes by default'] = function()
  local from_global = resolve_config({ office = { idle_ms = 5000 } }, nil)
  local from_setup = resolve_config(
    { office = { idle_ms = 5000 } },
    { office = { idle_ms = 90000 } }
  )

  eq(from_global.office.idle_ms, 5000)
  eq(from_setup.office.idle_ms, 90000)
  eq(resolve_config(nil, nil).office.idle_ms, 180000)
end

T['resolve_config()']['turns the office’s idle countdown off with false'] = function()
  eq(resolve_config({ office = { idle_ms = false } }, nil).office.idle_ms, false)
end

T['resolve_config()']['refuses an office idle time that is no whole number of at least 1, and not false'] =
  MiniTest.new_set({
    parametrize = { { 0 }, { -5 }, { 1.5 }, { '3000' }, { true }, { math.huge }, { {} } },
  })

T['resolve_config()']['refuses an office idle time that is no whole number of at least 1, and not false']['as office.idle_ms'] = function(
  idle_ms
)
  expect.error(function()
    resolve_config({ office = { idle_ms = idle_ms } }, nil)
  end, 'office%.idle_ms: expected a whole number of at least 1, or false')
end

T['resolve_config()']['takes the office’s pack from either source, the default pack by default'] = function()
  local from_global = resolve_config({ office = { pack = 'harbour' } }, nil)
  local from_setup = resolve_config(
    { office = { pack = 'harbour' } },
    { office = { pack = { 'harbour', 'default' } } }
  )

  eq(from_global.office.pack, 'harbour')
  eq(from_setup.office.pack, { 'harbour', 'default' })
  eq(resolve_config(nil, nil).office.pack, 'default')
end

T['resolve_config()']['refuses an office pack that is no name and no list of names'] =
  MiniTest.new_set({
    parametrize = {
      { '' },
      { {} },
      { { '' } },
      { { 1 } },
      { 5 },
      { false },
      { 'a/b' },
      { '../x' },
      { 'a b' },
      { { 'ok', 'a/b' } },
    },
  })

T['resolve_config()']['refuses an office pack that is no name and no list of names']['as office.pack'] = function(
  pack
)
  expect.error(function()
    resolve_config({ office = { pack = pack } }, nil)
  end, 'office%.pack: expected a name of letters, digits, _ and %-, or a list of names')
end

T['resolve_config()']['takes the art files of the office’s pieces from either source, none by default'] = function()
  local from_global = resolve_config({ office = { pieces = { desk = '/my/desk.txt' } } }, nil)
  local from_setup = resolve_config(
    { office = { pieces = { desk = '/my/desk.txt' } } },
    { office = { pieces = { door = '/my/door.txt' } } }
  )

  eq(from_global.office.pieces, { desk = '/my/desk.txt' })
  eq(from_setup.office.pieces, { door = '/my/door.txt' })
  eq(resolve_config(nil, nil).office.pieces, {})
end

T['resolve_config()']['refuses office pieces that are no table of names and files'] =
  MiniTest.new_set({
    parametrize = {
      { 'desk.txt' },
      { { 'desk.txt' } },
      { { desk = 5 } },
      { { desk = '' } },
      { false },
    },
  })

T['resolve_config()']['refuses office pieces that are no table of names and files']['as office.pieces'] = function(
  pieces
)
  expect.error(function()
    resolve_config({ office = { pieces = pieces } }, nil)
  end, 'office%.pieces: expected a table of piece names and art files')
end

return T
