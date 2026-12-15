"""Encode local test captures if an FFmpeg executable is already available."""
import argparse
import json
from pathlib import Path
import subprocess

from .bench import CASES, isolated


def inputs(folder, name, index):
    if name not in CASES or index < 0:
        raise ValueError("invalid scenario")
    src = folder / f"{name}-{index}"
    raw = json.loads((src/"trace.json").read_text("utf8"))
    if not raw["meta"]["record"] or raw["meta"]["name"] != name or raw["clip"] < 2:
        raise ValueError("not a scene recording")
    if raw.get("crashed") or raw["problems"]:
        raise ValueError(f"{name} has a failed capture. Review the log and retry.")
    for i in range(raw["clip"]):
        if not (src / f"{i:04d}.jpg").is_file():
            raise ValueError(f"missing frame {name} {i}")
    return src, raw["clip"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", required=True, type=isolated)
    parser.add_argument("--index", required=True, type=int)
    parser.add_argument("--ffmpeg", required=True, type=Path)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--cases", nargs="+", choices=CASES, default=CASES)
    args = parser.parse_args()
    base = args.project.parent.parent / "work" / "bench"
    args.out.mkdir(parents=True,exist_ok=True)
    for name in args.cases:
        folder,n = inputs(base,name,args.index)
        dest = args.out/(name+".mp4")
        # No shell, no user-submitted game text and no system audio.
        subprocess.run([args.ffmpeg, "-nostdin", "-v","error","-n", "-framerate","15",
                        "-i",folder/"%04d.jpg","-frames:v",str(n),"-an","-threads","2",
                        "-c:v","libx264","-crf","17","-pix_fmt","yuv420p","-movflags","+faststart",dest],
                       check=True,timeout=60)
        subprocess.run([args.ffmpeg,"-nostdin","-v","error","-xerror","-i",dest,"-f","null","-"],
                       check=True,timeout=30)
        print(name,n,"decoded")


if __name__ == "__main__":
    main()
