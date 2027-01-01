# Pygmy Blue Whales: Check of the Number of Locations

**Date:** December 31, 2026. The [main result](pygmy_result.md) uses fewer locations because of this check.

**The number of locations each day changes the move persistence of the pygmy blue whales.** With fewer locations, the result is more accurate, but the value of each single whale is still uncertain.

## Question

The tags sent more locations each day in the feeding area than in the migration area. For example, whale 123229 had about 21 and 10 locations each day. Can this cause an incorrect result?

## Method

- Whales were simulated with the times, gaps and areas of the 5 real whales. The correct answer is known for each simulated whale.
- 60 sets had no added difference between the areas. 40 sets had a medium difference.
- The current model used all locations, and then only the best location in each period of 16 hours.

## Result for the Simulated Whales

| Test | All locations | Fewer locations |
|---|---:|---:|
| All whales, medium difference: correct trend | 56% | 72% |
| Whale 123229, medium difference: correct trend | 48% | 95% |
| Whale 123229, no added difference: higher in the migration area (correct value: about 42%) | 14% | 60% |

- With all locations, the model often gives whale 123229 a value that is too low in the migration area.
- With fewer locations, the trend is still incorrect for 28% of the simulated whales with a medium difference.
- Only move persistence was tested. Straightness and distance were not tested.

## Result for the Real Whales

The first number is the feeding area and the second number is the migration area.

| Whale | Move persistence, all locations | Move persistence, fewer locations | Straightness, fewer locations | Distance (km each day), fewer locations |
|---|---|---|---|---|
| 123229 | 0.44 and 0.76 | 0.77 and 0.96 | 0.54 and 0.92 | 48 and 102 |
| 98108 | 0.82 and 0.90 | No result | No result | No result |
| 88739 | 0.90 and 0.90 | 0.87 and 0.97 | 0.64 and 0.92 | 39 and 56 |
| 98134 | 0.81 and 0.70 | 0.91 and 0.94 | 0.61 and 0.95 | 66 and 45 |
| 53734 | 0.47 and 0.36 | 0.90 and 0.87 | 0.49 and 0.68 | 32 and 32 |

| Higher in the migration area | All locations | Fewer locations |
|---|---:|---:|
| Move persistence | 2 of 5 | 3 of 4 |
| Straightness | 5 of 5 | 4 of 4 |
| Distance | 4 of 5 | 2 of 4 |

Whale 98108 has only 28 locations in this version, and the model did not give a usable result.

## Code

[34_test_pygmy_locations.R](../R/34_test_pygmy_locations.R)
