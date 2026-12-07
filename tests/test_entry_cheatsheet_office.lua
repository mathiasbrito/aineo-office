local MiniTest = require('mini.test')
local claude_session = dofile('tests/helpers/claude_session.lua')
local entry = dofile('tests/helpers/entry.lua')
local layout = dofile('tests/helpers/layout.lua')

local eq = MiniTest.expect.equality

local child = MiniTest.new_child_neovim()

--- The Lua that ends, in the child, the process of every terminal by a
--- hangup, and waits for each to end, at most 5 s each.
local END_TERMINALS = [[
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buffer].buftype == 'terminal' then
      local job = vim.b[buffer].terminal_job_id
      vim.fn.jobstop(job)
      vim.fn.jobwait({ job }, 5000)
    end
  end
]]

--- Stops the child, once the fake Claude Code it runs, if any, has ended by a
--- hangup (`END_TERMINALS`).
local function stop_the_child()
  if child.is_running() then
    pcall(child.lua, END_TERMINALS)
  end
  pcall(child.stop)
end

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
      stop_the_child()
      entry.restart(child)
      child.o.termguicolors = true
    end,
    post_once = stop_the_child,
  },
})

--- Opens the layout in the child with aineo running the fake `claude` in its
--- `ready` mode under `name`, and waits until Claude Code is ready.
---
---@param name string the case's own name for its files, starting `cheatsheet-`
---@param settings? table more of `vim.g.aineo`
local function open_layout(name, settings)
  entry.use_fake(child, claude_session.fake(name, 'ready'), settings)
  child.cmd('Aineo open')
  claude_session.wait_for_status(child, 'ready')
end

--- The window of the cheatsheet in the child, `nil` when none shows.
---
---@return integer|nil
local function sheet_window()
  return child.lua_get([[(function()
    return vim.iter(vim.api.nvim_tabpage_list_wins(0)):find(function(window)
      return vim.bo[vim.api.nvim_win_get_buf(window)].filetype == 'aineo-cheatsheet'
    end)
  end)()]])
end

--- The window of the office in the child, `nil` when none shows.
---
---@return integer|nil
local function office_window()
  return child.lua_get([[(function()
    return vim.iter(vim.api.nvim_tabpage_list_wins(0)):find(function(window)
      return vim.bo[vim.api.nvim_win_get_buf(window)].filetype == 'aineo-office'
    end)
  end)()]])
end

--- Whether the cheatsheet is gone from the child, once its window has had
--- the time to close.
---
---@return boolean
local function sheet_has_closed()
  return layout.wait_until(
    child,
    [[vim.iter(vim.api.nvim_tabpage_list_wins(0)):all(function(window)
    return vim.bo[vim.api.nvim_win_get_buf(window)].filetype ~= 'aineo-cheatsheet'
  end)]]
  )
end

T['the cheatsheet and the office'] = MiniTest.new_set()

T['the cheatsheet and the office']['close the office when the cheatsheet opens'] = function()
  open_layout('cheatsheet-closes-office')
  entry.command(child, 'Aineo office')
  eq(office_window() ~= vim.NIL, true)

  entry.press(child, '\\?')

  eq(sheet_window() ~= vim.NIL, true)
  eq(office_window(), vim.NIL)
end

T['the cheatsheet and the office']['close the cheatsheet when the office opens'] = function()
  open_layout('cheatsheet-closed-by-office')
  entry.press(child, '\\?')

  entry.command(child, 'Aineo office')

  eq(sheet_has_closed(), true)
  eq(office_window() ~= vim.NIL, true)
end

T['the cheatsheet and the office']['keep the office from showing by itself over an open cheatsheet'] = function()
  open_layout('cheatsheet-idle', { office = { idle_ms = 100 } })
  entry.press(child, '\\?')

  local office_showed = vim.wait(600, function()
    return office_window() ~= vim.NIL
  end, 50)

  eq(office_showed, false)
  eq(sheet_window() ~= vim.NIL, true)
end

return T
