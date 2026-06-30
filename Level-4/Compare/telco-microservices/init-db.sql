-- Initial database setup migrated from TELDDL01.sql
-- This script initializes the PostgreSQL database with seed data for rate plans

-- Insert seed rate plans (migrated from mainframe DB2)
INSERT INTO rate_plans (plan_code, plan_desc, monthly_fee, voice_local_rate, voice_ld_rate, voice_intl_rate, 
                        voice_incl_mins, data_incl_mb, data_overage_rate, sms_included, discount_pct, effective_date, status_code)
VALUES 
    ('BASIC-00', 'Basic Plan - No Allowances', 9.99, 0.0500, 0.0800, 0.2500, 0, 0, 0.0100, 50, 0.00, '2010-01-01', 'AC'),
    ('SILV-100', 'Silver Plan - 100 Mins 1GB', 29.99, 0.0300, 0.0600, 0.1500, 100, 1024, 0.0050, 200, 5.00, '2015-06-01', 'AC'),
    ('GOLD-200', 'Gold Plan - 200 Mins 5GB', 49.99, 0.0200, 0.0500, 0.1200, 200, 5120, 0.0030, 500, 10.00, '2018-01-01', 'AC'),
    ('PLAT-500', 'Platinum Plan - 500 Mins 20GB', 89.99, 0.0100, 0.0300, 0.0800, 500, 20480, 0.0020, 2000, 15.00, '2020-03-15', 'AC'),
    ('ENT-UNLT', 'Enterprise Unlimited - All Included', 149.99, 0.0000, 0.0000, 0.0500, 99999, 999999, 0.0000, 99999, 20.00, '2022-01-01', 'AC')
ON CONFLICT (plan_code) DO NOTHING;

-- Insert a sample subscriber for testing
INSERT INTO subscribers (msisdn, account_num, last_name, first_name, street, city, state, zip, plan_code, 
                         status_code, activation_date, credit_limit, current_balance, billing_day, tax_exempt_flag, 
                         roaming_enabled, data_allowance_mb, data_used_mb, voice_minutes_allow, voice_minutes_used, 
                         sms_allowance, sms_used, last_updated, record_version)
VALUES 
    ('15551234567', 'ACC0001', 'Smith', 'John', '123 Main St', 'New York', 'NY', '10001', 'GOLD-200', 
     'AC', '2024-01-01', 1000.00, 0.00, 15, 'N', 'Y', 5120, 0, 200, 0, 500, 0, CURRENT_TIMESTAMP, 1)
ON CONFLICT (msisdn) DO NOTHING;
