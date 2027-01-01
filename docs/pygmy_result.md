# Pygmy Blue Whale Results

**The result is mixed.** All 4 whales swam straighter in the migration area, and 3 of them had a higher move persistence. The distance each day was higher in only 2 of the 4 whales, lower in 1 and almost equal in 1.

The sample size is too small to calculate a mean, so each whale is shown. These whales are not part of the main comparison.

![Four pygmy blue whales in the two areas](../figures/pygmy_whales.png)

## Results

The first number is the feeding area and the second number is the migration area. The whales have the numbers of their tags. On the website, they are Whale 20, 3, 5 and 6, in the same order as in the table.

| Whale | Days | Move persistence | Straightness | Distance (km each day) |
|---|---|---|---|---|
| 123229 | 53 and 44 | 0.77 and 0.96 | 0.54 and 0.92 | 48 and 102 |
| 88739 | 12 and 51 | 0.87 and 0.97 | 0.64 and 0.92 | 39 and 56 |
| 98134 | 5 and 6 | 0.91 and 0.94 | 0.61 and 0.95 | 66 and 45 |
| 53734 | 15 and 13 | 0.90 and 0.87 | 0.49 and 0.68 | 32 and 32 |

- **Locations:** the best location in each period of 16 hours was used. The tags sent more locations each day in the feeding area than in the migration area. In a [simulation](pygmy_location_check.md), this difference changed the move persistence when all locations were used.
- **Whale 98108 (Whale 9 on the website) is not included.** It has 15 and 5 days in the two areas, but only 28 locations after this selection. The model did not give a usable result for it.
- **Whale 123229** is the only whale from south Australia. It has the most days and the largest change.
- **Whale 53734** stayed near 30°S during its days in the migration area. It probably did not start its migration there.
- **Whale 98134** has only 5 and 6 days, so its values are uncertain.

## Main Comparison

| Whales with a higher value in the migration area | Blue whales, northeast Pacific | Humpback whales | Pygmy blue whales |
|---|---:|---:|---:|
| Move persistence | 18 of 24 | 11 of 11 | 3 of 4 |

- **Straightness** agrees with the trend of the main results in all 4 whales.
- **Move persistence** agrees in 3 of the 4 whales.
- **Distance** agrees in only 2 of the 4 whales.

## Model Fit

The one-step version of the model is used, as for the other species.

| Check | Correlated random walk | Random walk | One step |
|---|---:|---:|---:|
| Usable track parts (of 25) | 24 | 25 | 23 |
| Residuals are good | 12 of 25 | 7 of 25 | 18 of 24 |

The number of whales with a higher move persistence in the migration area depends on the version:

| Test | Whales |
|---|---:|
| One step (main) | 3 of 4 |
| One step, all locations | 2 of 5 |
| Random walk | 4 of 5 |
| Correlated random walk | 4 of 5 |

A difference of less than 0.01 is not counted as higher. The two random walk versions also give a result for whale 98108.

## Changes

**December 31, 2026:** the main result changed from all locations to one location in each period of 16 hours. Before this change, the result had 5 whales. Move persistence was higher in the migration area for 2 of the 5, straightness for 5 and distance for 4.

## Limits

- 4 pygmy blue whales are a small sample size.
- Two of the 4 whales have 6 days or less in the migration area, or probably did not start their migration.
- The tags provide locations only. Feeding was not measured.

## Methods

- [Data and area rule](pygmy_and_right_whales.md)
- [Model choice](model_choice.md)

The code is in [24_model_pygmy.R](../R/24_model_pygmy.R).

Data: Andrews-Goff et al. (2018), [doi:10.4225/15/5af3cbf350bf0](https://doi.org/10.4225/15/5af3cbf350bf0), and Andrews-Goff et al. (2020), [doi:10.26179/5e671120e52b4](https://doi.org/10.26179/5e671120e52b4) (CC BY 4.0)
