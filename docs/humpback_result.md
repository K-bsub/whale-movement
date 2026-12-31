# Do humpback whales move differently in the feeding and migration areas?

**Yes. The whales swim straighter and farther each day in the migration area.** The analysis includes 11 humpback whales of east Australia that have at least 5 days in both areas. Each whale is compared with itself.

**Status:** this result is not final. One check of the model is bad, so the size of the change in move persistence is uncertain.

![Move persistence of 11 humpback whales in the two areas](../figures/humpback_comparison.png)

## Results

| Measure | Feeding area | Migration area | Difference (95% interval) |
|---|---|---|---|
| Move persistence (0 to 1) | 0.56 | 0.81 | 0.25 (0.14 to 0.35) |
| Straightness (0 to 1) | 0.76 | 0.90 | 0.14 (0.05 to 0.23) |
| Distance for each day (km) | 42 | 87 | 45 (26 to 64) |

- All 11 whales had a higher move persistence in the migration area. In one of them, the difference is almost zero.
- The result does not depend on one whale. When one whale is removed, the difference is 0.21 to 0.27.

**Check with the migration area from 45 to 60°S:** the difference in move persistence is 0.29 (0.19 to 0.40). The distance is 75 km more each day (52 to 97). The change is larger because the feeding places in the north are not included.

The analysis was repeated in eight ways. The direction was the same in all eight, and no interval for move persistence includes zero.

## Does the model fit?

The version of the model is the same as for the blue whales: the random walk with two steps.

| Check of the humpback tracks | Correlated random walk | Random walk | One step |
|---|---|---|---|
| Usable track parts (of 42) | 98% | 100% | 95% |
| Lowest AICc (40 parts) | 0 | 9 | 31 |
| Residuals are good (parts with 20 to 200 locations) | 76% | 24% | 75% |

- **Good:** all track parts give a usable result. The estimated track is usually 2 km from the good locations (class 2 or 3).
- **Bad:** the residuals follow a pattern in most parts. For the blue whales, 80% of the parts were good. Example: when a whale swims in one direction for many days, the random walk does not expect this.
- **The number of locations is not the reason.** The humpback tags sent about 6 locations each day, and the blue whale tags sent 1.5. With 1.5 locations each day, the residuals of the humpback whales were good in only 11% of the parts.

The difference with each version:

| Version | Blue whales | Humpback whales |
|---|---|---|
| Random walk (main) | 0.16 (0.06 to 0.25) | 0.25 (0.14 to 0.35) |
| Correlated random walk | 0.07 (0.01 to 0.12) | 0.38 (0.24 to 0.52) |
| One step | 0.07 (0.02 to 0.12) | 0.14 (0.02 to 0.26) |

The direction is reliable. The size is not, because it depends on the version.

## Which species changes more?

| Measure | Blue whales | Humpback whales | Humpback minus blue (95% interval) |
|---|---|---|---|
| Move persistence | 0.16 | 0.25 | 0.09 (-0.04 to 0.23) |
| Straightness | 0.14 | 0.14 | 0.00 (-0.11 to 0.12) |
| Distance for each day (km) | 19 | 45 | 26 (4 to 48) |

- **Path:** there is no clear difference between the species.
- **Distance:** the humpback whales change more. The reason can be the place and not the species. These whales cross the Southern Ocean, and the blue whales stay near the coast of North America.

## Limits

- 11 whales is a small number, and 8 of them were tagged off Eden in 2008.
- The migration area includes places where some whales feed.
- The tags give locations only. Feeding was not measured.
- The two species were tracked in different oceans and years, with different tags.

## Methods

- [Humpback whale data and areas](humpback_whales.md)
- [Model choice](model_choice.md)
- [Method choice](method_choice.md)

The code is in [19_model_humpback.R](../R/19_model_humpback.R), [19b_check_humpback_residuals.R](../R/19b_check_humpback_residuals.R) and [20_compare_humpback_areas.R](../R/20_compare_humpback_areas.R).

Data: Andrews-Goff et al. (2023), [doi:10.5441/001/1.294](https://doi.org/10.5441/001/1.294) (CC0)
