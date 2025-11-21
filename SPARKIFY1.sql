DESC INTEGRATION sparkify_s3_integration;

USE DATABASE sparkify_db;
USE SCHEMA raw;

CREATE OR REPLACE STORAGE INTEGRATION sparkify_s3_integration
  TYPE = EXTERNAL_STAGE
  STORAGE_PROVIDER = S3
  ENABLED = TRUE
  STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::660006306381:role/Snowflake_Sparkify_Role'
  STORAGE_ALLOWED_LOCATIONS = ('s3://sparkifydataset/data/');

ALTER STORAGE INTEGRATION sparkify_s3_integration
  SET STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::660006306381:role/Snowflake_Sparkify_Role';

LIST @sparkify_stage;

USE ROLE ACCOUNTADMIN;

SHOW INTEGRATIONS;

USE ROLE ACCOUNTADMIN;
DESC INTEGRATION SPARKIFY_S3_INTEGRATION;

CREATE OR REPLACE STAGE sparkify_stage
  STORAGE_INTEGRATION = SPARKIFY_S3_INTEGRATION
  URL = 's3://sparkifydataset/data/';

LIST @sparkify_stage;


ALTER STORAGE INTEGRATION SPARKIFY_S3_INTEGRATION
SET STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::660006306381:role/sparkify';

LIST @sparkify_stage;

CREATE OR REPLACE TABLE users (
    user_id STRING PRIMARY KEY,
    first_name STRING,
    last_name STRING,
    gender STRING,
    level STRING
);

CREATE OR REPLACE TABLE songs (
    song_id STRING PRIMARY KEY,
    title STRING,
    artist_id STRING,
    year INT,
    duration FLOAT
);

CREATE OR REPLACE TABLE artists (
    artist_id STRING PRIMARY KEY,
    name STRING,
    location STRING,
    latitude FLOAT,
    longitude FLOAT
);


CREATE OR REPLACE TABLE time (
    start_time TIMESTAMP PRIMARY KEY,
    hour INT,
    day INT,
    week INT,
    month INT,
    year INT,
    weekday STRING
);



CREATE OR REPLACE TABLE songplays (
    songplay_id STRING PRIMARY KEY,
    start_time TIMESTAMP REFERENCES time(start_time),
    user_id STRING REFERENCES users(user_id),
    level STRING,
    song_id STRING REFERENCES songs(song_id),
    artist_id STRING REFERENCES artists(artist_id),
    session_id INT,
    location STRING,
    user_agent STRING
);





COPY INTO users(user_id, first_name, last_name, gender, level)
FROM (
  SELECT DISTINCT
    userId,
    firstName,
    lastName,
    gender,
    level
  FROM @sparkify_stage/log_data/
  (FILE_FORMAT => (TYPE => 'JSON' STRIP_OUTER_ARRAY => TRUE))
)
WHERE userId IS NOT NULL;


CREATE OR REPLACE FILE FORMAT json_format
TYPE = 'JSON'
STRIP_OUTER_ARRAY = TRUE;

COPY INTO users(user_id, first_name, last_name, gender, level)
FROM @sparkify_stage/log_data/
FILE_FORMAT = (FORMAT_NAME = 'json_format')
PATTERN = '.*\.json'
ON_ERROR = 'CONTINUE';

CREATE OR REPLACE FILE FORMAT json_format
TYPE = 'JSON'
STRIP_OUTER_ARRAY = TRUE;

COPY INTO users
FROM @sparkify_stage/log_data/
FILE_FORMAT = (FORMAT_NAME = 'json_format')
MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
PATTERN = '.*\.json'
ON_ERROR = 'CONTINUE';


CREATE OR REPLACE TABLE users_stage (data VARIANT);


COPY INTO users_stage
FROM @sparkify_stage/log_data/
FILE_FORMAT = (FORMAT_NAME = 'json_format')
PATTERN = '.*\.json'
ON_ERROR = 'CONTINUE';


INSERT INTO users(user_id, first_name, last_name, gender, level)
SELECT
    data:userId::STRING,
    data:firstName::STRING,
    data:lastName::STRING,
    data:gender::STRING,
    data:level::STRING
FROM users_stage
WHERE data:userId IS NOT NULL;

CREATE OR REPLACE TABLE songs_stage (data VARIANT);


COPY INTO songs_stage
FROM @sparkify_stage/song_data/
FILE_FORMAT = (FORMAT_NAME = 'json_format')
PATTERN = '.*\.json'
ON_ERROR = 'CONTINUE';


INSERT INTO songs(song_id, title, artist_id, year, duration)
SELECT
    data:song_id::STRING,
    data:title::STRING,
    data:artist_id::STRING,
    data:year::INT,
    data:duration::FLOAT
FROM songs_stage
WHERE data:song_id IS NOT NULL;


CREATE OR REPLACE TABLE artists_stage (data VARIANT);


COPY INTO artists_stage
FROM @sparkify_stage/song_data/
FILE_FORMAT = (FORMAT_NAME = 'json_format')
PATTERN = '.*\.json'
ON_ERROR = 'CONTINUE';





INSERT INTO artists(artist_id, name, location, latitude, longitude)
SELECT
    data:artist_id::STRING,
    data:artist_name::STRING,
    data:artist_location::STRING,
    data:artist_latitude::FLOAT,
    data:artist_longitude::FLOAT
FROM artists_stage
WHERE data:artist_id IS NOT NULL;


CREATE OR REPLACE TABLE time_stage (data VARIANT);



COPY INTO time_stage
FROM @sparkify_stage/log_data/
FILE_FORMAT = (FORMAT_NAME = 'json_format')
PATTERN = '.*\.json'
ON_ERROR = 'CONTINUE';


INSERT INTO time(start_time, hour, day, week, month, year, weekday)
SELECT DISTINCT
    TO_TIMESTAMP_LTZ(data:ts::NUMBER / 1000) AS start_time,
    EXTRACT(hour FROM TO_TIMESTAMP_LTZ(data:ts::NUMBER / 1000)) AS hour,
    EXTRACT(day FROM TO_TIMESTAMP_LTZ(data:ts::NUMBER / 1000)) AS day,
    EXTRACT(week FROM TO_TIMESTAMP_LTZ(data:ts::NUMBER / 1000)) AS week,
    EXTRACT(month FROM TO_TIMESTAMP_LTZ(data:ts::NUMBER / 1000)) AS month,
    EXTRACT(year FROM TO_TIMESTAMP_LTZ(data:ts::NUMBER / 1000)) AS year,
    TO_CHAR(TO_TIMESTAMP_LTZ(data:ts::NUMBER / 1000), 'DY') AS weekday
FROM time_stage
WHERE data:page::STRING = 'NextSong';


CREATE OR REPLACE TABLE songplays_stage (data VARIANT);

COPY INTO songplays_stage
FROM @sparkify_stage/log_data/
FILE_FORMAT = (FORMAT_NAME = 'json_format')
PATTERN = '.*\.json'
ON_ERROR = 'CONTINUE';

INSERT INTO songplays(songplay_id, start_time, user_id, level, song_id, artist_id, session_id, location, user_agent)
SELECT
    MD5(data:userId::STRING || data:ts::STRING) AS songplay_id,
    TO_TIMESTAMP_LTZ(data:ts::NUMBER / 1000) AS start_time,
    data:userId::STRING AS user_id,
    data:level::STRING AS level,
    s.song_id,
    a.artist_id,
    data:sessionId::INT AS session_id,
    data:location::STRING AS location,
    data:userAgent::STRING AS user_agent
FROM songplays_stage data
LEFT JOIN songs s
    ON data:song::STRING = s.title
LEFT JOIN artists a
    ON data:artist::STRING = a.name
WHERE data:page::STRING = 'NextSong';




























DESC INTEGRATION sparkify_s3_integration;


LIST @sparkify_stage;
