# Maria

Describe what your experience has taught you, check it on your cases, apply it to all the others.

Maria imports your data, combines weighted indicators, ranks the profiles, explains every score and adjusts the weights to the cases you know. Everything happens on your machine. It is written in [Hesychia](https://github.com/The-Hesychia-language/Hesychia).

**Status:** the engine, the command line, the local web page and the local model work. It runs on a Mac with 8 GB of memory and Qwen3 4B; the tests run on Linux.

## Open Maria

```sh
hsy run                  # in this folder; http://127.0.0.1:4747/
```

With a local model, prefer the release build: on our test machine it answers questions about six times faster.

```sh
hsy run --release
```

Words after `--` go to Maria: `hsy run -- --port 5000`. `hsy build`, with or without `--release`, gives the program in `target/`.

Maria stops by itself about ten seconds after you close its last tab, and frees the memory of the model. If the model is still answering, Maria finishes that answer first. If the browser crashes, press Ctrl-C in the terminal.

Import your files, add the two chains in `examples/` (the smaller one, `rushed-review.json`, first), then follow the buttons. Options has a night mode, with a black page. The page is only visible from your computer, loads nothing from the internet and refuses requests from other sites.

## Choose a local model

Without a model, the page answers clicks, “Why” followed by a profile, and “Who stands out?”. With a model, it understands free questions and creates a chain from your sentences.

1. Download [Qwen3-4B-Q4_K_M.gguf](https://huggingface.co/unsloth/Qwen3-4B-GGUF/resolve/main/Qwen3-4B-Q4_K_M.gguf) (2.5 GB, Apache 2.0 licence). It should fit on a computer with 8 GB of memory.
2. In the page: Options, “Choose a model”, then open the folder where it is.
3. The model reads its instructions. This is slow, but it happens only once: the result is kept in `~/.maria/model`.

Maria also reads other Mistral, Llama and Qwen models in GGUF format. Results on 48 English sentences that were not used to write the instructions, with the same method in llama.cpp:

| Model | Size | Requests sorted correctly | Signs sorted correctly |
| --- | --- | --- | --- |
| Qwen3 4B, Q4_K_M | 2.5 GB | 23 of 27 | 18 of 21 |
| Mistral 7B Instruct v0.3, Q4_K_M | 4.4 GB | 23 of 27 | 18 of 21 |
| Qwen2.5 1.5B, Q4_K_M | 1.1 GB | 18 of 27 | 17 of 21 |

The instructions are in English. On 48 similar sentences typed in French, Qwen3 4B sorts 20 of 27 requests and 19 of 21 signs correctly. Maria always answers in English.

When Maria gets a request wrong, rephrase it or use the buttons.

The model calculates nothing and writes nothing. It sorts: what a question asks, what kind of measure a sign needs (duration, count, grade...), and whether the sign means “high” or “low”. The code finds the names, picks the measure closest to your words and does all the calculations.

To create a chain, describe what you look for, then each sign, one after the other. Maria only shows the chain once you say that is all. Each line says in one sentence what is compared; you can change the measure or the direction, or remove the line, and nothing is saved until you agree.

## On the command line

`hsy build --release` gives `target/release/maria`. Alone, it opens the page; it also answers these commands:

```sh
maria import data.sql --name promo         # a folder of CSV files, a .csv or a .sql
maria add examples/rushed-review.json      # shows the chain, then asks if you agree
maria add examples/arranged-review.json
maria rank "Arranged review"
maria why "Arranged review" etu0236
maria hesitate "Arranged review"           # ten profiles on which to give your opinion
maria answer "Arranged review" etu0236 yes # yes, no or unsure
maria calibrate "Arranged review"
maria signs "Arranged review"              # other signs that separate your cases
```

`maria --help` lists every command. Both examples expect the tables `users` and `evaluations`.

The data is copied into `~/.maria` (or `MARIA_HOME`): one folder of CSV files per dataset in `data`, the chains in `chains.json`, your opinions in `cases.json`.

## How the score is calculated

1. Each sign gives one number per profile: an average, a duration, a share, a reciprocity...
2. The reference average is winsorized: the most extreme 5% of profiles on each side are brought back to a limit.
3. The gap to this average is counted in standard deviations, so that signs in different units can be added, and capped at 3 per link.
4. The score is the weighted average of these gaps. Weak, normal and strong are worth 1, 2 and 4.

The percentages shown are the gaps to the average; they explain the score but do not calculate it. A sign needs three rows per profile, otherwise it does not count. A negative duration is left out, and Maria says so.

## How the calibration is checked

At least three yes and three no are needed. Maria sets aside one yes and one no, adjusts the weights on the other cases, then looks whether the yes comes ahead of the no. It does this again for every pair, 200 at most. It only suggests new weights if they do better than yours on these cases set aside.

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
tests/memory.sh valgrind    # 45 commands, mistakes included, without any leak
tests/memory.sh asan        # the same session with AddressSanitizer and UBSan
tests/page.sh valgrind      # a session in the page, wrong requests included (or asan); needs python3
```

Add a `.sql` file to `tests/memory.sh` to play the examples on real sizes.
