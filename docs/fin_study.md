# Fin Whale Comparison

**The sample size is too small to confirm the study.** Only 4 fin whales can be compared. The same 4 whales are in the data of the study, so this is a check of the method and gives no independent evidence.

The study is [Irvine et al. (2025)](https://doi.org/10.1186/s40462-025-00542-9), found through PubMed. It used 97 fin whales and 171 blue whales off the west coast of North America.

![Move persistence of fin and blue whales off California](../figures/fin_study.png)

## Shared Whales

**The same 4 fin whales are in the study.** The study does not give a list of the tag numbers, but the counts of the tags agree:

- The study names a [dataset](https://doi.org/10.24431/rw1k463) as its source for 2014 to 2017. Its description says that 5 fin whales in California had tags with GPS, 3 in 2014 and 2 in 2015. This project has the same numbers of whales with GPS tags, from the same research group.
- The research group tagged 6 fin whales in 2014. The study also has 6 tracks for the group 2014CA, so no fin whale is missing.
- In 2015, the group tagged 11 fin whales and 1 hybrid of a blue and a fin whale. The study has 12 tracks for the group 2015CA, so the hybrid is probably included and no fin whale is missing.
- The study used track parts longer than 6 days. The 4 fin whales of this project have such a part.

The 8 blue whales have GPS tags from the same dataset. The study has fewer blue whale tracks than tags for these years, so the 8 whales are probably in the study.

## Model Comparison

**The models are only partly comparable.** The values of the main version cannot be compared directly with the study. For this reason, the correlated random walk was also used.

| Setting | Irvine et al. | This project |
|---|---|---|
| Time step | 12 hours | 12 hours |
| Tracks are divided at gaps | longer than 3 days | longer than 3 days |
| Shortest track part | 6 days | 6 days and 20 locations |
| Speed limit for fin whales | 15 km/h | 25 km/h |
| Model of the locations | Correlated random walk | One step |
| Move persistence | Calculated in a second step, with ocean data | Calculated together with the locations |

## Results

Off California, in July and August of 2014 and 2015:

| Version | Fin whales (4) | Blue whales (8) | Fin minus blue (95% confidence interval) |
|---|---:|---:|---:|
| One step (main) | 0.71 | 0.76 | -0.06 (-0.30 to 0.19) |
| Correlated random walk | 0.60 | 0.55 | 0.05 (-0.10 to 0.20) |
| Correlated random walk, Argos only, 15 km/h | 0.51 | 0.44 | 0.07 (-0.14 to 0.28) |

The differences were calculated before the numbers were rounded.

| What the study found | This project | Agrees? |
|---|---|---|
| Fin whales have move persistence values from 0.01 to 0.99 | 0.40 to 0.78 with the correlated random walk | Yes, but the sample size is small |
| Blue whales generally have higher values than fin whales | The difference can be negative or positive in all three versions | Not confirmed |
| Fin whales have lower values in shallow water | Not tested. The sample size is too small | Not known |
| Lower values mean more feeding dives | Not tested. The dive data was not downloaded | Not known |

**Why the difference between the species can be missing here:** the study includes blue whales from the complete west coast and from all months. Many of these whales were migrating. The 8 blue whales here were in the feeding area.

The fin whales swam 77 km each day and the blue whales 56 km. The difference is 21 km. The 95% confidence interval is -3 to 45 km, so either species can have the larger distance.

## Conclusions

- The settings of the project are similar to the published settings.
- The values of move persistence change with the version. Thus values from different studies must not be compared directly.
- Fin whales are not part of the comparison of feeding and migration. According to the study, fin whales are off this coast in all seasons.

## Methods

- [Fin and blue whale data](fin_and_blue_whales.md)
- [Model choice](model_choice.md)

The code is in [25_compare_fin_study.R](../R/25_compare_fin_study.R).

Data: Irvine et al. (2019), [doi:10.5441/001/1.47h576f2](https://doi.org/10.5441/001/1.47h576f2), and Irvine et al. (2020), [doi:10.5441/001/1.98f5r6d0](https://doi.org/10.5441/001/1.98f5r6d0) (CC0)
