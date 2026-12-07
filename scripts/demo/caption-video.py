"""Cuts the raw demo recording into segments, speeds up the waits, and burns in step captions.

Usage: python -I caption-video.py <input.mp4> <output.mp4> <work-dir>
"""
import os
import subprocess
import sys

src, out, work = (os.path.abspath(p) for p in sys.argv[1:4])
os.makedirs(work, exist_ok=True)

FONT = "C:/Windows/Fonts/seguisb.ttf"

# (start s, end s, speed, step label, caption)
SEGMENTS = [
    (0, 7, 1.0, "PRODUCT CASE INTAKE  ·  Agentforce demo", "An employee opens a product-support case just by chatting with the agent"),
    (7, 15, 1.0, "STEP 1", "The employee asks to open a case, and the agent asks for a proof of purchase"),
    (15, 27, 2.5, "STEP 2", "The receipt photo is in Salesforce Files. The agent finds it and reads it"),
    (27, 39, 1.0, "STEP 2", "Read from the receipt: GenWatt Diesel 10kW, bought 2026-03-14, matched to the product"),
    (39, 48, 2.0, "STEP 3", "The agent analyzes the problem photo against this product's service catalog"),
    (48, 64, 1.5, "STEP 3", "Recap: Fuel System  ·  Fuel leak  ·  Proposed service: Fuel line and seal replacement"),
    (64, 73, 2.0, "STEP 4", "The employee asks the agent to create the case"),
    (73, 86, 1.0, "STEP 4", "A confirmation card appears. Nothing is created until the user clicks Confirm"),
    (86, 92, 2.0, "STEP 4", "Creating the case and attaching both photos..."),
    (92, 101, 1.0, "DONE", "Case 00001032 created"),
    (101, 123, 3.0, "RESULT", "The new case appears in the Product Intake Cases list"),
    (123, 137, 1.0, "RESULT", "Product, area, issue and proposed service are filled in automatically"),
    (137, 159.7, 1.5, "RESULT", "Both photos are attached to the case: proof of purchase and problem photo"),
]


def ff_path(p):
    """Path inside an ffmpeg filter argument: forward slashes, escaped drive colon."""
    return p.replace("\\", "/").replace(":", "\\:")


parts = []
for i, (start, end, speed, label, text) in enumerate(SEGMENTS):
    label_file = os.path.join(work, f"label{i}.txt")
    text_file = os.path.join(work, f"text{i}.txt")
    open(label_file, "w", encoding="utf-8").write(label)
    open(text_file, "w", encoding="utf-8").write(text)
    part = os.path.join(work, f"part{i:02d}.mp4")
    vf = ",".join([
        f"setpts=(PTS-STARTPTS)/{speed}",
        # caption strip added below the recording, so it never covers the page
        "pad=iw:ih+152:0:0:color=0x16202C",
        "drawbox=x=0:y=ih-152:w=iw:h=4:color=0x0B6BCB:t=fill",
        f"drawtext=fontfile='{ff_path(FONT)}':textfile='{ff_path(label_file)}':"
        "x=60:y=h-128:fontsize=26:fontcolor=0x7FC8FF",
        f"drawtext=fontfile='{ff_path(FONT)}':textfile='{ff_path(text_file)}':"
        "x=60:y=h-86:fontsize=40:fontcolor=white",
    ] + ([
        # speed badge on accelerated parts
        f"drawtext=fontfile='{ff_path(FONT)}':text='{speed:g}x':x=w-130:y=h-110:fontsize=44:fontcolor=white@0.85"
    ] if speed != 1 else []))
    subprocess.run([
        "ffmpeg", "-hide_banner", "-loglevel", "error", "-ss", str(start), "-to", str(end), "-i", src,
        "-vf", vf, "-r", "30", "-an", "-c:v", "libx264", "-preset", "medium", "-crf", "20",
        "-pix_fmt", "yuv420p", "-y", part,
    ], check=True)
    parts.append(part)

listing = os.path.join(work, "parts.txt")
with open(listing, "w", encoding="utf-8") as f:
    for p in parts:
        f.write(f"file '{p.replace(os.sep, '/')}'\n")

subprocess.run([
    "ffmpeg", "-hide_banner", "-loglevel", "error", "-f", "concat", "-safe", "0", "-i", listing,
    "-c", "copy", "-movflags", "+faststart", "-y", out,
], check=True)
print("written", out)
