# Sperm Whales: Day and Night

**Date:** January 1, 2027. The rule was fixed before the test.

**Do sperm whales travel at a different speed during the day and the night?** No difference was shown. This does not prove that the speeds are the same, because the sample size is small.

## What Is Already Known

- [Aoki et al. (2007)](https://doi.org/10.3354/meps07068) tagged 10 whales in two areas near Japan. They measured the speed in the deep part of the dives. Near the Ogasawara Islands, the whales swam faster during the day (2.0 m/s) than at night (1.5 m/s). Near the Kumano Coast, no difference was found.
- [Irvine et al. (2017)](https://doi.org/10.1002/ece3.3322) used the same tags from the Gulf of California. The number of dives of each type was similar during the day and the night. This paper was found through PubMed.
- [Amano et al. (2023)](https://doi.org/10.3389/fmars.2023.1150308) tagged 11 males near Japan. The dives were deeper at night.

## Rule

1. **Steps:** two GPS locations that are 1.5 to 2.5 hours apart make one step. Steps do not overlap.
2. **Speed:** the straight distance divided by the time.
3. **Day and night:** the sun is above the horizon at both ends of a day step. It is more than 6° below the horizon at both ends of a night step. Other steps are not used.
4. **Whales:** each whale has 5 or more dates with a day step and a night step. Only these dates are used.
5. **Main value:** the mean day speed minus the mean night speed of each whale, with a 95% confidence interval for all whales.
6. **Answer:** there is a difference if the interval does not include 0.

**First check:** 200 simulated sets used the real times and had no difference. The method found a false difference in 3.5% of the sets. The limit was 10%.

## Result

15 whales with 1,761 steps fit the rule.

| Whales | Number | Day, km/h | Night, km/h | Day minus night (95% confidence interval) |
|---|---:|---:|---:|---|
| **All whales (main value)** | **15** | **2.7** | **2.9** | **-0.20 (-0.46 to 0.05)** |
| Gulf of California | 8 | 2.9 | 3.3 | -0.40 (-0.82 to 0.02) |
| Gulf of Mexico | 7 | 2.5 | 2.5 | 0.02 (-0.24 to 0.29) |
| One value for whales with the same first day and place | 13 groups | 2.7 | 2.9 | -0.19 (-0.47 to 0.09) |

A negative value indicates a higher speed at night. Only the first row gives the answer. The other rows are descriptions.

- **Gulf of California:** 7 of 8 whales were faster at night. One whale has a much larger difference than the others (-1.5 km/h). More whales are necessary to test this trend.
- **Turning angle:** the mean was 49° during the day and during the night (11 whales). The difference was -0.1° (-6.5 to 6.3).

**Comparison with Japan:** this project measures the distance between two places at the surface. A whale can swim fast in a dive and travel only a short distance. Thus both results can be true.

## Limits

- **Small sample size:** a true difference must be about 0.36 km/h (13%) to be found in 80% of such tests. This value was calculated after the test.
- Some whales were possibly in the same group.
- The speed is lower than the true swimming speed, because whales turn and dive.

## Code

[37_sperm_day_night.R](../R/37_sperm_day_night.R). The [sperm whale data](sperm_whales.md) page describes the data.
