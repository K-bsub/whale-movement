# Do blue whales move differently in the feeding and migration areas?

**Yes. The whales swim straighter and farther each day in the migration area.** The analysis includes 24 blue whales that have at least 5 days in both areas. Each whale is compared with itself.

![Move persistence of 24 blue whales in the two areas](../figures/blue_comparison.png)

## Results

| Measure | Feeding area | Migration area | Difference (95% interval) |
|---|---|---|---|
| Move persistence (0 to 1) | 0.80 | 0.87 | 0.07 (0.02 to 0.12) |
| Straightness (0 to 1) | 0.65 | 0.75 | 0.10 (0.03 to 0.17) |
| Distance for each day (km) | 48 | 65 | 17 (3 to 32) |

- 18 of the 24 whales had a higher move persistence in the migration area.
- The 95% interval shows the range where the true mean difference probably is.
- The differences were calculated before the numbers were rounded.

## Is the result reliable?

The analysis was repeated in eight ways: with a minimum of 10 and 30 locations, with two other versions of the model, and with moved limits for the areas and the months.

- **Move persistence and straightness:** the direction was the same in all eight, and no interval includes zero.
- **Distance:** the direction was the same in all eight. In three of them, the difference is not clear: the limits 5 degrees north, the limits 5 degrees south, and the months 1 month later. These tests have only 10 to 13 whales.

## Limits

- **The difference is probably larger than 0.07.** In the [simulation](method_choice.md), this version of the model measured about 10% of the true difference.
- **The size depends on the version of the model.** It was 0.07 to 0.16 with the three versions.
- **Whales are different.** In 6 whales, move persistence was the same or lower in the migration area. They possibly stopped to feed or rest there.
- **The tags give locations only.** Feeding was not measured.
- **The whales are from 1994 to 2008.** Most of them were tagged off California.

## Changes

- **December 30, 2026:** the version of the model changed from the random walk to the one-step version for all species ([reason](model_choice.md)). Before this change, the result had 25 whales, and the move persistence was 0.43 and 0.58.
- **December 29, 2026:** the result was corrected. The first version had some wrong locations that the [cleaning rules](cleaning_rules.md) missed.

## Published studies

The result agrees with [five published studies](published_studies.md). Three of them used many of the same tracks, so they are not independent.

## Methods

- [Area rule](area_rule.md): where and when the two areas are
- [Model choice](model_choice.md): how move persistence is estimated
- [Method choice](method_choice.md): how the difference is measured

Data: Mate et al. (2019), [doi:10.5441/001/1.5ph88fk2](https://doi.org/10.5441/001/1.5ph88fk2)
