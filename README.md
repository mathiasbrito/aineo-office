# aineo-office

**See what Claude Code and its subagents are doing, at a glance, as an
animated office in Neovim.**

![The aineo office: Claude Code's agents at work, drawn in Neovim](assets/office.png)

aineo-office is a companion plugin for
[aineo](https://github.com/mathiasbrito/aineo), the Neovim console for Claude
Code. When you leave the panes column of aineo's layout alone for a while, or
press `\O`, a screensaver covers it: an office where your Claude Code is a
jelly bean at a desk and each subagent is another. They act out what the
session does. An agent types while a tool call runs, goes to the whiteboard to
think, to the file cabinet to read, waits with a hand up when Claude Code asks
you for permission, prints a page when it reports, and, when it has nothing to
do, gets a coffee, naps on the sofa, plays table tennis with another idle
agent and pets the cat. A report that comes in shows as a card in its corner.

aineo-office is an independent project, not affiliated with or endorsed by
Anthropic; Claude Code is named here only to say what it works with.

## Contents

- [Why install it](#why-install-it)
- [Requirements](#requirements)
- [Installation](#installation)
- [Using it](#using-it)
- [Settings](#settings)
- [Office packs](#office-packs)
- [Development](#development)
- [License](#license)

## Why install it

- **Know what every agent is doing without reading a transcript.** Each agent
  is in one of 24 states, from thinking and reading to running tests,
  committing, waiting for its subagents or asking you a question, and the
  office draws each one. A status list at the bottom names the agents and
  what each is doing; a subagent's name plate gives its type, as
  `Jack · ui-expert`.
- **Permission waits stand out.** When Claude Code or one of its subagents is
  about to ask for your permission, that agent stands with its hand up, so a
  session stalled on a prompt is seen from across the room. The prompt itself
  stays yours to answer, in Claude Code's terminal.
- **It costs nothing to run.** It reads what Claude Code already writes: the
  session's transcript, and the hook that tells the editor Claude Code is
  asking for permission. It calls no Claude, sends nothing to Claude Code's
  terminal, makes no network request and spends no token. While hidden, it
  holds one timer and reads nothing.
- **It is fun, and it is yours to redraw.** Everything in the office comes
  from a pack of plain-text pixel art and a floor plan. Two ship with it, and
  you can make your own and share it as a plugin.

## Requirements

- [aineo](https://github.com/mathiasbrito/aineo), which finds the office and
  hands it what it needs: aineo-office is not used on its own. Keep the two on
  releases of the same office API version; when they differ, aineo says so in
  one line.
- Neovim 0.12 or newer.
- `'termguicolors'` on, and `'ambiwidth'` left `single`: the office draws two
  pixels to a cell with half blocks. With either wrong the office does not
  show, and `\O` tells you why.

## Installation

Install it beside aineo, which is the recommended way to have it. With
[lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{ 'mathiasbrito/aineo', version = '*', lazy = false },
{ 'mathiasbrito/aineo-office', version = '*', lazy = true },
```

`version = '*'` takes the newest release tag of each. lazy.nvim loads the
office the first time aineo asks for it: when a tab's layout opens, or when
`:Aineo office` or `:checkhealth aineo` needs it. Then run
`:checkhealth aineo`: its `Office` section says that the office is installed
and the version of the office API it speaks, whether it can draw, and the
problems of the packs found.

## Using it

![The office over aineo's layout: Claude Code asks for permission on the left, and the subagent that asked raises its hand in the office](assets/office-in-layout.png)

- The office shows by itself once the cursor has stayed out of aineo's panes
  column for three minutes (`office.idle_ms`), and at once with `\O` or
  `:Aineo office`.
- The cursor entering a window the office covers closes it: a click, `\r`,
  `\i`, `\g` or any key that moves into the panes column. Moving to Claude's
  window or to a file leaves it where it is.
- Each tab page has an office of its own, which follows that tab's session.
- `:Aineo office reset` forgets every agent and acts out only what happens
  from then on.

`:Aineo office` and its words, `check`, `states`, `preview`, `new`, `pack` and
`reset`, are aineo's commands, which reach the office; the office's settings
are in aineo's configuration. `:help aineo-office.txt` is the reference.

## Settings

The office's settings go in aineo's configuration, under `office`:

```lua
vim.g.aineo = {
  office = {
    idle_ms = 180000,
    pack = 'default',
    pieces = {},
    commands = {
      tests = { 'make test', 'make test_file', 'npm test', 'pytest', 'go test', 'cargo test', 'busted', 'mix test', 'rspec' },
      committing = { 'git commit', 'git push', 'gh pr create' },
      searching = { 'rg', 'grep', 'git grep', 'find', 'fd', 'ag', 'ack' },
      reading = { 'cat', 'head', 'tail', 'less', 'bat', 'sed -n' },
    },
  },
}
```

| Setting | Default | Does |
|---|---|---|
| `office.idle_ms` | `180000` | How long the cursor stays out of the panes column before the office shows by itself, in milliseconds, a whole number of at least 1; `false` turns that off, and the office then shows only for `\O`. |
| `office.pack` | `'default'` | The pack the office draws: a name of letters, digits, `_` and `-`, or a list of names, one picked at random each time the office shows. `'default'` and `'space_station'` ship with aineo-office; others are found on `'runtimepath'` under `aineo-office/<name>/`. A pack that cannot be used gives way to the default, with a warning. `:Aineo office pack <name>` replaces it for this Neovim. |
| `office.pieces` | `{}` | Art files of your own that replace pieces of the pack, by piece name: `{ desk = '~/art/desk.txt' }`. A file with a problem is left out, with a warning. |
| `office.commands` | the four lists in the example above | How the office tells what a shell command does: `tests`, `committing`, `searching` and `reading`, each a list of matches. A match is plain words (`'make test'`, whole words), a glob (`'cat *.md'`) or `{ lua_pattern = '^make%s+test' }`, a Lua pattern that may repeat (`*`, `+`, `-`) once at most. Heredoc bodies are not read. A command is split at `&&`, `\|\|`, `;` and `\|`, and the first class any part matches names it. A class left out has no match. |

The report cards use the highlight groups `AineoOfficeCardDone`,
`AineoOfficeCardProgress`, `AineoOfficeCardProblem` and `AineoOfficeCardMore`,
each linked to a group of your colour scheme by default.

## Office packs

Everything in the office is drawn from a pack: a folder
`aineo-office/<name>/` with `pack.lua` (a description in plain data, never
run), `floor.txt` (the floor plan drawn as text) and `art/*.txt` (pixel art).
Two ship with aineo-office, `default` and `space_station` (a starship bridge);
set `office.pack` to a name, or to a list of names to be drawn at random each
time, or run `:Aineo office pack <name>` to change it for this Neovim.
`:Aineo office states` lists what a pack draws for each of the 24 states Claude
Code can be seen in.

### Make your own pack

```
:Aineo office new harbour       " copies the default pack to aineo-office/harbour/
                                " in your Neovim configuration directory
```

1. Set `office.pack = 'harbour'` (or run `:Aineo office pack harbour`).
2. Edit `pack.lua` and the files next to it: a colour, a piece of art in
   `art/`, an activity, the floor plan.
3. `:Aineo office check harbour` lists what is wrong, with file and line, in
   the quickfix list.
4. `:Aineo office preview harbour` plays every state in turn, then each animal
   of the pack coming out of its hole, so you see what you changed; run it
   again after each save.

A pack can also be a few lines that lay a change over another pack
(`based_on = 'default'`): one activity and a trigger that plays it when a
command matches, say. `:help aineo-office-making` walks through it,
`:help aineo-office-tiny` is a complete small pack, and
`:help aineo-office-packs` and what follows document every field.

### Sharing your pack

A pack is a repository with the pack at `aineo-office/<name>/`, installed by
your plugin manager like any plugin; the office finds it on `'runtimepath'`.
With lazy.nvim:

```lua
{ 'someone/aineo-office-harbour', lazy = false }
```

then `office.pack = 'harbour'`. Start from `:Aineo office new <name>`, check
with `:Aineo office check <name>`, and add the topic `aineo-office` to the
repository so that packs can be found by it. A pack is data only: the office
never runs it and reads only files inside its folder (read what else a
repository holds before you install it: a plugin manager adds the whole
repository to `'runtimepath'`). `:help aineo-office-sharing` has the details.

Known packs:

| Pack | What it is |
|---|---|
| `default` | the office drawn by default: beans at desks, a whiteboard, a file cabinet, a coffee machine, a printer, a sofa, a table-tennis table, a cat and a mouse in a hole in the wall; ships with aineo-office |
| `space_station` | a starship bridge with crew, service bots and a starhare; ships with aineo-office, based on `default` |

## Development

From a clone, with `stylua` and `selene` installed:

```
make deps        # fetches mini.nvim and aineo at their pinned commits
make test        # runs the suite under mini.test, with aineo on 'runtimepath' and a fake claude
make lint        # stylua --check and selene
make format      # stylua in place
```

The suite builds the host the office is handed through the pinned aineo, and
never runs the real Claude Code.

## License

MIT. See [LICENSE](LICENSE).
