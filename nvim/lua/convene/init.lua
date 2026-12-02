-- convene in Neovim: a person's chats, over `convene serve` on stdin and stdout
-- (convene/app/SERVE.md). The plugin holds what the device told it and shows it; it decides
-- nothing of convene. A chat's local name is the person's label and is shown as local.

local M = {}

M.config = {
  -- The terminal client's binary: a path, or a name on the path. Unset, `convene-cli` as it is
  -- published, else `convene` as a build from source makes it.
  binary = nil,
  -- The directory this device is kept in. Its own, not the terminal's, unless named.
  home = vim.fn.stdpath("data") .. "/convene",
  -- The name a new seat is made with. A seat already made keeps its own.
  name = nil,
  -- Anything more for `convene serve`: { "--leaf", "--drop", ROUTE }, { "--relay", "none" }.
  args = {},
}

local state = {
  job = nil,
  ready = false,
  partial = "",
  next_id = 0,
  waiting = {}, -- id -> callback(reply)
  chats = {}, -- chat -> view
  order = {}, -- chat -> { ids in the order the chat reads }
  lines = {}, -- chat -> { id -> line }
  buffers = {}, -- chat -> bufnr
  list = nil, -- the chat list's bufnr
  level = nil,
  name = nil,
  stopped_cb = nil,
}

M._state = state

local function notify(message, level)
  vim.notify("convene: " .. message, level or vim.log.levels.INFO)
end

--- Sends a request; `done` is called with the reply, which `ok` says succeeded or not.
function M.request(op, fields, done)
  if not state.job then
    notify("not running: :Convene start", vim.log.levels.WARN)
    return
  end
  state.next_id = state.next_id + 1
  local request = vim.tbl_extend("force", fields or {}, { id = state.next_id, op = op })
  state.waiting[state.next_id] = done or function(reply)
    if not reply.ok then
      notify(reply.error, vim.log.levels.WARN)
    end
  end
  vim.fn.chansend(state.job, vim.json.encode(request) .. "\n")
end

local function chat_title(chat)
  local view = state.chats[chat]
  if not view then
    return chat
  end
  if view.local_name and view.local_name ~= vim.NIL then
    return view.local_name .. " (local) · " .. view.people
  end
  return view.people
end

M.chat_title = chat_title

local reach_mark = { queued = " ·", partly = " ∘", received = " ✓" }

--- The buffer lines one chat line is shown as.
local function rendered(line)
  local who = line.mine and "you" or line.speaker
  if line.standing == "awaited" then
    return { "  … a line not here yet" }
  end
  if line.standing == "withdrawn" then
    return { who .. " withdrew a message" }
  end
  local said = {}
  for _, part in ipairs(line.parts or {}) do
    if part.text then
      table.insert(said, part.text)
    elseif part.path then
      table.insert(said, "[" .. part.media .. " " .. part.path .. "]")
    elseif part.media then
      table.insert(said, "[" .. part.media .. ", " .. tostring(part.size) .. " bytes, not here yet]")
    elseif part.other then
      table.insert(said, "[" .. part.other .. ", which this floor does not show]")
    end
  end
  local text = table.concat(said, " ")
  local mark = (line.mine and line.reach ~= vim.NIL and reach_mark[line.reach]) or ""
  local edited = line.standing == "edited" and " (edited)" or ""
  local out = {}
  for n, piece in ipairs(vim.split(text, "\n", { plain = true })) do
    table.insert(out, (n == 1 and (who .. ": ") or "    ") .. piece)
  end
  out[#out] = out[#out] .. edited .. mark
  return out
end

M.rendered = rendered

local function set_lines(buf, lines)
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].modified = false
end

local function draw_chat(chat)
  local buf = state.buffers[chat]
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  local out = {}
  for _, id in ipairs(state.order[chat] or {}) do
    vim.list_extend(out, rendered(state.lines[chat][id]))
  end
  set_lines(buf, out)
  pcall(vim.api.nvim_buf_set_name, buf, "convene://" .. chat_title(chat))
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    vim.api.nvim_win_set_cursor(win, { math.max(#out, 1), 0 })
  end
end

local function chats_sorted()
  local chats = vim.tbl_values(state.chats)
  table.sort(chats, function(a, b)
    return (a.last or 0) > (b.last or 0)
  end)
  return chats
end

local function draw_list()
  local buf = state.list
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  local out = {}
  for _, view in ipairs(chats_sorted()) do
    table.insert(out, chat_title(view.chat) .. (view.arriving and "  (arriving)" or ""))
  end
  if #out == 0 then
    out = { "no chat yet: :Convene meet LINK" }
  end
  set_lines(buf, out)
end

local function take_line(line)
  local chat = line.chat
  state.lines[chat] = state.lines[chat] or {}
  state.order[chat] = state.order[chat] or {}
  if not state.lines[chat][line.id] then
    table.insert(state.order[chat], line.id)
  end
  state.lines[chat][line.id] = line
  draw_chat(chat)
end

local handlers = {}

function handlers.ready(event)
  state.ready = true
  state.name = event.name
  state.grade = event.grade
  vim.api.nvim_exec_autocmds("User", { pattern = "ConveneReady", modeline = false })
end

--- Asks for a passphrase where the prompt can be answered; a test sets M.ask instead.
M.ask = function(prompt)
  return vim.fn.inputsecret(prompt)
end

--- Whether to keep a typed passphrase in the OS keychain; a test sets M.keep instead.
M.keep = function()
  return vim.fn.confirm("convene: keep this passphrase in the keychain, so it is not asked again?", "&Keep it\n&Ask each time", 2) == 1
end

local function unlock_by_passphrase(new)
  vim.schedule(function()
    local passphrase
    if new then
      passphrase = M.ask("convene: a passphrase for this device: ")
      if passphrase ~= M.ask("convene: the same again: ") or passphrase == "" then
        notify("the two were not the same, or empty: again", vim.log.levels.WARN)
        return unlock_by_passphrase(new)
      end
    else
      passphrase = M.ask("convene: this device's passphrase: ")
    end
    -- A device that joins is behind Touch ID, which keeps its passphrase: the keychain is for
    -- a home that was sealed already, off a Mac.
    local keep = not new and vim.fn.has("mac") == 0 and M.keep()
    M.request("unlock", { passphrase = passphrase, keep = keep or nil }, function(reply)
      if not reply.ok then
        notify(reply.error, vim.log.levels.WARN)
        unlock_by_passphrase(new)
      elseif reply.kept == false then
        notify("the passphrase is not kept: " .. tostring(reply.why), vim.log.levels.WARN)
      elseif reply.kept then
        notify("the passphrase is kept in the keychain; :Convene forget takes it out")
      end
    end)
  end)
end

--- A sealed home: Touch ID where it keeps the passphrase, else the passphrase; a device that
--- joins is sealed first, under one typed twice.
function handlers.locked(event)
  if event.touch_id then
    notify("Touch ID opens this device")
    M.request("unlock", { touch_id = true }, function(reply)
      if not reply.ok then
        notify(reply.error .. ": its passphrase opens it", vim.log.levels.WARN)
        unlock_by_passphrase(false)
      end
    end)
  else
    if event.keychain then
      M.request("unlock", { keychain = true }, function(reply)
        if not reply.ok then
          notify(reply.error .. ": its passphrase opens it", vim.log.levels.WARN)
          unlock_by_passphrase(false)
        end
      end)
    else
      unlock_by_passphrase(event.new)
    end
  end
end

--- The admission code of a device that joins: shown, and in the registers, to paste at a
--- device of the person's (their card, Add a device).
function handlers.newcomer(event)
  state.code = event.code
  vim.fn.setreg('"', event.code)
  pcall(vim.fn.setreg, "+", event.code)
  local buf = state.join_buffer
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    buf = vim.api.nvim_create_buf(true, true)
    state.join_buffer = buf
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "hide"
    vim.bo[buf].swapfile = false
    pcall(vim.api.nvim_buf_set_name, buf, "convene://join")
    vim.api.nvim_set_current_buf(buf)
  end
  set_lines(buf, {
    "This Neovim joins you as one of your devices.",
    "",
    "In Convene on your Mac: click your card, choose Add a device, and paste this code.",
    "It is in the clipboard already.",
    "",
    event.code,
    "",
    "Waiting to be admitted. Your chats arrive here once it is done.",
  })
  vim.api.nvim_exec_autocmds("User", { pattern = "ConveneNewcomer", modeline = false, data = event })
end

function handlers.admitted()
  state.code = nil
  local buf = state.join_buffer
  state.join_buffer = nil
  notify("this Neovim is one of your devices now: your chats arrive in the list")
  -- The list takes the join buffer's place, so the chats are seen as they arrive.
  M.chats()
  if buf and vim.api.nvim_buf_is_valid(buf) then
    vim.api.nvim_buf_delete(buf, { force = true })
  end
  vim.api.nvim_exec_autocmds("User", { pattern = "ConveneAdmitted", modeline = false })
end

function handlers.me(event)
  state.name = event.name
end

function handlers.level(event)
  state.level = event
  vim.cmd.redrawstatus()
end

function handlers.chat(event)
  event.event = nil
  local new = state.chats[event.chat] == nil
  state.chats[event.chat] = event
  draw_list()
  draw_chat(event.chat)
  if new then
    vim.api.nvim_exec_autocmds("User", { pattern = "ConveneChat", modeline = false, data = event })
  end
end

handlers["chat-merged"] = function(event)
  local from, into = event.from, event.into
  local buf = state.buffers[from]
  state.chats[from], state.order[from], state.lines[from], state.buffers[from] = nil, nil, nil, nil
  if buf and vim.api.nvim_buf_is_valid(buf) then
    if state.buffers[into] and vim.api.nvim_buf_is_valid(state.buffers[into]) then
      for _, win in ipairs(vim.fn.win_findbuf(buf)) do
        vim.api.nvim_win_set_buf(win, state.buffers[into])
      end
      vim.api.nvim_buf_delete(buf, { force = true })
    else
      state.buffers[into] = buf
      vim.b[buf].convene_chat = into
    end
  end
  M.reread(into)
  draw_list()
end

handlers["chat-gone"] = function(event)
  local buf = state.buffers[event.chat]
  state.chats[event.chat], state.order[event.chat], state.lines[event.chat], state.buffers[event.chat] = nil, nil, nil, nil
  if buf and vim.api.nvim_buf_is_valid(buf) then
    vim.api.nvim_buf_delete(buf, { force = true })
  end
  draw_list()
end

function handlers.line(event)
  event.event = nil
  take_line(event)
  vim.api.nvim_exec_autocmds("User", { pattern = "ConveneLine", modeline = false, data = event })
end

function handlers.offers(event)
  notify(event.count .. " of your contacts offer a drop: :Convene drops")
end

function handlers.sitting(event)
  notify(event.count .. " of your contacts' devices sit behind this one")
end

function handlers.stopped()
  state.ready = false
end

local function said(value)
  if value.event then
    local handler = handlers[value.event]
    if handler then
      handler(value)
    end
  elseif value.id ~= nil and value.id ~= vim.NIL then
    local done = state.waiting[value.id]
    state.waiting[value.id] = nil
    if done then
      done(value)
    end
  elseif value.ok == false then
    notify(value.error, vim.log.levels.WARN)
  end
end

local function on_stdout(_, data)
  -- A job's output comes in chunks that need not end where a line does.
  data[1] = state.partial .. data[1]
  state.partial = table.remove(data)
  for _, text in ipairs(data) do
    if text ~= "" then
      local ok, value = pcall(vim.json.decode, text, { luanil = { object = false, array = false } })
      if ok and type(value) == "table" then
        said(value)
      else
        notify("the device said what is not JSON: " .. text, vim.log.levels.ERROR)
      end
    end
  end
end

--- The binary the plugin starts.
function M.binary()
  if M.config.binary then
    return M.config.binary
  end
  return vim.fn.executable("convene-cli") == 1 and "convene-cli" or "convene"
end

function M.setup(config)
  M.config = vim.tbl_deep_extend("force", M.config, config or {})
end

function M.start(join)
  if state.job then
    return
  end
  local command = { M.binary(), "serve", "--home", vim.fn.expand(M.config.home) }
  if join then
    table.insert(command, "--join")
  end
  if M.config.name then
    vim.list_extend(command, { "--name", M.config.name })
  end
  vim.list_extend(command, M.config.args)
  vim.fn.mkdir(vim.fn.expand(M.config.home), "p")
  state.partial = ""
  local ok, job = pcall(vim.fn.jobstart, command, {
    on_stdout = on_stdout,
    on_stderr = function(_, data)
      local text = vim.trim(table.concat(data, "\n"))
      if text ~= "" then
        notify(text, vim.log.levels.WARN)
      end
    end,
    on_exit = function(_, code)
      state.job, state.ready = nil, false
      if code ~= 0 then
        notify("the device stopped (" .. code .. ")", vim.log.levels.WARN)
      end
      if state.stopped_cb then
        local cb = state.stopped_cb
        state.stopped_cb = nil
        cb()
      end
    end,
  })
  if not ok or job <= 0 then
    notify("could not start " .. M.binary() .. ": :checkhealth convene", vim.log.levels.ERROR)
    return
  end
  state.job = job
end

--- Starts this Neovim as a new device of the person's, on a Mac with Touch ID: the home must
--- hold nobody yet. It shows the admission code to paste at the person's other device.
function M.join()
  local function go()
    M.start(true)
  end
  if state.job then
    M.stop(go)
  else
    go()
  end
end

--- Stops the device; it keeps what it holds. `done` is called once it has exited.
function M.stop(done)
  if not state.job then
    if done then
      done()
    end
    return
  end
  state.stopped_cb = done
  vim.fn.chansend(state.job, vim.json.encode({ op = "quit" }) .. "\n")
end

--- Reads a chat again from its start, in its order, replacing what the plugin held of it.
function M.reread(chat, done)
  M.request("read", { chat = chat }, function(reply)
    if reply.ok then
      state.order[chat], state.lines[chat] = {}, {}
      for _, line in ipairs(reply.lines) do
        take_line(line)
      end
      draw_chat(chat)
    else
      notify(reply.error, vim.log.levels.WARN)
    end
    if done then
      done(reply)
    end
  end)
end

local function chat_here()
  return vim.b.convene_chat
end

--- The chat a command is about: the buffer's, or the one said.
local function chat_or_say(chat)
  chat = chat or chat_here()
  if not chat then
    notify("this is not a chat's buffer: :Convene chats", vim.log.levels.WARN)
  end
  return chat
end

function M.compose(chat)
  chat = chat_or_say(chat)
  if not chat then
    return
  end
  vim.ui.input({ prompt = chat_title(chat) .. "> " }, function(text)
    if text and vim.trim(text) ~= "" then
      M.say(text, chat)
    end
  end)
end

function M.open(chat)
  if not state.chats[chat] then
    notify("there is no chat " .. chat, vim.log.levels.WARN)
    return
  end
  local buf = state.buffers[chat]
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    buf = vim.api.nvim_create_buf(true, true)
    state.buffers[chat] = buf
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "hide"
    vim.bo[buf].swapfile = false
    vim.bo[buf].filetype = "convene"
    vim.b[buf].convene_chat = chat
    for _, key in ipairs({ "i", "a", "o", "<CR>" }) do
      vim.keymap.set("n", key, function()
        M.compose()
      end, { buffer = buf, desc = "convene: say something here" })
    end
    vim.keymap.set("n", "gf", function()
      local path = vim.fn.getline("."):match("%[%S+ (/[^%]]+)%]")
      if path then
        vim.cmd.edit(vim.fn.fnameescape(path))
      end
    end, { buffer = buf, desc = "convene: open the attachment on this line" })
  end
  vim.api.nvim_set_current_buf(buf)
  M.reread(chat)
end

function M.chats()
  local buf = state.list
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    buf = vim.api.nvim_create_buf(true, true)
    state.list = buf
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "hide"
    vim.bo[buf].swapfile = false
    vim.bo[buf].filetype = "convene-chats"
    pcall(vim.api.nvim_buf_set_name, buf, "convene://chats")
    local function under_cursor()
      local view = chats_sorted()[vim.fn.line(".")]
      return view and view.chat
    end
    vim.keymap.set("n", "<CR>", function()
      local chat = under_cursor()
      if chat then
        M.open(chat)
      end
    end, { buffer = buf, desc = "convene: open this chat" })
    vim.keymap.set("n", "r", function()
      local chat = under_cursor()
      if chat then
        M.rename_prompt(chat)
      end
    end, { buffer = buf, desc = "convene: give this chat a local name" })
  end
  vim.api.nvim_set_current_buf(buf)
  draw_list()
end

function M.say(text, chat)
  chat = chat_or_say(chat)
  if chat then
    M.request("say", { chat = chat, text = text })
  end
end

function M.meet(link, done)
  M.request("meet", { link = vim.trim(link) }, function(reply)
    if reply.ok then
      notify("met " .. reply.display .. " — their card's fingerprint is " .. reply.fingerprint)
    else
      notify(reply.error, vim.log.levels.WARN)
    end
    if done then
      done(reply)
    end
  end)
end

function M.admit(link, chat)
  chat = chat_or_say(chat)
  if chat then
    M.request("admit", { chat = chat, link = vim.trim(link) }, function(reply)
      if reply.ok then
        notify("admitted " .. reply.display .. " — their card's fingerprint is " .. reply.fingerprint)
      else
        notify(reply.error, vim.log.levels.WARN)
      end
    end)
  end
end

function M.card(done)
  M.request("card", {}, function(reply)
    if reply.ok then
      vim.fn.setreg('"', reply.card)
      pcall(vim.fn.setreg, "+", reply.card)
      notify("your card link is in the unnamed and + registers")
    end
    if done then
      done(reply)
    end
  end)
end

function M.attach(path, words, chat)
  chat = chat_or_say(chat)
  if chat then
    M.request("attach", { chat = chat, path = vim.fn.fnamemodify(vim.fn.expand(path), ":p"), text = words or "" })
  end
end

function M.withdraw(chat)
  chat = chat_or_say(chat)
  if chat then
    M.request("withdraw", { chat = chat })
  end
end

--- Leaves the chat and forgets it on this device, once the person says so.
function M.remove(chat)
  chat = chat_or_say(chat)
  if not chat then
    return
  end
  if vim.fn.confirm("Leave " .. chat_title(chat) .. " and forget it on this device?", "&Leave\n&Keep", 2) ~= 1 then
    return
  end
  M.request("remove", { chat = chat }, function(reply)
    notify(reply.ok and "left, and forgotten here" or reply.error, reply.ok and vim.log.levels.INFO or vim.log.levels.WARN)
  end)
end

function M.fetch(chat)
  chat = chat_or_say(chat)
  if chat then
    M.request("fetch", { chat = chat }, function(reply)
      notify(reply.ok and "asked the group" or reply.error)
    end)
  end
end

function M.rename(chat, name, done)
  M.request("rename", { chat = chat, local_name = name or "" }, function(reply)
    if not reply.ok then
      notify(reply.error, vim.log.levels.WARN)
    end
    if done then
      done(reply)
    end
  end)
end

function M.rename_prompt(chat)
  chat = chat_or_say(chat)
  if not chat then
    return
  end
  local view = state.chats[chat]
  local now = view and view.local_name ~= vim.NIL and view.local_name or ""
  vim.ui.input({ prompt = "a local name, for you alone (empty takes it away): ", default = now }, function(name)
    if name then
      M.rename(chat, name)
    end
  end)
end

function M.set_level(level)
  M.request("level", { set = level }, function(reply)
    if reply.ok then
      handlers.level(reply)
      notify("level " .. reply.level .. ", " .. reply.named:lower() .. (reply.because ~= vim.NIL and (" — because " .. reply.because) or ""))
    else
      notify(reply.error, vim.log.levels.WARN)
    end
  end)
end

--- Takes the passphrase out of the keychain: the next start asks for it.
function M.forget()
  M.request("forget", {}, function(reply)
    notify(reply.ok and "the keychain keeps this device's passphrase no more" or reply.error, reply.ok and vim.log.levels.INFO or vim.log.levels.WARN)
  end)
end

function M.drops()
  M.request("drops", {}, function(reply)
    if not reply.ok then
      return notify(reply.error, vim.log.levels.WARN)
    end
    local out = {}
    for _, drop in ipairs(reply.drops) do
      local by = drop.by ~= vim.NIL and (" by " .. drop.by) or ""
      table.insert(out, string.format("%d %s %s%s%s", drop.n, drop.used and "used    " or "not used", drop.tier, by, drop.in_use and ", sat behind now" or ""))
    end
    notify(#out > 0 and table.concat(out, "\n") or "no peer to sit behind is listed")
  end)
end

--- For the statusline: the level this device is at, as every floor shows it (D200), with its
--- holders beside it (D207): "no holder" where nobody holds for it while it is away.
function M.statusline()
  local level = state.level
  if not state.job then
    return ""
  end
  if not level then
    return "convene"
  end
  local shown = "convene " .. level.named:lower()
  if level.chosen ~= level.level then
    shown = shown .. " (chose " .. level.chosen .. ")"
  end
  if type(level.holders) == "number" then
    shown = shown .. (level.holders == 0 and ", no holder" or (", " .. level.holders .. (level.holders == 1 and " holder" or " holders")))
  end
  return shown
end

--- What the device last said of each chat, for a picker or a test.
function M.list()
  return chats_sorted()
end

function M.lines(chat)
  local out = {}
  for _, id in ipairs(state.order[chat] or {}) do
    table.insert(out, state.lines[chat][id])
  end
  return out
end

function M.running()
  return state.job ~= nil and state.ready
end

return M
