# Pygmy Blue Whale Results

**The result is mixed.** All 5 whales swam straighter in the migration area, and 4 of them swam farther each day. Move persistence was higher in 2 of the 5 whales, lower in 2 and almost equal in 1.

The sample size is too small to calculate a mean, so each whale is shown. These whales are not part of the main comparison.

![Five pygmy blue whales in the two areas](../figures/pygmy_whales.png)

## Results

The first number is the feeding area and the second number is the migration area. The whales have the numbers of their tags. On the website, they are Whale 20, 9, 3, 5 and 6, in the same order as in the table.

| Whale | Days | Move persistence | Straightness | Distance (km each day) |
|---|---|---|---|---|
| 123229 | 53 and 44 | 0.44 and 0.76 | 0.51 and 0.84 | 51 and 115 |
| 98108 | 15 and 5 | 0.82 and 0.90 | 0.81 and 0.98 | 84 and 97 |
| 88739 | 12 and 51 | 0.90 and 0.90 | 0.58 and 0.86 | 42 and 60 |
| 98134 | 5 and 6 | 0.81 and 0.70 | 0.63 and 0.70 | 65 and 87 |
| 53734 | 15 and 13 | 0.47 and 0.36 | 0.38 and 0.56 | 52 and 41 |

- **Whale 123229** is the only whale from south Australia. It has the most days and the largest change.
- **Whale 53734** stayed near 30°S during its days in the migration area. It probably did not start its migration there.
- **Whale 98134** has only 5 and 6 days, so its values are uncertain.

## Main Comparison

| Whales with a higher value in the migration area | Blue whales, northeast Pacific | Humpback whales | Pygmy blue whales |
|---|---:|---:|---:|
| Move persistence | 18 of 24 | 11 of 11 | 2 of 5 |

- **Straightness and distance** agree with the trend of the main results.
- **Move persistence** agrees in only 2 of the 5 whales.

## Model Fit

The one-step version of the model is used, as for the other species.

| Check | Correlated random walk | Random walk | One step |
|---|---:|---:|---:|
| Usable track parts (of 32) | 28 | 27 | 32 |
| Residuals are good (track parts with 200 locations or less) | 8 of 13 | 9 of 15 | 12 of 16 |

The number of whales with a higher move persistence in the migration area depends on the version:

| Test | Whales |
|---|---:|
| One step (main) | 2 of 5 |
| One step, fewer locations each day | 3 of 4 |
| Random walk | 4 of 5 |
| Correlated random walk | 4 of 5 |

In whale 88739, the difference of the main version is less than 0.01, so it is not counted as higher.

The main version was chosen before this run, and it does not change after the result.

## Limits

- 5 pygmy blue whales are a small sample size.
- Three of the 5 whales have 6 days or less in the migration area, or probably did not start their migration.
- The tags provide locations only. Feeding was not measured.

## Methods

- [Data and area rule](pygmy_and_right_whales.md)
- [Model choice](model_choice.md)

The code is in [24_model_pygmy.R](../R/24_model_pygmy.R).

Data: Andrews-Goff et al. (2018), [doi:10.4225/15/5af3cbf350bf0](https://doi.org/10.4225/15/5af3cbf350bf0), and Andrews-Goff et al. (2020), [doi:10.26179/5e671120e52b4](https://doi.org/10.26179/5e671120e52b4) (CC BY 4.0)
