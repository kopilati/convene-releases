# `convene serve`: the terminal floor, spoken to an editor

`convene serve --home DIR [the options of convene chat]` runs the same device as `convene chat`,
over the same fold of what moved, and speaks it as JSON lines: one JSON object a line on stdin
and on stdout, each way. Stdout carries nothing else. What is meant for a person, such as a home
that could not be kept, goes to stderr. The Neovim plugin (`../nvim`) is the first client. An
Emacs client would read it with `make-process`, a `:filter` and `json-parse-string`. It can't use
`jsonrpc.el`, which expects `Content-Length` framing.

`--join` starts it as a new device of a person's instead of a person of its own, on a Mac with
Touch ID (below, *Joining*).

This is local, on one machine, and nothing of it goes on the wire. What a client shows is
`rendering.md`'s to say, and an editor is held to it as every floor is.

## Requests and replies

A request is `{"id": …, "op": "…", …}`. The `id` is any JSON value, and the reply names it:
`{"id": …, "ok": true, …}`, or `{"id": …, "ok": false, "error": "a reason"}`. A line that is not
JSON is refused with `"id": null`. There is no current chat: each request that is about a chat
names it.

| op | carries | the reply carries |
|---|---|---|
| `chats` | | `chats`: a list of chats, each as the `chat` event below without `"event"` |
| `read` | `chat` | `lines`: the chat's lines in order, each as the `line` event below |
| `say` | `chat`, `text` (may hold line breaks) | `line`: the new line's id |
| `attach` | `chat`, `path` (a .jpg, .png, .webp or .mp4), `text` optionally | `line` |
| `meet` | `link`, a card link of either form (Aegis 5.4, D312) | `display`, `fingerprint`, and `chat`, the chat started; for a pointed link whose card custody has not handed over yet, refused as "on its way", and asked again |
| `admit` | `chat`, `link` | `display`, `fingerprint` |
| `meet` / `admit` | `contact` in place of `link`: an id `contacts` gave | the same, with no link needed |
| `contacts` | `text` optionally: the start of a word of the name | `contacts`: a list of `{contact, name, display, fingerprint}`, those the person has added (Aegis 5.11; D339); `met`: a list of `{contact, display, fingerprint}`, those they share a chat with and have not added. `name` is what the person calls them and `display` what they call themselves |
| `call` | `contact`, `name` | `name`. The person's own devices are told and nobody else; one of `met` is added by it |
| `take-out` | `contact` | nothing: they are no contact. The chats with them stay |
| `withdraw` | `chat`, `line` optionally (your last that stands where none is named) | `line`. Refused once anyone has it |
| `remove` | `chat` | nothing: you leave the chat, and this device forgets it and does not take it up again (`chat-gone` follows) |
| `fetch` | `chat` | nothing: the group is asked for what this device missed |
| `rename` | `chat`, `local_name` (empty takes it away) | `local_name` |
| `schedule` | `chat`; `records` and `hours` to change it | `records`, `hours`: after how many records of any kind, or how many hours, the chat's key renews by itself; `changed`: true where it changed now, false where the others are asked first, null where nothing was asked (Aegis 10.3; D232) |
| `handover` | `days` to change it | `days`: how often the person's keys are made new, null until they have a second device; `waits`: whether making them new is due and waits on them; `changed` as for `schedule` (Aegis 5.7; D232) |
| `card` | | `card`: this person's card link |
| `route` | | `route`. Refused for a leaf |
| `level` | `set` optionally: 0, 1 or 2 | the level, as the `level` event |
| `ways-back` | | the `ways-back` event's fields |
| `trust` | `contacts`: three to nine ids that `contacts` gave | nothing: each is asked to hold a share, in place of whoever was asked before while the way back is not kept |
| `entry` | | `entry`: the text for the person's password app, and `words` to show with it. It is half of what brings them back: show it to nobody but the person, and write it nowhere |
| `entry-saved` | `entry`: what the password app gave back | nothing. Refused where it is not the entry |
| `settle` | | nothing: those who hold a share are enough. Refused where they are no majority, or the entry was not given back |
| `answer-trust` | `key`, `yes`: true or false | nothing |
| `open-call` | `key`, `passphrase`: what whoever comes back said, by voice | `words`, for the person to read. It takes a moment, by design |
| `let-go` | `key` | nothing: the person's share goes. Refused where the call was not opened |
| `not-them` | `key` | `words`: every call for that one is dropped from now on |
| `warnings-read` | | nothing: the warnings there are are put away |
| `ask-for-chats` | `link` | nothing: its holder is asked for the chats the two share, for a person who came back; for a pointed link refused as `meet` is |
| `devices` | | `devices`: `{id, name}` of each other device of the person's that this one may put out, and `words` to show with them: what renewing the identity is for (Aegis 5.8; D345) |
| `renew` | `devices`: ids that `devices` gave; `entry`: what the person's password app holds | nothing: whoever is known here to hold a share is asked to ring, and `renewal` in `ways-back` says how far it is. Nothing moves before the new way back is kept, or given up |
| `renew-help` | `link` | nothing: its holder is asked to ring too, and names the others; refused as `ask-for-chats` is |
| `renew-now` | | nothing: the renewal is put in force without a way back. Refused until enough let their share go. Ask the person first |
| `renew-stop` | | nothing: the renewal is dropped, and the entry is as it was. Refused once enough let their share go |
| `floor` / `stream` | `set` optionally: 0, 1 or 2 | `floor` / `stream` |
| `drops` | | `drops`: `{n, tier: own\|offered\|public, by, used, in_use}` each |
| `drop` | `what`: own, public, off or on; `value`: a route or an entry's `n` | `drops` |
| `offer` | `on`: true or false | `on` |
| `local` | `set` optionally: true or false | `local`, whether the person lets it hear and announce on the local network (kept in the home), and `hears`, whether it does now: at levels 0 and 1, not at 2, and never as a leaf (D206) |
| `directory` | `set` optionally: true or false | `directory`, whether it publishes to n0's directory from the next start (kept), and `published`, whether it does now; off unless set |
| `quit` | | no reply: the device writes the ledger entries owed before an absence (Aegis 8.7; D208) and lets them leave, for ten seconds at most, keeps what it holds, says `stopped`, and exits. The end of stdin, SIGINT and SIGTERM do the same; a second SIGINT or SIGTERM ends it at once |
| `unlock` | `passphrase`, and `keep: true` to keep it in the OS keychain; or `touch_id: true`; or `keychain: true` | only while `locked`. With `keep`: `kept`, and `why` where it was not kept |
| `forget` | | nothing: the keychain keeps this device's passphrase no more, and the next start asks for it |
| `code` | | only while it waits to be admitted: `code` |
| `number` | `number`: the six digits | only while it waits and `number-asked` was said: nothing. A wrong one is asked for again (Aegis 5.9; D337) |

## Events

Said unasked, as `{"event": "…", …}`:

- **`ready`** `{protocol, version, name, leaf, grade}`: the device is up. `grade` is how it says
  its person is at it: `none` for a person of its own, `biometric` for a device that joined. `protocol` is 1, and it is
  raised wherever a change would mislead an editor written for the one before.
- **`locked`** `{new, touch_id, keychain}`: the home is sealed under a passphrase (D73), or, with
  `new`, is to be sealed under one (a device that joins). Until `{"op": "unlock", "passphrase":
  "…"}` succeeds, every other request except `quit` is refused. With `touch_id`, `{"op":
  "unlock", "touch_id": true}` asks Touch ID for the passphrase instead; with `keychain`,
  `{"op": "unlock", "keychain": true}` takes it from the OS keychain. The passphrase comes from
  the editor's prompt over the pipe, never in a flag another process could read.
- **`newcomer`** `{code, grade}`: a device that joins waits to be admitted, and this is its
  admission code, said again whenever where it is reached moves. **`admitted`**: a device of
  the person's admitted it; `ready` follows.
- **`number-asked`**: the device that would admit it is a browser, where the person's seat began,
  and shows a number of six digits: the person types it here (`number`). Said again for the next
  number where one was wrong (Aegis 5.9; D337).
- **`level`** `{level, named, chosen, because, claims, holders}`: the level this device is at,
  the one chosen, why the first is below the second where it is, what the level claims, and
  the device's holders, at start and whenever any of that moves. Every floor shows the level
  (Aegis 9.6; D200). `claims` is a list: the level's two, then, where they hold, that the device
  announces itself on the local network (at level 1; D206), that it is published to a
  directory, and, where `holders` is 0, that nobody holds for it while it is away (D207).
- **`holders`** `{count}`: how many holders this device counts (Aegis 9.6; D207): the peers in
  full it has known for at least a day and heard from within ten minutes, and the public peers it
  ships from when it has heard them. Said at start and whenever the count moves. At 0, what it
  says is kept only while it is up, and reaches someone only while both are up; it is shown,
  not refused.
- **`chat`** `{chat, people, others, local_name, arriving, last}`: a chat appeared, or something
  said of it moved. `people` is the chat's name as `rendering.md` §4 has it: its other members'
  shown names, or what the person calls those who are contacts. `others` is how many they are, which `people` cannot say, since a name may hold a
  comma. `local_name` is the person's own label, or null. `last` is the latest `sent`
  in it.
- **`chat-merged`** `{from, into}`: two chats folded into one (D61). The lines told under
  `from` belong to `into` now and are not said again: an editor `read`s `into`.
- **`chat-gone`** `{chat}`: the chat is no longer on this device.
- **`line`** `{chat, id, speaker, mine, standing, reach, sent, answers, parts}`: a line, said
  first when it is first shown and again, by the same `id`, whenever its standing, its
  reach, its held attachments, its content or its speaker's name move. An editor replaces the line in place and
  never shows a correction as a new line. `standing` is `said`, `edited`, `withdrawn` or
  `awaited`: an awaited line is a hole shown in its place and not collapsed into its
  neighbours. `reach`, for your own lines, is `queued`, `partly` or `received`. `parts` is
  a list of `{text}`, `{media, path}` (an attachment held, kept at `path`), `{media, size,
  here: false}` (not here yet), or `{other}` (a kind this floor does not show).
- **`contacts`** `{contacts}`: the person's contacts, where any of them moved, on this device or
  another of theirs; the list as the `contacts` request has it. Two may have one `name`: a client
  shows `display` or `fingerprint` beside it then.
- **`ways-back`** `{stands, words, entry_saved, may_settle, trusted, offered, came_back,
  asks_for_chats, renewal, waits}`: what brings the person back if every device is gone (Aegis 5.10; D338),
  at start and whenever any of it moves. `stands` is `none`, `unkept`, `asked` or `kept`, and
  `words` says it to the person. `trusted` is a list of `{id, name, holds}`. `offered` is true where
  the person chats with three people and keeps nothing: a client offers it once. `came_back` is
  what to say to a person who came back here lately, or null. `waits` is a list of `{key, kind,
  name, title, words, last_said}`, shown one at a time, the first first, with their `words` as they
  are: they are what keeps somebody from being fooled. `kind` is `trust`, a yes or a no; `call`,
  which takes a passphrase the person was told by voice; and `superseded` and `warned`, which are
  read. `renewal` is null, or `{out, gathering, words, to_say, entry_saved, may_settle}` while the
  person renews their identity to put out the devices named in `out`. `to_say` is a list of `{name,
  passphrase, answered}`, for the person to say to each who rings and to nobody else. Once
  `gathering` is false, `entry`, `entry-saved` and `settle` are of the renewal's new entry. It is null
  again when it is in force. A device on which somebody comes back is `convene come-back`'s; `serve` opens its home
  afterwards.
- **`offers`** `{count}` / **`sitting`** `{count}`: how many of your contacts offer a drop, and
  how many of their devices sit behind this one.
- **`me`** `{name}`: the person's name, where it moved: a device that joined learns it with the
  person's own record.
- **`stopped`**: the last thing said before the process exits.

## Joining

One identity lives on many devices. `serve --join --home NEW` makes this a device of a person
whose other device is, for instance, the Convene app on the same Mac:

1. The home is new, so it is sealed first: `locked` with `new`, answered by `unlock` with a
   passphrase. A device of a person's holds their secrets, and is sealed as the Mac app's are.
2. Its presence key is made in the Mac's Secure Enclave (aegis-host's `EnclavePresence`, which
   the app uses too), so the device is of grade `biometric`, and the passphrase is sealed to
   it beside the home (`touch-id`): from the next start, `locked` says `touch_id`, and Touch ID
   opens the home.
3. `newcomer` says the admission code. The person pastes it at their other device (in the app:
   their card, Add a device). `admitted`, then `ready`, then the person's chats as they arrive.

It is refused off a Mac, on a Mac without Touch ID and a finger enrolled, and on a home that is
a person's already. A local name stays with the device it was given on: the app's and the
editor's are their own. `CONVENE_TEST_PRESENCE=password` makes the key in software instead, of
grade `password`, for tests no finger is at.

## The keychain

Off a Mac, a sealed home's passphrase can be kept in the OS keychain, on the person's word: an
`unlock` that types it with `keep: true`. The device keeps it, not the editor, so every editor
on one home agrees. On Linux the keychain is the Secret Service, through libsecret's
`secret-tool`, which is given the passphrase on its stdin. The entry is `service=convene`,
`home=<the home's directory>`, and a file `keychain` beside the home says the person chose it,
so a start reads the keychain only then.

The device reads the passphrase back before it says `kept: true`. Where no Secret Service
answers, or `secret-tool` is not installed, it says `kept: false` and `why`, and keeps nothing.
The home opens all the same. `forget` takes it out of the keychain again. On a Mac, Touch ID
keeps the passphrase (*Joining*), and `keep` is refused with that reason.

## Names

A chat is named by **the lowest lineage id in its fold**, in hex. `rendering.md` §4 orders a
fold by each lineage's latest `at`, so the first lineage of a fold moves as messages arrive. The
lowest moves only when two chats fold into one, and then `chat-merged` says so: `into` is the
lower. Lines are named by their message id, in base58, as everywhere else.

A **local name** is the person's label for a chat. It is kept in the home, under its seal where
it has one, and it never enters a record, a card link, a posting or the log (`rendering.md` §4).
A client shows it marked as local, beside the people's names and never instead of them. When two
chats merge, `into` keeps its own local name, or takes `from`'s where it had none.

What the person calls a contact is another matter: it is the same on all of their devices, and is
shown in place of the name on the card. Nobody else is told it, so a client puts it in nothing
that leaves the person's devices.

## Tested

`tests/serve.rs`: two seats over iroh meet, talk, see a line's reach move to received, withdraw
words nobody had, receive an image as a path once its blocks are held, and rename a chat, with
the name kept across a restart and never reaching the other seat. A sealed home waits for its
passphrase. A seat reads the echo's answers. A seat with no public peer says `holders` 0, and its level
claims that nobody holds for it. `tests/first_peer.rs`: two seats that know nobody meet by a card
link with no route through the public peer they ship (`CONVENE_PUBLIC_PEERS`), count it as a
holder, and talk; with `--no-public` it is not greeted. `tests/local_network.rs`: two seats with
no route and no public peer meet on the loopback multicast group (`CONVENE_LAN_PORT`); `local`
off is kept across a start, and at level 2 the seat neither hears nor announces. Tests set
`CONVENE_PUBLIC_PEERS` empty and `CONVENE_LOCAL_NETWORK=off` wherever nothing beyond the machine
is wanted. `tests/keychain.rs`: a sealed home's passphrase
kept on the person's word, the next start opened by the keychain, and forgotten; and, where no
Secret Service answers, keeping refused and said to be. The naming and the merges are tested in
`src/names.rs`. Joining is `../macos/tests/a_terminal_joins.rs`: the Mac app admits a
`serve --join`, which then holds the person's card and chat history, speaks as them beside the
app, and is theirs again after a restart. Touch ID itself is checked by hand:
`../nvim/tests/verify.sh try join`.
