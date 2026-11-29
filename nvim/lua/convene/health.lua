local M = {}

function M.check()
  local health = vim.health
  local config = require("convene").config
  health.start("convene")
  if vim.fn.has("nvim-0.10") == 1 then
    health.ok("Neovim 0.10 or later")
  else
    health.error("Neovim 0.10 or later is needed")
  end
  local named = require("convene").binary()
  local binary = vim.fn.exepath(named)
  if binary == "" then
    health.error(named .. " is not found", { "brew install kopilati/releases/convene-cli, or sudo apt install convene-cli, or set binary in setup{}" })
  else
    local version = vim.trim(vim.fn.system({ binary, "--version" }))
    if vim.v.shell_error == 0 then
      health.ok(binary .. ": " .. version)
    else
      health.error(binary .. " does not answer --version: it is older than convene serve")
    end
  end
  local home = vim.fn.expand(config.home)
  if vim.fn.isdirectory(home) == 1 then
    health.ok("home: " .. home .. (vim.fn.filereadable(home .. "/sealed") == 1 and ", sealed under a passphrase" or ""))
  else
    health.info("home: " .. home .. " is made at the first :Convene")
  end
end

return M
