if vim.g.loaded_convene then
  return
end
vim.g.loaded_convene = true

local subcommands = {
  start = function()
    require("convene").start()
  end,
  stop = function()
    require("convene").stop()
  end,
  join = function()
    require("convene").join()
  end,
  chats = function()
    require("convene").chats()
  end,
  open = function(rest)
    require("convene").open(rest)
  end,
  say = function(rest)
    if rest == "" then
      require("convene").compose()
    else
      require("convene").say(rest)
    end
  end,
  meet = function(rest)
    require("convene").meet(rest)
  end,
  admit = function(rest)
    require("convene").admit(rest)
  end,
  card = function()
    require("convene").card()
  end,
  attach = function(rest)
    local path, words = rest:match("^(%S+)%s*(.*)$")
    if path then
      require("convene").attach(path, words)
    end
  end,
  withdraw = function()
    require("convene").withdraw()
  end,
  remove = function()
    require("convene").remove()
  end,
  fetch = function()
    require("convene").fetch()
  end,
  rename = function(rest)
    if rest == "" then
      require("convene").rename_prompt()
    elseif vim.b.convene_chat then
      require("convene").rename(vim.b.convene_chat, rest)
    end
  end,
  level = function(rest)
    require("convene").set_level(tonumber(rest))
  end,
  drops = function()
    require("convene").drops()
  end,
  forget = function()
    require("convene").forget()
  end,
}

vim.api.nvim_create_user_command("Convene", function(opts)
  local word, rest = opts.args:match("^(%S*)%s*(.-)%s*$")
  word = word ~= "" and word or "chats"
  local subcommand = subcommands[word]
  if not subcommand then
    vim.notify("convene: " .. word .. " is not a subcommand", vim.log.levels.WARN)
    return
  end
  if word ~= "start" and word ~= "stop" and word ~= "join" and not require("convene")._state.job then
    require("convene").start()
  end
  subcommand(rest)
end, {
  nargs = "*",
  desc = "convene: your chats",
  complete = function(lead, line)
    if line:match("^%S+%s+%S*$") then
      return vim.tbl_filter(function(name)
        return name:find(lead, 1, true) == 1
      end, vim.tbl_keys(subcommands))
    end
    if line:match("^%S+%s+attach%s+") then
      return vim.fn.getcompletion(lead, "file")
    end
    return {}
  end,
})
