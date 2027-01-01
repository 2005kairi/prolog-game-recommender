# Prolog Game Recommender

A small expert system in Prolog that recommends video games. It asks what you
enjoy, reasons over a knowledge base of 35 games, and explains every suggestion.

It is rule-based (symbolic) AI: there is no machine learning and no internet
connection involved.

## Run it

1. Install [SWI-Prolog](https://www.swi-prolog.org/Download.html)
   (on Windows: `winget install SWI-Prolog.SWI-Prolog`).
2. From this folder, run:

```
swipl main.pl
```

If `swipl` is not found on Windows, add `C:\Program Files\swipl\bin` to your PATH.

## Example

For a PC player who wants co-op adventure or RPG games with a story or scary
mood, at medium difficulty and a lower price:

```
1. Genshin Impact (72% match)
   - Genre you like: Adventure
   - Genre you like: RPG
   - Mood you want: Story

2. It Takes Two (61% match)
   - Genre you like: Adventure
   - Adventure is close to RPG
   - Mood you want: Story
   - Suitable difficulty: Medium
```

## How it works

1. **Hard limits.** Games that break your platform, play mode, budget or age
   limit are removed.
2. **Scoring.** Each remaining game earns points for your preferences. The
   match is points earned as a percentage of points available.

| Preference | Points |
|---|---|
| Each genre | 5 for an exact match, 2 for a related genre |
| Each mood | 3 |
| Difficulty | 2 for the same level, 1 for one level away |
| Each game you already love | up to 4, by similarity |

Similarity between two games is the Jaccard index of their genres and moods:
shared features divided by all features.

## Use it from Prolog

Run `swipl src/engine.pl`, then:

```prolog
?- recommend([platform(pc), genre(rpg), vibe(story), age(16)], 3, Recs).
?- similar_games(hades, 5, Recs).
```

## Add a game

Add one fact to `src/knowledge_base.pl`:

```prolog
game(my_game, "My Game", [puzzle], [pc, switch], [solo], [relaxing], easy, low, 3).
```

The fields are id, title, genres, platforms, modes, moods, difficulty, budget
and minimum age. Budgets and ages are approximate guides, so check the store
page for current prices and official ratings.

## Project layout

| File | Purpose |
|---|---|
| `main.pl` | Starts the program |
| `src/knowledge_base.pl` | Facts about games and genres |
| `src/engine.pl` | Filtering, scoring and similarity rules |
| `src/ui.pl` | Questions and explanations |
| `tests/tests.pl` | Unit tests |

## Run the tests

```
swipl -g run_tests -t halt tests/tests.pl
```
