-- Phase 2 DB Fiddle SQL: Reference population + 10 cleaned ledger rows + required queries
-- Run target_schema.sql in the Schema panel first. Then run this file in the Query panel.

-- =============================================================
-- SECTION A: DATA POPULATION
-- Insert dependent tables in required order:
-- departments -> cost_centers -> employees -> vendors -> vendor_aliases -> ledger_entries
-- =============================================================

-- 1. Departments
INSERT INTO departments (dept_code, dept_name) VALUES
('ENG', 'Engineering'),
('SLS', 'Sales'),
('PRD', 'Product'),
('OPS', 'Operations'),
('FIN', 'Finance')
ON CONFLICT (dept_code) DO NOTHING;

-- 2. Cost Centers
INSERT INTO cost_centers (cc_code, cc_name, dept_id, annual_budget_inr, fiscal_year) VALUES
('CC001', 'Engineering Cost Center', (SELECT dept_id FROM departments WHERE dept_code = 'ENG'), 12000000, 2026),
('CC002', 'Sales Cost Center',       (SELECT dept_id FROM departments WHERE dept_code = 'SLS'),  8000000, 2026),
('CC003', 'Product Cost Center',     (SELECT dept_id FROM departments WHERE dept_code = 'PRD'),  6000000, 2026),
('CC004', 'Operations Cost Center',  (SELECT dept_id FROM departments WHERE dept_code = 'OPS'),  9000000, 2026),
('CC005', 'Finance Cost Center',     (SELECT dept_id FROM departments WHERE dept_code = 'FIN'),  4000000, 2026)
ON CONFLICT (cc_code, fiscal_year) DO NOTHING;

-- 3. Employees
INSERT INTO employees (full_name, email, dept_id, cost_center_id, role, is_active) VALUES
('Aarav Mehta', 'aarav.mehta@example.com', (SELECT dept_id FROM departments WHERE dept_code = 'ENG'), (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC001' AND fiscal_year = 2026), 'Engineering Manager', TRUE),
('Priya Nair', 'priya.nair@example.com', (SELECT dept_id FROM departments WHERE dept_code = 'SLS'), (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC002' AND fiscal_year = 2026), 'Sales Manager', TRUE),
('Rohan Gupta', 'rohan.gupta@example.com', (SELECT dept_id FROM departments WHERE dept_code = 'PRD'), (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC003' AND fiscal_year = 2026), 'Product Lead', TRUE),
('Neha Sharma', 'neha.sharma@example.com', (SELECT dept_id FROM departments WHERE dept_code = 'OPS'), (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC004' AND fiscal_year = 2026), 'Operations Lead', TRUE),
('Vikram Rao', 'vikram.rao@example.com', (SELECT dept_id FROM departments WHERE dept_code = 'FIN'), (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC005' AND fiscal_year = 2026), 'Finance Controller', TRUE)
ON CONFLICT (email) DO NOTHING;

-- Optional manager back-fill for departments
UPDATE departments SET manager_id = (SELECT employee_id FROM employees WHERE email = 'aarav.mehta@example.com') WHERE dept_code = 'ENG' AND manager_id IS NULL;
UPDATE departments SET manager_id = (SELECT employee_id FROM employees WHERE email = 'priya.nair@example.com') WHERE dept_code = 'SLS' AND manager_id IS NULL;
UPDATE departments SET manager_id = (SELECT employee_id FROM employees WHERE email = 'rohan.gupta@example.com') WHERE dept_code = 'PRD' AND manager_id IS NULL;
UPDATE departments SET manager_id = (SELECT employee_id FROM employees WHERE email = 'neha.sharma@example.com') WHERE dept_code = 'OPS' AND manager_id IS NULL;
UPDATE departments SET manager_id = (SELECT employee_id FROM employees WHERE email = 'vikram.rao@example.com') WHERE dept_code = 'FIN' AND manager_id IS NULL;

-- 4. Vendors
INSERT INTO vendors (canonical_name, vendor_type, country_code, preferred_currency, is_approved, notes) VALUES
('Amazon Web Services', 'Cloud', 'US', 'USD', TRUE, 'Canonical vendor for AWS cloud services'),
('Uber', 'Travel', 'IN', 'INR', TRUE, 'Corporate travel and cab services'),
('Swiggy', 'Food', 'IN', 'INR', TRUE, 'Meals and catering vendor'),
('Zoom', 'SaaS', 'US', 'USD', TRUE, 'Video conferencing SaaS'),
('Notion', 'SaaS', 'US', 'USD', TRUE, 'Workspace SaaS'),
('Salesforce', 'SaaS', 'US', 'USD', TRUE, 'CRM platform'),
('Adobe', 'SaaS', 'US', 'USD', TRUE, 'Creative and document software'),
('Razorpay', 'Finance', 'IN', 'INR', TRUE, 'Payment gateway and banking fees'),
('Flipkart', 'Hardware', 'IN', 'INR', TRUE, 'Hardware and equipment purchases'),
('IndiGo', 'Travel', 'IN', 'INR', TRUE, 'Airline travel')
ON CONFLICT (canonical_name) DO NOTHING;

-- 5. Vendor aliases
INSERT INTO vendor_aliases (vendor_id, alias_name) VALUES
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Amazon Web Services'), 'AWS'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Amazon Web Services'), 'amazon-web-services'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Amazon Web Services'), 'AMAZON WEB SERVICES INC'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Uber'), 'UBER INDIA'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Uber'), 'uber-business'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Uber'), 'Uber Technologies'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Swiggy'), 'swiggy for business'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Swiggy'), 'SWIGGY'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Zoom'), 'ZOOM VIDEO COMMUNICATIONS'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Zoom'), 'zoom.us'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Notion'), 'notion.so'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Notion'), 'NOTION LABS'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Salesforce'), 'SALESFORCE INC'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Salesforce'), 'salesforce.com'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Adobe'), 'ADOBE SYSTEMS'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Adobe'), 'adobe.com'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Razorpay'), 'RAZORPAY SOFTWARE PVT LTD'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'Flipkart'), 'FLIPKART INTERNET PVT LTD'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'IndiGo'), 'INDIGO AIRLINES'),
((SELECT vendor_id FROM vendors WHERE canonical_name = 'IndiGo'), 'InterGlobe Aviation')
ON CONFLICT (alias_name) DO NOTHING;

-- 6. Cleaned ledger entries sample
-- These 10 rows intentionally cover: INR, USD, EUR, GBP, AED, personal expenses, duplicate pair, cloud, SaaS, travel, food, finance, hardware.
INSERT INTO ledger_entries (
    txn_ref, entry_date, submission_date, amount_raw_value, original_currency,
    exchange_rate_used, amount_inr, vendor_id, category_id, cost_center_id,
    submitted_by, approved_by, description, receipt_attached, is_flagged,
    flag_reason, is_duplicate, duplicate_of, is_personal, approval_status
) VALUES
('TXN-S001', '2026-04-03', '2026-04-04', 150000.00, 'USD', 83.500000, 12525000.00,
 (SELECT vendor_id FROM vendors WHERE canonical_name = 'Amazon Web Services'),
 (SELECT category_id FROM expense_categories WHERE category_code = 'CLOUD'),
 (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC001' AND fiscal_year = 2026),
 (SELECT employee_id FROM employees WHERE email = 'aarav.mehta@example.com'),
 (SELECT employee_id FROM employees WHERE email = 'vikram.rao@example.com'),
 'AWS EC2 reserved instances and production storage for April 2026', TRUE, FALSE, NULL, FALSE, NULL, FALSE, 'approved'),

('TXN-S002', '2026-04-03', '2026-04-04', 150000.00, 'USD', 83.500000, 12525000.00,
 (SELECT vendor_id FROM vendors WHERE canonical_name = 'Amazon Web Services'),
 (SELECT category_id FROM expense_categories WHERE category_code = 'CLOUD'),
 (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC001' AND fiscal_year = 2026),
 (SELECT employee_id FROM employees WHERE email = 'aarav.mehta@example.com'),
 (SELECT employee_id FROM employees WHERE email = 'vikram.rao@example.com'),
 'Duplicate AWS EC2 reserved instances and production storage for April 2026', TRUE, TRUE,
 'Confirmed duplicate based on same vendor, amount, submitter, and transaction date', TRUE, 'TXN-S001', FALSE, 'under_review'),

('TXN-S003', '2026-04-05', '2026-04-05', 65000.00, 'INR', 1.000000, 65000.00,
 (SELECT vendor_id FROM vendors WHERE canonical_name = 'Swiggy'),
 (SELECT category_id FROM expense_categories WHERE category_code = 'PERSONAL'),
 (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC002' AND fiscal_year = 2026),
 (SELECT employee_id FROM employees WHERE email = 'priya.nair@example.com'),
 (SELECT employee_id FROM employees WHERE email = 'vikram.rao@example.com'),
 'Personal Swiggy order - home delivery non-business expense', TRUE, TRUE,
 'Personal expense indicator found in description', FALSE, NULL, TRUE, 'under_review'),

('TXN-S004', '2026-04-06', '2026-04-06', 20000.00, 'INR', 1.000000, 20000.00,
 (SELECT vendor_id FROM vendors WHERE canonical_name = 'Uber'),
 (SELECT category_id FROM expense_categories WHERE category_code = 'PERSONAL'),
 (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC004' AND fiscal_year = 2026),
 (SELECT employee_id FROM employees WHERE email = 'neha.sharma@example.com'),
 (SELECT employee_id FROM employees WHERE email = 'vikram.rao@example.com'),
 'Uber ride - personal vacation travel to Goa non-business', TRUE, TRUE,
 'Personal travel indicator found in description', FALSE, NULL, TRUE, 'under_review'),

('TXN-S005', '2026-04-07', '2026-04-07', 500000.00, 'INR', 1.000000, 500000.00,
 (SELECT vendor_id FROM vendors WHERE canonical_name = 'Flipkart'),
 (SELECT category_id FROM expense_categories WHERE category_code = 'PERSONAL'),
 (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC003' AND fiscal_year = 2026),
 (SELECT employee_id FROM employees WHERE email = 'rohan.gupta@example.com'),
 (SELECT employee_id FROM employees WHERE email = 'vikram.rao@example.com'),
 'Personal electronics purchase accidentally submitted on corporate card', TRUE, TRUE,
 'Personal purchase indicator found in description', FALSE, NULL, TRUE, 'under_review'),

('TXN-S006', '2026-04-08', '2026-04-08', 12000.00, 'EUR', 91.200000, 1094400.00,
 (SELECT vendor_id FROM vendors WHERE canonical_name = 'Zoom'),
 (SELECT category_id FROM expense_categories WHERE category_code = 'SAAS'),
 (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC003' AND fiscal_year = 2026),
 (SELECT employee_id FROM employees WHERE email = 'rohan.gupta@example.com'),
 (SELECT employee_id FROM employees WHERE email = 'vikram.rao@example.com'),
 'Zoom enterprise renewal for product webinars and remote collaboration', TRUE, FALSE, NULL, FALSE, NULL, FALSE, 'approved'),

('TXN-S007', '2026-04-10', '2026-04-11', 450000.00, 'INR', 1.000000, 450000.00,
 (SELECT vendor_id FROM vendors WHERE canonical_name = 'Salesforce'),
 (SELECT category_id FROM expense_categories WHERE category_code = 'SAAS'),
 (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC002' AND fiscal_year = 2026),
 (SELECT employee_id FROM employees WHERE email = 'priya.nair@example.com'),
 (SELECT employee_id FROM employees WHERE email = 'vikram.rao@example.com'),
 'Salesforce CRM annual renewal for sales team', TRUE, FALSE, NULL, FALSE, NULL, FALSE, 'approved'),

('TXN-S008', '2026-04-12', '2026-04-12', 3500.00, 'GBP', 106.400000, 372400.00,
 (SELECT vendor_id FROM vendors WHERE canonical_name = 'IndiGo'),
 (SELECT category_id FROM expense_categories WHERE category_code = 'TRAVEL'),
 (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC004' AND fiscal_year = 2026),
 (SELECT employee_id FROM employees WHERE email = 'neha.sharma@example.com'),
 (SELECT employee_id FROM employees WHERE email = 'vikram.rao@example.com'),
 'IndiGo corporate flight booking for operations site visit', TRUE, FALSE, NULL, FALSE, NULL, FALSE, 'approved'),

('TXN-S009', '2026-04-14', '2026-04-14', 32000.00, 'AED', 22.730000, 727360.00,
 (SELECT vendor_id FROM vendors WHERE canonical_name = 'Razorpay'),
 (SELECT category_id FROM expense_categories WHERE category_code = 'FINANCE'),
 (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC005' AND fiscal_year = 2026),
 (SELECT employee_id FROM employees WHERE email = 'vikram.rao@example.com'),
 (SELECT employee_id FROM employees WHERE email = 'vikram.rao@example.com'),
 'Razorpay payment gateway settlement and banking charges for April', TRUE, FALSE, NULL, FALSE, NULL, FALSE, 'approved'),

('TXN-S010', '2026-04-16', '2026-04-16', 280000.00, 'INR', 1.000000, 280000.00,
 (SELECT vendor_id FROM vendors WHERE canonical_name = 'Adobe'),
 (SELECT category_id FROM expense_categories WHERE category_code = 'SAAS'),
 (SELECT cc_id FROM cost_centers WHERE cc_code = 'CC001' AND fiscal_year = 2026),
 (SELECT employee_id FROM employees WHERE email = 'aarav.mehta@example.com'),
 (SELECT employee_id FROM employees WHERE email = 'vikram.rao@example.com'),
 'Adobe Creative Cloud and Acrobat annual team license renewal', TRUE, FALSE, NULL, FALSE, NULL, FALSE, 'approved')
ON CONFLICT (txn_ref) DO NOTHING;

-- =============================================================
-- SECTION B: REQUIRED QUERIES
-- =============================================================

-- QUERY 1: Total spend per vendor, approved entries only, excluding duplicates
SELECT
    v.canonical_name AS vendor,
    COUNT(le.entry_id) AS transaction_count,
    ROUND(SUM(le.amount_inr), 2) AS total_inr_spend
FROM ledger_entries le
JOIN vendors v ON le.vendor_id = v.vendor_id
WHERE le.approval_status = 'approved'
  AND le.is_duplicate = FALSE
GROUP BY v.canonical_name
ORDER BY total_inr_spend DESC;

-- QUERY 2: Personal expense report per employee
SELECT
    e.full_name,
    d.dept_name AS department,
    ROUND(SUM(le.amount_inr), 2) AS total_personal_spend_inr,
    COUNT(le.entry_id) AS personal_transaction_count
FROM ledger_entries le
JOIN employees e ON le.submitted_by = e.employee_id
LEFT JOIN departments d ON e.dept_id = d.dept_id
WHERE le.is_personal = TRUE
GROUP BY e.full_name, d.dept_name
HAVING COUNT(le.entry_id) >= 1
ORDER BY total_personal_spend_inr DESC;

-- QUERY 3: Budget utilisation per cost centre, written manually without using the view
SELECT
    cc.cc_code,
    d.dept_name AS department_name,
    cc.annual_budget_inr,
    ROUND(COALESCE(SUM(CASE WHEN le.approval_status = 'approved' THEN le.amount_inr ELSE 0 END), 0), 2) AS total_approved_spend_inr,
    ROUND(cc.annual_budget_inr - COALESCE(SUM(CASE WHEN le.approval_status = 'approved' THEN le.amount_inr ELSE 0 END), 0), 2) AS remaining_budget_inr,
    ROUND(
        COALESCE(SUM(CASE WHEN le.approval_status = 'approved' THEN le.amount_inr ELSE 0 END), 0)
        / NULLIF(cc.annual_budget_inr, 0) * 100,
        2
    ) AS percent_utilised
FROM cost_centers cc
JOIN departments d ON cc.dept_id = d.dept_id
LEFT JOIN ledger_entries le ON le.cost_center_id = cc.cc_id
GROUP BY cc.cc_code, d.dept_name, cc.annual_budget_inr
ORDER BY percent_utilised DESC NULLS LAST;

-- QUERY 4: Running cumulative spend per employee using a window function
SELECT
    e.full_name AS employee_name,
    le.txn_ref,
    le.entry_date,
    le.amount_inr,
    ROUND(
        SUM(le.amount_inr) OVER (
            PARTITION BY le.submitted_by
            ORDER BY le.entry_date, le.txn_ref
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS cumulative_spend_inr
FROM ledger_entries le
JOIN employees e ON le.submitted_by = e.employee_id
ORDER BY e.full_name, le.entry_date, le.txn_ref;

-- QUERY 5: Vendor spend rank within department using a window function
WITH vendor_department_spend AS (
    SELECT
        d.dept_name AS department_name,
        v.canonical_name AS vendor,
        ROUND(SUM(le.amount_inr), 2) AS total_spend_inr
    FROM ledger_entries le
    JOIN vendors v ON le.vendor_id = v.vendor_id
    JOIN cost_centers cc ON le.cost_center_id = cc.cc_id
    JOIN departments d ON cc.dept_id = d.dept_id
    WHERE le.is_duplicate = FALSE
    GROUP BY d.dept_name, v.canonical_name
)
SELECT
    department_name,
    vendor,
    total_spend_inr,
    RANK() OVER (PARTITION BY department_name ORDER BY total_spend_inr DESC) AS vendor_rank
FROM vendor_department_spend
ORDER BY department_name, vendor_rank, vendor;

-- QUERY 6: Duplicate pair detection
SELECT
    le1.txn_ref AS keep_txn_ref,
    le2.txn_ref AS remove_txn_ref,
    v.canonical_name AS shared_vendor,
    le1.amount_inr AS shared_amount_inr,
    e.full_name AS shared_submitted_by,
    le1.entry_date AS shared_entry_date,
    'KEEP ' || le1.txn_ref || ' / REMOVE ' || le2.txn_ref AS recommended_action
FROM ledger_entries le1
JOIN ledger_entries le2
  ON le1.entry_id < le2.entry_id
 AND le1.vendor_id = le2.vendor_id
 AND le1.amount_inr = le2.amount_inr
 AND le1.submitted_by = le2.submitted_by
 AND le1.entry_date = le2.entry_date
JOIN vendors v ON le1.vendor_id = v.vendor_id
JOIN employees e ON le1.submitted_by = e.employee_id
ORDER BY le1.entry_date, le1.txn_ref, le2.txn_ref;
