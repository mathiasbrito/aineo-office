--- The office's entry module, `require('aineo_office')`: the one module
--- of the office aineo requires, and the whole of what aineo asks of it. It
--- makes a tab's office, does what the commands of an office pack's author ask
--- (find, load and check a pack, list what it draws for each state, start a
--- pack of one's own), owns the `office.*` settings' defaults and checks, and
--- reports the office's health.
---
--- The office takes everything it needs of aineo from the host aineo hands
--- it (`aineo_office.Host`), and requires no module of aineo's. Each
--- function handed a host refuses one of another version of the office API
--- than `api_version`, with an error of one line naming both versions.
---
--- Loading it loads no other module of the office: each is required when a
--- function first needs it.

local M = {}

--- The version of the office API the office speaks: the shape of the host it
--- takes, and of this module.
M.api_version = 1

---@class aineo_office.Host
---@field api_version integer the version of the office API the host speaks
---@field cover aineo_office.HostCover the floating window over an area of the screen the office draws in
---@field follow_transcript fun(options: aineo_office.FollowOptions): aineo_office.Follower follows a session's transcript, and those of its subagents, as Claude Code writes them, telling each signal
---@field lua_pattern_problem fun(pattern: string): string|nil what is wrong with a Lua pattern a user or a pack writes to match a command: Lua cannot read it whole, or it repeats more than once; `nil` when nothing is
---@field clock fun(): number the time in seconds, from any origin, that only grows
---@field random fun(count: integer): integer a whole number from 1 to `count`, picked at random
---@field report_tool fun(): string the name of aineo's report tool, as Claude Code calls it

---@class aineo_office.HostCover
---@field open fun(area: aineo_office.Area, options: aineo_office.CoverOptions): aineo_office.Cover opens a window over exactly the cells of `area`
---@field close fun(cover: aineo_office.Cover) closes the window, if it is open, and wipes its buffer
---@field place fun(cover: aineo_office.Cover, area: aineo_office.Area) moves the window over exactly the cells of `area`
---@field covers fun(cover: aineo_office.Cover, window: integer): boolean whether `window` is the cover's own
---@field window_under fun(cover: aineo_office.Cover, area: aineo_office.Area): integer|nil a window of `area` beneath the cover
---@field area_holds fun(area: aineo_office.Area, window: integer): boolean whether `window` lies in the cells of `area`

--- A rectangle of the screen, in cells counted from the top left of the
--- editor, from 0: the shape of the areas the host's cover takes.
---@class aineo_office.Area
---@field row integer the first row
---@field col integer the first column
---@field width integer
---@field height integer

--- A window the host's cover opened, with the scratch buffer it shows.
---@class aineo_office.Cover
---@field buffer integer
---@field window integer

---@class aineo_office.CoverOptions
---@field filetype string the 'filetype' of the cover's buffer
---@field name string the word the buffer's name carries
---@field enter boolean whether the cursor moves into the cover's window as it opens
---@field mouse? boolean whether a click or the wheel over it is the cover's; none, and it takes no mouse event, which reaches the window beneath

---@class aineo_office.FollowOptions
---@field path string the session's transcript file, which need not exist yet
---@field on_signal fun(signal: aineo_office.Signal) called for each signal, with the editor's API usable
---@field on_unreadable_line? fun(length: integer) called with the length in bytes of each line that is not JSON or is too long, never with its text
---@field poll_ms? integer how often, in milliseconds, to look for the transcript and the subagents' folder while they are not there
---@field since? number when the tab began following the session, in seconds since 1970; with it, a transcript that says the session was continued in another, in a line stamped at or after it, is followed to that one

---@class aineo_office.Follower
---@field stop fun() ends the watch; nothing is delivered after it

---@alias aineo_office.SignalKind 'prompt'|'thinking'|'tool_started'|'tool_finished'|'turn_ended'|'interrupted'|'compacted'|'background_done'|'session_continued'|'subagent_started'|'subagent_typed'|'subagent_finished'

--- What an agent did, in plain words, as the host's transcript follower
--- tells it.
---@class aineo_office.Signal
---@field agent string 'main', or a subagent's id
---@field kind aineo_office.SignalKind
---@field tool? string the tool's name, for `tool_started`
---@field input? table the tool's input, for `tool_started`
---@field call? string the tool call's id, for `tool_started` and `tool_finished`; for `subagent_started`, the id of the call of the session's agent that started the subagent, when its meta file names it
---@field written_at? number seconds since 1970 when the subagent's transcript was last written, for `subagent_started`
---@field agent_type? string the type of agent the subagent is, as its meta file names it, for `subagent_started` when the file names one and for `subagent_typed`
---@field session? string the id of the session Claude Code goes on in, for `session_continued`
---@field failed? boolean whether the tool's result was an error, for `tool_finished`
---@field at? number seconds since 1970 of the line the signal came from, when the line is stamped
---@field replayed? boolean set by the follower on what it read from the file's tail at the start

---@class aineo_office.Tab
---@field right_side fun(): aineo_office.Area|nil the screen cells the layout's panes column takes now, nil when it shows none
---@field settings fun(): aineo_office.office.Settings what the user set for the office, asked each time it shows
---@field transcript fun(): string|nil, number|nil the path of the transcript of the session the office acts out, and when the tab began following that session, in seconds since 1970

--- Raises the error of one line that refuses `host` when it speaks another
--- version of the office API than the office does.
---
---@param host aineo_office.Host
local function refuse_another_version(host)
  if host.api_version ~= M.api_version then
    error(
      ('aineo-office: aineo hands it version %s of the office API, and it speaks version %d: update the one that is older: :help aineo-office'):format(
        tostring(host.api_version),
        M.api_version
      ),
      0
    )
  end
end

--- The folders packs are in: the `aineo-office` folders of 'runtimepath'.
---
---@return string[]
local function pack_folders()
  return vim.api.nvim_get_runtime_file('aineo-office', true)
end

--- Makes the office of one tab, which counts the user's idleness from then on
--- (`aineo_office.office`'s `new_office()`), from what `host` and `tab` hand it.
---
---@param host aineo_office.Host
---@param tab aineo_office.Tab
---@return aineo_office.office.Office
function M.new_office(host, tab)
  refuse_another_version(host)
  return require('aineo_office.office').new_office({
    host = host,
    right_side = tab.right_side,
    pack_folders = pack_folders,
    clock = host.clock,
    settings = tab.settings,
    transcript = tab.transcript,
    random = host.random,
    report_tool = host.report_tool(),
  })
end

---@class aineo_office.PackChoice
---@field name string the pack's name, the name of its folder
---@field replaced_pieces? table<string, string> art files of the user's own, by the name of the piece each replaces (`office.pieces`)

--- The names of the packs found on the folders packs are in, the
--- `aineo-office` folders of 'runtimepath'.
---
---@return string[]
function M.pack_names()
  return vim.tbl_map(function(found)
    return found.name
  end, require('aineo_office.pack').find(pack_folders()))
end

--- Every problem of the pack `choice.name` alone, whether or not it can be
--- used (`aineo_office.pack`'s `check()`): what `:Aineo office check` lists.
---
---@param host aineo_office.Host
---@param choice aineo_office.PackChoice
---@return aineo_office.pack.Problem[] problems
function M.check_pack(host, choice)
  refuse_another_version(host)
  return require('aineo_office.pack').check({
    name = choice.name,
    folders = pack_folders(),
    replaced_pieces = choice.replaced_pieces,
    lua_pattern_problem = host.lua_pattern_problem,
  })
end

--- The pack `choice.name`, loaded and checked (`aineo_office.pack`'s
--- `load()`): the default pack in place of one that cannot be used, `nil`
--- when that cannot be used either; and the problems met.
---
---@param host aineo_office.Host
---@param choice aineo_office.PackChoice
---@return aineo_office.pack.Pack|nil pack
---@return aineo_office.pack.Problem[] problems
function M.load_pack(host, choice)
  refuse_another_version(host)
  return require('aineo_office.pack').load({
    name = choice.name,
    folders = pack_folders(),
    replaced_pieces = choice.replaced_pieces,
    lua_pattern_problem = host.lua_pattern_problem,
  })
end

--- The lines that list what `pack` draws for each state of the office's
--- vocabulary, and its triggers (`aineo_office.pack`'s `describe_states()`).
---
---@param pack aineo_office.pack.Pack
---@return string[]
function M.describe_states(pack)
  return require('aineo_office.pack').describe_states(pack)
end

--- `problems` as items of the quickfix list, each at its file and line.
---
---@param problems aineo_office.pack.Problem[]
---@return table[]
function M.quickfix_items(problems)
  return require('aineo_office.pack').quickfix_items(problems)
end

--- Makes the pack `name` as a copy of the default pack in the folder
--- `into`/`<name>/` (`aineo_office.pack`'s `start_from_default()`).
---
---@param name string
---@param into string
---@return string|nil directory the new pack's folder; nil when it was not made
---@return string|nil refusal why it was not
function M.start_pack(name, into)
  return require('aineo_office.pack').start_from_default({
    name = name,
    folders = pack_folders(),
    into = into,
  })
end

--- The office's settings, `office.*` of aineo's configuration, each with its
--- default and its check, which aineo resolves from its sources as it does
--- its own; the Lua patterns of `office.commands` are checked by the host's
--- `lua_pattern_problem()`.
---
---@param host aineo_office.Host
---@return aineo_office.Setting[]
function M.settings(host)
  refuse_another_version(host)
  return require('aineo_office.settings').settings(host.lua_pattern_problem)
end

--- Reports the office's health under the heading `Office` (`:h health-dev`):
--- whether it can draw, when it shows by itself and the problems of the packs
--- found, with the resolved `office` settings; none when aineo's
--- configuration is wrong, and then only whether it can draw.
---
---@param host aineo_office.Host
---@param settings aineo_office.office.Settings|nil
function M.check_health(host, settings)
  refuse_another_version(host)
  require('aineo_office.health_report').report(settings, pack_folders(), host.lua_pattern_problem)
end

return M
