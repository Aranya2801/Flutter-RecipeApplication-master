# How the smart parts work

Everything in `lib/engine/` is plain Dart with no Flutter imports, so it can
be tested quickly and reused elsewhere. This note explains the approach behind
each piece, the reasoning for the choices, and what is still weak.

The dataset is 10 recipes. Every example below is from that dataset and is
asserted in the tests, but a dataset this small can show that the behaviour
is sensible. It can't show that the methods beat alternatives.

## 1. Text processing (`engine/text.dart`)

Search and recommendations share one tokenizer:

1. lowercase, fold accents (`Soufflé` → `souffle`)
2. split on anything that is not a letter or digit
3. drop numbers, English stop words, and kitchen filler such as *fresh*,
   *large*, *chopped*, *extra virgin*
4. light plural stemming: *tomatoes* → *tomato*, *berries* → *berry*,
   *eggs* → *egg*; words ending in *ss* and words of three letters or fewer
   are left alone

A full Porter stemmer was considered and not used. On ingredient names it
over-stems (*olive* → *oliv*, *noodle* → *noodl*), which makes prefix matching
while typing behave oddly, and plurals are almost the only inflection in this
domain.

## 2. Search (`engine/search/recipe_search_index.dart`)

### Scoring

BM25 with k1 = 1.2 and b = 0.75, the usual defaults. Fields are weighted
*before* term-frequency saturation (the BM25F idea, simplified):

| field | weight |
|-------|-------:|
| title | 3.0 |
| tags | 2.0 |
| cuisine + category | 2.0 |
| ingredient names | 1.5 |
| description | 1.0 |

So a word in the title counts three times as much as the same word in the
description, and document length is the weighted length.

idf is `ln(1 + (N - df + 0.5) / (df + 0.5))`, which stays positive even for
terms that appear in most recipes.

### Matching a query word

Each query token is tried in order:

1. **exact** match on the stemmed term
2. otherwise the best of
   - **prefix** (weight 0.8), for tokens of 3+ letters, so `chick` finds
     *chicken* as you type
   - **typo** (weight 0.6), edit distance ≤ 1 for tokens of 5–7 letters and
     ≤ 2 for 8+, so `risoto` finds *risotto* and `croisant` finds *croissant*

Two problems came up while testing against the real data, and both changed
the design:

- **"egg" ranked eggplant dishes first.** *egg* appears in 6 of 10 recipes,
  so its idf is low; *eggplant* appears in 2, so a prefix match on it scored
  higher than an exact match on *egg*. Fix: a recipe that contains the exact
  word never falls back to prefix/typo for that token, and results are
  ordered by number of exact matches before score.
- **"thai" matched desserts.** With typo tolerance on 4-letter words, *thai*
  is one edit from *that*, which is in several descriptions. Typos are now
  only allowed from 5 letters up.

### Ordering

1. number of query tokens matched (all words beat some words)
2. number matched exactly
3. BM25 score
4. rating as a tie-break

Filters (difficulty, cuisine, tags, time, calories) are applied before
scoring. With an empty query and some filters, results are sorted by rating.

### Cost

Building the index is a single pass over the recipes. A query expands each
token against the vocabulary (a few hundred terms here) with a bounded edit
distance that gives up early. For a catalogue in the low thousands that is
still fine on a phone. Past that, a trie or BK-tree for the expansion step
would be the next thing to add.

## 3. Recommendations (`engine/recommend/recipe_recommender.dart`)

### Representation

Each recipe is a sparse TF-IDF vector over:

- ingredient words (weight 1.0, each word counted once per ingredient line)
- tags, prefixed `tag:` (weight 1.5)
- cuisine and category, prefixed `cuisine:` / `cat:` (weight 1.0)

idf is the smoothed form `ln((1 + N) / (1 + df)) + 1`. Vectors are L2
normalised, so cosine similarity is just a dot product.

Ingredients and tags were chosen over the description because descriptions
are marketing copy ("restaurant-quality", "luxurious") and would make
unrelated dishes look alike.

### "More like this"

Cosine similarity to the open recipe, re-ranked with **Maximal Marginal
Relevance** (Carbonell & Goldstein, 1998):

```
next = argmax over candidates c of
       λ · sim(c, query) − (1 − λ) · max over already picked s of sim(c, s)
```

with λ = 0.75. Without it, a list can be several versions of the same dish.
With λ = 1 it reduces to plain similarity order, which a test checks.

On the bundled data the nearest neighbours are what you would expect: Thai
green curry ↔ pad thai, soufflé ↔ croissants (butter, eggs, sugar, French).

### "For you"

A taste profile is the weighted sum of the vectors of:

- saved recipes, weight 1.0 each
- recently viewed recipes, weight 0.5 × 0.5^(i / 3) for the i-th most
  recent, so interest fades over about three views

Every recipe the user hasn't saved is scored by cosine to the profile, then
re-ranked with MMR (λ = 0.7). For each pick, the saved or viewed recipe that
contributed most is kept as the "because", which the UI shows as
"Like Thai Green Curry". That explanation is exact, not a guess: it is the
argmax of weight × similarity.

**Cold start.** With no history there is nothing to compare against, so the
list falls back to a Bayesian average rating:

```
score = (C · m + v · r) / (C + v)
```

where r is the recipe's rating, v its vote count, m the mean rating and C
the median vote count. A 5.0 from 3 votes doesn't beat a 4.8 from 2,000.

### Why not collaborative filtering

There is one user per device and no server, so there are no other users to
learn from. Content-based is the only option that works offline. If a backend
is added later, the vectors here would make a good item side for a hybrid
model.

## 4. Meal planner (`engine/planner/meal_plan_generator.dart`)

### Problem

Fill the empty breakfast/lunch/dinner slots of a 7-day plan so that

- each day's calories land near the user's goal
- each slot gets a dish that suits it (no beef Wellington for breakfast)
- the week has variety
- anything the user already placed stays where it is

### Approach

Greedy, one slot at a time, day by day. For each open slot the budget is

```
budget = (goal − kcal already planned that day) × share(slot) / share(open slots)
```

with shares 25 / 35 / 30 / 10 % for breakfast / lunch / dinner / snack. If
the user puts a heavy dinner in first, the generated lunch has less to work
with.

The candidate with the lowest cost wins:

```
cost = |kcal − budget| / budget                  calorie fit
     + slotFit(recipe, slot)                     0 … 0.9
     + 0.35 × (times already used this week)     variety
     + 0.3 × U(0, 1)                             seeded jitter
```

and a recipe already used that day is skipped.

`slotFit` is 0 for a good fit. A non-breakfast dish at breakfast costs 0.9,
a breakfast dish at dinner 0.8, and desserts at lunch or dinner 0.5 to 0.6.
The 0.9 was tuned so that with only two breakfast-type recipes in the data,
the planner alternates them and doesn't put risotto at breakfast to avoid a
repeat.

The jitter is seeded. The same seed gives the same week (tested), and each
"Fill" press uses a new seed, so the user gets a different but still sensible
week. In a quick simulation over 10 seeds, raising the jitter from 0.15 to
0.3 took the share of slots that change between presses from about 40% to
about 65%, with no real change in calorie fit.

### Why greedy

21 slots × 10 recipes is small enough to brute-force one day at a time, but
the terms that matter (calorie fit within a day, variety across days) are
mostly separable, and greedy with a remaining-budget rule gets close. A
proper formulation would be an integer program (minimise total deviation
subject to one recipe per slot, no repeats per day, at most k per week).
That is the natural next step if the catalogue grows.

### Known weakness

The planner gives one serving per person per meal. With 10 fairly hearty
recipes and no snacks in the default slots, a 2,000 kcal goal usually ends
up a few hundred kcal short per day. The day bar in the UI shows this
honestly instead of hiding it.

## 5. Shopping list (`engine/shopping/shopping_list_builder.dart`)

For each planned meal, every ingredient is scaled by
`household size / recipe servings` and merged with others that are the
same thing in the same kind of unit:

- **name**: tokenised, notes in brackets removed, and descriptors such as
  *unsalted*, *dry*, *fine* or *cold* dropped, plus the unit word itself
  (*Garlic cloves* in cloves → *garlic*). If nothing is left, the unit is
  the item (*Large eggs*, 6 *eggs* → *egg*).
- **dimension**: mass (g, kg → g), volume (ml, l, tsp, tbsp, cup → ml), or a
  count unit (cloves, sprigs, medium, ...). Counts with different units stay
  separate: 1 large and 1½ medium shallots are two lines, because adding them
  would be a guess.
- grams and millilitres are never mixed, since that needs a density table.

Volumes that came only from spoons are shown in spoons (`¼ tsp`, `3 tbsp`)
until they reach about 90 ml. Items are grouped by aisle using word lists
matched on whole words, so *eggplant* isn't filed with *eggs*. Pantry is
checked before dairy, so *coconut cream* and *cream of tartar* don't end up
next to the milk. A test checks that every ingredient in the dataset gets a
real aisle.

## 6. Quantities (`core/utils/quantity.dart`)

- grams/ml: one decimal under 10, whole numbers under 100, nearest 5 above,
  then kg/l from 1,000
- spoons: nearest of ¼, ⅓, ½, ⅔, ¾
- counts: halves only (2⅔ eggs shows as 2½ eggs), singular unit at 1 or
  below (`½ lemon`, `1 leaf`)
- "to taste" lines never scale

Scaling always starts from the recipe's original amounts. The previous
version multiplied the already-scaled amounts on every tap, so going
4 → 5 → 4 servings didn't return to the original numbers.

## Ideas for next steps

- A larger dataset (a few hundred recipes) and an offline evaluation of the
  recommender, e.g. hold out one saved recipe per user and measure hit rate
  at k against a popularity baseline
- An integer-programming planner with macro targets, not only calories
- Allergen and dislike filters that also apply to the planner
- Ingredient densities for g ↔ ml conversion in the shopping list
- Background timer notifications
