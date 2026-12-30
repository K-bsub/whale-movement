# Feeding and migration areas of the blue whales

The movement of each whale is compared between a feeding area and a migration area. The rule uses only place and month. It was set before the model runs and does not change after the results.

| Area | Place | Months |
|---|---|---|
| Feeding | north of 32°N | July to October |
| Migration | 23 to 32°N, Pacific side | October to December |

All other locations are not used. This includes the Gulf of California and the Costa Rica Dome, because blue whales possibly feed there in winter.

![Feeding and migration areas](../figures/blue_areas.png)

## Reasons

- **Feeding:** [Irvine et al. (2014)](https://doi.org/10.1371/journal.pone.0102959) found that blue whales use the main areas off California most from July to October. The limit of 32°N is near the south edge of US waters.
- **Migration:** in the same study, the whales left US waters on 21 October on average. In this data, the whales off Baja California move south mostly in October and November.

The migration limits were chosen for this project. The months were chosen from the direction of movement in the data.

## Suitable tracks

- A track is split where a gap is longer than 3 days.
- Parts that are longer than 6 days and have 10 or more locations are kept.
- 96 of the 143 whales have a suitable part.
- 30 whales have 5 or more days in each area.

The limits of 3 days and 6 days come from [Irvine et al. (2025)](https://doi.org/10.1186/s40462-025-00542-9). The limits of 10 locations and 5 days were chosen for this project.

## Test of the limits

The limits were moved, and the whales with 5 or more days in each area were counted again. The [blue whale result](blue_result.md) gives the model results of these tests.

| Test | Whales with both areas |
|---|---:|
| Limits as given | 30 |
| 5 degrees north | 14 |
| 5 degrees south | 17 |
| 1 month earlier | 20 |
| 1 month later | 19 |

## Limits of this method

- Whales possibly feed during the migration. [Bailey et al. (2009)](https://doi.org/10.3354/esr00239) found search movement off northern Baja California and near its southern tip. The measured difference can be too small.
- The dates of migration are different for each whale. Some whales leave US waters in July and others in January.

## Code

[04_tracks_and_areas.R](../R/04_tracks_and_areas.R) contains the rule and the counts.
