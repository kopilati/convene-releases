# convene.nvim

convene in Neovim: your chats in buffers, over the terminal client's `convene serve`, which
speaks JSON lines on stdin and stdout (`SERVE.md`, beside this where the plugin is published, and
`../app/SERVE.md` in the source). The plugin shows what the device tells
it and decides nothing of convene. Neovim 0.10 or later, and no other plugin.

## Install

You need the terminal client, `convene-cli`, on your path. On a Mac or on Linux with Homebrew:

```bash
brew install kopilati/releases/convene-cli
```

On Debian or Ubuntu, from the apt repository the desktop app is in (`../app/INSTALL.md`):
`sudo apt install convene-cli`. A build from source names it `convene`, which the plugin finds
too.

The plugin is published as the `nvim/` directory of kopilati/convene-releases, which is public.
With lazy.nvim:

```lua
{
  url = "https://github.com/kopilati/convene-releases",
  name = "convene.nvim",
  config = function(plugin)
    vim.opt.rtp:append(plugin.dir .. "/nvim")
    vim.cmd.runtime("plugin/convene.lua")
    require("convene").setup({})
  end,
}
```

Or put that `nvim/` directory, or `convene/nvim` in a clone of kopilati/convene, on the
runtimepath in any other way. `:checkhealth convene` says whether
the binary answers and where the home is.

## Setup

```lua
require("convene").setup({
  binary = nil,                                        -- convene-cli, else convene; or a path
  home = vim.fn.stdpath("data") .. "/convene",         -- the directory this device is kept in
  name = "Anne",                                       -- the name a new seat is made with
  args = {},                                           -- more for convene serve: { "--leaf", "--drop", ROUTE }
})
```

The home is the plugin's own by default. A home that `convene chat` also uses works too, but not
both at once: one home is one device, run by one process at a time. A home sealed under a
passphrase asks for it when the device starts.

## Use

| | |
|---|---|
| `:Convene` | your chats, newest first. `<CR>` opens one, `r` gives it a local name |
| `:Convene meet LINK` | start a chat with the holder of a card link |
| `:Convene card` | your card link, into the unnamed and `+` registers |
| in a chat: `i`, `a`, `o`, `<CR>` | say something. `:Convene say words` does too |
| `:Convene attach FILE [words]` | say it with an image (jpg, png, webp) or a video (mp4) |
| `:Convene admit LINK` | admit someone to this chat |
| `:Convene withdraw` | take back your last words here, if nobody has them yet |
| `:Convene fetch` | ask the group for what this device missed |
| `:Convene rename [name]` | this chat's local name. Empty takes it away |
| `:Convene level [0\|1\|2]` | the level this device is at, or set it |
| `:Convene drops` | the peers this device may sit behind |
| `:Convene stop` | stop the device. It keeps what it holds |

Your own lines are marked `·` while queued, `∘` once some have them, and `✓` once everyone has
them. An attachment shows as its path once it has arrived, and `gf` opens it.

**A local name is yours alone.** It is kept in the home, it never travels, and the chat list shows
it as `name (local) · the people in it`, beside their names and never instead of them
(`rendering.md` §4).

**The level**, as every floor shows it: put `%{v:lua.require'convene'.statusline()}` in your
statusline.

Events, for your own configuration: `User ConveneReady`, `User ConveneChat` (a chat appeared)
and `User ConveneLine` (a line was said or changed), with the event in `data`.

## Tested

In the source (kopilati/convene, `convene/nvim`), `tests/run.sh` builds the terminal client and runs `tests/headless.lua` in a headless Neovim
against two seats on this machine. They meet, talk both ways, and show a line on two lines and a
line everyone has. A local name is shown as local, never reaches the other seat, and is kept
across a restart.
