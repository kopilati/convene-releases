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
passphrase asks for it when the device starts, and off a Mac offers to keep it in the OS keychain
(the Secret Service, through libsecret's `secret-tool`), so that it is not asked again. The
device keeps it, not the plugin (`SERVE.md`, *The keychain*).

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
| `:Convene remove` | leave this chat and forget it on this device, once you say so |
| `:Convene fetch` | ask the group for what this device missed |
| `:Convene rename [name]` | this chat's local name. Empty takes it away |
| `:Convene level [0\|1\|2]` | the level this device is at, or set it |
| `:Convene drops` | the peers this device may sit behind |
| `:Convene stop` | stop the device. It keeps what it holds |
| `:Convene forget` | take this device's passphrase out of the keychain |
| `:Convene join` | make this Neovim a device of yours, beside the Convene app on this Mac (below) |

Your own lines are marked `·` while queued, `∘` once some have them, and `✓` once everyone has
them. An attachment shows as its path once it has arrived, and `gf` opens it.

**A local name is yours alone.** It is kept in the home, it never travels, and the chat list shows
it as `name (local) · the people in it`, beside their names and never instead of them
(`rendering.md` §4).

**The same card as your Convene app.** On a Mac with Touch ID, `:Convene join` makes this Neovim
one of your devices instead of a person of its own: same card, same chats, both running at once.
The plugin's home must hold nobody yet, so use a fresh `home` in `setup` if you tried the plugin
before. It asks for a passphrase for this device twice, then shows a code, already in the
clipboard: in the Convene app, click your card, choose Add a device, and paste it. Your chats
arrive in Neovim once the app has admitted it, and from the next start Touch ID opens it. The app
lists it among your devices, and can put it out again. Local names stay with the device they were
given on.

**The level**, as every floor shows it: put `%{v:lua.require'convene'.statusline()}` in your
statusline.

Events, for your own configuration: `User ConveneReady`, `User ConveneChat` (a chat appeared),
`User ConveneLine` (a line was said or changed), `User ConveneNewcomer` (the admission code) and
`User ConveneAdmitted`, with the event in `data`.

## Tested

In the source (kopilati/convene, `convene/nvim`), `tests/run.sh` builds the terminal client and runs `tests/headless.lua` in a headless Neovim
against two seats on this machine. They meet, talk both ways, and show a line on two lines and a
line everyone has. A local name is shown as local, never reaches the other seat, and is kept
across a restart.

`tests/verify.sh` runs what CI does on a Mac: the terminal client's suites, then this test under
the nvim on your path and under Neovim 0.10.4, which it fetches once into `~/.cache`.
`tests/verify.sh try sofie` in one terminal and `tests/verify.sh try anne` in another start
two seats to try the plugin by hand.
