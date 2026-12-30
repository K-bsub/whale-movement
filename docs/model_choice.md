# Which model is used?

The model estimates one location every 12 hours and a value of **move persistence** from 0 to 1. A whale that swims straight has a value near 1. A whale that turns often has a lower value.

Three versions were compared on all suitable blue whale tracks. The version was chosen before feeding was compared with migration.

## The versions

- **Correlated random walk, two steps:** expects that a whale continues at a similar speed and direction. Irvine et al. (2025) used this type for the locations.
- **Random walk, two steps:** has no such expectation.
- **Move persistence, one step:** estimates the locations and move persistence together.

## Results

| Check | Correlated random walk | Random walk | One step |
|---|---|---|---|
| Usable track parts (146 parts with 20 or more locations) | 88% | 97% | 71% |
| Lowest AICc (113 parts with a value for all versions) | 5 | 80 | 28 |
| Residuals are good (sample of 60 parts, usable parts only) | 85% | 83% | 90% |
| Simulated tracks: usable (of 90) | 86 | 89 | 72 |
| Simulated tracks: travel has a higher value than turns | 77% | 79% | 76% |

- **AICc** measures how well a model fits. A lower value is better.
- **Residuals** are the differences between the real locations and the locations that the model expects. They are good when they do not follow a pattern.
- **Simulated tracks** have a known answer. In the last row, 50% is chance and 100% is always correct.

## The choice

The chosen version is the **random walk with two steps**. It gives usable results for the most tracks and usually has the best fit. The three versions are similar in the other checks.

Only track parts with 20 or more locations are used. This number was chosen for this project. It gives 141 usable track parts from 87 whales. Of these, 28 whales have at least 5 days in each area.

## Limits

- **The values depend on the version.** The middle value is 0.53 with the random walk and 0.82 with the correlated random walk. Only values from the same version are compared.
- **The model makes differences smaller.** In the simulated tracks, the correct values were 0.9 for travel and 0.3 for turns. The model gave 0.78 and 0.67. A real difference between feeding and migration will look smaller than it is.
- **Two steps do not include the location error in move persistence.** The errors of the values are too small.
- **Residuals were checked only for parts with 20 to 100 locations.** The check is slow for longer parts.

## Repeats of the comparison

The comparison of feeding and migration is repeated with:

- a minimum of 10 and 30 locations
- the other two versions of the model

If the answer changes, the result is reported as not reliable.

## Sources

- Irvine et al. (2025), [doi:10.1186/s40462-025-00542-9](https://doi.org/10.1186/s40462-025-00542-9)
- Jonsen et al. (2023), aniMotum, [doi:10.1111/2041-210X.14060](https://doi.org/10.1111/2041-210X.14060)
