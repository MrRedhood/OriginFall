import unittest
from android_profile import frame_stats, pss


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
