import unittest
from unittest.mock import MagicMock, patch

from src.replay_dead_letter import (
    claim_dead_letter,
    mark_failed,
    main,
)


class ReplayDeadLetterTests(unittest.TestCase):
    def test_claim_returns_eligible_record(self):
        conn = MagicMock()
        expected = (
            7,
            "airline.public.outbox_events",
            "flight-123",
            '{"event":"test"}',
            1,
        )
        conn.execute.return_value.fetchone.return_value = expected

        result = claim_dead_letter(conn, 7)

        self.assertEqual(result, expected)
        params = conn.execute.call_args.args[1]
        self.assertEqual(params, (7, None, None))

    def test_claim_returns_none_when_record_is_not_eligible(self):
        conn = MagicMock()
        conn.execute.return_value.fetchone.return_value = None

        result = claim_dead_letter(conn, 2)

        self.assertIsNone(result)

    def test_stale_recovery_threshold_is_passed_to_query(self):
        conn = MagicMock()
        conn.execute.return_value.fetchone.return_value = None

        claim_dead_letter(conn, 3, 900)

        sql = conn.execute.call_args.args[0]
        params = conn.execute.call_args.args[1]
        self.assertIn("%s::integer IS NOT NULL", sql)
        self.assertIn("replay_started_at", sql)
        self.assertEqual(params, (3, 900, 900))

    def test_mark_failed_clears_replay_claim(self):
        conn = MagicMock()

        mark_failed(conn, 7, "Invalid payload")

        sql = conn.execute.call_args.args[0]
        params = conn.execute.call_args.args[1]
        self.assertIn("replay_status = 'FAILED'", sql)
        self.assertIn("replay_started_at = NULL", sql)
        self.assertEqual(params, ("Invalid payload", 7))

    def test_stale_recovery_below_minimum_is_rejected(self):
        with patch(
            "sys.argv",
            ["replay_dead_letter.py", "7", "--recover-stale-after-seconds", "899"],
        ):
            with self.assertRaises(SystemExit) as error:
                main()

        self.assertEqual(error.exception.code, 2)


if __name__ == "__main__":
    unittest.main()
