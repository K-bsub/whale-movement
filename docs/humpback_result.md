# Humpback Whale Results

**Humpback whales swim straighter and farther each day in the migration area.** The analysis includes 11 humpback whales of east Australia that have at least 5 days in both areas. Each whale is compared with itself.

![Move persistence of 11 humpback whales in the two areas](../figures/humpback_comparison.png)

## Results

| Measure | Feeding area | Migration area | Difference (95% confidence interval) |
|---|---|---|---|
| Move persistence (0 to 1) | 0.78 | 0.92 | 0.14 (0.02 to 0.26) |
| Straightness (0 to 1) | 0.73 | 0.89 | 0.16 (0.07 to 0.26) |
| Distance for each day (km) | 44 | 87 | 44 (24 to 63) |

- 9 of the 11 whales had a higher move persistence in the migration area. The change is large in 4 whales and small in the others.
- When one whale is removed, the difference is 0.11 to 0.16.
- The differences were calculated before the numbers were rounded.

**Sensitivity check with the migration area from 45 to 60°S:** the difference in move persistence is 0.19 (0.08 to 0.29), and all 11 whales have a higher value. The distance is 73 km more each day (50 to 96). The change is larger because the feeding places in the north are not included.

**Repeated analysis:** the analysis was repeated in eight ways, with other areas, other months, fewer locations and other versions of the model. The trend was the same in all eight. The test with the limits 5 degrees south has only 4 whales. In this test, the mean increased, but the 95% confidence interval shows that a decrease is also possible.

## Model Fit

The first run used the random walk, which was the version for the blue whales. It does not fit the humpback whales well in two checks. For this reason, the one-step version was [tested](method_choice.md), and it is now used for all species.

| Check of the humpback tracks | Correlated random walk | Random walk | One step |
|---|---|---|---|
| Usable track parts (of 42) | 98% | 100% | 95% |
| Lowest AICc (40 parts) | 0 | 9 | 31 |
| Residuals are good (parts with 20 to 200 locations) | 76% | 24% | 75% |

The difference with each version:

| Version | Blue whales | Humpback whales |
|---|---|---|
| **One step (main)** | **0.07 (0.02 to 0.12)** | **0.14 (0.02 to 0.26)** |
| Random walk | 0.16 (0.06 to 0.25) | 0.25 (0.14 to 0.35) |
| Correlated random walk | 0.07 (0.01 to 0.12) | 0.38 (0.24 to 0.52) |

The trend is reliable. The size is less reliable, because it depends on the version.

## Species Comparison

| Measure | Blue whales | Humpback whales | Humpback minus blue (95% confidence interval) |
|---|---|---|---|
| Move persistence | 0.07 | 0.14 | 0.07 (-0.05 to 0.20) |
| Straightness | 0.10 | 0.16 | 0.07 (-0.05 to 0.18) |
| Distance for each day (km) | 17 | 44 | 26 (3 to 50) |

A negative value in the last column indicates a larger change in blue whales, and a positive value indicates a larger change in humpback whales.

- **Move persistence and straightness:** the intervals have negative and positive values, so either species can have the larger change.
- **Distance:** all values in the interval are positive, so the change is larger for the humpback whales. The reason can be the place and not the species. These whales cross the Southern Ocean, and the blue whales stay near the coast of North America.

## Limits

- 11 humpback whales are a small sample size, and 8 of them were tagged off Eden in 2008.
- The migration area includes places where some whales feed.
- The tags provide locations only. Feeding was not measured.
- The two species were tracked in different oceans and years, with different tags.
- The humpback tags sent about 6 locations each day, and the blue whale tags sent 1.5. With 1.5 locations each day, the humpback difference is 0.11 (0.06 to 0.15).

## Methods

- [Humpback whale data and areas](humpback_whales.md)
- [Model choice](model_choice.md)
- [Method choice](method_choice.md)

The code is in [19_model_humpback.R](../R/19_model_humpback.R), [19b_check_humpback_residuals.R](../R/19b_check_humpback_residuals.R) and [20_compare_humpback_areas.R](../R/20_compare_humpback_areas.R).

Data: Andrews-Goff et al. (2023), [doi:10.5441/001/1.294](https://doi.org/10.5441/001/1.294) (CC0)
