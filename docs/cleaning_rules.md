# Cleaning rules for the blue whale data

Satellite tags send locations through the Argos system. Some of these locations are wrong. Four rules remove the bad locations. The rules run in this order.

| Step | Locations removed | Locations left |
|---|---:|---:|
| Raw file | | 16,249 |
| 1. Owner outliers | 471 | 15,778 |
| 2. Class Z | 1,039 | 14,739 |
| 3. Duplicate times | 0 | 14,739 |
| 4. Speed limit | 208 | 14,531 |

All 143 whales stay in the data.

## 1. Remove owner outliers

The data owners marked some locations as wrong. These locations are removed because the owners know the data best.

## 2. Remove class Z

Argos gives each location a quality class. Class 3 is the best. Class Z means that the location calculation failed, so it is removed.

Classes A and B are kept. They have larger errors, but they are half of the cleaned data. The model in the next phase uses the class to decide how much to trust each location.

126 Argos locations that have no class in the file are also kept.

## 3. Remove duplicate times

A whale can have only one location at one time. The first one is kept. This dataset has no duplicates after steps 1 and 2. The rule stays because other datasets can have them.

## 4. Apply a speed limit of 15 km/h

The speed is calculated between locations that follow each other. A location is bad if the speed to it and the speed from it are both more than 15 km/h.

**Example:** a whale is at point A. One hour later, the next location is 50 km away. One hour after that, the whale is near point A again. The whale must swim at about 50 km/h two times. This is not possible, so the middle location is removed.

- The script removes the worst location, calculates the speeds again, and repeats.
- The first and last locations have only one speed. That speed decides.
- The place where the tag was attached is never removed, because this place is known.

**Why 15 km/h:** [Irvine et al. (2025)](https://doi.org/10.1186/s40462-025-00542-9) used this limit for blue and fin whales in the same area. All four tested limits remove few locations.

A [study of two Antarctic blue whales](https://doi.org/10.3897/bdj.10.e94228) reports a maximum speed of 18.3 km/h. The limit of 15 km/h can possibly remove a small number of correct locations.

| Limit | Locations removed | Percent |
|---|---:|---:|
| 10 km/h | 386 | 2.6 |
| **15 km/h** | **208** | **1.4** |
| 20 km/h | 137 | 0.9 |
| 25 km/h | 91 | 0.6 |

![Locations removed by each speed limit](../figures/speed_limit_comparison.png)

## What the rules cannot do

- Some locations in the cleaned data are still wrong by kilometers. The model will estimate these errors.
- The speed limit can miss a wrong location if many hours pass before the next one.
- The limit of 15 km/h is for blue whales. It will be checked again for each new species.

## Code

- [clean_functions.R](../R/clean_functions.R) contains the rules.
- [02_clean_blue.R](../R/02_clean_blue.R) applies them.
- [02b_compare_speed_limits.R](../R/02b_compare_speed_limits.R) compares the speed limits.
