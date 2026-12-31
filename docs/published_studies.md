# Does the blue whale result agree with published studies?

**Yes.** The result agrees with three studies of the same population and two studies of blue whales near Australia. But the three studies of the same population used many of the same tracks as this project. Only the Australian studies are independent evidence.

## The result

24 blue whales swim straighter and farther each day in the migration area than in the feeding area ([details](blue_result.md)).

## Studies of the same population

These studies used tags from the same research group. This project uses the published data of Bailey et al. (2009), with the tags of 2008 added.

| Study | Tagging years | Whales of this project (of 24) from the same years | What they found | Agrees? |
|---|---|---|---|---|
| Bailey et al. (2009) | 1993 to 2007 | 19 | Whales travelled a mostly direct route south. They also searched off Baja California. | Yes |
| Palacios et al. (2019) | 1998 to 2008 | 21 | Whales off the US west coast travelled a mean of 40 km each day from July to November. | Yes, 37 km in this project |
| Irvine et al. (2025) | 1998 to 2017 | 21 | Move persistence was lowest near the coast in the north. It was lower when whales made more feeding dives. | Yes |

The comparison uses tagging years. Lists of the tags in each study were not available.

### Distance for each day

The distance was calculated from one location for each day, as in Palacios et al.

| July to November, US west coast | Palacios et al. | This project |
|---|---|---|
| Whales | 72 | 58 |
| Mean distance for each day | 39.9 km | 37.2 km |
| Middle distance for each day | 25.7 km | 22.8 km |

All locations north of 32 degrees were used, so the two areas are similar but not identical. The values in the [main result](blue_result.md) are higher because they come from two locations for each day and only from the 24 whales.

### Move persistence from south to north

| Latitude | Whales | Move persistence |
|---|---|---|
| 22 to 25 (southern Baja California) | 22 | 0.89 |
| 25 to 28 | 24 | 0.90 |
| 28 to 32 (northern Baja California) | 33 | 0.90 |
| 32 to 35 (southern California) | 56 | 0.81 |
| 35 to 40 (central California) | 38 | 0.86 |
| 40 to 49 (northern California to Washington) | 17 | 0.81 |

- The values are lower north of 32 degrees. Irvine et al. found the same pattern.
- Between October and December, move persistence was 0.95 at 25 to 28 degrees. It was lower to the north (0.89) and to the south (0.90). Bailey et al. found search movement in these two places, but mainly in winter and spring. The difference is small and was not tested.

## Studies of other whales

These whales are pygmy blue whales, a different subspecies near Australia. None of them is in the data of this project.

- **Möller et al. (2020), 13 whales:** the whales mostly searched in the feeding area. The chance of search movement decreased greatly when they left it to migrate.
- **Thums et al. (2022), 16 tracks with move persistence:** the whales mostly moved fast and straight during migration near northwest Australia. They had short periods of low move persistence, with a middle length of 28 hours.

## What is different in this project

- Each whale is compared with itself in two areas. The areas come from a rule that was set before the analysis.
- The method was tested with simulated whales.
- The size of the difference is given with its uncertainty.

## Limits

- Agreement with the first three studies shows that the method works. It does not give new evidence about the whales.
- Move persistence values from different studies are not comparable, because the models are different. Only the direction is compared.
- Irvine et al. measured feeding dives. This supports low move persistence as a sign of feeding. The tags in this data did not measure dives.

## New data

Blue whales that were tagged off California in 2014 and 2015 cannot repeat the comparison. Their tracks end in August, before the migration months. In the feeding area, they swim a similar distance each day as the older whales. For move persistence, the result depends on the type of tag ([details](fin_and_blue_whales.md)).

## Sources

The studies marked with * were found through PubMed.

- Bailey et al. (2009), [doi:10.3354/esr00239](https://doi.org/10.3354/esr00239)
- Palacios et al. (2019)*, [doi:10.1186/s40462-019-0164-6](https://doi.org/10.1186/s40462-019-0164-6)
- Irvine et al. (2025)*, [doi:10.1186/s40462-025-00542-9](https://doi.org/10.1186/s40462-025-00542-9)
- Möller et al. (2020)*, [doi:10.1038/s41598-020-78143-2](https://doi.org/10.1038/s41598-020-78143-2)
- Thums et al. (2022), [doi:10.1016/j.gecco.2022.e02054](https://doi.org/10.1016/j.gecco.2022.e02054)

The code is in [10_compare_studies.R](../R/10_compare_studies.R).
