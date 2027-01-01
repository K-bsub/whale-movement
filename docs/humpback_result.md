# Humpback Whale Results

**Humpback whales swim straighter and farther each day in the migration area.** The analysis includes 11 humpback whales of east Australia that have at least 5 days in both areas. Each whale is compared with itself.

![Move persistence of 11 humpback whales in the two areas](../figures/humpback_comparison.png)

## Results

| Measure | Feeding area | Migration area | Difference (95% confidence interval) |
|---|---|---|---|
| Move persistence (0 to 1) | 0.86 | 0.96 | 0.11 (0.06 to 0.15) |
| Straightness (0 to 1) | 0.79 | 0.91 | 0.13 (0.05 to 0.20) |
| Distance for each day (km) | 41 | 86 | 45 (25 to 65) |

- All 11 whales had a higher move persistence in the migration area. In one of them, the increase was only 0.001.
- When one whale is removed, the difference is 0.09 to 0.12.
- **Locations:** the best location in each period of 16 hours was used. The tags sent about 13 locations each day in the feeding area and 7 in the migration area. In a [simulation](hmm_test.md), this difference caused false results when all locations were used.
- The differences were calculated before the numbers were rounded.

**Sensitivity check with the migration area from 45 to 60°S:** the difference in move persistence is 0.12 (0.08 to 0.16), and all 11 whales have a higher value. The distance is 75 km more each day (51 to 99). The change is larger because the feeding places in the north are not included.

**Repeated analysis:** the analysis was repeated in eight ways, with other areas, other months, all locations and other versions of the model. The trend was the same in all eight. The test with the limits 5 degrees south has only 4 whales. In this test, the mean increased, but the 95% confidence interval shows that a decrease is also possible.

## Model Fit

The first run used the random walk, which was the version for the blue whales. It does not fit the humpback whales well in two checks. For this reason, the one-step version was [tested](method_choice.md), and it is now used for all species.

The checks in this table use all locations.

| Check of the humpback tracks | Correlated random walk | Random walk | One step |
|---|---|---|---|
| Usable track parts (of 42) | 98% | 100% | 95% |
| Lowest AICc (40 parts) | 0 | 9 | 31 |
| Residuals are good (parts with 20 to 200 locations) | 76% | 24% | 75% |

The difference with each version:

| Version | Blue whales | Humpback whales |
|---|---|---|
| **One step (main)** | **0.07 (0.02 to 0.12)** | **0.11 (0.06 to 0.15)** |
| Random walk | 0.16 (0.06 to 0.25) | 0.17 (0.09 to 0.25) |
| Correlated random walk | 0.07 (0.01 to 0.12) | 0.18 (0.10 to 0.26) |

The trend is reliable. The size is less reliable, because it depends on the version.

## Species Comparison

| Measure | Blue whales | Humpback whales | Humpback minus blue (95% confidence interval) |
|---|---|---|---|
| Move persistence | 0.07 | 0.11 | 0.03 (-0.03 to 0.10) |
| Straightness | 0.10 | 0.13 | 0.03 (-0.08 to 0.13) |
| Distance for each day (km) | 17 | 45 | 28 (4 to 51) |

A negative value in the last column indicates a larger change in blue whales, and a positive value indicates a larger change in humpback whales.

- **Move persistence and straightness:** the intervals have negative and positive values, so either species can have the larger change.
- **Distance:** all values in the interval are positive, so the change is larger for the humpback whales. The reason can be the place and not the species. These whales cross the Southern Ocean, and the blue whales stay near the coast of North America.

**Selection of locations:** the main result uses all locations for the blue whales and one location in each period of 16 hours for the humpback whales. With one location in each period of 16 hours for both species, the sample is 19 blue whales and 11 humpback whales ([check](fin_and_blue_location_check.md)).

- **Move persistence:** the difference is 0.08 (0.03 to 0.13), so the change is larger for the humpback whales. This comparison depends on the selection of locations.
- **Distance:** the difference is 23 km (-2 to 48). It is less certain than in the main result.
- **Straightness:** the difference is 0.02 (-0.09 to 0.13). Either species can have the larger change.

## Limits

- 11 humpback whales are a small sample size, and 8 of them were tagged off Eden in 2008.
- The migration area includes places where some whales feed.
- The tags provide locations only. Feeding was not measured.
- The two species were tracked in different oceans and years, with different tags.
- The humpback tags sent about 6 locations each day, and the blue whale tags sent 1.5. The main result uses about 1.5 locations each day for both species. With all humpback locations, the difference is 0.14 (0.02 to 0.26).

## Second Check

A [hidden Markov model](hmm_test.md) gives each day a type of movement. The mean chance of travel was 0.18 in the feeding area and 0.76 in the migration area. The difference is 0.57 (0.36 to 0.79). This agrees with the main result.

## Changes

**December 31, 2026:** the main result changed from all locations to one location in each period of 16 hours. Before this change, the move persistence was 0.78 and 0.92. The trend is the same.

## Methods

- [Humpback whale data and areas](humpback_whales.md)
- [Model choice](model_choice.md)
- [Method choice](method_choice.md)

The code is in [19_model_humpback.R](../R/19_model_humpback.R), [19b_check_humpback_residuals.R](../R/19b_check_humpback_residuals.R) and [20_compare_humpback_areas.R](../R/20_compare_humpback_areas.R).

Data: Andrews-Goff et al. (2023), [doi:10.5441/001/1.294](https://doi.org/10.5441/001/1.294) (CC0)
