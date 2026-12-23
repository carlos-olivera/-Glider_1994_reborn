"""Prints why the app stopped, from macOS crash reports. Usage: crash-summary.py <report.ips>..."""
import json
import sys

for path in sys.argv[1:]:
    with open(path) as f:
        f.readline()  # The first line is a separate header object.
        report = json.load(f)
    print(path, json.dumps(report.get("exception")), json.dumps(report.get("termination")), json.dumps(report.get("asi")))
    images = report["usedImages"]
    thread = report["threads"][report["faultingThread"]]
    print("Thread", report["faultingThread"], thread.get("queue"))
    for frame in thread["frames"][:30]:
        print("  ", images[frame["imageIndex"]].get("name"), frame.get("symbol"), frame.get("sourceFile"), frame.get("sourceLine"))
