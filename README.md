# Joseph

Clean your data, add what is missing, take it anywhere.

Joseph imports your files, cleans a copy of them, adds averages, totals, durations and more when you ask in plain words, and exports ordinary files that any tool opens. Everything happens on your machine. It is written in [Hesychia](https://github.com/The-Hesychia-language/Hesychia).

Joseph started on 23 December 2026 as a copy of Maria, and is becoming the tool that prepares the data; the chains of indicators below come from Maria and will leave. The two are separate tools: neither needs the other. Both can be open at the same time: Joseph has its own address, and its own folder for what it saves.

**Status:** the engine, the local web page and the local model work. The tests run on Linux; Maria, with the same code, runs on a Mac with 8 GB of memory and Qwen3 4B.

## Open Joseph

```sh
hsy run                  # in this folder; http://127.0.0.1:4848/
```

This builds Joseph for speed (`release = true` in `hesychia.toml`): a debug build, `hsy run --debug`, answers questions about six times slower.

Joseph needs a version of Hesychia newer than v0.2.4, with the fixes of 23 December 2026 and `llm.prepare`. Until a release has them, install Hesychia from its sources: `HESYCHIA_FROM_SOURCE=1 ./install.sh` in a copy of its repository.

Words after `--` go to Joseph: `hsy run -- --port 5000`, or `--no-browser` to not open the browser. `hsy build` gives the program in `target/release/`.

Joseph stops by itself a few seconds after you close its last tab, and frees the memory of the model. If the model is still answering, Joseph finishes that answer first; if it is only getting ready, it goes on next time. If the browser crashes, press Ctrl-C in the terminal.

Joseph reads CSV files, and SQL exports written with `INSERT` or, as PostgreSQL does, with `COPY`.

## Work on your data

**Cleaning.** When you import files, Joseph corrects what is only badly written: dates in several forms, commas and spaces in numbers, extra spaces, a name spelled with other capitals, “N/A” in place of nothing. He tells what he corrected, and “Check the values” puts any of it back.

He never guesses the rest: a word among numbers, a date that can be read two ways, another unit, an end before its start, a value far from all the others, rows that come twice. He makes one suggestion for each group of values, with its drawback. Say yes, or what you have in mind: “keep them”, “swap them”, “replace it with 12”, “the month comes first”.

**Adding.** Say what you need: “the average grade per student”, “hours times rate per client”, “how many cases per month”, “days between opened and closed”. Or ask for ideas and answer with numbers. Joseph adds it at once, shows the first values, and “Take it out” removes it. What is about people or things already listed becomes a column of their table; the rest, such as months, gets a table of its own.

These requests need no model. The files you import are kept as they were in `~/.joseph`, next to your decisions and additions: import a newer version under the same name, and Joseph applies them again.

**Exporting.** One CSV file per table, or, if you say “SQL”, a single file that keeps the links between the tables. Doubtful values nobody decided on are exported as they were.

## Chains of indicators

Import your files, add the two chains in `examples/` (the smaller one, `rushed-review.json`, first), then follow the buttons. Both examples expect the tables `users` and `evaluations`. Options has a night mode, with a black page. The page is only visible from your computer, loads nothing from the internet and refuses requests from other sites.

## Choose a local model

Without a model, the page cleans, adds and exports as above, answers clicks, “Why” followed by a profile, and “Who stands out?”. With a model, it understands free questions and creates a chain from your sentences.

1. If you already have a model for Maria, use the same file and go to step 2. Otherwise, download [Qwen3-4B-Q4_K_M.gguf](https://huggingface.co/unsloth/Qwen3-4B-GGUF/resolve/main/Qwen3-4B-Q4_K_M.gguf) (2.5 GB, Apache 2.0 licence). It should fit on a computer with 8 GB of memory.
2. In the page: Options, “Choose a model”, then open the folder where it is.
3. The model reads its instructions: “The model is getting ready, please wait...” shows in the question field, which opens when it is done. This is slow, but it happens only once: the result is kept in `~/.joseph/model`. Meanwhile, everything else works. Each time Joseph opens, the model is loaded at once, so that the first message does not wait for it.

Joseph also reads other Mistral, Llama and Qwen models in GGUF format. Results on 48 English sentences that were not used to write the instructions, with the same method in llama.cpp:

| Model | Size | Requests sorted correctly | Signs sorted correctly |
| --- | --- | --- | --- |
| Qwen3 4B, Q4_K_M | 2.5 GB | 23 of 27 | 18 of 21 |
| Mistral 7B Instruct v0.3, Q4_K_M | 4.4 GB | 23 of 27 | 18 of 21 |
| Qwen2.5 1.5B, Q4_K_M | 1.1 GB | 18 of 27 | 17 of 21 |

The instructions are in English. On 48 similar sentences typed in French, Qwen3 4B sorts 20 of 27 requests and 19 of 21 signs correctly. Joseph always answers in English.

These figures date from the first version of the instructions. With the current ones, Qwen3 4B sorts 84 of 92 requests correctly, and 104 of 112 answers given in the middle of a conversation; some of these sentences were used to adjust the instructions.

When Joseph gets a request wrong, rephrase it or use the buttons.

The model calculates nothing and writes nothing. It sorts: what a question asks, what an answer does (describe, ask, correct, stop...), what kind of measure a sign needs (duration, count, grade...), and whether the sign means “high” or “low”. For an idea you picked, it says which way it counts for what you look for. The code finds the names, picks the measure closest to your words and does all the calculations.

To create a chain, tell Joseph who or what you want to find, then each sign, one after the other. You can ask a question, take something back or stop at any moment: Joseph answers and the conversation goes on. Say no when you have nothing to add, and Joseph shows the chain; if nothing comes to mind, ask for ideas: Joseph gives numbered ones from your data, and you answer with the numbers you like, such as “1 and 3” or “all but 2”. Each line says in one sentence what is compared; you can change the measure or the direction, remove the line, or go on talking to add another. Nothing is saved until you agree.

## Where your data is

The data is copied into `~/.joseph` (or `JOSEPH_HOME`): one folder of CSV files per dataset in `data`, with your decisions and additions in its `dataset.json`, the chains in `chains.json`, your opinions in `cases.json`.

## How the score is calculated

1. Each sign gives one number per profile: an average, a duration, a share, a reciprocity...
2. The reference average is winsorized: the most extreme 5% of profiles on each side are brought back to a limit.
3. The gap to this average is counted in standard deviations, so that signs in different units can be added, and capped at 3 per link.
4. The score is the weighted average of these gaps. Weak, normal and strong are worth 1, 2 and 4.

The percentages shown are the gaps to the average; they explain the score but do not calculate it. A sign needs three rows per profile, otherwise it does not count. A negative duration is left out, and Joseph says so.

## How the calibration is checked

At least three yes and three no are needed. Joseph sets aside one yes and one no, adjusts the weights on the other cases, then looks whether the yes comes ahead of the no. It does this again for every pair, 200 at most. It only suggests new weights if they do better than yours on these cases set aside.

## Write a chain

See `examples/`. A link holds a sign (`sign`) or the name of another chain (`chain`).

| Field of a sign | Meaning |
| --- | --- |
| `table`, `link` | The table measured, and its column that names the profile |
| `measure` | `count`, `sum`, `mean`, `median`, `min`, `max`, `share`, `distinct`, `concentration`, `reciprocity` |
| `column` | The column measured |
| `until` | With two dates: measures the minutes from `column` to `until` |
| `within` | Compares each row with the average of the rows with the same value, for example the same project |
| `keep` | Conditions on the rows to keep |
| `matching` | For `share`: the condition counted |
| `minimum` | Number of rows required per profile, 3 by default |

A condition has a `column`, a `test` (`equal`, `different`, `above`, `below`, `empty`, `filled`) and a `value`.

## Check

```sh
hsy test                    # the tests of the engine
tests/page.sh valgrind      # a session in the page, mistakes included, without any leak; needs python3
tests/page.sh asan          # the same session with AddressSanitizer and UBSan
```

Add a `.sql` file to `tests/page.sh valgrind` to play the examples on real sizes.
