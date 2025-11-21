CREATE OR REPLACE WAREHOUSE sparkify_wh
  WITH WAREHOUSE_SIZE = 'XSMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE
  INITIALLY_SUSPENDED = TRUE;

CREATE OR REPLACE DATABASE sparkify_db;

CREATE OR REPLACE SCHEMA sparkify_db.raw;
CREATE OR REPLACE SCHEMA sparkify_db.analytics;


@raw_stage

USE DATABASE sparkify_db;
USE SCHEMA raw;

CREATE OR REPLACE STAGE sparkify_stage
  URL = 's3://sparkifydataset/data/'
  FILE_FORMAT = (TYPE = 'JSON');

LIST @sparkify_stage;

CREATE OR REPLACE STORAGE INTEGRATION sparkify_s3_integration
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = S3
  ENABLED = TRUE
  STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::660006306381:role/Snowflake_Sparkify_Role'
  STORAGE_ALLOWED_LOCATIONS = ('s3://sparkifydataset/data/');

  DESC INTEGRATION sparkify_s3_integration;


CREATE OR REPLACE STAGE sparkify_stage
  URL = 's3://sparkifydataset/data/'
  STORAGE_INTEGRATION = sparkify_s3_integration
  FILE_FORMAT = (TYPE = 'JSON');

LIST @sparkify_stage;

SELECT CURRENT_ACCOUNT();




