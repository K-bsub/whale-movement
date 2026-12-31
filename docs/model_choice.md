# Which model is used?

The model estimates one location every 12 hours and a value of **move persistence** from 0 to 1. A whale that swims straight has a value near 1. A whale that turns often has a lower value.

Three versions were compared on all suitable blue whale tracks. The first version was chosen before feeding was compared with migration. It was changed on December 30, 2026, as explained below.

## The versions

- **Correlated random walk, two steps:** expects that a whale continues at a similar speed and direction. Irvine et al. (2025) used this type for the locations.
- **Random walk, two steps:** has no such expectation.
- **Move persistence, one step:** estimates the locations and move persistence together.

## Results

| Check | Correlated random walk | Random walk | One step |
|---|---|---|---|
| Usable track parts (137 parts with 20 or more locations) | 90% | 94% | 84% |
| Lowest AICc (116 parts with a value for all versions) | 5 | 83 | 28 |
| Residuals are good (sample of 60 parts, usable parts only) | 76% | 80% | 90% |
| Simulated tracks: usable (of 90) | 83 | 90 | 79 |
| Simulated tracks: travel has a higher value than turns | 79% | 82% | 76% |

- **AICc** measures how well a model fits. A lower value is better.
- **Residuals** are the differences between the real locations and the locations that the model expects. They are good when they do not follow a pattern.
- **Simulated tracks** have a known answer. In the last row, 50% is chance and 100% is always correct.

## The choice

The version is the **move persistence model with one step**, for all species.

- **First choice:** the random walk with two steps. It gave usable results for the most blue whale tracks and usually had the best fit.
- **Problem:** the random walk fits the [humpback whales](humpback_result.md) badly. The residuals are good in 24% of the track parts, and the one-step version has the lowest AICc in 31 of 40 parts.
- **Rule:** if a version fits one species badly, it changes for all species. Then a difference between species does not come from the model.
- **Test:** the one-step version passed a [test with simulated whales](method_choice.md). The pass rule was written before the test.

This change came after the results of both versions were known. The conclusion is the same with both.

Only track parts with 20 or more locations are used. This number was chosen for this project. For the blue whales, it gives 115 usable track parts from 81 whales. Of these, 24 whales have at least 5 days in each area.

## Limits

- **The values depend on the version.** The middle value for the blue whales is 0.91 with one step, 0.80 with the correlated random walk and 0.49 with the random walk. Only values from the same version are compared.
- **The model makes differences smaller.** In the [simulation](method_choice.md), the one-step version measured about 10% of the true difference. The random walk measured 45%.
- **Fewer blue whale tracks are usable:** 84% with one step and 94% with the random walk.
- **Residuals were checked only for parts with 20 to 100 locations.** The check is slow for longer parts.

## Correction

The checks were repeated on December 29, 2026, after a correction of the [cleaning rules](cleaning_rules.md). The first choice did not change.

## Repeats of the comparison

The comparison of feeding and migration is repeated with:

- a minimum of 10 and 30 locations
- the other two versions of the model

If the answer changes, the result is reported as not reliable.

## Sources

- Irvine et al. (2025), [doi:10.1186/s40462-025-00542-9](https://doi.org/10.1186/s40462-025-00542-9)
- Jonsen et al. (2023), aniMotum, [doi:10.1111/2041-210X.14060](https://doi.org/10.1111/2041-210X.14060)
