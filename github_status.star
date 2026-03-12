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
iVBORw0KGgoAAAANSUhEUgAAAA0AAAAOCAYAAAD0f5bSAAABQ0lEQVR4nHWST0vUURSGn2sTTshI+waRFm2UaS1GKwc/SuBa8FtkRB+hhYuQwIW1cOVihGwTiKCgIbhIDXJRgTP4yJnOL34M49m8957znj/3nhcAdSLxhfpRvVIH6qW6qS5k/AH1g7qm9v1nt3kODLtRV0cTV2rBcVb5XwW/qE+Bb0ATWAZmgDngDGgDB8A58An4C3Siy9taxXnGmPq8xnkTjuOc/VR9rDbUhyMY/pPkHcWvPYkxgV4p5ddw5lL6pZRBYN7D30teO5IaOcWjxAjUrbq3Ehsx3o+cNb64fc+bZtXr5F1Ep33gN3AI7KiLaisWnvgS2AKmIx/Yiyrd7LKU2/+jPlNjHZ1URn1X3ar9B/Wn2ozq6Ru+Rf1aU8r7/zJSJ9XP6nf1XX5zlfQlE7bVqaFOq2AS1tXdERFvqK9rGi13XTKRsSGENeIAAAAASUVORK5CYII=
""")

ICON_RED = base64.decode("""
iVBORw0KGgoAAAANSUhEUgAAAA0AAAAOCAYAAAD0f5bSAAABY0lEQVR4nG3Sv0vVYRQG8M+93tDoB02KKKI1Fkl70NjS/A62tRQthgSCs9BQUBAN/QENfZdoC0KXhtsgQYIgZYJiw6WhBiNC771xuufSJT3LeX887/s85zmnBhX1QqfiKu7r5XP4jnd4WGhWDBXatf6iYhHLaKCLNoZQwwGWCo8CX0umu3iWlyccjf75ncLzYDqPdYzgOqZwEbuYxAa+4g1+4XJIuYdT+WOrsPI/TcVsSj2N+WD6jAvYwRXsZx3dgRzgD5jGVh0Tedks/IifCweFw8i5j/Nm4ibjUSNVnMz815yB6O/PZG6EvBZGcYiZwt4xNYWsjziLb8GyhmvYxkrFrXTzZxoUdUY74kHU9z7kPcEwFtLetxhPwAxWcSl7FVKfxvgE6DVeYg5jhU9pQDCGrJAezX0R+HqMBW6mzE08qP6ZE9FJs6K5t2NOQ16n8Lv0puEVZsPuAde+4DFulF6d3T8vtl7Rjj7IygAAAABJRU5ErkJggg==
""")

ICON_YELLOW = base64.decode("""
iVBORw0KGgoAAAANSUhEUgAAAA0AAAAOCAYAAAD0f5bSAAABMElEQVR4nHWSTytEYRTGf8PISFM+wCRZ2NBYi6xMPoqyVr4Fko+ALCQpYW0pm5EFCikL/xZKo9D89E7n6nYbt27nPec85znvec8DgNITdkbZV16VH+VF2VOmIt9L/qAsK9+KSjvO7fC/lKVi4WIuaZc/iy8kfEkZBZpABZgHhoFx4AGoAZfAI3AMfAL11GU9xzhBl0+ZzGHWUuAm7n6nDCllpa9gU/w2cNepqBUM28FaLnTp+MpW4FrpqcuRHwhbKtwu86thy4nhKRjSE9f+mWlEeQ/ccwocKh9KU7lSppVqWnjYWeUit7+DVNSILnOx/TTjmHbWUQ9l5HfVyNrvKm9KJbFHrDOLcp5TyuafjJR+5US5VzbimbOisyg4UgY7Os2SAVhVTgsi3lFWchot/QJyekWH3YT9mgAAAABJRU5ErkJggg==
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
