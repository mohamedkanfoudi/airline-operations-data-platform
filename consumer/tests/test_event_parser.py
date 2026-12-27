import json
import unittest

from src.consumer import decode_event


class EventParserTests(unittest.TestCase):
    def test_decodes_debezium_outbox_event(self):
        raw = json.dumps({
            "schema": {},
            "payload": {
                "op": "c",
                "after": {
                    "event_id": "11111111-1111-4111-8111-111111111111",
                    "aggregate_type": "flight",
                    "aggregate_id": "22222222-2222-4222-8222-222222222222",
                    "aggregate_version": 1,
                    "event_type": "FlightCreated",
                    "created_at": "2026-12-27T10:00:00Z",
                    "payload": "{\"flight_status\":\"SCHEDULED\"}"
                }
            }
        })

        event = decode_event(raw)
        self.assertEqual(event["event_type"], "FlightCreated")
        self.assertEqual(event["aggregate_version"], 1)
        self.assertEqual(event["payload"]["flight_status"], "SCHEDULED")

    def test_skips_delete(self):
        raw = json.dumps({"payload": {"op": "d", "after": None}})
        self.assertIsNone(decode_event(raw))


if __name__ == "__main__":
    unittest.main()
