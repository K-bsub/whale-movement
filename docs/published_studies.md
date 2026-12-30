# Does our blue whale result agree with published studies?

**Yes.** Our result agrees with three studies of the same population and two studies of blue whales near Australia. But the three studies of the same population used many of the same tracks as we do. Only the Australian studies are independent evidence.

## Our result

28 blue whales swim straighter and farther each day in the migration area than in the feeding area ([details](blue_result.md)).

## Studies of the same population

These studies used tags from the same research group. Our data is the published data of Bailey et al. (2009), with the tags of 2008 added.

| Study | Tagging years | Our 28 whales from the same years | What they found | Agrees? |
|---|---|---|---|---|
| Bailey et al. (2009) | 1993 to 2007 | 23 | Whales travelled a mostly direct route south. They also searched off Baja California. | Yes |
| Palacios et al. (2019) | 1998 to 2008 | 24 | Whales off the US west coast travelled a mean of 40 km each day from July to November. | Yes, we found 36 km |
| Irvine et al. (2025) | 1998 to 2017 | 24 | Move persistence was lowest near the coast in the north. It was lower when whales made more feeding dives. | Yes |

We compared tagging years. We did not have lists of the tags in each study.

### Distance for each day

We calculated the distance from one location for each day, as Palacios et al. did.

| July to November, US west coast | Palacios et al. | Our data |
|---|---|---|
| Whales | 72 | 65 |
| Mean distance for each day | 39.9 km | 36.4 km |
| Middle distance for each day | 25.7 km | 22.0 km |

We used all locations north of 32 degrees, so the two areas are similar but not identical. The values in the [main result](blue_result.md) are higher because they come from two locations for each day and only from the 28 whales.

### Move persistence from south to north

| Latitude | Whales | Move persistence |
|---|---|---|
| 22 to 25 (southern Baja California) | 26 | 0.67 |
| 25 to 28 | 29 | 0.71 |
| 28 to 32 (northern Baja California) | 39 | 0.64 |
| 32 to 35 (southern California) | 64 | 0.51 |
| 35 to 40 (central California) | 42 | 0.58 |
| 40 to 49 (northern California to Washington) | 18 | 0.55 |

- The values are lower north of 32 degrees. Irvine et al. found the same pattern.
- Between October and December, move persistence was 0.77 at 25 to 28 degrees. It was lower to the north (0.63) and to the south (0.66). Bailey et al. found search movement in these two places, but mainly in winter and spring. The difference is small and we did not test it.

## Studies of other whales

These whales are pygmy blue whales, a different subspecies near Australia. None of them is in our data.

- **Möller et al. (2020), 13 whales:** the whales mostly searched in the feeding area. The chance of search movement decreased greatly when they left it to migrate.
- **Thums et al. (2022), 16 tracks with move persistence:** the whales mostly moved fast and straight during migration near northwest Australia. They had short periods of low move persistence, with a middle length of 28 hours.

## What is different in our study

- We compare each whale with itself in two areas. The areas come from a rule that we fixed before the analysis.
- We tested the method with simulated whales.
- We give the size of the difference with its uncertainty.

## Limits

- Agreement with the first three studies shows that our method works. It does not give new evidence about the whales.
- Move persistence values from different studies are not comparable, because the models are different. We compare only the direction.
- Irvine et al. measured feeding dives. This supports low move persistence as a sign of feeding. The tags in our data did not measure dives.

## What we do next

Week 12 adds blue whales that were tagged off California in 2014 and 2015. They are not in our current data. We can repeat the comparison with them if enough whales have both areas.

## Sources

We found the studies marked with * through PubMed.

- Bailey et al. (2009), [doi:10.3354/esr00239](https://doi.org/10.3354/esr00239)
- Palacios et al. (2019)*, [doi:10.1186/s40462-019-0164-6](https://doi.org/10.1186/s40462-019-0164-6)
- Irvine et al. (2025)*, [doi:10.1186/s40462-025-00542-9](https://doi.org/10.1186/s40462-025-00542-9)
- Möller et al. (2020)*, [doi:10.1038/s41598-020-78143-2](https://doi.org/10.1038/s41598-020-78143-2)
- Thums et al. (2022), [doi:10.1016/j.gecco.2022.e02054](https://doi.org/10.1016/j.gecco.2022.e02054)

The code is in [10_compare_studies.R](../R/10_compare_studies.R).
