# Uneven Numbers of Locations

**Date:** January 1, 2027. The rule was fixed before the test.

**Do uneven numbers of locations between two areas cause false differences in movement?** Yes, for move persistence and straightness. A ratio of 1.5 already causes too many false differences. Daily distance is safe.

**Example:** a tag sends 14 locations each day in the feeding area and 7 in the migration area. The whale moves in the same way in both areas. The model can still show a difference.

## What Is Already Known

- [Postlethwaite and Dennis (2013)](https://doi.org/10.1371/journal.pone.0057640) removed locations from tracks of possums. The measured share of slow movement changed. This paper was found through PubMed.
- [Michelot and Storey (2025)](https://arxiv.org/abs/2510.03958) showed that the results of hidden Markov models depend on the time between locations. Only the summary was read.
- [Bailey et al. (2009)](https://doi.org/10.3354/esr00239) found that blue whale tracks with fewer locations have more days with an uncertain type of movement.
- No test of move persistence with uneven numbers in two areas of the same track was found.

## Rule

- **Simulated whales:** each set has 27 whales with the days and the areas of the real blue whales. The migration area has 3 or 7 locations each day. The feeding area has 1, 1.5, 2 or 3 times as many.
- **Number of sets:** 200 sets without a difference and 50 sets with a medium difference, for each of the 8 combinations.
- **False difference:** a set without a true difference has a p-value below 0.05.
- **Safe ratio:** at most 10% of the sets have a false difference, for 3 and for 7 locations each day.
- **Corrections:** the best location in each 16 hours, and the best location in each 24 hours. A correction passes if all ratios are safe, and if it finds at least 80% as many true differences as the model with ratio 1 and no correction.

## Simulated Whales

The table shows the percentage of sets with a false difference, for 3 and for 7 locations each day in the migration area.

| Measure | Ratio 1 | Ratio 1.5 | Ratio 2 | Ratio 3 |
|---|---:|---:|---:|---:|
| Move persistence, all locations | 4 and 10 | 39 and 85 | 79 and 99 | 100 and 100 |
| Move persistence, best location in 16 hours | 5 and 8 | 5 and 6 | 11 and 8 | 16 and 7 |
| Move persistence, best location in 24 hours | 8 and 5 | 4 and 4 | 5 and 4 | 6 and 6 |
| Straightness | 9 and 8 | 67 and 75 | 99 and 100 | 100 and 100 |
| Daily distance | 6 and 5 | 6 and 9 | 3 and 5 | 5 and 8 |

- **Trend of the error:** the area with more locations gets a higher move persistence and a lower straightness.
- **A true difference can disappear.** With equal numbers, the model found a medium difference in about 90% of the sets. At ratio 2, it found the difference in 3% of the sets. At ratio 3, most results had the opposite trend.

**Corrections**

- **Best location in 16 hours:** it does not pass the rule, because two values are above 10%. Both values are from sets with only 3 locations each day. With 7 locations each day, it is safe at all ratios.
- **Best location in 24 hours:** it is safe at all ratios. It found 77% of the true differences in all sets together, and the minimum is 73%. In 3 of the 8 combinations, it was a little below the minimum.
- The rule did not say if the minimum is for all sets together or for each combination. The second correction passes only with the first meaning.

## Real Tracks

28 whales have many locations each day for 20 days or more. Each track was divided into two halves. Locations were removed at random from one half, and then from the other half. The movement did not change, so each change in the result is false.

| Ratio | Change in move persistence (95% confidence interval) | Whales |
|---|---|---:|
| 2 | -0.04 (-0.05 to -0.03) | 27 |
| 3 | -0.05 (-0.07 to -0.03) | 27 |

The half with fewer locations got a lower move persistence. This agrees with the simulated whales. One whale gave no usable result.

## Effect on the Results of This Project

- **Blue whales:** the middle ratio is 1.0, so the risk is low for the group. Single whales have ratios from 0.6 to 2.3.
- **Humpback whales:** the ratio is 1.9, with about 7 locations each day in the migration area. The [main result](humpback_result.md) already uses the best location in 16 hours. This test supports that choice.
- **Pygmy blue whales:** the ratio is 2.1. The [main result](pygmy_result.md) also uses fewer locations.

No published number changes because of this test.

## Limits

- Locations were removed at random. Real tags often stop for some hours each day.
- The result is for this model and a time step of 12 hours.
- The sets with a true difference are few, so these percentages are less certain.

## Code

[uneven_functions.R](../R/uneven_functions.R), [36_test_uneven_locations.R](../R/36_test_uneven_locations.R) and [36b_uneven_real_tracks.R](../R/36b_uneven_real_tracks.R)
