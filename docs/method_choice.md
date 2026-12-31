# How is the difference between feeding and migration measured?

The movement model makes differences smaller. In a simulation, the correct values of move persistence were 0.9 and 0.3, but the model gave 0.80 and 0.67. So a test shows which method measures a difference best.

## The methods

- **Two steps:** calculate one mean value for each whale and area. Then compare each whale with itself.
- **Area in the model:** one model estimates the difference from all whales together. The R package is mpmm (Jonsen et al. 2019).
- **Two time steps:** both methods are tested with one location every 12 hours and every 24 hours.

Two simple measures are a second check. They do not use move persistence.

- **Straightness:** the direct distance over 3 days divided by the length of the path. A straight path has the value 1.
- **Distance for each day:** in km.

## The test

The test uses 180 simulated sets of 27 whales. The times, gaps, location classes and areas come from the 27 real whales with both areas. The movement is simulated, so the correct answer is known.

- 100 sets have no difference between the areas.
- 40 sets have a small difference.
- 40 sets have a medium difference.

## The rule for the choice

This rule was written before the test and before the real whales were compared.

1. The method gives a result in at least 90% of the sets.
2. With no difference, the method finds a false difference in at most 10% of the sets. The expected number is 5%.
3. From these methods, the one is chosen that finds the small and medium differences most often.
4. If two methods are within 5 percentage points, the one is chosen with the measured difference nearest to the correct difference.

## Results

These results are for the random walk, which was the first version of the model.

| Method | Time step | Gave a result | Found a false difference | Found the true difference |
|---|---|---|---|---|
| **Two steps** | **12 hours** | **100%** | **3%** | **64%** |
| Two steps | 24 hours | 100% | 2% | 55% |
| Area in the model | 12 hours | 77% | 18% | 49% |
| Area in the model | 24 hours | 99% | 12% | 39% |
| Straightness (check) | 12 hours | 100% | 4% | 61% |
| Distance for each day (check) | 12 hours | 100% | 5% | 57% |

"Found the true difference" is for the 80 sets with a small or medium difference. A set without a result counts as not found.

## The choice

The chosen method is **two steps with 12 hours**.

- The area model found a false difference too often. It expects that each value is independent of the value before it. But a whale continues the same movement for days, so the model is too certain.
- The 24-hour step did not find more differences.

## Test of the one-step version

The random walk fits the [humpback whales](humpback_result.md) badly in one check. For this reason, the one-step version of the model is tested with the same 180 simulated sets.

**The pass rule.** It was written on December 30, 2026, before the test ran.

1. The one-step version gives a result in at least 90% of the sets.
2. With no difference, it finds a false difference in at most 10% of the sets.

- **Pass (both rules):** the one-step version is used for all species.
- **Fail:** the random walk stays the main version, and the one-step result is shown beside it.

The test also reports how often the one-step version finds the true difference. This number is not in the pass rule.

**The result: pass.**

| Version | Gave a result | Found a false difference | Found the true difference |
|---|---|---|---|
| Random walk | 100% | 3% | 64% |
| **One step** | **100%** | **2%** | **49%** |

- The one-step version is now used for all species.
- **It is less sensitive.** It finds a true difference less often than the random walk. If it finds no difference, a real difference can still exist.
- 89% of the simulated track parts were usable.

The code is in [08b_test_one_step.R](../R/08b_test_one_step.R).

## Correction

The test was repeated on December 29, 2026, after a correction of the [cleaning rules](cleaning_rules.md). The choice is the same.

## Limits

- With the one-step version, the method finds a small difference (about 0.09) in 22% of the sets and a medium difference (about 0.21) in 75%. If no difference is found, a small difference can still exist.
- The measured difference is about 10% of the true difference in the simulation with the one-step version, and about 45% with the random walk.
- The simulated whales are simpler than real whales.

## Sources

- Jonsen et al. (2019), [doi:10.1002/ecy.2566](https://doi.org/10.1002/ecy.2566)
