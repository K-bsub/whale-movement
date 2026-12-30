# How do we measure the difference between feeding and migration?

The movement model makes differences smaller. In a simulation, the correct values of move persistence were 0.9 and 0.3, but the model gave 0.78 and 0.67. So we test which method measures a difference best.

## The methods

- **Two steps:** calculate one mean value for each whale and area. Then compare each whale with itself.
- **Area in the model:** one model estimates the difference from all whales together. The R package is mpmm (Jonsen et al. 2019).
- **Two time steps:** we test both methods with one location every 12 hours and every 24 hours.

Two simple measures are a second check. They do not use move persistence.

- **Straightness:** the direct distance over 3 days divided by the length of the path. A straight path has the value 1.
- **Distance for each day:** in km.

## The test

We simulate 180 sets of 28 whales. The times, gaps, location classes and areas come from the 28 real whales with both areas. The movement is simulated, so we know the correct answer.

- 100 sets have no difference between the areas.
- 40 sets have a small difference.
- 40 sets have a medium difference.

## The rule for our choice

We wrote this rule before the test and before we compared the real whales.

1. The method gives a result in at least 90% of the sets.
2. With no difference, the method finds a false difference in at most 10% of the sets. The expected number is 5%.
3. From these methods, we choose the one that finds the small and medium differences most often.
4. If two methods are within 5 percentage points, we choose the one with the measured difference nearest to the correct difference.

## Sources

- Jonsen et al. (2019), [doi:10.1002/ecy.2566](https://doi.org/10.1002/ecy.2566)
