<h1 align="center">Hospital Readmission Risk Analysis</h1>

<p align="center">
  <img src="https://cdn-icons-png.flaticon.com/512/1802/1802511.png" alt="Hospital icon" width="300">
</p>

## Business Problem

Which patients return to the hospital in fewer than 30 days, and what patterns are visible in their prior hospital use, diagnoses, and discharge destinations?

This project examines ten years of inpatient encounters involving patients with diabetes across 130 U.S. hospitals and integrated delivery networks. The goal is to identify patterns that can help care teams decide where to investigate discharge planning and follow-up care.

## Data & Tools

- **Dataset:** *Diabetes 130-US Hospitals for Years 1999–2008*, UCI Machine Learning Repository. The source contains 101,766 inpatient encounters and is available under the CC BY 4.0 license. [Dataset details and attribution](./data%20source/SOURCE.md)
- **Database:** MySQL, with MySQL Workbench used to import, query, and inspect the data.
- **Techniques used:** Common table expressions (CTEs), window functions (`RANK` and `NTILE`), `CASE` expressions, conditional aggregation, subqueries, and joins.

## Approach / Methodology

- **Cleaning:** Converted `?` placeholders to SQL `NULL` across seven fields and measured missingness in weight, payer code, and medical specialty.
- **Encounter selection:** Kept the lowest encounter ID for each of 71,518 patients. Then excluded selected encounters with discharge codes for death, hospice, or unknown/invalid disposition. This left **69,973 encounters**, one per patient.
- **Exploratory analysis:** Defined early readmission as a recorded `readmitted` value of `<30`. Compared rates across age bands, admission types, primary diagnosis categories, medication-change groups, discharge destinations, and A1C results.
- **Advanced analysis:** Ranked medication counts within age bands, grouped encounters by prior inpatient use, and classified medication counts and diagnosis counts into tiers. Compared each primary diagnosis category with the overall readmission rate among encounters with a recorded primary diagnosis.
- **Findings:** Of the 69,973 retained encounters, **6,277 (9.0%)** were followed by a recorded readmission in fewer than 30 days. This provides a benchmark for interpreting the group comparisons below.

## Key SQL Techniques Used

- **CTEs** organized encounter characteristics and diagnosis categories within individual queries.
- **`RANK() OVER (PARTITION BY ...)`** ranked encounters by medication count within each age band. Encounters with equal medication counts shared a rank.
- **`NTILE(4)`** divided encounters into four groups ordered by prior inpatient visits. Quartile 1 contained the highest visit counts.
- **`CASE` expressions** created a binary early-readmission flag, grouped primary diagnosis codes, and assigned medication and diagnosis-count tiers.
- **`HAVING` with a subquery** identified diagnosis categories whose readmission rates exceeded the overall rate among encounters with a recorded primary diagnosis.
- **Joins** matched admission and discharge codes to readable descriptions and retrieved the full encounter row associated with each patient's lowest encounter ID.

## Findings

1. **Primary diagnosis:** Injury had the highest observed early-readmission rate at **10.8%** across 4,694 encounters, followed by circulatory diagnoses at **9.7%** across 21,316 encounters. Diabetes as the primary diagnosis had a rate of **9.1%**, close to the **9.0%** benchmark among encounters with a recorded primary diagnosis.

2. **Prior inpatient visits:** In a separate calculation using the source CSV and the same encounter-selection rules, the early-readmission rate was **15.4%** among 8,191 patients with at least one prior inpatient visit, compared with **8.1%** among 61,782 patients with none. The SQL script explores this characteristic by grouping encounters into prior-use quartiles.

3. **Discharge disposition:** Among patients discharged or transferred to a skilled nursing facility, **1,176 of 8,784 (13.4%)** had an early readmission. Among those discharged home, **3,078 of 44,317 (6.9%)** had an early readmission. The SQL comparison includes discharge groups with more than 100 encounters.

4. **Medication changes and A1C testing:** The early-readmission rate was **9.4%** when a medication change was recorded and **8.6%** when no change was recorded. Across A1C categories, rates ranged from **8.2%** for the `>8` result category to **9.1%** for `None`. These comparisons describe observed differences and do not establish the effect of changing medication or ordering a test.

## Recommendations

- **Investigate prior hospital use in follow-up planning.** Compare patients with similar ages and diagnoses to see whether the readmission gap between those with and without prior inpatient visits persists.
- **Consider both rate and patient volume when reviewing diagnosis groups.** Injury had the highest observed rate, while the circulatory group included more than four times as many encounters. Both are worth examining for different reasons.
- **Review transitions to skilled nursing facilities.** Examine whether differences in patient complexity and prior hospital use help explain the gap between skilled nursing facility and home discharges before drawing conclusions about discharge practices.
