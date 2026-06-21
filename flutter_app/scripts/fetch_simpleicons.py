import os
import requests
import sys

try:
    import cairosvg
except Exception:
    cairosvg = None

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "logos")
os.makedirs(OUT_DIR, exist_ok=True)

mapping = {
    "paypal": "paypal",
    "amazon": "amazon",
    "google_play": "googleplay",
    "itunes": "apple",
    "spotify": "spotify",
    "netflix": "netflix",
    "mobile_topup": "phone",
}

BASE = "https://raw.githubusercontent.com/simple-icons/simple-icons/develop/icons/{}.svg"


def fetch_and_convert(slug, out_path):
    url = BASE.format(slug)
    try:
        resp = requests.get(url, timeout=20)
        if resp.status_code != 200:
            print("Failed to fetch", url, resp.status_code)
            return False
        svg = resp.content
        if cairosvg is None:
            print("cairosvg not installed, saving svg only for", out_path)
            with open(out_path.replace(".png", ".svg"), "wb") as f:
                f.write(svg)
            return False
        # convert to PNG
        cairosvg.svg2png(
            bytestring=svg,
            write_to=out_path,
            output_width=256,
            output_height=256,
        )
        print("Wrote", out_path)
        return True
    except Exception as e:
        print("Error fetching/converting", slug, e)
        return False


def main():
    force = "--force" in sys.argv
    for name, slug in mapping.items():
        out_path = os.path.join(OUT_DIR, f"{name}.png")
        if not force and os.path.exists(out_path) and os.path.getsize(out_path) > 1000:
            print("Exists, skipping", out_path)
            continue
        ok = fetch_and_convert(slug, out_path)
        if not ok:
            print("Failed for", name)


if __name__ == "__main__":
    main()
