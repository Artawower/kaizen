---@meta rex
-- LuaLS (lua-language-server) type definitions for the Rex terminal's Lua API.
-- Source: https://www.superlogical.com/rex/docs/reference/lua.md (and events.md).
-- Rex runs Lua 5.1 with the full standard library, except `io.popen` and `os.execute`,
-- which raise an error: use `rex.exec` instead.
--
-- Used by the Rex config (dotfiles/dot_config/rex/init.lua.tmpl), `rex do` scripts and
-- tests/rex-*.lua. In Neovim lazydev.nvim loads it (plugin/70_lsp.lua); for command-line
-- runs pass it explicitly: add "workspace.library": ["types"] to a copy of .luarc.json.
-- Keep in sync with `rex api list` / the docs when Rex adds API.

----------------------------------------------------------------------------------------
-- Shared shapes
----------------------------------------------------------------------------------------

--- The table an action's `run`, a key-bound function, an event handler or a timer receives.
--- A field Rex doesn't know is absent.
---@class rex.Context
---@field session_id? string
---@field block_id? string  Set for block events.
---@field client_id? string Set for events caused by a client and for key presses.
---@field origin? string    The key, event name or "timer" that started the call.
---@field server? string

--- Result of a call into Rex. On failure Rex returns `nil` and an error message instead, and
--- the idiom is `local r, err = rex.session.view{}; if err then ... end`. It is typed as a
--- plain table so code following that idiom isn't flagged by `need-check-nil`.
---@alias rex.Result table

--- Argument types accepted by `rex.action{ args = ... }`: `string`, `number`, `integer`,
--- `boolean`, `object`, `array` or `any`; a trailing `?` marks the argument as optional.
---@alias rex.ArgType string

--- A block handle (see `rex.block`) or a plain block ID.
---@alias rex.BlockRef string|rex.Block

----------------------------------------------------------------------------------------
-- Key bindings
----------------------------------------------------------------------------------------

--- Passed to a function bound with `rex.bind(key, fn)`.
---@class rex.KeyEvent
---@field keybinding string  The key that was pressed.
---@field prefix? string[]   For a sequence, the keys before it.

--- A binding as returned by `rex.bindings`.
---@class rex.Binding
---@field key string       The key or sequence, without its mode.
---@field mode? string
---@field action? string   `nil` for a function binding.
---@field fn? fun(ctx: rex.Context, ev: rex.KeyEvent): boolean?
---@field args? table
---@field source string    Where it was bound, such as `keys.lua:3`.

---@class rex.BindingFilter
---@field key? string
---@field mode? string
---@field action? string

---@class rex.ModeInfo
---@field name string
---@field exclusive boolean
---@field source string

---@class rex.ModeOptions
---@field exclusive? boolean Defaults to `false`.

----------------------------------------------------------------------------------------
-- Actions
----------------------------------------------------------------------------------------

---@class rex.ActionSpec
---@field name string          Required. Lowercase letters, digits and underscores.
---@field title string         Required. Shown in the command palette.
---@field run fun(ctx: rex.Context, args: table): any Required. The returned value is the action's result.
---@field description? string  A longer explanation.
---@field category? string     A palette group. Defaults to `Actions`.
---@field keywords? string     Extra words for search.
---@field args? table<string, rex.ArgType>|table  Argument types (e.g. `{ index = "number", wrap = "boolean?" }`), or a JSON Schema.
---@field repeats? boolean     Run again while the key is held.

----------------------------------------------------------------------------------------
-- Custom UI
----------------------------------------------------------------------------------------

---@class rex.UiInputOptions
---@field title string        Required. Names the question.
---@field placeholder? string The hint shown while the field is empty.
---@field value? string       The text the field starts with.
---@field confirm? string     The label of the row that submits.
---@field timeout? number     Seconds to wait. Defaults to 300, at most 3600.

---@class rex.UiPickItem
---@field id string          Required. What `rex.ui.pick` returns. Unique within the list.
---@field title? string      Defaults to `id`.
---@field subtitle? string   A second, quieter line.
---@field icon? string       One of the documented icon names.
---@field detail? string     Short text at the far end of the row.
---@field selected? boolean  Starts the item chosen. Only with `multiple`.

---@class rex.UiPickOptions: rex.UiInputOptions
---@field items (string|rex.UiPickItem)[] Required. At most 2,000 items.
---@field multiple? boolean     The result is then a list of ids.
---@field allow_other? boolean  The result is then `{ text = "..." }`.

--- Why a prompt got no answer.
---@alias rex.UiFailure "cancelled"|"timeout"|"no_client"|"unsupported"|"busy"|"failed"

---@class rex.Ui
local Ui = {}

--- Ask for a line of text in the command palette. Only works inside an action's `run`.
---@param opts rex.UiInputOptions
---@return string|nil answer
---@return rex.UiFailure? reason
---@return string? detail  A sentence for `failed`.
function Ui.input(opts) end

--- Show a list in the command palette and return the chosen `id`.
---@param opts rex.UiPickOptions
---@return string|string[]|{ text: string }|nil answer
---@return rex.UiFailure? reason
---@return string? detail
function Ui.pick(opts) end

----------------------------------------------------------------------------------------
-- Calling Rex: sessions, clients, blocks
----------------------------------------------------------------------------------------

--- `rex.session.<method>{ ... }`. `session_id` is filled in when left out. Every name on
--- this table is a function, so `if rex.session.foo then` is always true; call with
--- `pcall` to probe for a method a server may not have. Run `rex api describe
--- session.<method>` for arguments and results.
---@alias rex.Call fun(args?: table): rex.Result, string?

---@class rex.Session
---@field view rex.Call            Return the session's windows, layouts and blocks.
---@field list_blocks rex.Call     List every block and whether it is placed or detached.
---@field list_clients rex.Call    List the clients attached to the session.
---@field describe_block rex.Call  Return a block's placement and the methods it offers.
---@field new_window rex.Call      Create a window from a layout.
---@field new_split rex.Call       Create a split beside an existing block.
---@field new_block rex.Call       Create a block without placing it in a layout.
---@field new_layer rex.Call       Create a floating layer in a window.
---@field close_window rex.Call
---@field close_layer rex.Call
---@field move_block rex.Call      Move a block into a new split beside another.
---@field swap_blocks rex.Call
---@field detach_block rex.Call    Remove a block from its layout without closing it.
---@field float_block rex.Call     Move a tiled block into a new floating layer.
---@field zoom_block rex.Call      Toggle or set whether a block fills its window.
---@field resize_pane rex.Call     Move the border between two blocks.
---@field resize_layer rex.Call    Set a floating layer's position and size.
---@field set_layer_state rex.Call Minimize a floating layer or return it to normal.
---@field raise_layer rex.Call
---@field lower_layer rex.Call
---@field move_window rex.Call     Move a window in the tab order.
---@field focus_block rex.Call
---@field focus_window rex.Call
---@field focus_direction rex.Call Focus the nearest block in a direction.
---@field focus_next_pane rex.Call
---@field focus_previous_pane rex.Call
---@field focus_next_window rex.Call
---@field focus_previous_window rex.Call
---@field set_label rex.Call       Set the session's label.
---@field set_window_label rex.Call
---@field set_block_label rex.Call
---@field own_block rex.Call       Claim blocks for the calling client.
---@field disown_block rex.Call
---@field attach rex.Call          Only in scripts run with `rex do`.
---@field detach rex.Call          Only in scripts run with `rex do`.
---@field help rex.Call
---@field [string] rex.Call        Any other method name is sent to the server.

--- `rex.client.<method>{ ... }`. `client_id` is filled in from `ctx.client_id`.
---@class rex.Client
---@field perform rex.Call   `{ action = "client.scroll.lines", args = { count = -5 } }`
---@field inspect rex.Call
---@field set_label rex.Call Acts on the client that sends the request.
---@field undo_close rex.Call
---@field [string] rex.Call  Any other method name is sent to the server.
local Client = {}

--- Ask the client to perform one of its own actions, such as `pane.zoom`. Inside an action
--- the queued actions run in order after `run` returns and are discarded if it fails.
--- Raises an error when there is no client to ask.
---@param name string
---@param args? table
function Client.queue(name, args) end

--- A handle on one block (see `rex.block`). Call methods with a colon: `b:write{ ... }`.
--- A handle can go anywhere a block ID goes in a call's arguments.
---@class rex.Block
---@field id string          The block's ID.
---@field session_id string  The ID of the session that holds the block.
---@field [string] fun(self: rex.Block, args?: table): rex.Result, string?
local Block = {}

--- Close the block.
---@param args? table
---@return rex.Result
---@return string? err
function Block:close(args) end

--- Send the block an event, such as `{ type = "paste", text = "hi" }`.
---@param ev table
---@return boolean delivered
function Block:event(ev) end

--- Call the block's method `name`, even one named `close`, `event` or `call`.
---@param name string
---@param args? table
---@return rex.Result
---@return string? err
function Block:call(name, args) end

--- `rex.block(...)` returns a handle; `rex.block.call(...)` calls a block method directly.
---@class rex.BlockApi
---@overload fun(target?: string, creator?: string): rex.Block|nil, string?
local BlockApi = {}

--- Call a method on a block. `creator` is the full name of the kind of block, for example
--- `com.superlogical.terminal`. `block_id` is filled in from the current block.
---@param creator string
---@param method string
---@param args? table
---@return rex.Result
---@return string? err
function BlockApi.call(creator, method, args) end

----------------------------------------------------------------------------------------
-- Layout builders
----------------------------------------------------------------------------------------

--- Options of a terminal block.
---@class rex.TerminalOptions
---@field command? string[]  The program to run and its arguments. Without it an interactive shell starts.
---@field shell? string      The shell to use. `"none"` starts `command` directly.
---@field cwd? string
---@field initial_input? string  Text typed into the terminal once it starts.
---@field exit? { on_completion: boolean }  `{ on_completion = false }` keeps the terminal open.

--- A layout table for `new_window`, `new_split` and `new_layer`.
---@class rex.Layout
---@field [string] any

---@class rex.BlockSpec
---@field flavor string  What to create, such as `com.superlogical.terminal.shell`.
---@field options? rex.TerminalOptions|table

---@class rex.LayoutApi
local LayoutApi = {}

---@param spec rex.BlockSpec
---@return rex.Layout
function LayoutApi.block(spec) end

--- Two layouts split horizontally. `ratio` (0 to 1) is the share given to `a`.
---@param ratio number
---@param a rex.Layout
---@param b rex.Layout
---@return rex.Layout
function LayoutApi.horizontal(ratio, a, b) end

--- Two layouts split vertically.
---@param ratio number
---@param a rex.Layout
---@param b rex.Layout
---@return rex.Layout
function LayoutApi.vertical(ratio, a, b) end

----------------------------------------------------------------------------------------
-- Running commands
----------------------------------------------------------------------------------------

---@class rex.ExecOptions
---@field cwd? string                Defaults to Rex's own.
---@field env? table<string, string|false>  Variables to set; `false` removes one.
---@field clear_env? boolean         Start from an empty environment.
---@field stdin? string              Written to the command's standard input.
---@field timeout? number            Seconds until SIGTERM, then SIGKILL two seconds later.
---@field stdout? false              `false` discards the stream.
---@field stderr? false
---@field text? boolean              `false` keeps `\r\n` in the output on Windows.

---@class rex.ExecResult
---@field code integer       The exit status, or -1 if a signal ended the command.
---@field signal? string     The name of that signal, such as `SIGTERM`.
---@field stdout string
---@field stderr string
---@field timed_out boolean
---@field ok boolean         `true` if `code` is 0 and the command didn't time out.

---@class rex.ExecStartOptions: rex.ExecOptions
---@field stdin? string|boolean  `true` keeps standard input open for `h:write`.
---@field stdout? false|fun(chunk: string)  Called with each piece of output; may end mid-line.
---@field stderr? false|fun(chunk: string)
---@field detach? boolean        Let the command outlive the work that started it.

---@class rex.ExecHandle
---@field pid integer
local ExecHandle = {}

--- Wait for the command to exit. Returns `nil, "timeout"` if `seconds` pass first.
---@param seconds? number
---@return rex.ExecResult|nil
---@return string? err
function ExecHandle:wait(seconds) end

---@param data string
---@return boolean|nil ok
---@return string? err
function ExecHandle:write(data) end

function ExecHandle:close_stdin() end

--- Send a signal, `SIGTERM` by default. A name such as `SIGINT`, or a number.
---@param signal? string|integer
function ExecHandle:kill(signal) end

---@return boolean
function ExecHandle:running() end

---@class rex.ExecSessionOptions
---@field cwd? string         Defaults to your home directory.
---@field block? string       A terminal, such as `ctx.block_id`. Starts in its working directory.
---@field env? table<string, string|false>
---@field interactive? boolean  Also read the shell's interactive startup files.
---@field timeout? number     Seconds to wait. Defaults to 10.
---@field max_bytes? integer  The most output to return.

---@class rex.ExecSessionResult
---@field code integer
---@field output string       What the command printed, as the terminal shows it, without colors.
---@field timed_out boolean
---@field truncated boolean
---@field ok boolean

--- `rex.exec(argv, opts)` runs a command and waits. `rex.exec.start` and
--- `rex.exec.session` are the other forms.
---@class rex.ExecApi
---@overload fun(argv: string[], opts?: rex.ExecOptions): rex.ExecResult|nil, string?
local ExecApi = {}

--- Start a command and return a handle without waiting.
---@param argv string[]
---@param opts? rex.ExecStartOptions
---@return rex.ExecHandle|nil
---@return string? err
function ExecApi.start(argv, opts) end

--- Run a command on the session's host (even a remote one), inside a terminal Rex creates.
---@param argv string[]
---@param opts? rex.ExecSessionOptions
---@return rex.ExecSessionResult|nil
---@return string? err
function ExecApi.session(argv, opts) end

----------------------------------------------------------------------------------------
-- Timers, JSON, matchers, hosts
----------------------------------------------------------------------------------------

---@class rex.Timer
local Timer = {}

--- Stop the timer.
function Timer:cancel() end

--- `true` until the timer is cancelled or has fired for the last time.
---@return boolean
function Timer:active() end

---@class rex.JsonApi
local JsonApi = {}

---@param value any
---@param opts? { indent?: boolean }
---@return string|nil
---@return string? err
function JsonApi.encode(value, opts) end

---@param text string
---@return any
---@return string? err
function JsonApi.decode(text) end

---@class rex.MatcherOptions
---@field prefix? string  Fixed text right before the value, matched exactly.

--- A matcher for resume rules. Use it bare (`rex.match.uuid`) or called with options
--- (`rex.match.uuid { prefix = "T-" }`).
---@class rex.Matcher
---@overload fun(opts?: rex.MatcherOptions): rex.Matcher
---@field [string] any

---@class rex.MatchApi
---@field uuid rex.Matcher  A UUID.
---@field id rex.Matcher    1 to 128 letters, digits and underscores.
---@field name rex.Matcher  1 to 255 letters, digits and `_ . - @ : /`.
---@field any rex.Matcher   Any non-empty argument not starting with `-`. Only with `detect = true`.
local MatchApi = {}

--- An absolute path inside `dir` (absolute or starting with `~`), but not `dir` itself.
---@param dir string
---@return rex.Matcher
function MatchApi.under(dir) end

---@class rex.HostSpec
---@field label string       Required. The host's name.
---@field endpoints? string[] A list of addresses, tried in order.
---@field endpoint? string   A single address, in place of `endpoints`.
---@field id? string         A stable ID, so the host keeps its identity when renamed.
---@field icon? string       An icon name for clients to show.

--- What `rex.server(label)` returns: the same `session`, `block` and `call` as `rex`,
--- but their calls go to that server. No `session_id` or `block_id` is filled in.
---@class rex.Server
---@field session rex.Session
---@field block rex.BlockApi
---@field call fun(method: string, args?: table): rex.Result, string?

----------------------------------------------------------------------------------------
-- Events (https://www.superlogical.com/rex/docs/reference/events.md)
----------------------------------------------------------------------------------------

--- Fields every event has.
---@class rex.EventBase
---@field type string        For every terminal event this is `block_event`.
---@field session_id? string Absent for most server events.
---@field payload? table     The event's own fields again, as a table of their own.
---@field block_id? string   Block events only.
---@field creator_name? string
---@field name? string       The event's name without the creator, such as `bell`.

--- Session events ------------------------------------------------------------------

---@class rex.WindowCreatedEvent: rex.EventBase
---@field window_id string
---@field label? string

---@class rex.WindowIdEvent: rex.EventBase
---@field window_id string

---@class rex.WindowLabelChangedEvent: rex.EventBase
---@field window_id string
---@field label string

---@class rex.BlockCreatedEvent: rex.EventBase
---@field block_id string
---@field creator_name string
---@field flavor string
---@field label? string

--- `reason`: `request` (a client closed it), `exit` (the block closed itself) or `session`.
--- Treat an unknown value as `request`. An older server sends only `block_id`.
---@class rex.BlockClosedEvent: rex.EventBase
---@field block_id string
---@field creator_name? string
---@field flavor? string
---@field label? string
---@field reason? "request"|"exit"|"session"|string

--- `reason`: create, take, request, disown, lost, disconnect or restore.
---@class rex.BlockOwnerChangedEvent: rex.EventBase
---@field block_id string
---@field owner? string
---@field previous? string
---@field reason string

---@class rex.SessionLabelChangedEvent: rex.EventBase
---@field label string

---@class rex.SessionViewChangedEvent: rex.EventBase
---@field revision integer

---@class rex.ClientConnectedEvent: rex.EventBase
---@field client_id string
---@field principal any
---@field connected_at any

---@class rex.ClientDisconnectedEvent: rex.EventBase
---@field client_id string
---@field principal any

---@class rex.ClientConnectionChangedEvent: rex.EventBase
---@field client_id string
---@field principal any
---@field connection_state string

--- Terminal events -----------------------------------------------------------------

---@class rex.ProcessOwner
---@field pid integer
---@field name string

---@class rex.TerminalChildExitedEvent: rex.EventBase
---@field exit_code integer
---@field error? string  Present when the exit code is not zero.

--- `pwd` is a URL such as `file://hostname/Users/you/src`, not a plain path.
---@class rex.TerminalPwdChangedEvent: rex.EventBase
---@field pwd string
---@field owner? rex.ProcessOwner

---@class rex.TerminalTitleChangedEvent: rex.EventBase
---@field title string
---@field owner? rex.ProcessOwner

---@class rex.ForegroundProcess
---@field name string
---@field cwd? string
---@field pid integer
---@field [string] any

---@class rex.TerminalProcessChangedEvent: rex.EventBase
---@field generation integer
---@field foreground? rex.ForegroundProcess
---@field ancestors any[]

---@class rex.TerminalPortsChangedEvent: rex.EventBase
---@field status string
---@field ports any[]
---@field processes any[]

--- `owner` is the ID of the client whose size was applied.
---@class rex.TerminalSizeChangedEvent: rex.EventBase
---@field columns integer
---@field rows integer
---@field cell_width_px integer
---@field cell_height_px integer
---@field owner? string
---@field principal? any

--- `text` is absent when the selection is too large; read it with the terminal's `blob_read`.
---@class rex.TerminalSelectionCopiedEvent: rex.EventBase
---@field text? string
---@field id string
---@field bytes integer

---@class rex.TerminalUrlClickedEvent: rex.EventBase
---@field url string

---@class rex.TerminalDesktopNotificationEvent: rex.EventBase
---@field title? string
---@field body? string

---@class rex.TerminalProgressReportEvent: rex.EventBase
---@field state string
---@field progress? number

---@class rex.TerminalClipboardWrittenEvent: rex.EventBase
---@field text string

---@class rex.TerminalProgramStatusChangedEvent: rex.EventBase
---@field id string
---@field record table
---@field reason string

---@class rex.TerminalProgramStatusRemovedEvent: rex.EventBase
---@field ids string[]
---@field reason string

--- `reason`: report, clear, rejected, owner_exited or rules_changed (newer servers may add more).
---@class rex.TerminalProgramResumeChangedEvent: rex.EventBase
---@field records table[]
---@field reason string

--- Server events (heard by a script run with `--all`) ---------------------------------

---@class rex.SessionCreatedEvent: rex.EventBase
---@field session { session_id: string, label?: string }

---@class rex.SessionDestroyedEvent: rex.EventBase
---@field session_id string

---@class rex.ClientInfo
---@field client_id string
---@field info { kind?: string, name?: string, platform?: string, version?: string }
---@field principal any
---@field connected_at any

---@class rex.ClientJoinedEvent: rex.EventBase
---@field client rex.ClientInfo

---@class rex.ClientLeftEvent: rex.EventBase
---@field client_id string

---@class rex.KeymapChangedEvent: rex.EventBase
---@field generation integer
---@field hash string

---@class rex.HostsChangedEvent: rex.EventBase
---@field hash string

--- Rex never checks an event name against a list, so a handler can be registered for an
--- event only a newer server sends. Ignore fields you don't recognize.
---@alias rex.EventName
---| "window_created" | "window_closed" | "window_label_changed" | "active_window_changed"
---| "block_created" | "block_closed" | "block_owner_changed"
---| "session_label_changed" | "session_view_changed"
---| "client_connected" | "client_disconnected" | "client_connection_changed" | "creator_changed"
---| "terminal.child_exited" | "terminal.pwd_changed" | "terminal.title_changed" | "terminal.bell"
---| "terminal.process_changed" | "terminal.ports_changed" | "terminal.size_changed"
---| "terminal.selection_copied" | "terminal.url_clicked" | "terminal.desktop_notification"
---| "terminal.progress_report" | "terminal.clipboard_written"
---| "terminal.program_status_changed" | "terminal.program_status_removed"
---| "terminal.program_resume_changed"
---| "block_event"
---| "session_created" | "session_destroyed" | "client_joined" | "client_left" | "client_changed"
---| "keymap_changed" | "hosts_changed" | "tailscale_status_changed"

----------------------------------------------------------------------------------------
-- The `rex` global
----------------------------------------------------------------------------------------

---@class rex.Api
--- Script values: set in scripts run with `rex do` only (`nil` in the configuration file).
---@field args? table          The script's arguments. Empty when none were passed.
---@field session_id? string   The session the script runs against.
---@field block_id? string     The block the script runs against.
---@field client_id? string    The client named with `-C` or `REX_CLIENT`.
---@field session rex.Session
---@field client rex.Client
---@field block rex.BlockApi
---@field ui rex.Ui
---@field layout rex.LayoutApi
---@field exec rex.ExecApi
---@field json rex.JsonApi
---@field match rex.MatchApi
rex = {}

--- Bind a key to an action by name. `key` is a single key, a sequence written with `>`,
--- or either one prefixed with a mode and a slash (`"mode/key"`).
---@overload fun(key: string, fn: fun(ctx: rex.Context, ev: rex.KeyEvent): boolean?)
---@param key string
---@param action string
---@param args? table
function rex.bind(key, action, args) end

--- Remove the bindings of a key in this file and in the client's defaults. Returns how many
--- of this file's bindings were removed. `target` limits it to one action name or function.
---@overload fun(spec: { mode: string }): integer
---@overload fun(binding: rex.Binding): integer
---@param key string
---@param target? string|function
---@return integer removed
function rex.unbind(key, target) end

--- Declare a mode and set its options.
---@param name string
---@param options? rex.ModeOptions
function rex.mode(name, options) end

--- The bindings this file and the files it requires have made so far, in order.
---@param filter? rex.BindingFilter
---@return rex.Binding[]
function rex.bindings(filter) end

--- The modes declared or bound so far.
---@return rex.ModeInfo[]
function rex.modes() end

--- Define an action (configuration file, and scripts at load).
---@param spec rex.ActionSpec
function rex.action(spec) end

--- Run an action and return its result, or `nil` and an error message. In the configuration
--- file only that file's own actions can be invoked; calls nest up to 16 deep.
---@param name string
---@param args? table
---@return any
---@return string? err
function rex.invoke(name, args) end

--- Call any server method by its full name. Fills in no IDs. `rex api list` prints them all.
---@param method string
---@param args? table
---@return rex.Result
---@return string? err
function rex.call(method, args) end

--- Declare another Rex server you connect to. Configuration file only.
---@param spec rex.HostSpec
function rex.host(spec) end

--- The labels of the other servers available to the running action or script.
---@return string[]
function rex.servers() end

--- A table with `session`, `block` and `call`, whose calls go to that server.
--- Raises an error for an unknown label.
---@param label string
---@return rex.Server
function rex.server(label) end

--- Set a setting by dotted name, e.g. `rex.set("resume.trust.claude.dir", "~/code")`.
--- A wrong value is an error; an unknown key is a warning. For settings that hold named
--- items, such as `resume.trust`, `false` removes the item.
---@param key string
---@param value boolean|number|string|table
function rex.set(key, value) end

--- Call `fn(ctx, ev)` each time `event` happens. Scripts run with `rex do` only.
--- `terminal.<name>` and `com.superlogical.terminal.<name>` are the same event.
---@overload fun(event: "window_created", fn: fun(ctx: rex.Context, ev: rex.WindowCreatedEvent))
---@overload fun(event: "window_closed"|"active_window_changed", fn: fun(ctx: rex.Context, ev: rex.WindowIdEvent))
---@overload fun(event: "window_label_changed", fn: fun(ctx: rex.Context, ev: rex.WindowLabelChangedEvent))
---@overload fun(event: "block_created", fn: fun(ctx: rex.Context, ev: rex.BlockCreatedEvent))
---@overload fun(event: "block_closed", fn: fun(ctx: rex.Context, ev: rex.BlockClosedEvent))
---@overload fun(event: "block_owner_changed", fn: fun(ctx: rex.Context, ev: rex.BlockOwnerChangedEvent))
---@overload fun(event: "session_label_changed", fn: fun(ctx: rex.Context, ev: rex.SessionLabelChangedEvent))
---@overload fun(event: "session_view_changed", fn: fun(ctx: rex.Context, ev: rex.SessionViewChangedEvent))
---@overload fun(event: "client_connected", fn: fun(ctx: rex.Context, ev: rex.ClientConnectedEvent))
---@overload fun(event: "client_disconnected", fn: fun(ctx: rex.Context, ev: rex.ClientDisconnectedEvent))
---@overload fun(event: "client_connection_changed", fn: fun(ctx: rex.Context, ev: rex.ClientConnectionChangedEvent))
---@overload fun(event: "terminal.child_exited", fn: fun(ctx: rex.Context, ev: rex.TerminalChildExitedEvent))
---@overload fun(event: "terminal.pwd_changed", fn: fun(ctx: rex.Context, ev: rex.TerminalPwdChangedEvent))
---@overload fun(event: "terminal.title_changed", fn: fun(ctx: rex.Context, ev: rex.TerminalTitleChangedEvent))
---@overload fun(event: "terminal.process_changed", fn: fun(ctx: rex.Context, ev: rex.TerminalProcessChangedEvent))
---@overload fun(event: "terminal.ports_changed", fn: fun(ctx: rex.Context, ev: rex.TerminalPortsChangedEvent))
---@overload fun(event: "terminal.size_changed", fn: fun(ctx: rex.Context, ev: rex.TerminalSizeChangedEvent))
---@overload fun(event: "terminal.selection_copied", fn: fun(ctx: rex.Context, ev: rex.TerminalSelectionCopiedEvent))
---@overload fun(event: "terminal.url_clicked", fn: fun(ctx: rex.Context, ev: rex.TerminalUrlClickedEvent))
---@overload fun(event: "terminal.desktop_notification", fn: fun(ctx: rex.Context, ev: rex.TerminalDesktopNotificationEvent))
---@overload fun(event: "terminal.progress_report", fn: fun(ctx: rex.Context, ev: rex.TerminalProgressReportEvent))
---@overload fun(event: "terminal.clipboard_written", fn: fun(ctx: rex.Context, ev: rex.TerminalClipboardWrittenEvent))
---@overload fun(event: "terminal.program_status_changed", fn: fun(ctx: rex.Context, ev: rex.TerminalProgramStatusChangedEvent))
---@overload fun(event: "terminal.program_status_removed", fn: fun(ctx: rex.Context, ev: rex.TerminalProgramStatusRemovedEvent))
---@overload fun(event: "terminal.program_resume_changed", fn: fun(ctx: rex.Context, ev: rex.TerminalProgramResumeChangedEvent))
---@overload fun(event: "session_created", fn: fun(ctx: rex.Context, ev: rex.SessionCreatedEvent))
---@overload fun(event: "session_destroyed", fn: fun(ctx: rex.Context, ev: rex.SessionDestroyedEvent))
---@overload fun(event: "client_joined"|"client_changed", fn: fun(ctx: rex.Context, ev: rex.ClientJoinedEvent))
---@overload fun(event: "client_left", fn: fun(ctx: rex.Context, ev: rex.ClientLeftEvent))
---@overload fun(event: "keymap_changed", fn: fun(ctx: rex.Context, ev: rex.KeymapChangedEvent))
---@overload fun(event: "hosts_changed", fn: fun(ctx: rex.Context, ev: rex.HostsChangedEvent))
---@param event rex.EventName|string
---@param fn fun(ctx: rex.Context, ev: rex.EventBase)
function rex.on(event, fn) end

--- Block until `event` happens and return `ev` and `ctx`; `nil, "timeout"` when `timeout`
--- seconds pass first. `filter` is a table of fields the event must match (a block handle
--- matches its ID), or a function `filter(ev, ctx)`. Scripts only.
---@param event rex.EventName|string
---@param filter? table|fun(ev: rex.EventBase, ctx: rex.Context): boolean
---@param timeout? number
---@return rex.EventBase|nil ev
---@return rex.Context|string ctx_or_reason
function rex.wait(event, filter, timeout) end

--- Block for a number of seconds, which may be fractional. Scripts only.
---@param seconds number
function rex.sleep(seconds) end

--- End the script immediately; `rex do` exits with `code`, or 0. Scripts only.
---@param code? integer
function rex.stop(code) end

--- Call `fn(ctx)` once after `seconds` (may be zero or fractional). Scripts only.
---@param seconds number
---@param fn fun(ctx: rex.Context)
---@return rex.Timer
function rex.after(seconds, fn) end

--- Call `fn(ctx)` every `seconds` (more than zero) until cancelled. Scripts only.
---@param seconds number
---@param fn fun(ctx: rex.Context)
---@return rex.Timer
function rex.every(seconds, fn) end

--- Write a log message; in a script it is printed to the terminal. `level` defaults to `info`.
---@overload fun(level: "debug"|"info"|"warn"|"error", message: string)
---@param message string
function rex.log(message) end
