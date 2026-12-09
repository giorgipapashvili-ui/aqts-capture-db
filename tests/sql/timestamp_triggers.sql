DO $$
DECLARE
  old_time timestamptz := timestamp with time zone '2000-01-01 00:00:00+00';
  new_time timestamptz;
BEGIN
  INSERT INTO aqts_test.discrete_ground_water (id, updated_at)
  VALUES (1, old_time);
  UPDATE aqts_test.discrete_ground_water SET id = id WHERE id = 1;
  SELECT updated_at INTO new_time
  FROM aqts_test.discrete_ground_water
  WHERE id = 1;
  IF new_time <= old_time THEN
    RAISE EXCEPTION 'Discrete groundwater timestamp was not updated';
  END IF;

  INSERT INTO aqts_test.groundwater_statistical_daily_value (id, updated_at)
  VALUES (1, old_time);
  UPDATE aqts_test.groundwater_statistical_daily_value SET id = id WHERE id = 1;
  SELECT updated_at INTO new_time
  FROM aqts_test.groundwater_statistical_daily_value
  WHERE id = 1;
  IF new_time <= old_time THEN
    RAISE EXCEPTION 'Groundwater statistical value timestamp was not updated';
  END IF;
END;
$$;
