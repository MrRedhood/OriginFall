import unittest
from android_profile import frame_stats, pss, interval_report


class Diagnostics(unittest.TestCase):
    def test_unknown(self):
        self.assertIsNone(pss(""))
        self.assertIsNone(frame_stats("")["p99_ms"])

    def test_frames(self):
        data = "Flags,IntendedVsync,FrameCompleted,\n"
        data += "".join(f"0,{i},{1000001*i},\n" for i in range(1, 101))
        data += "1,8,999999999\n0,4,5\n0,40,3\n0,xxx,8\n0,200,9223372036854775807\n"
        results = frame_stats(data)
        self.assertEqual(results["count"], 100)
        for p in (50, 95, 99):
            self.assertEqual(results[f"p{p}_ms"], p)

    def test_memory(self):
        self.assertEqual(pss("TOTAL PSS:   5120 TOTAL RSS: 30000"), 5120)
        self.assertEqual(pss("\n  TOTAL  8654   354"), 8654)

    def test_interval(self):
        base = "Flags,IntendedVsync,FrameCompleted\n0,5,99000005\n"
        first = dict(pid="24", speed_selected_manually=2, pss_kib=3400)
        last = dict(first, pss_kib=3210)
        summary = interval_report(base, base+"0,6,1000006\n", first, last)
        self.assertEqual(summary["count"], 1)
        self.assertEqual(summary["p99_ms"], 1)
        self.assertEqual(summary["pss_change_kib"], -190)
        self.assertTrue(summary["boundary_retained"])
        self.assertIsNone(interval_report(base, base, first, last)["p50_ms"])
        self.assertFalse(interval_report(base, "", first, last)["boundary_retained"])

    def test_bad_pair(self):
        first = dict(pid="28", speed_selected_manually=1)
        raw = "Flags,IntendedVsync,FrameCompleted\n0,5,90005\n"
        for changed in [dict(pid="29"), dict(speed_selected_manually=3)]:
            with self.assertRaises(ValueError):
                interval_report(raw, raw, first, dict(first, **changed))
        with self.assertRaises(ValueError):
            interval_report("", raw, first, first)
