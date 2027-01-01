# Test of the Hidden Markov Model

A hidden Markov model gives each day of a track a type of movement, such as "travel" or "search". This test uses simulated whales to show if the model measures the difference between feeding and migration better than the current model. The result for the real whales is at the end.

**Status:** the rule on this page was written on December 31, 2026, before the test ran.

## Pass Rule

The hidden Markov model must pass all three parts in **each** of the three groups of simulated whales.

1. It gives a result in at least 90% of the sets.
2. With no difference, it finds a false difference in at most 10% of the sets.
3. It finds the true difference more often than the current model in the same sets. For the first group, this value is known: 49%. For the two new groups, the current model runs on the same sets.

- **Pass in all three groups:** the model can be used for the real whales.
- **Fail in one or more groups:** the current model stays.

"Finds a difference" means a p-value below 0.05. A true difference must also have the correct direction. A set without a result counts as not found.

## Simulated Whales

| Group | Times, gaps and location classes from | Movement |
|---|---|---|
| Current sets | 27 blue whales | Two types, with a fast change between them |
| Humpback gaps | 11 humpback whales | Two types, with a fast change between them |
| Slow change | 27 blue whales | Changes slowly, without separate types |

Each group has 180 sets: 100 with no difference, 40 with a small difference and 40 with a medium difference.

**Slow change:** the move persistence moves between 0.3 and 0.9. It needs about 10 days to follow a change of area.

## Method

These choices were fixed before the test.

1. The R package crawl estimates one location for each day. The location errors have known sizes for each class.
2. Five possible tracks are made for each whale, so that the location error is included.
3. The R package momentuHMM finds two types of movement from the daily distance and the turning angle. All whales of a set are in one model. The model does not know the areas.
4. "Travel" is the type with the longer daily distance.
5. The measure is the mean chance of travel for each whale and area. It is the mean of the five possible tracks.
6. Each whale is compared with itself with a paired t-test, as for the current model.

The current model is the one-step version with a 12-hour step ([method choice](method_choice.md)).

**Trial:** a few extra sets with other numbers are used to find errors in the code. They are not in the test.

## Result

The rule above did not change after the test. **The hidden Markov model passed in all three groups.** Both models gave a result in all sets.

| Group | Model | False difference found | True difference found |
|---|---|---|---|
| Current sets | Hidden Markov | 5% | 69% |
| Current sets | Current | 2% | 49% |
| Slow change | Hidden Markov | 6% | 61% |
| Slow change | Current | 4% | 51% |
| Humpback gaps | Hidden Markov | 4% | 34% |
| Humpback gaps | Current, all locations | 78% | 0% |
| Humpback gaps | Current, fewer locations (added after the test) | 6% | 56% |

- The hidden Markov model measured about 60 to 70% of the true difference. The current model measured about 10%, and about 25% with fewer humpback locations.
- **The pass with humpback gaps is weak.** The current model with all locations fails in this group. With the best location in each period of 16 hours, it finds a true difference more often than the hidden Markov model.
- **Possible reason:** the humpback tags sent about 13 locations each day in the feeding area and 7 in the migration area. With a similar number of locations each day, the false differences disappear.


## Plan for the Real Whales

This plan was written on December 31, 2026 (local time), before the model ran on real whales.

- **Whales:** the 27 blue whales and the 11 humpback whales with at least 5 days in both areas and the same track parts as in the test.
- **Method:** the same as in the test, with the same number of possible tracks. The area rules do not change.
- **Separate models:** each species has its own model, so "travel" has a different meaning for each species. Thus the values of the two species are not compared.
- **Main value:** the mean chance of travel in the migration area minus the value in the feeding area, with a 95% confidence interval.
- **Agreement:** the second check agrees with the current model if all values in the interval are positive.
- **No other versions are tried.** The result is reported in each case.

## Result for the Real Whales

**The second check agrees with the current model for both species.** The chance of travel is higher in the migration area.

| Species | Whales | Feeding area | Migration area | Difference (95% confidence interval) |
|---|---:|---:|---:|---|
| Blue whales | 26 | 0.28 | 0.43 | 0.15 (0.01 to 0.29) |
| Humpback whales | 11 | 0.18 | 0.76 | 0.57 (0.36 to 0.79) |

- The chance of travel was higher in the migration area for 16 of the 26 blue whales and 10 of the 11 humpback whales.
- The mean distance of a travel day is about 100 km for both species. For a search day, it is 38 km for blue whales and 30 km for humpback whales.
- One blue whale has no result, because one track part could not be used.

**Limits**

- The lowest value in the blue whale interval is near 0, so the true difference can be very small.
- These are the same whales as in the main result, so this is not independent evidence.
- In the simulation, this model measured about 60 to 70% of the true difference. The true differences are possibly larger.
- "Search" is a type of movement. It does not prove that a whale feeds.

## Code

[hmm_functions.R](../R/hmm_functions.R), [32_test_hmm.R](../R/32_test_hmm.R), [32b_test_thin_humpbacks.R](../R/32b_test_thin_humpbacks.R) and [33_hmm_real_whales.R](../R/33_hmm_real_whales.R)
