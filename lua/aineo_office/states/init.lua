--- What each agent of the office is doing, as a state of a published
--- vocabulary, `require('aineo_office.states')`. Pure: it is given signals, the
--- time, the classes of commands, the pack's triggers and the check of a Lua
--- pattern, and reads nothing else.
---
--- `vocabulary()` lists the four parents and the 24 states with what each
--- falls back to, and `fallback_chain()` follows those fallbacks;
--- `new_tracker()` keeps every agent's state, and the activity a trigger names
--- for it, from the signals the host's transcript follower gives
--- (`aineo_office.Signal`) and the few the office adds
--- (`aineo_office.states.OfficeSignalKind`), and lets a subagent that
--- has gone quiet leave until it is heard of again. Each agent it lists carries
--- details of what it works on (`aineo_office.states.AgentDetails`): its
--- tasks, what it looks up on the web, how its last test run ended and when it
--- last reported.

local tracker = require('aineo_office.states.tracker')
local vocabulary = require('aineo_office.states.vocabulary')

local M = {}

M.vocabulary = vocabulary.vocabulary
M.fallback_chain = vocabulary.fallback_chain
M.new_tracker = tracker.new_tracker

return M
