DO $$
DECLARE
  actual timestamp;
BEGIN
  actual := aqts_test.adjust_timestamp(
    '2024-01-01T00:00:00.1234567+00:00'
  );
  IF actual <> timestamp '2024-01-01 00:00:00.123458' THEN
    RAISE EXCEPTION 'Unexpected rounded timestamp: %', actual;
  END IF;

  actual := aqts_test.adjust_timestamp(
    '2024-01-01T00:00:00.9999999+00:00'
  );
  IF actual <> timestamp '2024-01-01 00:00:00.999999' THEN
    RAISE EXCEPTION 'Unexpected maximum-fraction timestamp: %', actual;
  END IF;

  actual := aqts_test.adjust_timestamp(
    '2024-01-01T00:00:00.0000000-05:00'
  );
  IF actual <> timestamp '2024-01-01 05:00:00' THEN
    RAISE EXCEPTION 'Unexpected UTC-adjusted timestamp: %', actual;
  END IF;

  actual := aqts_test.adjust_timestamp(
    '2024-01-01T24:00:00.0000000+00:00'
  );
  IF actual <> timestamp '2024-01-01 00:00:00' THEN
    RAISE EXCEPTION 'Unexpected 24:00 timestamp: %', actual;
  END IF;
END;
$$;
