-- 02_load_raw_files.sql

TRUNCATE raw.orig, raw.perf;

COPY raw.orig FROM 'C:/Projects/freddie-mac/data/raw/sample_orig_2015.txt' WITH (FORMAT text, DELIMITER '|', NULL '');
COPY raw.orig FROM 'C:/Projects/freddie-mac/data/raw/sample_orig_2016.txt' WITH (FORMAT text, DELIMITER '|', NULL '');
COPY raw.orig FROM 'C:/Projects/freddie-mac/data/raw/sample_orig_2017.txt' WITH (FORMAT text, DELIMITER '|', NULL '');
COPY raw.orig FROM 'C:/Projects/freddie-mac/data/raw/sample_orig_2018.txt' WITH (FORMAT text, DELIMITER '|', NULL '');
COPY raw.orig FROM 'C:/Projects/freddie-mac/data/raw/sample_orig_2019.txt' WITH (FORMAT text, DELIMITER '|', NULL '');

COPY raw.perf FROM 'C:/Projects/freddie-mac/data/raw/sample_perf_2015.txt' WITH (FORMAT text, DELIMITER '|', NULL '');
COPY raw.perf FROM 'C:/Projects/freddie-mac/data/raw/sample_perf_2016.txt' WITH (FORMAT text, DELIMITER '|', NULL '');
COPY raw.perf FROM 'C:/Projects/freddie-mac/data/raw/sample_perf_2017.txt' WITH (FORMAT text, DELIMITER '|', NULL '');
COPY raw.perf FROM 'C:/Projects/freddie-mac/data/raw/sample_perf_2018.txt' WITH (FORMAT text, DELIMITER '|', NULL '');
COPY raw.perf FROM 'C:/Projects/freddie-mac/data/raw/sample_perf_2019.txt' WITH (FORMAT text, DELIMITER '|', NULL '');

ANALYZE raw.orig;
ANALYZE raw.perf;
