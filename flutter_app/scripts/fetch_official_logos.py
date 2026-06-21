import os
import requests
import sys

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "logos")
os.makedirs(OUT_DIR, exist_ok=True)

candidates = {
    "paypal": [
        "https://upload.wikimedia.org/wikipedia/commons/b/b5/PayPal_2014_logo.png",
    ],
    "amazon": [
        "https://upload.wikimedia.org/wikipedia/commons/thumb/a/a9/Amazon_logo.svg/256px-Amazon_logo.svg.png",
    ],
    "google_play": [
        "https://upload.wikimedia.org/wikipedia/commons/thumb/7/78/Google_Play_Arrow_logo.svg/256px-Google_Play_Arrow_logo.svg.png",
        "https://upload.wikimedia.org/wikipedia/commons/thumb/5/5f/Google_Play_logo.svg/256px-Google_Play_logo.svg.png",
    ],
    "itunes": [
        "https://upload.wikimedia.org/wikipedia/commons/thumb/4/49/ITunes_logo.svg/256px-ITunes_logo.svg.png",
    ],
    "spotify": [
        "https://upload.wikimedia.org/wikipedia/commons/thumb/2/26/Spotify_logo_with_text.svg/256px-Spotify_logo_with_text.svg.png",
    ],
    "netflix": [
        "https://upload.wikimedia.org/wikipedia/commons/thumb/0/08/Netflix_2015_logo.svg/256px-Netflix_2015_logo.svg.png",
    ],
    "mobile_topup": [
        "https://upload.wikimedia.org/wikipedia/commons/thumb/3/3a/Icon-phone.svg/256px-Icon-phone.svg.png",
    ],
}

# Try Clearbit logo service as a first pass (returns company logo PNG)
domain_map = {
    "paypal": "paypal.com",
    "amazon": "amazon.com",
    "google_play": "play.google.com",
    "itunes": "apple.com",
    "spotify": "spotify.com",
    "netflix": "netflix.com",
    "mobile_topup": "mobilephone.com",
}


def try_sources(name):
    """Yield candidate URLs from multiple services in preferred order."""
    domain = domain_map.get(name)
    if domain:
        # DuckDuckGo icon (ico)
        yield f"https://icons.duckduckgo.com/ip3/{domain}.ico"
        # Google s2 favicon service (PNG)
        yield f"https://www.google.com/s2/favicons?sz=256&domain={domain}"
        # Clearbit
        yield f"https://logo.clearbit.com/{domain}?size=256"
    # Fall back to Wikimedia candidates
    for u in candidates.get(name, []):
        yield u


def download(url, out_path):
    try:
        headers = {"User-Agent": "SocialMediaRewards/1.0 (+https://example.com)"}
        resp = requests.get(url, stream=True, timeout=20, headers=headers)
        if resp.status_code == 200:
            with open(out_path, "wb") as f:
                for chunk in resp.iter_content(1024):
                    f.write(chunk)
            print("Saved", out_path)
            return True
        else:
            print("Failed", url, resp.status_code)
            return False
    except Exception as e:
        print("Error", url, e)
        return False


def main():
    force = "--force" in sys.argv
    for name, urls in candidates.items():
        out_path = os.path.join(OUT_DIR, f"{name}.png")
        # skip if already present and non-empty unless forced
        if not force and os.path.exists(out_path) and os.path.getsize(out_path) > 1000:
            print("Exists, skipping", out_path)
            continue
        saved = False
        # try Clearbit first if mapped
        domain = domain_map.get(name)
        if domain:
            clearbit_url = f"https://logo.clearbit.com/{domain}?size=256"
            if download(clearbit_url, out_path):
                saved = True
        if saved:
            continue
        for url in urls:
            if download(url, out_path):
                saved = True
                break
        if not saved:
            print("All candidates failed for", name)


if __name__ == "__main__":
    main()
