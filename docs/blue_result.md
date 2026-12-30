# Do blue whales move differently in the feeding and migration areas?

**Yes. The whales swim straighter and farther each day in the migration area.** The analysis includes 25 blue whales that have at least 5 days in both areas. Each whale is compared with itself.

![Move persistence of 25 blue whales in the two areas](../figures/blue_comparison.png)

## Results

| Measure | Feeding area | Migration area | Difference (95% interval) |
|---|---|---|---|
| Move persistence (0 to 1) | 0.43 | 0.58 | 0.16 (0.06 to 0.25) |
| Straightness (0 to 1) | 0.59 | 0.72 | 0.14 (0.06 to 0.21) |
| Distance for each day (km) | 49 | 68 | 19 (7 to 31) |

- 18 of the 25 whales had a higher move persistence in the migration area.
- The 95% interval shows the range where the true mean difference probably is.
- The differences were calculated before the numbers were rounded.

## Is the result reliable?

The analysis was repeated in eight ways: with a minimum of 10 and 30 locations, with two other versions of the model, and with moved limits for the areas and the months.

- The direction was the same in all eight.
- Six of the eight intervals do not include zero.
- The two exceptions are the limits 5 degrees north (12 whales) and the months 1 month later (16 whales). In these tests, the difference is not clear.

## Limits

- **The difference is probably larger than 0.16.** In the simulation, the method measured about half of the true difference or less.
- **The size depends on the version of the model.** It was 0.07 to 0.16 with the three versions.
- **Whales are different.** In 7 whales, move persistence was the same or lower in the migration area. They possibly stopped to feed or rest there.
- **The tags give locations only.** Feeding was not measured.
- **The whales are from 1994 to 2008.** Most of them were tagged off California.

## Correction

The result was corrected on December 29, 2026. The first version had some wrong locations that the [cleaning rules](cleaning_rules.md) missed. It had 28 whales and a difference of 0.14 (0.05 to 0.22).

## Published studies

The result agrees with [five published studies](published_studies.md). Three of them used many of the same tracks, so they are not independent.

## Methods

- [Area rule](area_rule.md): where and when the two areas are
- [Model choice](model_choice.md): how move persistence is estimated
- [Method choice](method_choice.md): how the difference is measured

Data: Mate et al. (2019), [doi:10.5441/001/1.5ph88fk2](https://doi.org/10.5441/001/1.5ph88fk2)
