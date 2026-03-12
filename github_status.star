"""
Applet: GitHub Status
Summary: Monitor GitHub operational status
Description: Shows GitHub's current status, incidents, and degraded components.
Author: Copilot
"""

load("render.star", "render")
load("http.star", "http")
load("cache.star", "cache")
load("encoding/base64.star", "base64")
load("encoding/json.star", "json")
load("schema.star", "schema")

STATUS_URL = "https://www.githubstatus.com/api/v2/summary.json"
CACHE_KEY = "github_status_summary"
CACHE_TTL_SECONDS = 60

DISPLAY_WIDTH = 64
DISPLAY_HEIGHT = 32
ICON_WIDTH = 13
ICON_HEIGHT = 14
RIGHT_WIDTH = 47

FONT_LABEL = "tb-8"
FONT_DETAIL = "Dina_r400-6"

COLOR_BACKGROUND = "#000"
COLOR_WHITE = "#fff"
COLOR_GOOD = "#0a0"
COLOR_DEGRADED = "#FFFF00"
COLOR_OUTAGE = "#a00"

ICON_GOOD = base64.decode("""
iVBORw0KGgoAAAANSUhEUgAAAA0AAAAOCAYAAAD0f5bSAAAAPUlEQVR42mNgQAL/oYCQGIYksiJsYjg14APka/pPBmDA6wQchlJPE1nOo3pgUBZPxGokKikR1IAtgeLSAADZbhoDYK/P1AAAAABJRU5ErkJggg==
""")

ICON_RED = base64.decode("""
iVBORw0KGgoAAAANSUhEUgAAAA0AAAAOCAYAAAD0f5bSAAAAQElEQVR42mNgQAKrGBj+gzAhMQxJZEXYxHBqwIfJ10SKBrhGvE7AYSj1NJHlPKoHBmXxRKxGopISQQ3YEiguDQBDteAgOtHWkAAAAABJRU5ErkJggg==
""")

ICON_YELLOW = base64.decode("""
iVBORw0KGgoAAAANSUhEUgAAAA0AAAAOCAYAAAD0f5bSAAAAQElEQVR42mNgQAL//wMREBMSw5BEVoRNDKcGfJh8TaRogGvE6wQchlJPE1nOo3pgUBZPxGokKikR1IAtgeLSAABnEJN7Pmz6EQAAAABJRU5ErkJggg==
""")

def main(config):
    summary = fetch_summary()
    if summary == None:
        return build_root(
            icon = ICON_RED,
            detail = build_marquee("Error fetching status", COLOR_OUTAGE),
        )

    state = state_for_indicator(summary["status"]["indicator"])
    incidents = incident_names(summary["incidents"])
    components = degraded_component_names(summary["components"])

    if len(incidents) > 0:
        detail = build_marquee("Incident: " + join_messages(incidents), state["color"])
    elif len(components) > 0:
        detail = build_marquee(join_messages(components), state["color"])
    else:
        detail = render.Text(
            content = state["label"],
            font = FONT_DETAIL,
            color = state["color"],
        )

    return build_root(icon = state["icon"], detail = detail)

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [],
    )

def fetch_summary():
    cached_body = cache.get(CACHE_KEY)
    if cached_body != None:
        return json.decode(cached_body)

    response = http.get(STATUS_URL)
    if response.status_code != 200:
        return None

    body = response.body()
    cache.set(CACHE_KEY, body, ttl_seconds = CACHE_TTL_SECONDS)
    return json.decode(body)

def state_for_indicator(indicator):
    if indicator == "major" or indicator == "critical":
        return {
            "color": COLOR_OUTAGE,
            "icon": ICON_RED,
            "label": "Outage",
        }
    if indicator == "minor":
        return {
            "color": COLOR_DEGRADED,
            "icon": ICON_YELLOW,
            "label": "Degraded",
        }
    return {
        "color": COLOR_GOOD,
        "icon": ICON_GOOD,
        "label": "Operational",
    }

def incident_names(incidents):
    names = []
    for incident in incidents:
        name = incident["name"]
        if name != None and name != "":
            names.append(name)
    return names

def degraded_component_names(components):
    names = []
    for component in components:
        # Group components are headings, not service entries.
        if component["group"]:
            continue
        if component["status"] == "operational":
            continue

        name = component["name"]
        if name != None and name != "":
            names.append(name)
    return names

def join_messages(items):
    message = ""
    for i in range(len(items)):
        if i > 0:
            message += " • "
        message += items[i]
    return message

def build_marquee(message, color):
    return render.Marquee(
        width = RIGHT_WIDTH,
        child = render.Text(
            content = " " + message + "   ",
            font = FONT_DETAIL,
            color = color,
        ),
    )

def build_root(icon, detail):
    return render.Root(
        child = render.Box(
            color = COLOR_BACKGROUND,
            width = DISPLAY_WIDTH,
            height = DISPLAY_HEIGHT,
            child = render.Row(
                expanded = True,
                main_align = "space_evenly",
                cross_align = "center",
                children = [
                    render.Padding(
                        pad = (2, 0, 1, 0),
                        child = render.Image(
                            src = icon,
                            width = ICON_WIDTH,
                            height = ICON_HEIGHT,
                        ),
                    ),
                    render.Box(
                        width = RIGHT_WIDTH,
                        child = render.Column(
                            main_align = "center",
                            cross_align = "start",
                            children = [
                                render.Text(
                                    content = "GitHub",
                                    font = FONT_LABEL,
                                    color = COLOR_WHITE,
                                ),
                                detail,
                            ],
                        ),
                    ),
                ],
            ),
        ),
    )
