-- EXPLORATORY ANALYSIS
-- All queries use the retained encounters. '<30' means readmission in fewer than 30 days.

-- Show each readmission outcome as a share of all retained encounters.
SELECT 
	readmitted, 
    COUNT(*) AS encounter_count,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM diabetic_data_dedup) * 100, 1) AS pct_of_total
FROM diabetic_data_dedup
GROUP BY readmitted
ORDER BY encounter_count DESC;

-- Compare age bands using each band's encounter count as its denominator.
SELECT 
	age,
    age_midpoint,
    COUNT(*) as total_encounter,
    SUM(readmitted = '<30') AS readmitted_under_30,
    ROUND(SUM(readmitted = '<30') / COUNT(*) *100,1) AS readmission_rate_pct
FROM diabetic_data_dedup
GROUP BY age, age_midpoint
ORDER BY age_midpoint;

-- Compare readmission rates by admission type. Counts assume one lookup row per type ID.
SELECT 
	m.description AS admission_type,
    COUNT(*) AS total_encounters, 
    ROUND(SUM(readmitted = '<30') / COUNT(*) * 100, 1) AS readmission_rate_pct
FROM diabetic_data_dedup d
JOIN ids_mapping_raw m
	ON d.admission_type_id = m.admission_type_id
GROUP BY m.description
ORDER BY readmission_rate_pct DESC;


-- Preview encounter characteristics and flag readmissions in fewer than 30 days.
WITH patient_risk_base AS (
	SELECT 
		encounter_id,
		patient_nbr,
		age_midpoint,
		time_in_hospital,
		num_medications,
		num_lab_procedures,
		number_diagnoses,
		number_inpatient, 
		number_emergency,
		number_outpatient, 
		diag_1,
		readmitted,
		CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END AS is_readmitted_30
	FROM diabetic_data_dedup
)
SELECT * 
FROM patient_risk_base
LIMIT 50;


-- Rank encounters by medication count within each age band. Tied counts share a rank.
WITH patient_risk_base AS (
	SELECT 
		encounter_id, age_midpoint, num_medications, readmitted,
		CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END AS is_readmitted_30
	FROM diabetic_data_dedup
)
SELECT 
	encounter_id, 
    age_midpoint, 
    num_medications,
    RANK() OVER (PARTITION BY age_midpoint ORDER BY num_medications DESC) AS  med_rank_age_group
FROM patient_risk_base
ORDER BY age_midpoint, med_rank_age_group
LIMIT 50;

-- Divide encounters into four groups by prior inpatient visits.
-- Quartile 1 has the highest counts. Tied counts can span adjacent groups.
WITH patient_risk_base AS (
	SELECT 
		encounter_id, number_inpatient, readmitted,
        CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END AS is_readmitted_30
	FROM diabetic_data_dedup
)
SELECT 
	encounter_id,
    number_inpatient,
    NTILE(4) OVER (ORDER BY number_inpatient DESC) AS risk_quartile
FROM patient_risk_base;

-- Assign medication and diagnosis tiers using the count thresholds below.
-- A missing count falls into the corresponding highest tier through ELSE.
SELECT 
	encounter_id,
    num_medications,
    CASE 
		WHEN num_medications <= 10 THEN 'Low'
        WHEN num_medications BETWEEN 11 AND 20 THEN 'Medium'
        ELSE 'HIGH'
	END AS medication_burden_tier,
    CASE
		WHEN number_diagnoses <= 5 THEN 'Low Complexity'
        WHEN number_diagnoses BETWEEN 6 AND 9 THEN 'Moderate Complexity'
        ELSE 'High Complexity'
	END AS diagnosis_complexity_tier
FROM diabetic_data_dedup;

-- 1. Which primary diagnosis categories have above-average readmission rates?
-- The overall comparison rate includes only encounters with a non-NULL primary diagnosis.
WITH diag_categorized AS (
	SELECT
		encounter_id,
        readmitted,
        CASE 
			WHEN diag_1 LIKE '250%' THEN 'Diabetes'
            WHEN CAST(LEFT(diag_1, 3) AS UNSIGNED) BETWEEN 390 AND 459 THEN 'Circulatory'
            WHEN CAST(LEFT(diag_1, 3) AS UNSIGNED) BETWEEN 460 AND 519 THEN 'Respiratory'
            WHEN CAST(LEFT(diag_1, 3) AS UNSIGNED) BETWEEN 520 AND 579 THEN 'Digestive'
            WHEN CAST(LEFT(diag_1, 3) AS UNSIGNED) BETWEEN 580 AND 629 THEN 'Genitourinary'
            WHEN CAST(LEFT(diag_1, 3) AS UNSIGNED) BETWEEN 800 AND 999 THEN 'Injury'
		ELSE 'Other'
	END AS diagnosis_category,
    CASE WHEN readmitted = '<30' THEN 1 ELSE 0 END AS is_readmitted_30
    FROM diabetic_data_dedup
    WHERE diag_1 IS NOT NULL
)
SELECT 
	diagnosis_category,
    COUNT(*) AS total_encounters,
    ROUND(AVG(is_readmitted_30) * 100, 1) AS readmission_rate_pct
FROM diag_categorized
GROUP BY diagnosis_category
HAVING AVG(is_readmitted_30) > (
	SELECT AVG(is_readmitted_30) FROM diag_categorized
)
ORDER BY readmission_rate_pct DESC;


-- 2. How do readmission rates differ by recorded medication-change status?
SELECT 
	`change`,
    COUNT(*) AS total_encounters,
    ROUND(SUM(readmitted = '<30') / COUNT(*) * 100, 1) AS readmission_rate_pct
FROM diabetic_data_dedup
GROUP BY `change`;

-- 3. Which discharge groups have the highest rates among groups with more than 100 encounters?
SELECT 
	m.description AS discharge_disposition,
    COUNT(*) AS total_encounters,
    ROUND(SUM(d.readmitted = '<30') / COUNT(*) * 100, 1) AS readmission_rate_pct
FROM diabetic_data_dedup d
JOIN discharge_disposition_map m
	ON d.discharge_disposition_id = m.discharge_disposition_id
GROUP BY m.description
HAVING COUNT(*) > 100
ORDER BY readmission_rate_pct DESC;

-- 4. How do readmission rates vary by recorded A1C result?
SELECT 
	A1Cresult,
    COUNT(*) AS total_encounters,
    ROUND(SUM(readmitted = '<30') / COUNT(*) * 100, 1) AS readmission_rate_pct
FROM diabetic_data_dedup
GROUP BY A1Cresult;
