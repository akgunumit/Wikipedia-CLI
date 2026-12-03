# wikirandom

**Wikipedia, in your terminal.** Random, themed or searched articles with their real pictures, tables and fact boxes. An autoplay that keeps something new on screen, and a voice that reads it all aloud.

> No browser. No account. No tabs. One command, and a keypress for the next thing you didn't know you wanted to learn.

[![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Linux%20%7C%20WSL-lightgrey?logo=gnubash)](https://github.com/akgunumit/Wikipedia-CLI)
[![Bash](https://img.shields.io/badge/lang-bash-4EAA25?logo=gnubash&logoColor=white)](https://github.com/akgunumit/Wikipedia-CLI)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

More projects by UMIT at **[umit.cc](https://umit.cc)**

<p align="center">
  <img src="docs/demo.gif" alt="wikirandom in a terminal: Wikipedia articles with their photographs beside the text" width="880">
</p>

---

## Quick Start

```bash
curl -fsSL https://raw.githubusercontent.com/akgunumit/Wikipedia-CLI/main/install.sh | sh
```

Open a new terminal, then:

```bash
wikirandom
```

A random article opens (the very first start asks one question before it: see [Wikipedia's Rate Limit](#wikipedias-rate-limit)). Press **Space** to read on, **n** for the next one, **?** for every key.

---

## How It Works

Every keypress is a new way into Wikipedia:

| Feature | What it does | How you use it |
|--------|-------------|----------------|
| **Smart random** | Fetches a dozen random articles and shows the most substantial one: with a picture, not a stub | `wikirandom`, then `o` |
| **Themes** | Random articles about a subject: volcanoes, jazz, the Roman Empire, or anything you type | `t`, or `--theme="Volcanoes"` |
| **Next similar** | An article close to the one on screen, or the next one in the theme | `n` |
| **Autoplay** | A new article every minute (or any interval), with a faint countdown line | `a`, or `--autoplay=30` |
| **Read aloud** | Reads the article, highlighting the sentence being read; the pages turn by themselves | `r`, or `R` for radio mode |
| **Search** | Searches Wikipedia and lets you pick a result | `/`, or `wikirandom black holes` |
| **Explore** | The 20 articles most related to the one on screen | `e` |
| **Trending** | Yesterday's most viewed articles | `T`, or `--trending` |

### Pro Tip: A Window on the World

Put a terminal on a second screen and run `wikirandom --theme="Space exploration" --autoplay=60 --autoplay-mode=similar`. You get a slideshow of real articles and photographs from the theme, a new one every minute. Prefer to listen? `wikirandom --radio` reads one article after another, like a radio station made of Wikipedia.

---

## Features

### Real Pictures, Where the Article Has Them

- On a wide window, pictures sit **beside their paragraph**, with the article's own captions
- **iTerm2 and WezTerm** draw the real photographs, and so do **kitty and Ghostty** with [chafa](https://hpjansson.org/chafa/) installed
- Every other terminal gets them drawn with characters, also by chafa
- The **fact box** (born, died, capital…) and the article's **data tables** are laid out for the terminal

### Themes

- Pick from **162 built-in themes**, filter the list by typing, or **type your own**
- A theme is read through its best-matching articles: each new article is one that resembles one of them, not just a page with the word in it
- **n** stays in the theme; **o** leaves it for a random article

### Autoplay

- Press **a** and choose: **random** articles, or **similar** ones (next in the theme, or close to the article on screen)
- A **faint line counts down** to the next article
- **Any key holds** the article on screen; **a** resumes
- Set the interval with `--autoplay=SECONDS` or in the settings (**c**)

### Read Aloud

- Press **r**: the article stays on screen, **the sentence being read is highlighted**, and the pages turn by themselves
- **Space** pauses, **← →** jump 15 seconds, **+ −** change the speed, **s** stops; **r** again carries on where it stopped
- **R** is radio mode: when an article ends, the next one starts (random or similar, as autoplay is set)
- Voices: the macOS voices, espeak-ng, or the natural-sounding **[Piper](https://github.com/OHF-Voice/piper1-gpl)** and **[Kokoro](https://huggingface.co/hexgrad/Kokoro-82M)**, which run on your machine, offline once downloaded (see [Voices](#voices))

### Search, Explore, Trending, History

- **/** searches Wikipedia; **e** lists the 20 most related articles; **T** shows what the world read yesterday
- **b** and **→** go back and forward through the articles you have seen; **h** opens the history; **m** bookmarks
- **l** opens the article in your browser; **y** copies its link

### Any Language, Any Pipe

- `--lang=fr`, `--lang=ja`… any Wikipedia language edition, read aloud in that language when a voice for it is available
- `wikirandom --once | less` prints one article as plain text, ready for pipes and files

---

## Installation

### Option 1: One Line (Recommended)

```bash
curl -fsSL https://raw.githubusercontent.com/akgunumit/Wikipedia-CLI/main/install.sh | sh
```

No curl yet (a fresh Debian or Ubuntu)? Use wget:

```bash
wget -qO- https://raw.githubusercontent.com/akgunumit/Wikipedia-CLI/main/install.sh | sh
```

### Option 2: Clone Repository

```bash
git clone https://github.com/akgunumit/Wikipedia-CLI.git
cd Wikipedia-CLI
./install.sh
```

The installer then installs the copy from your clone. You can also run it in place without installing anything: `./bin/wikirandom`.

### Option 3: Just the Script

The program is a single file. Put it anywhere in your `PATH`:

```bash
mkdir -p ~/.local/bin
curl -fsSLo ~/.local/bin/wikirandom https://raw.githubusercontent.com/akgunumit/Wikipedia-CLI/main/bin/wikirandom
chmod +x ~/.local/bin/wikirandom
```

Then install the [requirements](#requirements) yourself.

### What the Installer Does

1. **Checks what you have** (bash, curl, jq, perl, pgrep, tput, for pictures chafa, and on Linux espeak-ng for reading aloud) and **asks before installing** anything that is missing, with your system's package manager: Homebrew on macOS; apt, dnf, yum, zypper, pacman, apk or xbps on Linux (through `sudo` or `doas`, or directly as root)
2. **Installs the program** as `~/.wikirandom/bin/wikirandom`, with a copy of the installer in `~/.wikirandom` for updates and uninstalling
3. **Adds `~/.wikirandom/bin` to your `PATH`**, unless it is already there:

| Your shell | File |
|--------|------|
| zsh (the macOS default) | `~/.zshrc` (or `$ZDOTDIR/.zshrc`) |
| bash | `~/.bashrc`, and for login shells the first of `~/.bash_profile`, `~/.bash_login`, `~/.profile` |
| fish | `~/.config/fish/conf.d/wikirandom.fish` |
| other | `~/.profile` |

In the shell startup files, the line is wrapped in `# >>> wikirandom >>>` … `# <<< wikirandom <<<`, so it is easy to spot and is removed cleanly on uninstall; fish gets a file of its own. Running the installer again updates the program; nothing is added twice.

### Installer Options

Pass them after `sh -s --`, for example `curl -fsSL …/install.sh | sh -s -- --yes --minimal`:

| Option | Effect |
|--------|--------|
| `-y`, `--yes` | No questions: take the default answers (required packages: yes). Without a terminal (a Dockerfile, a script), packages are only installed with `--yes` |
| `--minimal` | Required packages only: no chafa, no espeak-ng |
| `--no-deps` | Install no packages at all, only report what is missing |
| `--with-voice` | On Linux, also install espeak-ng (a basic voice) and a sound player if there is none |
| `--voice=piper` / `--voice=kokoro` | Also set up a natural voice right away |
| `--no-modify-path` | Leave your shell startup files alone |
| `--dir=DIR` | Install into `DIR/bin` instead of `~/.wikirandom/bin` (or set `WIKIRANDOM_HOME`) |
| `--ref=REF` | Install a given branch, tag or commit (or set `WIKIRANDOM_REF`) |
| `--update` | Update an existing installation without asking about extras; it keeps the repository, ref and PATH choice it was installed with |
| `--uninstall [--purge]` | Remove it; `--purge` also deletes your settings, history, bookmarks, voices and cache |

### Update & Uninstall

```bash
wikirandom --update               # the latest version from GitHub
wikirandom --uninstall            # remove the program and the PATH line
wikirandom --uninstall --purge    # also your settings, history, bookmarks, voices and cache
```

These work for copies installed with `install.sh`; a git clone is updated with `git pull`. Packages installed for wikirandom (jq, chafa…) are kept, since other programs may use them, and so is the Kokoro model, which lives in Hugging Face's own cache (`~/.cache/huggingface`).

---

## Requirements

| | Needed for | macOS | Debian / Ubuntu | Fedora / RHEL | Arch | Alpine |
|---|---|---|---|---|---|---|
| **bash** | the program itself; 4.1 or newer for instant keys | `brew install bash` ¹ | ✅ preinstalled | ✅ preinstalled | ✅ preinstalled | `bash` |
| **curl** | talking to Wikipedia | ✅ preinstalled | `curl` | ✅ preinstalled | `curl` | `curl` |
| **jq ≥ 1.5** | reading Wikipedia's answers | ✅ on 15+ ² | `jq` | `jq` | `jq` | `jq` |
| **perl** | tables, fact box, pictures beside the text | ✅ preinstalled | ✅ preinstalled | `perl-interpreter` | `perl` | `perl` |
| chafa | pictures outside iTerm2 and WezTerm (real ones in kitty and Ghostty) | `chafa` | `chafa` | `chafa` (EPEL on RHEL) | `chafa` | `chafa` |
| espeak-ng | a basic voice on Linux | not needed | `espeak-ng` | `espeak-ng` | `espeak-ng` | `espeak-ng` |

¹ wikirandom also runs on the bash 3.2 that ships with macOS; there, the Esc key answers after a second.
² Where no package manager can provide jq (macOS 12–14 without Homebrew, for example), the installer offers to download the official jq 1.7.1 release into `~/.wikirandom/bin` and checks it against its published checksum.

The installer takes care of all of this. If something is still missing later, wikirandom offers to install it when it is first needed: **it shows the exact command and runs it only if you say yes**. It never installs anything silently, and never when it runs without a terminal (pipes, cron, `--once`, `--doctor`). chafa is the exception: wikirandom only says, once, which command brings the pictures.

---

## Usage

```bash
wikirandom                         # a random article
wikirandom black holes             # search Wikipedia and pick a result
wikirandom --theme="Volcanoes"     # random articles about a theme (any word or phrase)
wikirandom --theme-selector        # choose the theme from a list
wikirandom --trending              # yesterday's most viewed articles
wikirandom --autoplay=30           # a new article every 30 seconds
wikirandom --radio                 # read articles aloud, one after the other
wikirandom --lang=de               # the German Wikipedia (any language code)
wikirandom --once | less           # one article as plain text, then exit
wikirandom --settings              # the settings screen
wikirandom --doctor                # what wikirandom sees: tools, terminal, sound, network
wikirandom --help                  # every option, then the configuration in effect
```

Also: `--no-autoplay`, `--autoplay-mode=random|similar`, `--themes` (print the theme list), `--clear-history`, `--setup-voice piper|kokoro`, `--update`, `--uninstall [--purge]`, `--version`.

### Keys

Press **?** at any time to see them on screen.

| Reading | |
|--------|--------|
| `Space` / `Enter` | next page; at the end of the article, the next article |
| `↓` `↑` (`j` `k`) | next / previous page |
| `g` | back to the top |
| `x` | the whole article / the short version |
| `Ctrl-L` | redraw the screen |

| Finding articles | |
|--------|--------|
| `n` | next: in the current theme, or similar to the one on screen |
| `o` | a random article (leaves the theme) |
| `t` / `T` | choose a theme / trending |
| `e` | explore: the 20 most related articles |
| `/` (or `s`) | search Wikipedia |
| `b` or `←` / `→` | back / forward through the articles already seen |
| `h` | history (its first line clears it) |
| `m` / `M` | bookmark on/off / the bookmarks |

| Listening and watching | |
|--------|--------|
| `r` | read aloud from the page on screen |
| `R` | radio: read aloud, then move on to the next article by itself |
| while reading | `Space` pause · `←` `→` 15 s · `↑` `↓` page · `g` from the top · `+` `−` speed · `n` next article · `s` stop |
| `a` | autoplay on/off; any key holds the current article |

| Other | |
|--------|--------|
| `c` | settings |
| `l` | open the article in the browser |
| `y` | copy the link |
| `q` | quit |

---

## Voices

The first time you press **r**, wikirandom asks which voice to use. It only offers the engines that can work on your system:

| Engine | Where | Sound | Size |
|--------|-------|-------|------|
| **Apple voices** | macOS | instant; robotic unless you add a Premium or Enhanced voice in System Settings → Accessibility → Spoken Content | none |
| **espeak-ng** | Linux (on macOS only through `WIKI_TTS=espeak-ng`) | robotic, but speaks many languages | small |
| **Piper** | macOS, 64-bit Linux (glibc: not Alpine) | natural, offline | ~100 MB, plus ~60 MB per voice |
| **Kokoro** | Apple Silicon Macs, 64-bit Linux (glibc: not Alpine) | very natural, offline | ~1 GB with PyTorch (~6 GB on Linux with an NVIDIA GPU), plus a 330 MB model |

Install a natural voice ahead of time, or change your choice later in the settings (**c** → Voice engine):

```bash
wikirandom --setup-voice piper     # or: kokoro
```

- The natural voices live in a **private Python environment** (`~/.local/share/wikirandom/venv`), so your other Python projects are left alone. Kokoro needs Python 3.10–3.12; Piper 3.10–3.12 on macOS, up to 3.14 on Linux. If your system has none, wikirandom offers to install one with your package manager (`python3.12-venv` on Ubuntu, for example), or with [uv](https://docs.astral.sh/uv/), which brings its own. **It always asks first** (unless you gave the installer `--yes`).
- On Linux, Kokoro uses the CPU build of PyTorch (a ~200 MB download) unless an NVIDIA GPU is present.
- Piper voices are downloaded from Hugging Face the first time each language is read.
- Kokoro speaks English, Spanish, French, Hindi, Italian, Portuguese and Chinese; for other languages, Piper, an Apple voice or espeak-ng reads instead.

**Sound on Linux** plays through `paplay` when a PulseAudio or PipeWire server is running, otherwise `pw-play`, `aplay`, `ffplay` or `play`. On WSL, sound needs WSLg (Windows 11, or the Store version of WSL on Windows 10) and `paplay` (`pulseaudio-utils`), which wikirandom offers to install for the natural voices.

**Your own voice:** set `WIKI_TTS=cmd` and `WIKI_TTS_CMD` to a command that speaks the sentence it gets on stdin, in the foreground, for example `WIKI_TTS_CMD='espeak-ng --stdin -v "$TTS_LANG" -s "$TTS_RATE"'`.

---

## Pictures & Terminals

| Terminal | Pictures |
|--------|--------|
| **iTerm2, WezTerm** | ✅ real pictures (iTerm2 inline images) |
| **kitty, Ghostty** | ✅ real pictures, with chafa installed (kitty graphics) |
| Terminal.app, GNOME Terminal, Konsole, Alacritty, foot, Windows Terminal… | pictures drawn with characters by chafa |
| any terminal but iTerm2 and WezTerm, without chafa | no pictures; wikirandom says once how to get them |

`WIKI_IMAGE_PROTOCOL=iterm|kitty|chafa|none` overrides the detection.

- **tmux:** inside tmux, iTerm2 still gets real pictures, but only with `set -g allow-passthrough on` in `~/.tmux.conf` (tmux 3.3+); without it you get character pictures. tmux hides which terminal it runs in, so WezTerm needs `WIKI_IMAGE_PROTOCOL=iterm` there, and kitty and Ghostty get character pictures. If tmux wipes the pictures when it redraws, press **Ctrl-L**. GNU screen always gets character pictures.
- **VS Code:** set `"terminal.integrated.enableImages": true` and `WIKI_IMAGE_PROTOCOL=iterm`.
- **SSH:** from iTerm2 the remote side usually knows (`LC_TERMINAL` is forwarded); otherwise set `WIKI_IMAGE_PROTOCOL` in the config on the server.
- **Light themes:** the background is read from `COLORFGBG`, or asked from the terminal. If titles or lists are hard to read, set `WIKI_BACKGROUND=light`.
- **Open (`l`):** `open` on macOS, `xdg-open` on Linux desktops, `wslview` or Explorer on WSL. Over SSH, the link is shown instead.
- **Copy (`y`):** `pbcopy`, `wl-copy`, `xclip`, `xsel` or `clip.exe`; otherwise the terminal's own clipboard (OSC 52, if the terminal accepts it; iTerm2 only with "Applications in terminal may access clipboard"), and the link is shown on screen as well.

---

## Configuration

Press **c** for the settings screen. Choices are saved in `~/.config/wikirandom/config`, a shell-syntax file you can also edit by hand. Any setting also works as an environment variable for a single run, for example `WIKI_LANG=fr wikirandom`; a value saved in the config file takes precedence. `wikirandom --help` describes every setting, then shows the values in effect.

| Setting | Default | |
|--------|--------|--------|
| `WIKI_LANG` | `en` | Wikipedia language edition |
| `WIKI_CONTACT` | asked once | your email or URL, sent to Wikimedia only (see below) |
| `WIKI_RANDOM` | `smart` | `smart`: the most substantial of a dozen random articles; `pure`: the first one |
| `WIKI_SECTIONS` | `2` | sections shown after the introduction (`x` shows everything) |
| `WIKI_SECTION_CHARS` | `900` | about how many characters of each section |
| `WIKI_IMAGES` | `24` | pictures per article at most (`0`: none) |
| `WIKI_LAYOUT` | `auto` | `auto`: pictures beside the text on wide windows; `single`: one column |
| `WIKI_TABLES` / `WIKI_INFOBOX` | `1` | the article's data tables / its fact box |
| `WIKI_AUTOPLAY` | `0` | seconds between articles in autoplay (`0`: off) |
| `WIKI_AUTOPLAY_MODE` | `random` | `random`, or `similar` |
| `WIKI_AUTOPLAY_ON_KEY` | `stay` | a key during autoplay: `stay` on the article, or `restart` the countdown |
| `WIKI_AUTOPLAY_BAR` | `line` | the countdown: `line`, `time`, `both` or `off` |
| `WIKI_HISTORY` | `1000` | articles kept in the history (`0`: none) |
| `WIKI_THEMES_FILE` | | your own theme list, one per line (`~/.config/wikirandom/themes`) |
| `WIKI_ACCENT` | `110` (`25` on a light background) | accent colour, 0–255 |
| `WIKI_BACKGROUND` | `auto` | `light` or `dark`, if the detection gets it wrong |
| `WIKI_IMAGE_PROTOCOL` | `auto` | `iterm`, `kitty`, `chafa` or `none` |
| `WIKI_TTS` | asked | `say`, `piper`, `kokoro`, `espeak-ng` or `cmd` |
| `WIKI_TTS_RATE` | `180` | reading speed in words per minute (`+` `−` while reading) |
| `WIKI_READ_VIEW` | `article` | `article`: the page stays, the sentence is marked; `focus`: the text alone |
| `WIKI_READ_HIGHLIGHT` | `band` | `band`, `bold` or `underline` |
| `NO_COLOR` | | any value turns colours off |
| `WIKI_COLOR` | | `1` keeps colours in a pipe: `WIKI_COLOR=1 wikirandom --once \| less -R` |

### Wikipedia's Rate Limit

Wikipedia asks programs to say who runs them: with an email or a URL in the User-Agent, it allows **200 requests a minute instead of 10**. wikirandom asks for one on the first start (Enter skips it; **c** changes it later). It goes to Wikimedia only: to Wikipedia with each request, and to Wikimedia's picture server with each picture. Without it, wikirandom turns frugal after the first "too many requests": no loading ahead, plain random articles, and only the main picture (no tables or fact box).

---

## Supported Platforms

- ✅ **macOS** (12+, Apple Silicon and Intel)
- ✅ **Linux** (Debian, Ubuntu, Fedora, RHEL and its rebuilds, Arch, openSUSE, Alpine, Void, and most distributions)
- ✅ **Windows** through **WSL 2**

Any current terminal with Unicode and 256 colours works; see [Pictures & Terminals](#pictures--terminals) for which ones show real photographs.

---

## Common Issues

Start with **`wikirandom --doctor`**: it shows the bash in use, the tools found, the terminal and how pictures will be drawn, the sound player, and a quick test of the connection to Wikipedia. It never installs or changes anything.

### `wikirandom: command not found` after installing
Open a new terminal, or run `export PATH="$HOME/.wikirandom/bin:$PATH"`. If the doctor says another `wikirandom` comes first in your `PATH`, remove the old one.

### No pictures
Install chafa, or use a terminal that draws real pictures (see [Pictures & Terminals](#pictures--terminals)).

**macOS:**
```bash
brew install chafa
```

**Debian/Ubuntu:**
```bash
sudo apt install chafa
```

**Fedora:**
```bash
sudo dnf install chafa
```

**Arch Linux:**
```bash
sudo pacman -S chafa
```

Inside tmux in iTerm2, add `set -g allow-passthrough on` to `~/.tmux.conf`.

### Titles are hard to read on a light background
```bash
export WIKI_BACKGROUND=light
```

### "Rate limit" or "Wikipedia is rate-limiting this client"
Add a contact (**c** → Contact for Wikipedia) to get 200 requests a minute instead of 10. With a contact set, wait a moment: the message says how long when Wikipedia does.

### Nothing is heard when reading aloud
Reading stops and shows the reason. `wikirandom --doctor` names the sound player and says whether the sound server answers.

### You said "no" to an install and changed your mind
wikirandom remembers refusals in `~/.cache/wikirandom/install_declined.*`. Delete that file, or choose the voice engine again in the settings.

### Esc takes a second to answer (macOS)
wikirandom is running on Apple's bash 3.2. Install a current one, and it is used automatically:
```bash
brew install bash
```

### Garbled accents or box lines
wikirandom needs a UTF-8 locale and sets one by itself when it can. If text still looks wrong, set `LANG=C.UTF-8` (Linux) or `LANG=en_US.UTF-8` (macOS).

---

## Project Structure

```
Wikipedia-CLI/
├── bin/
│   └── wikirandom      # The program: one bash script, with small jq, awk and perl programs inside
├── install.sh          # Installer: dependencies, PATH, update, uninstall (POSIX sh)
├── docs/
│   └── demo.gif        # The demo above
├── LICENSE
└── README.md
```

wikirandom is a single file with no build step: copy it anywhere and it runs. Your settings and data live in the usual places, following `XDG_CONFIG_HOME`, `XDG_DATA_HOME` and `XDG_CACHE_HOME` when they are set:

| Path | What |
|--------|--------|
| `~/.config/wikirandom/` | your settings and your own theme list |
| `~/.local/share/wikirandom/` | history, bookmarks, and the voices' Python environment |
| `~/.cache/wikirandom/` | Piper voices, logs, and the record of declined installs |

The Kokoro model goes where Hugging Face keeps its downloads (`~/.cache/huggingface`).

---

## How It Works Under the Hood

- **Articles:** every article comes from Wikipedia's public **MediaWiki Action API**, through `curl`, with `jq` reading the answers; the pictures come straight from `upload.wikimedia.org`. Smart random asks for 12 random pages (`generator=random`), leaves out disambiguation pages and scores the rest: a picture is worth 3 points, length up to 3 more, and lists lose 3.
- **Themes and "similar":** a theme is matched to its 20 best articles with Wikipedia's own search; one of them is drawn (the best matches more often), and the article shown is one of the 1,000 that CirrusSearch's `morelike:` finds most similar to it. That is why a theme brings related subjects, not just pages that contain the word. **n** without a theme draws from the 60 articles most similar to the one on screen, and **e** lists the 20 closest.
- **Layout:** the article's HTML is read by a small embedded **perl** program that finds the pictures with their captions, the fact box and the data tables, and places each picture beside the paragraph it belongs to (between the paragraphs on a narrow window). Text is wrapped by display width, so CJK, accents and emoji line up.
- **Pictures:** iTerm2 and WezTerm get the image file itself (the iTerm2 inline-image protocol, OSC 1337); kitty and Ghostty get kitty graphics from chafa; everything else gets chafa's character art. Each picture is sized in cells, from the shape of a cell: for real pictures wikirandom asks the terminal for its size in pixels (`CSI 14 t`); a terminal that does not answer, and character art, count a cell twice as tall as it is wide (`WIKI_CELL_RATIO` changes that).
- **Reading aloud:** the text is split into sentences that are mapped to their lines on screen, which is how the highlight follows the voice. With Piper and Kokoro, each sentence is turned into audio while the one before it plays, and Kokoro stays loaded in the background, so the next sentence is usually ready when the current one ends.
- **Portability:** the same script runs on macOS's bash 3.2 and on bash 4–5, on BSD and GNU tools, and on mawk and busybox awk. `wikirandom --doctor` ends with self-tests for the differences that matter (bash, awk, jq, perl).

---

## License

MIT License - Feel free to use and modify as needed. See [LICENSE](LICENSE).

## Contributing

Issues and pull requests are welcome at [github.com/akgunumit/Wikipedia-CLI](https://github.com/akgunumit/Wikipedia-CLI)! Please keep the script working on both macOS and Linux: `shellcheck -S warning -e SC1111 bin/wikirandom` (its messages use curly quotes on purpose) and `shellcheck -s sh install.sh` should stay clean.

---

## Credits

By **UMIT** - [umit.cc](https://umit.cc) - [@akgunumit](https://github.com/akgunumit)

Articles and pictures come from [Wikipedia](https://www.wikipedia.org/) and [Wikimedia Commons](https://commons.wikimedia.org/), under their respective licenses.
