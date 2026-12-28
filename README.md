# Joseph

Clean your data, add what is missing, take it anywhere.

Joseph imports your files or fetches from a service, cleans a copy, adds averages, totals, durations and more when you ask in plain words, and exports ordinary files that any tool opens. Everything happens on your machine; only the services you choose are called. It is written in [Hesychia](https://github.com/The-Hesychia-language/Hesychia).

Joseph started on 23 December 2026 as a copy of Maria, and is now the tool that prepares the data. The two are separate tools: neither needs the other. Both can be open at the same time: Joseph has its own address, and its own folder for what it saves.

**Status:** the engine, the local web page and the local model work. The tests run on Linux; Maria, with the same code, runs on a Mac with 8 GB of memory and Qwen3 4B.

## Open Joseph

With [Hesychia](https://github.com/The-Hesychia-language/Hesychia#install) v0.2.8 or newer, and the files of OpenSSL and zlib (see below):

```sh
git clone https://github.com/Data-AI-tools/Joseph.git && cd Joseph && hsy run
```

The page opens at http://127.0.0.1:4848/. Next time, `hsy run` in this folder is enough; `git pull` first gets the latest Joseph.

Until v0.2.8 is released, build Hesychia from its sources: in a copy of its repository, `HESYCHIA_FROM_SOURCE=1 ./install.sh`.

This builds Joseph for speed (`release = true` in `hesychia.toml`): a debug build, `hsy run --debug`, answers questions about six times slower.

Joseph talks to services over HTTPS, so building it needs the development files of OpenSSL and zlib: `sudo apt install libssl-dev zlib1g-dev` on Debian or Ubuntu. A Mac already has zlib; OpenSSL comes with [Homebrew](https://brew.sh):

```sh
brew install openssl@3
export CPATH="$(brew --prefix openssl@3)/include" LIBRARY_PATH="$(brew --prefix openssl@3)/lib"
```

The `export` line is needed in each terminal that builds Joseph; put it in `~/.zshrc` to forget about it.

Words after `--` go to Joseph: `hsy run -- --port 5000`, or `--no-browser` to not open the browser. `hsy build` gives the program in `target/release/`.

Joseph stops by itself a few seconds after you close its last tab, and frees the memory of the model. If the model is still answering, Joseph finishes that answer first; if it is only getting ready, it goes on next time. If the browser crashes, press Ctrl-C in the terminal.

Joseph reads CSV files, and SQL exports written with `INSERT` or, as PostgreSQL does, with `COPY`.

To run Joseph in containers, with his model and everything he needs, use [Cephas](https://github.com/Data-AI-tools/Cephas).

## Work on your data

**Cleaning.** When you import files, Joseph corrects what is only badly written: dates in several forms, commas and spaces in numbers, extra spaces, a name spelled with other capitals, “N/A” in place of nothing. He tells what he corrected, and “Check the values” puts any of it back.

He never guesses the rest: a word among numbers, a date that can be read two ways, another unit, an end before its start, a value far from all the others, rows that come twice. He makes one short suggestion for each group of values; “Pros and cons” tells more. Say yes, or what you have in mind: “keep them”, “swap them”, “replace it with 12”, “the month comes first”.

**Adding.** Say what you need: “the average grade per student”, “hours times rate per client”, “how many cases per month”, “days between opened and closed”. Joseph adds it at once, shows the first values, and “Take it out” removes it; “How I calculated it” tells the way he took.

Or ask for ideas: Joseph says what you can get, such as “the average duration of an evaluation”, and you answer with numbers. Only then does he say how he would calculate it. Say yes, or choose another approach: “the median”, “per month instead”.

What is about people or things already listed becomes a column of their table; the rest, such as months, gets a table of its own.

These requests need no model. The files you import are kept as they were in `~/.joseph`, next to your decisions and additions: import a newer version under the same name, and Joseph applies them again.

**Exporting.** One CSV file per table, or, if you say “SQL”, a single file that keeps the links between the tables. Doubtful values nobody decided on are exported as they were.

The page is only visible from your computer, loads nothing from the internet and refuses requests from other sites. Options has a night mode, with a black page.

## Actions

An action is the address (the route) of a service, its settings and a name, saved to be run again: “Fetch students of 2026”. You build it by talking with Joseph; there is no form to fill in.

1. Say what you want, such as “fetch the students of 2026”. Joseph asks for the address, which is in the documentation of the service, on a line marked GET. You can also paste the address at once.
2. Joseph calls the service and shows the exact address with the first rows. Change anything in your own words: “2025 instead”, “status=open”, “call it Open cases”, “put it in a dataset called Firm”.
3. Say yes: the action is saved, and its whole result goes to a table of your data, next to your files. If its name speaks of a calculation, such as “average logtime per month”, Joseph offers to add it.

To run it again, click on it or say its name. Its table is brought up to date, and what you added to it follows. With another value, “students of 2025”, the result gets a table of its own. Imported files are never touched, and importing them again keeps the fetched tables.

**What Joseph reads.** JSON, wherever the rows are in it, and CSV. Each part of a row gets its own column (`city_name`); a list of things inside a row is left out, and Joseph says which. Long answers are followed piece by piece when the service gives the address of the next one, up to 500 pieces; when the service counts more rows than it gave, Joseph says so. If a piece fails, nothing changes in your data.

**Keys.** When a service asks for a key, a private field appears. Paste the key alone, or with its name (`X-API-Key: 1234`). It is kept in `~/.joseph/keys`, a folder only you can open, but not encrypted. It is only sent to the service it was given for, never over plain `http://` to another computer, and never shown, written in an action or shared. A key found in an address you paste is taken out of it.

**Temporary keys (OAuth).** Some services only give keys that end after an hour or two, to an application you register with them. Click “I have an id and a secret”, or say “I have a client id”, and fill in what the service gave you. Joseph gets the key, and renews it when it ends.

- With an id and a secret alone, the service lets the application in (client credentials).
- With a sign-in address as well, you sign in with your own account, in a new tab, on the page of the service: Joseph never sees your password. When you register, the service asks for a return address (redirect URI): give it `http://127.0.0.1:4848/signed-in`, or the one the page shows if you open Joseph on another port. When the service no longer renews the key, Joseph asks you to sign in again.

The id, the secret and the keys are kept and protected like any other key. The secret is only sent to the token address, over `https://`. “Forget this id”, in the action, removes all of it.

**Limits.** Joseph only fetches: he never changes anything on a service. Services that want requests signed one by one are not supported.

“Share” gives an action as a file, without your key; “Import an action” reads one, and calls nothing before you agree.

## Choose a local model

Without a model, the page does all of the above. With a model, it also understands requests said in other ways, such as “bring me the invoices from our billing tool” or “some dates look strange”.

1. If you already have a model for Maria, use the same file and go to step 2. Otherwise, download [Qwen3-4B-Q4_K_M.gguf](https://huggingface.co/unsloth/Qwen3-4B-GGUF/resolve/main/Qwen3-4B-Q4_K_M.gguf) (2.5 GB, Apache 2.0 licence). It should fit on a computer with 8 GB of memory.
2. In the page: Options, “Choose a model”, then open the folder where it is.
3. The model reads its instructions: “The model is getting ready, please wait...” shows in the question field, which opens when it is done. This is slow, but it happens only once: the result is kept in `~/.joseph/model`. Meanwhile, everything else works. Each time Joseph opens, the model is loaded at once, so that the first message does not wait for it.

Joseph also reads other Mistral, Llama and Qwen models in GGUF format. On 48 English sentences that were not used to write the instructions, Qwen3 4B sorts 47 correctly.

When Joseph gets a request wrong, rephrase it or use the buttons. The instructions are in English, and Joseph always answers in English.

The model calculates nothing and writes nothing. It only sorts what a request asks: fetch, saved actions, add, check, export, describe, help or something else. The code finds the names and the addresses, and does all the work.

## Where your data is

The data is copied into `~/.joseph` (or `JOSEPH_HOME`): one folder of CSV files per dataset in `data`, with your decisions, your additions and the origin of the fetched tables in its `dataset.json`, the actions in `actions.json`, the keys in `keys`.

## Check

```sh
hsy test                    # the tests of the engine
tests/page.sh valgrind      # a session in the page and with a small local service, without any leak; needs python3
tests/page.sh asan          # the same session with AddressSanitizer and UBSan
```

Add a `.sql` file to `tests/page.sh valgrind` to work on real sizes.
