# Data cleaning for the blue whales

Satellite tags send locations through the Argos system. Some of these locations are inaccurate. Four cleaning steps remove the most inaccurate locations. The steps run in this order.

| Step | Locations removed | Locations left |
|---|---:|---:|
| Raw file | | 16,249 |
| 1. Owner outliers | 471 | 15,778 |
| 2. Class Z | 1,039 | 14,739 |
| 3. Duplicate times | 0 | 14,739 |
| 4. Speed limit | 1,513 | 13,226 |

All 143 whales stay in the data.

## 1. Remove owner outliers

The data owners marked some locations as outliers. These locations are removed because the owners know the data best.

## 2. Remove class Z

Argos gives each location a quality class. Class 3 is the best. Class Z means that the location calculation failed, so it is removed.

Classes A and B are kept. They have larger errors, but they are half of the cleaned data. The model in the next phase uses the class to decide how much to trust each location.

126 Argos locations that have no class in the file are also kept.

## 3. Remove duplicate times

A whale can have only one location at one time. The first one is kept. This dataset has no duplicates after steps 1 and 2. The rule stays because other datasets can have them.

## 4. Apply a speed limit of 15 km/h

The rule keeps the largest set of locations in which no step is faster than 15 km/h. If there is a choice, it keeps the locations with a better Argos class.

**Example:** a whale is at point A. The next two locations are 50 km away and near each other. Then the whale is at point A again. All of this happens in two hours. The rule removes the two locations in the middle.

- Steps shorter than 5 km are always possible, because small errors can look like a high speed.
- The place where the tag was attached stays in the data of all 143 whales.

**Why 15 km/h:** [Irvine et al. (2025)](https://doi.org/10.1186/s40462-025-00542-9) used this limit for blue and fin whales in the same area.

A [study of two Antarctic blue whales](https://doi.org/10.3897/bdj.10.e94228) reports a maximum speed of 18.3 km/h. The limit of 15 km/h can possibly remove a small number of correct locations.

| Limit | Locations removed | Percent |
|---|---:|---:|
| 10 km/h | 1,922 | 13.0 |
| **15 km/h** | **1,513** | **10.3** |
| 20 km/h | 1,274 | 8.6 |
| 25 km/h | 1,113 | 7.6 |

Most of the removed locations have class B, the class with the largest errors.

**Test of the 5 km:** the blue whale analysis was repeated with 15 km. The rule then removes 990 locations. The [main result](blue_result.md) is almost the same. But with the correlated random walk, one of the repeated analyses, the difference is then not clear. This test used the random walk, the first version of the model.

![Locations removed by each speed limit](../figures/speed_limit_comparison.png)

## What the rules cannot do

- Some locations in the cleaned data are still wrong by kilometers. The model will estimate these errors.
- The speed limit can miss a wrong location if many hours pass before the next one.
- The limit of 15 km/h is for blue whales. Each new species gets its own limit.

## Correction

On December 29, 2026, the speed rule was corrected. The first version could miss two wrong locations next to each other. It removed 208 locations.

## Code

- [clean_functions.R](../R/clean_functions.R) contains the rules.
- [02_clean_blue.R](../R/02_clean_blue.R) applies them.
- [02b_compare_speed_limits.R](../R/02b_compare_speed_limits.R) compares the speed limits.
